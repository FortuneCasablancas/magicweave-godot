class_name MWTransport
extends RefCounted
## The one send loop, internal. Everything that reaches the
## network goes through request(): headers, the body encoded once, retries with full jitter,
## Retry-After, the error shape, the one refresh-and-resend on an auth failure.
##
## request(spec, retry := true) -> MagicweaveResult (not named `call`: Object.call exists).
##   spec: {method: String, path: String (already percent-encoded, starts with /v1),
##          query: String (already encoded, no "?") optional,
##          body: Variant optional (Dictionary or Array, written by MWJson) or body_bytes: PackedByteArray,
##          headers: {name: value} optional (Idempotency-Key),
##          authed: bool = true,
##          retry_unenveloped_401: bool = false (the refresh: a 401 from a proxy is a moment)}
##   value on success: {status: int, data: Variant (parsed JSON, raw floats; null for an empty body),
##          headers: {lowercase name: value}}
## The sender is any object with send(req) -> Dictionary (a coroutine) and shutdown(): MWHttpSend,
## or a fake in tests. session is an MWSession for authed calls.

const MAX_SENDS := 3  # counting the resend after a refresh
const RETRY_AFTER_CAP_S := 30.0  # A longer wait is an error at once
const MAX_BACKOFF_BASE_MS := 250.0
const SDK_ID_HEADER := "x-mw-sdk"

var base_url: String
var sdk_id: String
var closed := false

var _runtime: Variant
var _sender: Variant
var _session: Variant = null
var _sleepers: Dictionary = {}  # MWRuntime.Waiter -> cancel Callable


func _init(p_base_url: String, p_sdk_id: String, p_runtime: Variant, p_sender: Variant) -> void:
	base_url = p_base_url
	while base_url.ends_with("/"):
		base_url = base_url.substr(0, base_url.length() - 1)
	sdk_id = p_sdk_id
	_runtime = p_runtime
	_sender = p_sender


func attach_session(session: Variant) -> void:
	_session = session


func closed_error() -> MagicweaveError:
	return MagicweaveError.network_error("client closed")


## Waits on a "sleep" timer that shutdown() can cut short.
func sleep(ms: float) -> void:
	if closed:
		return
	var w := MWRuntime.Waiter.new()
	_sleepers[w] = _runtime.set_timer(ms, MWRuntime.KIND_SLEEP, w.fire)
	if not w.fired:
		await w.done
	_sleepers.erase(w)


## Ends everything this transport started: timers, sends in flight. Later requests fail at once.
func shutdown() -> void:
	closed = true
	for w in _sleepers.keys():
		var cancel: Callable = _sleepers[w]
		if cancel.is_valid():
			cancel.call()
		w.fire()
	_sleepers.clear()
	_sender.shutdown()


func request(spec: Dictionary, retry: bool = true) -> MagicweaveResult:
	var authed: bool = spec.get("authed", true)
	var body_bytes := PackedByteArray()
	var has_body := false
	if spec.has("body_bytes"):
		body_bytes = spec["body_bytes"]
		has_body = true
	elif spec.has("body"):
		var enc := MWJson.encode_utf8(spec["body"])  # once: every resend sends these same bytes
		if not enc.ok:
			return enc
		body_bytes = enc.value
		has_body = true
	var url := base_url + str(spec["path"])
	var query := str(spec.get("query", ""))
	if query != "":
		url += "?" + query

	var sends := 0
	var auth_resent := false
	while true:
		if closed:
			return MagicweaveResult.failure(closed_error())
		var token := ""
		if authed:
			var a: MagicweaveResult = await _session.authorize()
			if not a.ok:
				return a  # The call is not sent
			token = a.value
			if closed:
				return MagicweaveResult.failure(closed_error())
		sends += 1
		var headers := {}
		for k in spec.get("headers", {}):
			headers[k] = spec["headers"][k]
		headers[SDK_ID_HEADER] = sdk_id  # Every send
		if authed:
			headers["Authorization"] = "Bearer " + token  # Authed sends only
		if has_body:
			headers["Content-Type"] = "application/json"  # Only with a body
		var ans: Dictionary = await _sender.send({
			"method": spec["method"], "url": url, "headers": headers, "body": body_bytes,
		})
		if closed:
			return MagicweaveResult.failure(closed_error())
		var err: MagicweaveError = null
		var enveloped := true
		if not ans.get("ok", false):
			err = MagicweaveError.network_error(str(ans.get("message", "no response")))
		else:
			var status: int = ans["status"]
			var text := (ans["body"] as PackedByteArray).get_string_from_utf8()
			if status >= 200 and status < 300:
				var data: Variant = null
				if text.strip_edges() != "":
					var parsed := MWJson.parse(text)
					if parsed["ok"]:
						data = parsed["value"]
				return MagicweaveResult.success({"status": status, "data": data, "headers": ans["headers"]})
			err = error_from(status, text, ans["headers"], _runtime.now_ms())
			enveloped = _envelope(text) != null

		if authed and err.is_auth_failure and not auth_resent and sends < MAX_SENDS:
			auth_resent = true
			var r: MagicweaveResult = await _session.refresh_after_failure(token)
			if not r.ok:
				return r
			continue
		var moment: bool = err.is_retryable or (spec.get("retry_unenveloped_401", false) and err.status == 401 and not enveloped)
		if retry and moment and sends < MAX_SENDS:
			var wait_ms: float
			if err.retry_after != null:
				if float(err.retry_after) > RETRY_AFTER_CAP_S:
					return MagicweaveResult.failure(err)
				wait_ms = float(err.retry_after) * 1000.0
			else:
				wait_ms = jitter_ms(sends, _runtime.random())
			await sleep(wait_ms)
			continue
		return MagicweaveResult.failure(err)
	return MagicweaveResult.failure(closed_error())  # unreachable, keeps the parser content


## Random() * 250 * 2^(n-1), n = the send that just failed. Float arithmetic on purpose.
static func jitter_ms(n: int, rnd: float) -> float:
	return rnd * MAX_BACKOFF_BASE_MS * pow(2.0, float(n - 1))


## The error a failed answer becomes. A body that is not {"error": {code, message}} still
## gives a real status and a message and hint. now_ms is the seam's clock, for an HTTP-date Retry-After.
static func error_from(status: int, text: String, headers: Dictionary, now_ms: int) -> MagicweaveError:
	var e: MagicweaveError = null
	var inner: Variant = _envelope(text)
	if inner != null:
		var env := MWModels.ErrorEnvelopeError.from_dict(inner)
		e = MagicweaveError.make(status, env.code, env.message,
				"" if env.hint == null else env.hint,
				"" if env.docs_url == null else env.docs_url,
				"" if env.request_id == null else env.request_id)
	if e == null:
		var code := "server_error" if status >= 500 else "bad_request"
		e = MagicweaveError.make(status, code, "HTTP %d: the response was not a Magicweave error" % status,
				"The response carried no error envelope: a proxy, a captive portal or a gateway answered instead of the API.")
		if headers.has("x-request-id"):
			e.request_id = str(headers["x-request-id"])
	var ra := retry_after_seconds(str(headers.get("retry-after", "")), now_ms)
	if ra != null:
		e.retry_after = ra
	return e


## The {"code", "message", ...} Dictionary inside a {"error": ...} body, or null when the body is not ours.
static func _envelope(text: String) -> Variant:
	if text.strip_edges() == "":
		return null
	var parsed := MWJson.parse(text)
	if parsed["ok"] and typeof(parsed["value"]) == TYPE_DICTIONARY:
		var inner: Variant = parsed["value"].get("error")
		if typeof(inner) == TYPE_DICTIONARY and typeof(inner.get("code")) == TYPE_STRING and inner["code"] != "":
			return inner
	return null


## Delta-seconds, or an HTTP date (seconds from now_ms, at least 0). null when absent or unreadable.
static func retry_after_seconds(value: String, now_ms: int) -> Variant:
	value = value.strip_edges()
	if value == "":
		return null
	if value.is_valid_int() and not value.begins_with("-") and not value.begins_with("+"):
		return value.to_int()
	var at := parse_http_date_ms(value)
	if at < 0:
		return null
	var secs := maxf(0.0, float(at - now_ms) / 1000.0)
	return int(secs) if secs == floorf(secs) else secs


const _MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## "Tue, 01 Dec 2026 00:00:05 GMT" (IMF-fixdate) to epoch ms; -1 when it does not parse.
static func parse_http_date_ms(s: String) -> int:
	var re := RegEx.create_from_string("^[A-Za-z]{3}, (\\d{1,2}) ([A-Za-z]{3}) (\\d{4}) (\\d{2}):(\\d{2}):(\\d{2}) GMT$")
	var m := re.search(s.strip_edges())
	if m == null:
		return -1
	var month := _MONTHS.find(m.get_string(2).substr(0, 1).to_upper() + m.get_string(2).substr(1).to_lower()) + 1
	if month == 0:
		return -1
	var secs := Time.get_unix_time_from_datetime_dict({
		"year": m.get_string(3).to_int(), "month": month, "day": m.get_string(1).to_int(),
		"hour": m.get_string(4).to_int(), "minute": m.get_string(5).to_int(), "second": m.get_string(6).to_int(),
	})
	return int(secs) * 1000
