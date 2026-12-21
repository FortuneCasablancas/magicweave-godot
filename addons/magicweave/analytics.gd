class_name MagicweaveAnalytics
extends RefCounted
## The PostHog mirror: four economy actions copied to the studio's own
## PostHog project over its HTTP batch API, from the player's device, with the public phc_ key.
## client.analytics is always an object; without the `posthog` option it is inert (set_consent does
## nothing, consented stays false).
##
## Nothing is kept or sent before consent. The queue is in memory only: at most 1000 events
## (oldest dropped), flushed at 20 events, 10 s after the oldest unsent one (a `timeout` timer on
## the clock seam, so it never shows in `sleeps`), on pause and quit, and by flush(). At most 100
## events a request; a 5xx, 429 or network failure retries the same events (same uuids) up to 3 sends,
## then they are dropped; any other 4xx drops them at once. Never thrown, never logged with the key.
## Analytics requests go to the studio's PostHog host and nowhere else (no Magicweave headers).

const Version := preload("version.gd")

const QUEUE_MAX := 1000
const FLUSH_AT := 20
const FLUSH_AFTER_MS := 10000.0
const BATCH_MAX := 100
const MAX_SENDS := 3
const RETRY_AFTER_CAP_S := 30.0
const EV_REPORTED := "magicweave_event_reported"
const EV_SPUN := "magicweave_wheel_spun"
const EV_BOX := "magicweave_box_opened"
const EV_PURCHASE := "magicweave_purchase_completed"

## Whether analytics is on. Read-only: use set_consent().
var consented: bool:
	get:
		return _consented

signal _idle  # a send loop or a consent write ended

var _enabled := false
var _consented := false
var _key := ""
var _host := ""
var _persist := false
var _client: WeakRef = null  # of the MagicweaveClient, which owns this object: a strong ref would be a cycle
var _runtime: Variant = null
var _sender: Variant = null
var _transport: Variant = null  # for its cancellable sleep
var _queue: Array = []
var _cancel_timer := Callable()
var _sending := false
var _writing := false  # a consent write loop is running (one PUT in flight at a time)
var _wanted := false  # the latest decision to record
var _known: Variant = null  # the last decision known to be stored (read or written); null = unknown
var _gen := 0  # bumped by every withdrawal: a send loop that sees it change stops
var _closed := false
var _once: Dictionary = {}  # "<event>:<key>" -> true, for the life of the client


## cfg: the checked posthog options {key, host, consent, persist}; empty = analytics not configured.
func _init(client: Variant = null, cfg: Dictionary = {}, runtime: Variant = null, sender: Variant = null, transport: Variant = null) -> void:
	if cfg.is_empty():
		return
	_enabled = true
	_key = cfg["key"]
	_host = cfg["host"]
	_persist = cfg["persist"]
	_client = weakref(client) if client != null else null
	_runtime = runtime
	_sender = sender
	_transport = transport


## Records the player's decision. true starts mirroring (and queues one `$opt_in`); false stops
## at once, drops what is unsent and, with `persist`, writes the decision. With `persist` a change
## is written to /v1/me/consent/analytics without the game waiting; a failure is swallowed.
func set_consent(granted: bool) -> void:
	if not _enabled or _closed:
		return
	if granted:
		_grant(true)
	else:
		_withdraw()


## Sends everything queued now and waits until it is answered (or dropped) and any consent write is
## done. Never fails: a failure to deliver drops the events, as the rules say.
func flush() -> void:
	while _enabled and not _closed and (_sending or _writing or not _queue.is_empty()):
		if not _sending:
			_stop_timer()
			_pump()
		if _sending or _writing:
			await _idle


# ------------------------------------------------------------------ internal: consent

## Called by connect_player once the session exists: the stored decision, if persist and
## readable, beats the `consent` option and is applied without writing it back; otherwise the option
## applies and a grant from it is new, so it is written.
func _start(initial: bool) -> void:
	if not _enabled or _closed:
		return
	var stored := false
	if _persist:
		var client: Variant = _strong_client()  # held across the await only
		if client == null:
			return
		var res: MagicweaveResult = await client.consents()  # a failure is swallowed
		if _closed:
			return
		if res.ok:
			for c in res.value:
				if c.purpose == "analytics":
					initial = c.granted
					_known = c.granted
					stored = true
					break
	if initial:
		_grant(not stored)


func _grant(is_new: bool) -> void:
	if _consented:
		return  # a grant that changes nothing is a no-op
	_consented = true
	_enqueue("$opt_in", {})  # Tag, opt in; the id rides on every event, so no $identify
	if _persist and is_new:
		_write_consent(true)


func _withdraw() -> void:
	_consented = false
	_gen += 1  # a batch in flight stops at its next step
	_queue.clear()  # Unsent events are discarded, not flushed
	_stop_timer()
	if _persist:  # an explicit "no" is recorded even when analytics was already off
		_write_consent(false)


## Fire and forget; flush() waits for it. One PUT at a time: while one is out only the latest decision is
## kept, and it is sent after that one returns if it differs from what was just sent. A decision equal to
## the last one known is not written. Any failure is swallowed (a deployment without the
## consent module); a failed write is not "known", so it is tried again by the next decision.
func _write_consent(granted: bool) -> void:
	_wanted = granted
	if _writing or _closed:
		return
	var client: Variant = _strong_client()
	if client == null:
		return
	_writing = true
	var tried: Variant = null
	while not _closed and _wanted != _known and _wanted != tried:
		var v := _wanted
		tried = v
		var res: Variant = await client.set_consent("analytics", v)
		# A failed write may still have landed (a timeout after the server applied it), so what is stored is
		# no longer known: the next decision is written whatever it is.
		_known = v if res is MagicweaveResult and res.ok else null
	_writing = false
	_check_idle()


func _strong_client() -> Variant:
	return _client.get_ref() if _client != null else null


# ------------------------------------------------------------------ internal: the four events

func _mirror_report(event: Dictionary, accepted: Variant) -> void:
	var id: Variant = event.get("event_id", accepted.event_id)
	if _once_seen(EV_REPORTED, str(id)):
		return
	_enqueue(EV_REPORTED, {"event_type": event.get("type"), "event_id": id})


func _mirror_spin(spin: Variant) -> void:
	if spin.replayed:
		return
	_enqueue(EV_SPUN, {"wheel": spin.wheel, "spin_id": spin.spin_id, "segment_index": spin.segment_index})


func _mirror_box(draw: Variant) -> void:
	if draw.replayed:
		return
	_enqueue(EV_BOX, {"box": draw.box, "draw_id": draw.draw_id, "pulls": draw.pulls.size()})


func _mirror_purchase(purchase: Variant) -> void:
	if purchase.state != "completed":
		return
	if _once_seen(EV_PURCHASE, purchase.purchase_id):
		return
	_enqueue(EV_PURCHASE, {"shop": purchase.shop, "listing": purchase.listing, "purchase_id": purchase.purchase_id})


## True when (event, key) was already sent; records it otherwise. Only consulted once consented, so
## an action before consent does not use up its key.
func _once_seen(event: String, key: String) -> bool:
	if not _consented or _closed:
		return false
	var k := event + ":" + key
	if _once.has(k):
		return true
	_once[k] = true
	return false


# ------------------------------------------------------------------ internal: queue and sending

func _enqueue(event: String, props: Dictionary) -> void:
	if not _enabled or not _consented or _closed:
		return  # Before consent an action is dropped for good
	var client: Variant = _strong_client()  # a local strong ref, for this call only
	if client == null:
		return
	var properties := {"distinct_id": client.player_id}
	var env: String = client.environment_id
	if env != "":
		properties["magicweave_environment"] = env
	properties["$lib"] = "magicweave-godot"
	properties["$lib_version"] = Version.VERSION
	properties.merge(props)
	if _queue.size() >= QUEUE_MAX:
		_queue.pop_front()  # full: the oldest goes
	_queue.append({"event": event, "uuid": _uuid_v4(), "timestamp": _iso(_runtime.now_ms()), "properties": properties})
	if _queue.size() >= FLUSH_AT:
		_stop_timer()
		_pump()
	elif not _cancel_timer.is_valid():
		_cancel_timer = _runtime.set_timer(FLUSH_AFTER_MS, MWRuntime.KIND_TIMEOUT, _on_timer)


func _on_timer() -> void:
	_cancel_timer = Callable()
	_pump()


func _stop_timer() -> void:
	if _cancel_timer.is_valid():
		_cancel_timer.call()
	_cancel_timer = Callable()


## Pause and quit: best effort, the game is not waiting.
func _on_pause() -> void:
	if _enabled and not _closed:
		_stop_timer()
		_pump()


## Sends what is queued when it starts, 100 at a time. One loop at a time; callers do not await it.
func _pump() -> void:
	if _sending or _closed or _queue.is_empty():
		return
	_sending = true
	while not _closed and not _queue.is_empty():
		var gen := _gen
		var count := _queue.size()
		while count > 0 and not _queue.is_empty() and not _closed and gen == _gen:
			var n := mini(mini(count, BATCH_MAX), _queue.size())
			var batch := _queue.slice(0, n)
			_queue = _queue.slice(n)
			count -= n
			await _send_batch(batch)
		if _queue.size() < FLUSH_AT:
			break
		_stop_timer()  # 20 or more arrived meanwhile: send again at once, no 10 s wait
	_sending = false
	if not _closed and not _queue.is_empty() and not _cancel_timer.is_valid():
		_cancel_timer = _runtime.set_timer(FLUSH_AFTER_MS, MWRuntime.KIND_TIMEOUT, _on_timer)
	_check_idle()


func _check_idle() -> void:
	if not _sending and not _writing:
		_idle.emit()


## One request, retried (up to 3 sends) with the same bytes (so the same uuids). A drop is silent.
func _send_batch(batch: Array) -> void:
	var enc := MWJson.encode_utf8({"api_key": _key, "batch": batch})
	if not enc.ok:
		return
	var gen := _gen
	var sends := 0
	while not _closed and gen == _gen:  # withdrawal ends the batch, retries included
		sends += 1
		var ans: Dictionary = await _sender.send({"method": "POST", "url": _host + "/batch/",
				"headers": {"Content-Type": "application/json"}, "body": enc.value})
		if _closed or gen != _gen:
			return
		var status := 0
		if ans.get("ok", false):
			status = int(ans["status"])
			if status >= 200 and status < 300:
				return
		var retryable := status == 0 or status == 429 or status >= 500
		if not retryable or sends >= MAX_SENDS:
			return
		var wait_ms := MWTransport.jitter_ms(sends, _runtime.random())
		var ra: Variant = MWTransport.retry_after_seconds(str((ans.get("headers", {}) as Dictionary).get("retry-after", "")), _runtime.now_ms())
		if ra != null:
			if float(ra) > RETRY_AFTER_CAP_S:
				return
			wait_ms = float(ra) * 1000.0
		await _transport.sleep(wait_ms)
		if _closed or gen != _gen:
			return


## Ends everything: the timer, the queue (dropped unsent), the reference to the client.
func _shutdown() -> void:
	if _closed:
		return
	_closed = true
	_stop_timer()
	_queue.clear()
	_client = null
	_idle.emit()


# ------------------------------------------------------------------ pure helpers

## A version 4 uuid from Crypto.generate_random_bytes (works on web too).
static func _uuid_v4() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


## 2026-12-03T10:00:00.000Z from epoch milliseconds.
static func _iso(ms: int) -> String:
	var secs := floori(ms / 1000.0)
	var frac := ms - secs * 1000
	return "%s.%03dZ" % [Time.get_datetime_string_from_unix_time(secs), frac]
