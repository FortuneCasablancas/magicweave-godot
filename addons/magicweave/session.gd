class_name MWSession
extends RefCounted
## The token pair, internal. Signs in or resumes a stored session, refreshes lazily
## before a send, keeps one refresh in flight, ends the session only when the server
## refuses the refresh, and never lets a failing store sign the player out.
##
## The pair is snake_case: {access_token, refresh_token?, expires_at (epoch ms),
## player_id?, environment_id?}. The client secret is passed to sign_in() once and not kept.

const REFRESH_EARLY_MS := 60000
const ENDING_CODES := ["invalid_credentials", "token_expired", "unauthenticated"]

var player_id := ""
var environment_id := ""

var _runtime: Variant
var _transport: MWTransport
var _store: Variant
## Set when load() failed and the store did not mark the entry corrupt. From then on this client
## never calls save() or clear() on the store, so the entry it could not read survives.
var _store_read_only := false
var _on_session_ended: Callable
var _on_store_error: Callable
var _pair: Dictionary = {}
var _ended_error: MagicweaveError = null  # set once the session is over (refused refresh or sign_out)
var _epoch := 0  # bumped when the session ends, so a refresh that straddles it is discarded
var _flight: Flight = null


## One refresh in flight. Waiters hold the Flight and await `settled`; it is forgotten when it settles.
class Flight extends RefCounted:
	signal settled
	var done := false
	var result: MagicweaveResult = null

	func finish(r: MagicweaveResult) -> void:
		result = r
		done = true
		settled.emit()


func _init(runtime: Variant, transport: MWTransport, store: Variant, on_session_ended: Callable, on_store_error: Callable) -> void:
	_runtime = runtime
	_transport = transport
	_store = store
	_on_session_ended = on_session_ended
	_on_store_error = on_store_error
	transport.attach_session(self)


# ------------------------------------------------------------------ connect

## Creds: {client_id, client_secret}; sign_in: {provider, credential?, identifier?} or {}.
## value on success: null (player_id and environment_id are set).
func start(creds: Dictionary, sign_in: Dictionary) -> MagicweaveResult:
	var stored: Variant = await _store_call("load", [])
	if _transport.closed:
		return MagicweaveResult.failure(_transport.closed_error())
	if typeof(stored) == TYPE_DICTIONARY and typeof(stored.get("access_token")) == TYPE_STRING and stored["access_token"] != "":
		_adopt(stored)  # A stored session wins, whatever sign_in says
		return MagicweaveResult.success()
	if sign_in.is_empty():
		# After a failed load (the store is now read-only) the saved session may still be there: do not say it is not.
		var why := "the token store could not be read just now (the saved session, if any, is untouched), so there is nothing to resume" \
				if _store_read_only else "the token store holds no session"
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("sign_in is required: " + why))
	var body := {"client_id": creds["client_id"], "client_secret": creds["client_secret"], "provider": sign_in["provider"]}
	if sign_in.has("credential"):
		body["credential"] = sign_in["credential"]
	if sign_in.has("identifier"):
		body["identifier"] = sign_in["identifier"]
	var res: MagicweaveResult = await _transport.request(
			{"method": "POST", "path": "/v1/auth/token", "body": body, "authed": false}, false)  # Never retried
	if not res.ok:
		return res
	var pair := _pair_from_answer(res.value["data"], {})
	if pair.is_empty():
		return MagicweaveResult.failure(MagicweaveError.make(0, "server_error", "the sign-in answer carried no access token"))
	_adopt(pair)
	await _store_call("save", [pair.duplicate()])  # Saved before the call goes on
	return MagicweaveResult.success()


func _adopt(pair: Dictionary) -> void:
	_pair = pair.duplicate()
	var pid: Variant = pair.get("player_id")
	var eid: Variant = pair.get("environment_id")
	player_id = "" if pid == null else str(pid)
	environment_id = "" if eid == null else str(eid)


## A TokenResponse as a pair, or {} when it has no access token. `old` supplies what a refresh
## answer may leave out: player_id, environment_id and, if the server did not rotate, the refresh token.
func _pair_from_answer(data: Variant, old: Dictionary) -> Dictionary:
	var t := MWModels.TokenResponse.from_dict(data)
	if t.access_token == "":
		return {}
	var pair := {
		"access_token": t.access_token,
		"expires_at": _runtime.now_ms() + t.expires_in * 1000,
	}
	var refresh: Variant = t.refresh_token if t.refresh_token != null else old.get("refresh_token")
	if refresh != null and refresh != "":
		pair["refresh_token"] = refresh
	var pid: Variant = t.player_id if t.player_id != null else old.get("player_id")
	if pid != null:
		pair["player_id"] = pid
	var eid: Variant = t.environment_id if t.environment_id != null else old.get("environment_id")
	if eid != null:
		pair["environment_id"] = eid
	return pair


# ------------------------------------------------------------------ before and after a send

## The access token for the next send, refreshing first when it is within 60 s of
## expiry. A session that has ended fails here at once and nothing is sent.
## value on success: the access token String.
func authorize() -> MagicweaveResult:
	if _ended_error != null:
		return MagicweaveResult.failure(_ended_error)
	if _flight != null:
		var r := await _join(_flight)
		if not r.ok:
			return r
	elif _needs_refresh():
		var r2 := await _refresh_now()
		if not r2.ok:
			return r2
	if _ended_error != null:
		return MagicweaveResult.failure(_ended_error)
	return MagicweaveResult.success(_pair.get("access_token", ""))


func _needs_refresh() -> bool:
	var at: Variant = _pair.get("expires_at")
	if typeof(at) != TYPE_INT and typeof(at) != TYPE_FLOAT:
		return true  # a stored pair with no usable expiry: refresh once rather than guess
	return _runtime.now_ms() >= int(at) - REFRESH_EARLY_MS


## A send with `used_token` was refused as unauthenticated. Refresh and let the caller resend
## once. When another caller already rotated the pair, the new token is used and nothing is refreshed.
func refresh_after_failure(used_token: String) -> MagicweaveResult:
	if _ended_error != null:
		return MagicweaveResult.failure(_ended_error)
	if _flight == null and _pair.get("access_token", "") != used_token:
		return MagicweaveResult.success()
	return await _refresh_now()


func _refresh_now() -> MagicweaveResult:
	if _flight != null:
		return await _join(_flight)
	var f := Flight.new()
	_flight = f
	var res := await _do_refresh()
	_flight = null  # forgotten when it settles, success or failure
	f.finish(res)
	return res


func _join(f: Flight) -> MagicweaveResult:
	if not f.done:
		await f.settled
	return f.result


func _do_refresh() -> MagicweaveResult:
	var epoch := _epoch
	var refresh: Variant = _pair.get("refresh_token")
	if refresh == null or refresh == "":
		return await _end(MagicweaveError.make(401, "token_expired", "the session expired and has no refresh token"))
	var res: MagicweaveResult = await _transport.request(
			{"method": "POST", "path": "/v1/auth/refresh", "body": {"refresh_token": refresh}, "authed": false,
			"retry_unenveloped_401": true}, true)
	if epoch != _epoch:
		return MagicweaveResult.failure(_ended_error)  # signed out or ended while this was in the air
	if not res.ok:
		var e := res.error
		if e.status == 401 and e.code in ENDING_CODES:  # The only way a session ends
			return await _end(e)
		return res  # Everything else keeps the pair, the store and the handler untouched
	var pair := _pair_from_answer(res.value["data"], _pair)
	if pair.is_empty():
		return MagicweaveResult.failure(MagicweaveError.make(0, "server_error", "the refresh answer carried no access token"))
	_adopt(pair)
	await _store_call("save", [pair.duplicate()])  # Before the call that needed it goes on
	return MagicweaveResult.success()


## In this order: drop the pair, clear the store and wait for it, tell the game once, fail the waiters.
func _end(cause: MagicweaveError) -> MagicweaveResult:
	var e := MagicweaveError.make(cause.status, cause.code, cause.message, cause.hint, cause.docs_url,
			cause.request_id, cause.retry_after)
	e.is_session_ended = true
	_pair = {}
	_epoch += 1
	_ended_error = e
	await _store_call("clear", [])
	if _on_session_ended.is_valid():
		_on_session_ended.call(e)
	return MagicweaveResult.failure(e)


## Local. Drops the pair and clears the store; sends nothing, never calls the handler.
func sign_out() -> MagicweaveResult:
	if _ended_error == null:
		_ended_error = MagicweaveError.make(0, "unauthenticated", "signed out: call connect_player to sign in again")
		_ended_error.is_session_ended = true
	_pair = {}
	_epoch += 1
	player_id = ""
	environment_id = ""
	await _store_call("clear", [])
	return MagicweaveResult.success()


# ------------------------------------------------------------------ the store

## Calls store.<method>(args) and awaits it (it may be a coroutine). A store fails by returning a
## MagicweaveStoreFailure; that is reported to on_store_error (or push_warning, with no token in
## it) and never fails the call. Returns what load() returned, or null.
## After a load() failure that is not marked corrupt, save() and clear() are not called at all.
func _store_call(method: String, args: Array) -> Variant:
	if _store == null:
		return null
	if _store_read_only and method != "load":
		return null
	var out: Variant = await _store.callv(method, args)
	if out is MagicweaveStoreFailure:
		if method == "load" and not out.corrupt:
			_store_read_only = true
		_report_store_error(method, out)
		return null
	return out


func _report_store_error(method: String, failure: MagicweaveStoreFailure) -> void:
	if _on_store_error.is_valid():
		_on_store_error.call(failure)
	else:
		push_warning("Magicweave: token store %s() failed: %s" % [method, failure.message])
