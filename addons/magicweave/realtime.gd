class_name MagicweaveRealtime
extends RefCounted
## One realtime connection: a resumable view of your events and a room's
## presence, over WebSocketPeer. It is read-only: the one frame it ever sends is `subscribe`.
## Every write goes over HTTP.
##
## Get one from MagicweaveClient.realtime(options), room.watch() or room.join(). It starts at once
## (the call is synchronous) and reports through listeners:
##
##   var rt := mw.realtime({"room": "table-1"})
##   var off: Callable = rt.on("status", func(s: Dictionary) -> void: print(s))   # {state, reason?, resumed?}
##   rt.on("event", func(e: Dictionary) -> void: ...)                              # the event, wire keys
##   rt.on("presence", func(p: Dictionary) -> void: ...)                           # {type: sync|join|leave, room, players?, player?}
##   off.call()                                                                    # unsubscribe
##   await rt.close()
##
## on() returns the unsubscribe Callable. "status" replays the current status at once, so a
## listener that arrives late still learns the state. A listener whose Callable is no longer valid
## (its object was freed) is skipped and removed, never called. Everything runs on the main thread:
## the autoload polls the socket from _process (no threads, so it runs the same on the web).
##
## options (all optional): room: String, types: Array of String (at most 16), from: int (resume
## point), join: bool (a room is joined, i.e. present on its roster, unless false), url: String.
## A bad option or an unknown key gives a connection that is already `closed` with a reason that
## starts `invalid_configuration` (the call is synchronous, so it cannot return an error).
##
## Web: browsers stop a hidden tab's game loop, so the socket is not polled and the presence lease
## is not renewed while the tab is hidden; the player rejoins on return. A socket
## that was not polled for more than 5 s (a hidden tab, or any long freeze) is dropped unread and
## the connection resumes from its last seq: the server replays what was missed or answers 4010
## (a restart, `live` with resumed false), so a browser that dropped its buffered frames while the
## tab was hidden can never move `last_seq` past an event the game did not get.
##
## After the terminal `closed` status the connection lets go of every listener (a listener that
## captures the connection would otherwise keep both alive): on() on a closed connection replays the
## status and keeps nothing.

const OPTION_KEYS := ["room", "types", "from", "join", "url"]
const TYPES_MAX := 16
const READY_TIMEOUT_MS := 15000.0  # Handshake plus the ready frame
const BASE_BACKOFF_MS := 250.0
const MAX_BACKOFF_MS := 10000.0
const HEARTBEAT_FALLBACK_MS := 10000.0  # After a failed heartbeat
const POLL_GAP_MS := 5000  # a longer gap between two polls discards the socket unread (hidden tab, web only)
const INBOUND_BUFFER := 1048576  # 1 MiB: a big presence.sync or event is never cut at the 64 KiB default

var _client: MagicweaveClient
var _runtime: Variant
var _room := ""
var _types: Array = []
var _join := true
var _url := ""
var _last_seq: Variant = null
var _roster: Dictionary = {}  # player -> true, in arrival order
var _status: Dictionary = {"state": "connecting"}
var _listeners: Dictionary = {"event": [], "presence": [], "status": []}

var _closed := false  # terminal: close(), a stop, or a client shutdown
var _paused := false
var _attempt := 0
var _fresh := false  # a 4010 restart: the next subscribe has no `from`, the next live says resumed false
var _epoch := 0  # bumped whenever the dial in flight must be forgotten (a new dial, pause, close, stop)
var _peer: WebSocketPeer = null
var _subscribed := false
var _gate_mine := false  # this connection holds the client's mint-then-handshake gate
var _minting := false  # a ticket mint of this connection is in flight (maybe a forgotten one)
var _last_poll_ms := -1  # MWRuntime.ticks_ms() at the last _poll(); -1 before the first
## The poll-gap reconnect below is for the browser only: a hidden tab throttles the loop and the page's socket
## may have dropped frames. On native the unread frames wait in the kernel buffer, so a hitch of the game loop
## must not force a reconnect. A flag so the unit test can drive it on native.
var _gap_reconnect := OS.has_feature("web")
var _cancel_reconnect := Callable()
var _cancel_ready := Callable()
var _cancel_heartbeat := Callable()
var _hb_epoch := 0
var _presence_held := false


func _init(client: MagicweaveClient, options: Variant = {}) -> void:
	_client = client
	_runtime = client._runtime
	var bad := _read_options(options)
	if bad != "":
		_closed = true
		_status = {"state": "closed", "reason": "invalid_configuration: " + bad}
		return
	if client._closed:
		_closed = true
		_status = {"state": "closed", "reason": "client closed"}
		return
	_presence_held = _room != "" and _join


## Called by MagicweaveClient.realtime() once the connection is registered for polling.
func _start() -> void:
	if _closed:
		return
	if _presence_held:
		_heartbeat_once()
	_dial()


# ------------------------------------------------------------------ public

## Subscribes `fn` to "event", "presence" or "status". Returns the unsubscribe Callable (an empty
## Callable for an unknown kind or an invalid `fn`).
func on(kind: String, fn: Callable) -> Callable:
	if not _listeners.has(kind) or not fn.is_valid():
		return Callable()
	if _status["state"] == "closed":
		# Terminal: nothing more will be said, so nothing is kept (no cycle through the listener).
		if kind == "status":
			fn.call(_status.duplicate())
		return func() -> void: pass
	_listeners[kind].append(fn)
	if kind == "status":
		fn.call(_status.duplicate())  # The current status, at once
	return func() -> void: _remove(kind, fn)


## Every player on the roster the server has sent (a spectator is not on it). Frozen after a stop.
func roster() -> PackedStringArray:
	return PackedStringArray(_roster.keys())


## The last `seq` seen (ready or event): an int, or null before the first.
func last_seq() -> Variant:
	return _last_seq


## Stops presence (a best-effort `present: false`), closes the socket 1000 and reports `closed`.
## Awaitable and idempotent.
func close() -> void:
	if _closed:
		return
	_closed = true
	_invalidate()
	await _leave_room()
	_drop_peer(1000, "closed by caller")
	_client._forget(self)
	_set_closed("closed by caller")


## Best-effort `present: false` for a joined room; the result is ignored. Once only.
func _leave_room() -> void:
	if not _presence_held or _room == "":
		return
	_presence_held = false
	await _client._call({"method": "POST", "path": "/v1/realtime/presence", "body": {"room": _room, "present": false}})


## The status now: {state, reason?, resumed?}.
func status() -> Dictionary:
	return _status.duplicate()


# ------------------------------------------------------------------ options

## "" when the options are fine, else what is wrong.
func _read_options(options: Variant) -> String:
	if typeof(options) != TYPE_DICTIONARY:
		return "options must be a Dictionary"
	var opts: Dictionary = options
	for k in opts:
		if not (typeof(k) == TYPE_STRING or typeof(k) == TYPE_STRING_NAME) or not String(k) in OPTION_KEYS:
			return "unknown option %s" % str(k)
	var room: Variant = opts.get("room")
	if room != null:
		if typeof(room) != TYPE_STRING or String(room) == "":
			return "room must be a non-empty String"
		_room = room
	var types: Variant = opts.get("types")
	if types != null:
		if typeof(types) != TYPE_ARRAY:
			return "types must be an Array of String"
		if (types as Array).size() > TYPES_MAX:
			return "types holds at most %d event types" % TYPES_MAX
		for t in types:
			if typeof(t) != TYPE_STRING or String(t) == "":
				return "types must be an Array of non-empty String"
		_types = (types as Array).duplicate()
	var from: Variant = MWJson.normalize(opts.get("from"))
	if from != null:
		if typeof(from) != TYPE_INT or from < 0:
			return "from must be a non-negative int"
		_last_seq = from
	var join: Variant = opts.get("join")
	if join != null:
		if typeof(join) != TYPE_BOOL:
			return "join must be a bool"
		_join = join
	var url: Variant = opts.get("url")
	if url != null:
		if typeof(url) != TYPE_STRING or String(url) == "":
			return "url must be a non-empty String"
		_url = url
	return ""


# ------------------------------------------------------------------ dial

## "resume" (reconnect with `from`), "restart" (reconnect without it) or "stop".
static func close_group(code: int) -> String:
	if code == 4011:
		return "stop"
	if code >= 4020 and code <= 4029:
		return "stop"
	if code >= 4010 and code <= 4019:
		return "restart"
	return "resume"


## The wait before reconnect attempt n (counted since the last ready). Float arithmetic.
static func backoff_ms(n: int, rnd: float) -> float:
	return rnd * minf(MAX_BACKOFF_MS, BASE_BACKOFF_MS * pow(2.0, float(n - 1)))


## Mints a ticket (an ordinary authed call: refresh and retries apply) and opens the socket. One
## mint-then-handshake at a time per client: the gate is held until the socket opened or failed.
func _dial() -> void:
	if _closed or _paused:
		return
	_epoch += 1
	var ep := _epoch
	await _client._gate_acquire()
	if ep != _epoch or _closed:
		_client._gate_release()  # forgotten while queued: hand the gate on
		return
	_gate_mine = true
	_minting = true
	var res: MagicweaveResult = await _client._call({"method": "POST", "path": "/v1/realtime/ticket"})
	_minting = false
	if ep != _epoch or _closed:
		# A forgotten dial (pause, close): its answer is ignored. _invalidate() kept the gate for as long
		# as this mint was in flight, so a newer dial cannot mint (and have its ticket replaced by this
		# older mint arriving late at the server); the gate goes on now.
		_release_gate()
		return
	if not res.ok:
		_release_gate()
		if res.error.is_retryable:
			_schedule_reconnect(res.error.message)  # A retryable mint failure resumes
		else:
			var expired: bool = res.error.is_session_ended
			_stop(res.error.message if res.error.message != "" else res.error.code)  # Any other stops
			if not expired:
				_leave_room()  # as TS does: the player is not in the room any more (no point once the session ended)
		return
	var ticket := MWModels.RealtimeTicket.from_dict(res.value["data"])
	if ticket.ticket == "":
		_release_gate()
		_schedule_reconnect("the realtime ticket was empty")
		return
	var base := _url  # The option, else the ticket's url, else the one given at connect
	if base == "" and typeof(ticket.url) == TYPE_STRING:
		base = ticket.url
	if base == "":
		base = _client._realtime_url
	if base == "":
		_release_gate()
		_schedule_reconnect("no realtime URL to dial: the ticket did not publish one, the realtime() options carry no url and connect_player() was not given a realtime_url")
		return
	var sep := "&" if base.contains("?") else "?"
	var full := "%s%sticket=%s&sdk=%s" % [base, sep, MWJson.uri_component(ticket.ticket), MWJson.uri_component(_client._sdk_id())]
	var peer := WebSocketPeer.new()
	peer.inbound_buffer_size = INBOUND_BUFFER
	var err := peer.connect_to_url(full)
	if err != OK:
		_release_gate()
		_schedule_reconnect("the realtime socket could not be opened (error %d)" % err)
		return
	_peer = peer
	_subscribed = false
	_cancel_ready_timer()
	_cancel_ready = _runtime.set_timer(READY_TIMEOUT_MS, MWRuntime.KIND_TIMEOUT, _on_ready_timeout.bind(ep))


func _on_ready_timeout(ep: int) -> void:
	_cancel_ready = Callable()
	if ep != _epoch or _closed:
		return
	_drop_peer(1000, "no ready frame within 15 s")
	_release_gate()
	_schedule_reconnect("the realtime socket was not ready within 15 s")


func _schedule_reconnect(reason: String) -> void:
	if _closed:
		return
	_attempt += 1
	_set_status({"state": "reconnecting", "reason": reason})
	_cancel_reconnect_timer()
	_cancel_reconnect = _runtime.set_timer(backoff_ms(_attempt, _runtime.random()), MWRuntime.KIND_SLEEP, _on_reconnect_timer)


func _on_reconnect_timer() -> void:
	_cancel_reconnect = Callable()
	_dial()


## A terminal stop: status closed, no reconnect. The roster stays readable.
func _stop(reason: String) -> void:
	if _closed:
		return
	_closed = true
	_invalidate()
	_drop_peer(1000, "stopped")
	_client._forget(self)
	_set_closed(reason)


## Forgets the dial in flight and every timer; releases the gate (unless a mint is still in flight:
## _dial() releases it when that mint returns); stops the heartbeat.
func _invalidate() -> void:
	_epoch += 1
	_cancel_reconnect_timer()
	_cancel_ready_timer()
	_stop_heartbeat()
	if not _minting:
		_release_gate()


func _release_gate() -> void:
	if _gate_mine:
		_gate_mine = false
		_client._gate_release()


func _cancel_reconnect_timer() -> void:
	if _cancel_reconnect.is_valid():
		_cancel_reconnect.call()
	_cancel_reconnect = Callable()


func _cancel_ready_timer() -> void:
	if _cancel_ready.is_valid():
		_cancel_ready.call()
	_cancel_ready = Callable()


## Closes the socket with `code` and hands it to the autoload to finish the close handshake.
func _drop_peer(code: int, reason: String) -> void:
	var peer := _peer
	_peer = null
	if peer == null:
		return
	var st := peer.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN or st == WebSocketPeer.STATE_CONNECTING:
		peer.close(code, reason)
		peer.poll()  # puts the close frame on the wire now
	_client._drain(peer)


# ------------------------------------------------------------------ polling (from the autoload's _process)

func _poll() -> void:
	var now: int = _runtime.ticks_ms()
	var gap := now - _last_poll_ms if _last_poll_ms >= 0 else 0
	_last_poll_ms = now
	var peer := _peer
	if peer == null:
		return
	if _gap_reconnect and gap > POLL_GAP_MS:
		# Nobody polled for a while (a hidden browser tab): the socket may have dropped buffered frames, and
		# reading what is left could move last_seq past an event that was lost. Forget this socket unread and
		# resume from the last seq: the server replays the gap or answers 4010.
		_cancel_ready_timer()
		_drop_peer(1000, "not polled")
		_release_gate()
		_schedule_reconnect("the connection was not polled for %d s (hidden tab?)" % int(gap / 1000.0))
		return
	peer.poll()
	var st := peer.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN and not _subscribed:
		_subscribed = true
		_send_subscribe(peer)
		_release_gate()  # The handshake opened, the next connection may mint
	while peer == _peer and peer.get_available_packet_count() > 0:
		var pkt := peer.get_packet()
		if peer.was_string_packet():
			_handle(pkt.get_string_from_utf8())
	if peer != _peer:
		return  # a listener closed the connection
	if st == WebSocketPeer.STATE_CLOSED:
		_on_closed(peer.get_close_code(), peer.get_close_reason())


func _subscribe_frame() -> Dictionary:
	var sub := {"scope": "self"}
	if not _types.is_empty():
		sub["types"] = _types
	if _room != "":
		sub["room"] = _room
	if _last_seq != null and not _fresh:
		sub["from"] = _last_seq
	return {"op": "subscribe", "subscribe": sub}


func _send_subscribe(peer: WebSocketPeer) -> void:
	var enc := MWJson.encode(_subscribe_frame())  # The only frame ever sent
	if enc.ok:
		peer.send_text(enc.value)


func _on_closed(code: int, reason: String) -> void:
	_peer = null
	_cancel_ready_timer()
	_release_gate()
	if _closed:
		return  # we asked for this
	var group := close_group(code)
	if group == "stop":
		_stop(reason if reason != "" else "the server ended this connection (%d)" % code)
		return
	if group == "restart":
		_fresh = true
	if reason == "":
		reason = "connection closed (%d)" % code if code > 0 else "the realtime connection dropped"
	_schedule_reconnect(reason)


# ------------------------------------------------------------------ frames

func _handle(text: String) -> void:
	var parsed := MWJson.parse(text)
	if not parsed["ok"] or typeof(parsed["value"]) != TYPE_DICTIONARY:
		return  # not JSON: ignored
	var frame: Dictionary = parsed["value"]
	var seq: Variant = frame.get("seq")
	match frame.get("type"):
		"ready":
			_cancel_ready_timer()
			_attempt = 0
			if _is_number(seq):
				_last_seq = int(seq)
			var fresh := _fresh
			_fresh = false
			_set_status({"state": "live", "resumed": false} if fresh else {"state": "live"})
		"event":
			if _is_number(seq):
				_last_seq = int(seq)
			if typeof(frame.get("event")) == TYPE_DICTIONARY:
				_emit("event", MWJson.normalize(frame["event"]))
		"presence.sync":
			_roster.clear()
			var players: Variant = frame.get("players")
			if typeof(players) == TYPE_ARRAY:
				for p in players:
					if typeof(p) == TYPE_STRING:
						_roster[p] = true
			if typeof(frame.get("room")) == TYPE_STRING:
				_emit("presence", {"type": "sync", "room": frame["room"], "players": _roster.keys()})
		"presence.join":
			if typeof(frame.get("room")) == TYPE_STRING and typeof(frame.get("player")) == TYPE_STRING:
				_roster[frame["player"]] = true
				_emit("presence", {"type": "join", "room": frame["room"], "player": frame["player"]})
		"presence.leave":
			if typeof(frame.get("room")) == TYPE_STRING and typeof(frame.get("player")) == TYPE_STRING:
				_roster.erase(frame["player"])
				_emit("presence", {"type": "leave", "room": frame["room"], "player": frame["player"]})
		_:
			pass  # `error` is survived; an unknown type is ignored (the server may add frame types)


static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


# ------------------------------------------------------------------ presence lease

func _heartbeat_once() -> void:
	if not _presence_held or _closed or _paused:
		return
	var hb := _hb_epoch
	_cancel_heartbeat = Callable()
	var res: MagicweaveResult = await _client._call({"method": "POST", "path": "/v1/realtime/presence",
			"body": {"room": _room, "present": true}})
	if hb != _hb_epoch or not _presence_held:
		return
	var interval := HEARTBEAT_FALLBACK_MS
	if res.ok:
		var data: Variant = res.value["data"]
		if typeof(data) == TYPE_DICTIONARY and _is_number(data.get("heartbeat_seconds")) and float(data["heartbeat_seconds"]) > 0.0:
			interval = float(data["heartbeat_seconds"]) * 1000.0
	# A missed heartbeat never reconnects: it just tries again sooner.
	_cancel_heartbeat = _runtime.set_timer(interval, MWRuntime.KIND_HEARTBEAT, _heartbeat_once)


func _stop_heartbeat() -> void:
	_hb_epoch += 1
	if _cancel_heartbeat.is_valid():
		_cancel_heartbeat.call()
	_cancel_heartbeat = Callable()


# ------------------------------------------------------------------ pause and resume

## NOTIFICATION_APPLICATION_PAUSED: stop heartbeats, close the socket 1000 and report
## reconnecting/paused. No `present: false`: the lease lapses on its own.
func _on_pause() -> void:
	if _closed or _paused:
		return
	_paused = true
	_invalidate()
	_drop_peer(1000, "paused")
	_set_status({"state": "reconnecting", "reason": "paused"})


## NOTIFICATION_APPLICATION_RESUMED: reconnect at once (attempt 0, `from` = the last seq) and
## post a heartbeat at once.
func _on_resume() -> void:
	if _closed or not _paused:
		return
	_paused = false
	_attempt = 0
	if _presence_held:
		_heartbeat_once()
	_dial()


## Client shutdown (close(), restart, exit): everything stops, the socket closes 1000, no present:false.
func _abort() -> void:
	if _closed:
		return
	_closed = true
	_invalidate()
	_drop_peer(1000, "client closed")
	_set_closed("client closed")


# ------------------------------------------------------------------ listeners

## The terminal status; every listener list is emptied after it has been told.
func _set_closed(reason: String) -> void:
	_set_status({"state": "closed", "reason": reason})
	for kind in _listeners:
		(_listeners[kind] as Array).clear()


func _set_status(next: Dictionary) -> void:
	_status = next
	_emit("status", next)


func _emit(kind: String, arg: Variant) -> void:
	var list: Array = _listeners[kind]
	for fn: Callable in list.duplicate():
		if not fn.is_valid():
			_remove(kind, fn)  # its object was freed without unsubscribing
			continue
		fn.call(arg.duplicate(true) if typeof(arg) == TYPE_DICTIONARY else arg)


func _remove(kind: String, fn: Callable) -> void:
	_listeners[kind].erase(fn)
