class_name MWHttpSend
extends RefCounted
## One send, internal. Completion is our own: whichever of "answer", "timeout" or
## "client closed" comes first settles the send, and the rest are ignored. Nothing waits on a signal
## from a transfer that was stopped.
##
## Two ways out, one answer shape:
##  - native: a fresh HTTPRequest child of the autoload per send, freed when the send ends.
##    cancel_request() raises no signal; the timeout settles the send itself.
##  - web: the page's fetch(), driven through JavaScriptBridge objects (no eval: a strict CSP blocks
##    it). Godot's web HTTPRequest cannot stop a fetch: cancel_request() frees Godot's handle but the
##    fetch has no AbortController and runs on (godot.js GodotFetch.free, 4.5 and 4.7). A send
##    abandoned at 15 s then keeps its connection open, and a GET keeps the browser's HTTP cache entry
##    for its URL locked, so the retry of that URL waits inside Chrome (up to 20 s) instead of going
##    out. Our fetch carries an AbortController (an abandoned send closes its connection, as natively),
##    cache "no-store" (an API answer is never a cached one, and no cache lock), credentials "omit"
##    (no cookie is ever sent, as natively) and redirect "error" (a 3xx fails like no answer; natively
##    from_request_completed maps 300-399 but 304 to the same, so both ways out agree).
##  - The HTTPRequest fallback on web (web-fetch=0, a body that is not UTF-8 text, a page without
##    AbortController or the bridge) is a degraded path. It cannot recover a send that timed out:
##    Godot's web HTTPRequest cannot stop the fetch (above), so the abandoned send keeps its connection,
##    and the retry of that URL can wait inside Chrome. Every body is JSON today, so a real game never
##    takes it; it is not at full parity.
##
## send(req) -> Dictionary, always. req: {method, url, headers: {name: value}, body: PackedByteArray}
## answer: {ok: bool, result: int, status: int, headers: {lowercase name: value}, body: PackedByteArray,
##          message: String}. ok is false when there was no HTTP answer at all (the caller makes it a
## network_error); status is then 0. result is an HTTPRequest.Result (a rejected fetch reports
## RESULT_CONNECTION_ERROR, as Godot's web HTTPRequest does), -1 when the send never ran or was
## abandoned.

const TIMEOUT_MS := 15000.0
# HTTPClient.Method values, written out as numbers.
const METHODS := {"GET": 0, "HEAD": 1, "POST": 2, "PUT": 3, "DELETE": 4, "OPTIONS": 5, "PATCH": 8}

## One line per send ("MWHTTP ..."): method, path (the session and any ids as placeholders), way out,
## result, status, header names. No header values, no query, no body. Off by default.
static var _debug := false
## false makes web use HTTPRequest as natively (a diagnostic switch).
static var _web_fetch := true
## The AbortController interface, looked up once (null: not looked up yet, or there is none).
static var _abort_controller: Variant = null
## WebSend objects whose JS callbacks JS may still call. A callback freed before JS calls it is a
## crash, so each stays here until JS has made the last call it will make (see WebSend).
static var _js_live: Dictionary = {}

var closed := false

var _host: Node
var _runtime: Variant
var _pending: Dictionary = {}  # Pending -> true


func _init(host: Node, runtime: Variant) -> void:
	_host = host
	_runtime = runtime


class Pending extends RefCounted:
	signal done
	var finished := false
	var answer: Dictionary = {}
	var node: HTTPRequest = null
	var stop := Callable()  # stops a fetch (web)

	func finish(a: Dictionary) -> void:
		if finished:
			return
		finished = true
		answer = a
		done.emit()

	## Stops the transfer and settles with `message` at once: no signal from the stopped transfer is
	## awaited. Safe after the answer came.
	func abort(message: String) -> void:
		if finished:
			return
		if node != null and is_instance_valid(node):
			node.cancel_request()
		if stop.is_valid():
			stop.call()
		finish(MWHttpSend.failed(message))


static func failed(message: String, result: int = -1) -> Dictionary:
	return {"ok": false, "result": result, "status": 0, "headers": {}, "body": PackedByteArray(), "message": message}


func send(req: Dictionary) -> Dictionary:
	if closed:
		return failed("client closed")
	if not is_instance_valid(_host) or not _host.is_inside_tree():
		return failed("the Magicweave node is not in the scene tree")
	var method: int = METHODS.get(str(req.get("method", "GET")), -1)
	if method < 0:
		return failed("unsupported method")
	var p := Pending.new()
	_pending[p] = true
	var via := "fetch" if _fetch_ok(req) else "httprequest"
	if via == "fetch":
		var w := WebSend.new()
		w.pending = p
		_js_live[w] = true
		w.start(req)
	else:
		_start_request(p, req, method)
	var cancel_timeout := Callable()
	if not p.finished:
		cancel_timeout = _runtime.set_timer(float(req.get("timeout_ms", TIMEOUT_MS)), "timeout", func() -> void: p.abort("timeout"))
		if not p.finished:
			await p.done
	if cancel_timeout.is_valid():
		cancel_timeout.call()
	_pending.erase(p)
	if p.node != null and is_instance_valid(p.node):
		p.node.queue_free()
	if _debug:
		print(debug_line(str(req.get("method", "GET")), str(req.get("url", "")), via, p.answer))
	return p.answer


func _start_request(p: Pending, req: Dictionary, method: int) -> void:
	var node := HTTPRequest.new()
	node.use_threads = false  # web is single-threaded; one code path everywhere
	node.timeout = 0  # the seam owns the timeout
	node.max_redirects = 0  # never follow a redirect: it would carry the bearer token elsewhere (a 3xx is mapped to no answer in from_request_completed, as web's redirect "error")
	p.node = node
	_host.add_child(node)
	node.request_completed.connect(func(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
		p.finish(from_request_completed(result, code, headers, body)))
	var header_lines := PackedStringArray()
	var h: Dictionary = req.get("headers", {})
	for k in h:
		header_lines.append("%s: %s" % [k, h[k]])
	var body: PackedByteArray = req.get("body", PackedByteArray())
	# Godot sends no Content-Length on an empty body, and some proxies reject that, so send Content-Length: 0.
	if body.is_empty() and method in [METHODS["POST"], METHODS["PUT"], METHODS["PATCH"]] \
			and not h.keys().any(func(k: Variant) -> bool: return str(k).to_lower() == "content-length"):
		header_lines.append("Content-Length: 0")
	var err := node.request_raw(str(req["url"]), header_lines, method, body)
	if err != OK:
		p.finish(failed("request could not start (error %d)" % err))


## Whether this send goes out through fetch(): on web, with the bridge there, and a body that is text.
func _fetch_ok(req: Dictionary) -> bool:
	if not _web_fetch or not OS.has_feature("web"):
		return false
	if not _has_abort_controller():
		return false
	var body: PackedByteArray = req.get("body", PackedByteArray())
	return body.is_empty() or body.get_string_from_utf8().to_utf8_buffer() == body


static func _has_abort_controller() -> bool:
	if _abort_controller == null:
		_abort_controller = JavaScriptBridge.get_interface("AbortController")
	return _abort_controller != null


## HTTPRequest.request_completed as an answer. Any result but RESULT_SUCCESS is no answer.
## RESULT_SUCCESS with a response code that is no HTTP status (0: no status line was read) is no answer
## too, so a status 0 never reaches the caller as if a server had sent it. A redirect (300-399, but not
## 304, which is no redirect) is no answer either: max_redirects = 0 hands the 3xx over, and web's
## fetch() with redirect "error" rejects it, so both ways out end a redirect the same way.
static func from_request_completed(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> Dictionary:
	if result != HTTPRequest.RESULT_SUCCESS:
		return failed("no response (HTTPRequest result %d)" % result, result)
	if code < 100 or code > 999:
		return failed("no response (HTTPRequest result %d, response code %d)" % [result, code], result)
	if code >= 300 and code < 400 and code != 304:
		return failed("no response (redirect, response code %d)" % code, HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED)
	return {"ok": true, "result": result, "status": code, "headers": _header_map(headers), "body": body, "message": ""}


## A fetch() Response as an answer. header_pairs: [[name, value], ...] from Headers.entries(). With mode
## "cors" and redirect "error" a Response has a real status; one under 100 (opaque) is no answer.
static func from_fetch_response(status: int, header_pairs: Array, body: PackedByteArray) -> Dictionary:
	if status < 100 or status > 999:
		return failed("no response (fetch answered status %d)" % status, HTTPRequest.RESULT_CONNECTION_ERROR)
	var lines := PackedStringArray()
	for pair in header_pairs:
		if typeof(pair) == TYPE_ARRAY and pair.size() >= 2:
			lines.append("%s: %s" % [pair[0], pair[1]])
	return {"ok": true, "result": HTTPRequest.RESULT_SUCCESS, "status": status, "headers": _header_map(lines), "body": body, "message": ""}


## fetch() (or reading its body) rejected: the network failed ("TypeError: Failed to fetch": refused,
## dropped, reset), CORS refused the answer, a redirect came, or the send was aborted. All are no
## answer: the caller makes a retryable network_error with status 0. The result is the one
## Godot's web HTTPRequest reports for a rejected fetch.
static func from_fetch_error(name: String, message: String) -> Dictionary:
	var what := message if name == "" else "%s: %s" % [name, message]
	return failed("no response (fetch failed: %s)" % what, HTTPRequest.RESULT_CONNECTION_ERROR)


## The --debug line for one send. The path only (no scheme, host or query; the session and ids as
## placeholders), header names only.
static func debug_line(method: String, url: String, via: String, a: Dictionary) -> String:
	var path := url
	var scheme := url.find("://")
	if scheme >= 0:
		var slash := url.find("/", scheme + 3)
		path = url.substr(slash) if slash >= 0 else "/"
	path = path.get_slice("?", 0)
	# "/s/<session>/..." keeps its prefix with the session as ":session"; any other segment that looks
	# like an id (digits, a hex or uuid run, a long token with a digit) becomes ":id".
	var parts := path.split("/")
	for i in range(parts.size()):
		if i == 2 and parts[1] == "s":
			parts[i] = ":session"
		elif _looks_like_id(parts[i]):
			parts[i] = ":id"
	path = "/".join(parts)
	var names: Array = (a.get("headers", {}) as Dictionary).keys()
	names.sort()
	var line := "MWHTTP %s %s via %s: ok=%s result=%d code=%d headers=[%s]" % [
			method, path, via, a.get("ok", false), int(a.get("result", -1)), int(a.get("status", 0)), ",".join(names)]
	if str(a.get("message", "")) != "":
		line += " (%s)" % a["message"]
	return line


static func _looks_like_id(segment: String) -> bool:
	if segment.is_empty():
		return false
	if segment.is_valid_int():
		return true
	var has_digit := false
	for c in segment:
		if c >= "0" and c <= "9":
			has_digit = true
			break
	if not has_digit:
		return false
	return segment.length() >= 16 or (segment.length() >= 8 and segment.replace("-", "").is_valid_hex_number())


## One fetch() on web. JS calls back through JavaScriptBridge callbacks, which must stay referenced
## until JS has made the last call it will make: the fetch's rejection, or the body's resolution or
## rejection. abort() makes that last call come soon (the AbortError rejection). The answer is handed
## to Pending on the next idle time, inside Godot's loop instead of inside a JS callback.
class WebSend extends RefCounted:
	var pending: Pending
	var controller: Variant = null
	var status := 0
	var header_pairs: Array = []
	var callbacks: Array = []  # JavaScriptObjects (JS functions) JS may still call
	var ended := false

	func start(req: Dictionary) -> void:
		var window: Variant = JavaScriptBridge.get_interface("window")
		controller = JavaScriptBridge.create_object("AbortController")
		var headers: Variant = JavaScriptBridge.create_object("Headers")
		var init: Variant = JavaScriptBridge.create_object("Object")
		if window == null or controller == null or headers == null or init == null:
			_end_now(MWHttpSend.failed("fetch could not start (no JavaScriptBridge objects)"))
			return
		var h: Dictionary = req.get("headers", {})
		for k in h:
			headers.append(str(k), str(h[k]))
		init["method"] = (str(req.get("method", "GET")))
		init["headers"] = (headers)
		init["cache"] = ("no-store")
		init["redirect"] = ("error")
		init["credentials"] = ("omit")
		init["signal"] = (controller["signal"])
		var body: PackedByteArray = req.get("body", PackedByteArray())
		if not body.is_empty():
			init["body"] = (body.get_string_from_utf8())
		var promise: Variant = window.fetch(str(req["url"]), init)
		if typeof(promise) != TYPE_OBJECT or promise == null:
			_end_now(MWHttpSend.failed("fetch could not start"))
			return
		pending.stop = abort
		promise.then(_callback(_on_response), _callback(_on_failure))

	func abort() -> void:
		if controller != null:
			controller.abort()

	func _callback(fn: Callable) -> Variant:
		var cb: Variant = JavaScriptBridge.create_callback(fn)
		callbacks.append(cb)
		return cb

	func _on_response(args: Array) -> void:
		# Every value from JS is checked before use: an unexpected one must end the send with a failed
		# answer (_end), never an error that leaves it waiting for its timeout with its callbacks kept.
		var response: Variant = args[0] if args.size() > 0 else null
		if not _is_object(response):
			_end(MWHttpSend.from_fetch_error("", "fetch resolved without a Response"))
			return
		var code: Variant = response["status"]
		if typeof(code) != TYPE_INT and typeof(code) != TYPE_FLOAT:
			_end(MWHttpSend.from_fetch_error("", "the Response has no status"))
			return
		status = int(code)
		_read_headers(response["headers"])
		var reading: Variant = response.arrayBuffer()
		if not _is_object(reading):
			_end(MWHttpSend.from_fetch_error("", "the body could not be read"))
			return
		reading.then(_callback(_on_body), _callback(_on_failure))

	## Headers.entries(), walked with next(): no JS callback, so nothing to keep alive. The names come
	## lowercased; only the CORS-safelisted ones and those in Access-Control-Expose-Headers are there.
	func _read_headers(hs: Variant) -> void:
		if not _is_object(hs):
			return
		var it: Variant = hs.entries()
		for i in range(256):
			var step: Variant = it.next() if _is_object(it) else null
			if not _is_object(step) or step["done"] == true:
				return
			var kv: Variant = step["value"]
			if _is_object(kv):
				header_pairs.append([str(kv["0"]), str(kv["1"])])

	static func _is_object(v: Variant) -> bool:
		return typeof(v) == TYPE_OBJECT and v != null

	func _on_body(args: Array) -> void:
		var bytes := PackedByteArray()
		if args.size() > 0 and _is_object(args[0]) and JavaScriptBridge.is_js_buffer(args[0]):
			bytes = JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])
		_end(MWHttpSend.from_fetch_response(status, header_pairs, bytes))

	func _on_failure(args: Array) -> void:
		var e: Variant = args[0] if args.size() > 0 else null
		if _is_object(e):
			_end(MWHttpSend.from_fetch_error(str(e["name"]), str(e["message"])))
		else:
			_end(MWHttpSend.from_fetch_error("", str(e)))

	## JS made its last call: settle (ignored when a timeout or a close came first), then let go.
	func _end(answer: Dictionary) -> void:
		if ended:
			return
		ended = true
		var p := pending
		var me := self
		(func() -> void:
			p.finish(answer)
			MWHttpSend._js_live.erase(me)).call_deferred()

	## Before any JS call was set up: settle now and let go.
	func _end_now(answer: Dictionary) -> void:
		ended = true
		pending.finish(answer)
		MWHttpSend._js_live.erase(self)


## Ends every send in flight with a "client closed" answer and refuses new ones.
func shutdown() -> void:
	closed = true
	for p in _pending.keys():
		p.abort("client closed")


## Header names are case-insensitive: lowercased here. A repeated header is joined with ", ".
static func _header_map(lines: PackedStringArray) -> Dictionary:
	var out := {}
	for line in lines:
		var i := line.find(":")
		if i <= 0:
			continue
		var name := line.substr(0, i).strip_edges().to_lower()
		var value := line.substr(i + 1).strip_edges()
		out[name] = (out[name] + ", " + value) if out.has(name) else value
	return out
