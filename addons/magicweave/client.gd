class_name MagicweaveClient
extends RefCounted
## The connected client Magicweave.connect_player() returns: the session, the shutdown and every REST
## call, each built on _model() / _list() / _call(), realtime and the analytics mirror.

var player_id: String:
	get:
		return _session.player_id
var environment_id: String:
	get:
		return _session.environment_id
## The PostHog mirror. Always an object; inert unless connect_player got a `posthog` option.
var analytics := MagicweaveAnalytics.new()

var _session: MWSession
var _transport: MWTransport
var _closed := false
## Realtime: set by Magicweave.connect_player().
var _runtime: Variant = null
var _realtime_url := ""
var _host: Node = null  # the autoload: it polls the sockets
var _connections: Array = []  # MagicweaveRealtime, polled until they end
var _gate_held := false
var _gate_waiters: Array = []  # MWRuntime.Waiter


func _init(session: MWSession, transport: MWTransport) -> void:
	_session = session
	_transport = transport


## One authed call through the transport. value on success: {status, data, headers}. Later calls
## fail with network_error "client closed" once the client is closed.
func _call(spec: Dictionary, retry: bool = true) -> MagicweaveResult:
	if _closed:
		return MagicweaveResult.failure(_transport.closed_error())
	return await _transport.request(spec, retry)


## Local sign-out: drops the session and clears the store; sends nothing, never calls
## on_session_ended. Later calls fail at once with is_session_ended.
func sign_out() -> MagicweaveResult:
	if _closed:
		return MagicweaveResult.failure(_transport.closed_error())
	return await _session.sign_out()


## Ends the client: cancels timers, abandons sends in flight (their calls resolve with
## network_error "client closed") and refuses later calls. Idempotent. Awaitable.
func close() -> void:
	_shutdown()


## Synchronous teardown, also used by the autoload's _exit_tree.
func _shutdown() -> void:
	if _closed:
		return
	_closed = true
	for c in _connections.duplicate():
		c._abort()
	_connections.clear()
	for w in _gate_waiters:  # queued dials wake, see the client is closed, and hand the gate on
		w.fire()
	_gate_waiters.clear()
	analytics._shutdown()  # drops the unsent queue and the flush timer
	_transport.shutdown()


# ------------------------------------------------------------------ realtime

## Opens a realtime connection (see MagicweaveRealtime). Synchronous: it dials in the background and
## reports through on(). options: {room?, types?, from?, join?, url?}.
func realtime(options: Variant = {}) -> MagicweaveRealtime:
	var rt := MagicweaveRealtime.new(self, options)
	if not rt._closed:
		_connections.append(rt)
		rt._start()
	return rt


func _sdk_id() -> String:
	return _transport.sdk_id


func _forget(rt: MagicweaveRealtime) -> void:
	_connections.erase(rt)


## One mint-then-handshake at a time: minting deletes the player's unredeemed ticket.
func _gate_acquire() -> void:
	if _closed or not _gate_held:
		_gate_held = true
		return
	var w := MWRuntime.Waiter.new()
	_gate_waiters.append(w)
	if not w.fired:
		await w.done  # the releaser hands its hold over: _gate_held stays true


func _gate_release() -> void:
	if _gate_waiters.is_empty():
		_gate_held = false
		return
	var w: MWRuntime.Waiter = _gate_waiters.pop_front()
	w.fire()


## Hands a closing socket to the autoload, which polls it until the close handshake ends.
func _drain(peer: WebSocketPeer) -> void:
	if _host != null and is_instance_valid(_host):
		_host._drain(peer)


func _poll() -> void:
	for c in _connections.duplicate():
		c._poll()


func _on_pause() -> void:
	for c in _connections.duplicate():
		c._on_pause()
	analytics._on_pause()  # Flush, best effort


## NOTIFICATION_WM_CLOSE_REQUEST: flush, best effort.
func _on_quit() -> void:
	analytics._on_pause()


func _on_resume() -> void:
	for c in _connections.duplicate():
		c._on_resume()


# ------------------------------------------------------------------ REST
# Every call returns a MagicweaveResult. -1 and "" defaults mean "left off the wire".

## A call whose answer is one model. value: what `make` (a Callable: Dictionary -> model) builds.
func _model(spec: Dictionary, make: Callable, retry: bool = true) -> MagicweaveResult:
	var res := await _call(spec, retry)
	if not res.ok:
		return res
	return MagicweaveResult.success(make.call(res.value["data"]))


## A call whose answer wraps a list under `key`; absent is [].
func _list(spec: Dictionary, key: String, make: Callable) -> MagicweaveResult:
	var res := await _call(spec)
	if not res.ok:
		return res
	var data: Variant = res.value["data"]
	return MagicweaveResult.success(make.call(data.get(key) if typeof(data) == TYPE_DICTIONARY else null))


## Like _model(), but a 404 is the answer "nothing there": value null.
func _model_or_null(spec: Dictionary, make: Callable) -> MagicweaveResult:
	var res := await _call(spec)
	if not res.ok:
		if res.error.status == 404:
			return MagicweaveResult.success(null)
		return res
	return MagicweaveResult.success(make.call(res.value["data"]))


## Like _model(), but an answer with no body (204) is the value null.
func _model_or_nothing(spec: Dictionary, make: Callable) -> MagicweaveResult:
	var res := await _call(spec)
	if not res.ok:
		return res
	var data: Variant = res.value["data"]
	if data == null:
		return MagicweaveResult.success(null)
	return MagicweaveResult.success(make.call(data))


## A call whose answer is not read (a 204): value null.
func _done(spec: Dictionary) -> MagicweaveResult:
	var res := await _call(spec)
	if not res.ok:
		return res
	return MagicweaveResult.success(null)


## "limit=N" for a list call; -1 leaves it off. Returns "" when off.
static func _limit_query(limit: int) -> String:
	return "" if limit == -1 else "limit=%d" % limit


static func _bad(message: String) -> MagicweaveResult:
	return MagicweaveResult.failure(MagicweaveError.invalid_configuration(message))


static func _seg(s: String) -> String:
	return MWJson.uri_component(s)


## The player. value: MWModels.Player.
func me() -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/me"}, MWModels.Player.from_dict)


## Every balance this player holds. value: Array[MWModels.Balance].
func wallet() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/wallet"}, "balances", MWModels.Balance.from_array)


## Recent currency movements, newest first. limit -1 leaves it off. value: Array[MWModels.LedgerEntry].
func wallet_history(limit: int = -1) -> MagicweaveResult:
	var spec := {"method": "GET", "path": "/v1/wallet/history", "query": _limit_query(limit)}
	return await _list(spec, "entries", MWModels.LedgerEntry.from_array)


## Every stat the release declares, with this player's value. value: Array[MWModels.Stat].
func stats() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/stats"}, "stats", MWModels.Stat.from_array)


## Joins the MagicCoin network. value: MWModels.CoinWallet.
func join_coins() -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/coins/join"}, MWModels.CoinWallet.from_dict)


## Charges an entry cost. request: Dictionary with the wire keys (entry_id, cost, ...).
## value: MWModels.EntryCharge.
func charge(request: Dictionary) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/entries", "body": request}, MWModels.EntryCharge.from_dict)


## Starts a run. session_key is the Idempotency-Key, so a retry never starts a second run.
## `data` omitted (null) sends no data key; an empty Dictionary sends `data: {}`, as TS does.
## value: MWModels.GameSession.
func start_session(game: String, session_key: String, data: Variant = null) -> MagicweaveResult:
	var body := {"game": game}
	if data != null:
		if typeof(data) != TYPE_DICTIONARY:
			return _bad("start_session data must be a Dictionary")
		body["data"] = data
	return await _model({"method": "POST", "path": "/v1/sessions", "body": body,
			"headers": {"Idempotency-Key": session_key}}, MWModels.GameSession.from_dict)


## value: MWModels.GameSession. A null outcome is left off (the body is then {}).
func finish_session(session_id: String, outcome: Variant = null) -> MagicweaveResult:
	var body := {}
	if outcome != null:
		body["outcome"] = outcome
	return await _model({"method": "POST", "path": "/v1/sessions/%s/finish" % _seg(session_id), "body": body},
			MWModels.GameSession.from_dict)


## value: MWModels.GameSession. No request body.
func abandon_session(session_id: String) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/sessions/%s/abandon" % _seg(session_id)},
			MWModels.GameSession.from_dict)


## options: {limit: int, league: String}, both optional. value: MWModels.Leaderboard.
func leaderboard(board: String, options: Dictionary = {}) -> MagicweaveResult:
	for k in options:
		if not (typeof(k) == TYPE_STRING and k in ["limit", "league"]):
			return _bad("unknown leaderboard option %s" % str(k))
	var parts := PackedStringArray()
	if options.get("limit") != null:
		var lim: Variant = MWJson.normalize(options["limit"])
		if typeof(lim) != TYPE_INT:
			return _bad("leaderboard option limit must be an int")
		parts.append("limit=%d" % lim)
	if options.get("league") != null:
		if typeof(options["league"]) != TYPE_STRING:
			return _bad("leaderboard option league must be a String")
		parts.append("league=" + _seg(options["league"]))
	return await _model({"method": "GET", "path": "/v1/leaderboards/%s" % _seg(board), "query": "&".join(parts)},
			MWModels.Leaderboard.from_dict)


## Whether an ad placement may be shown. value: MWModels.AdEligibility.
func ad_eligibility(placement: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/ads/eligibility", "query": "placement=" + _seg(placement)},
			MWModels.AdEligibility.from_dict)


## One document, or null when there is none. value: MWModels.Document or null.
func document(collection: String, document_id: String) -> MagicweaveResult:
	return await _model_or_null({"method": "GET",
			"path": "/v1/documents/%s/%s" % [_seg(collection), _seg(document_id)]}, MWModels.Document.from_dict)


## Replaces a document. expected_version: 0 creates, the version you read updates, -1 replaces whatever is there.
## value: MWModels.Document.
func put_document(collection: String, document_id: String, data: Dictionary, expected_version: int) -> MagicweaveResult:
	return await _write_document("PUT", collection, document_id, data, expected_version)


## Merges `data` into a document (same arguments as put_document). value: MWModels.Document.
func patch_document(collection: String, document_id: String, data: Dictionary, expected_version: int) -> MagicweaveResult:
	return await _write_document("PATCH", collection, document_id, data, expected_version)


func _write_document(method: String, collection: String, document_id: String, data: Dictionary, expected_version: Variant) -> MagicweaveResult:
	var ev: Variant = MWJson.normalize(expected_version)
	if typeof(ev) != TYPE_INT:
		return _bad("expected_version must be an int")
	return await _model({"method": method, "path": "/v1/documents/%s/%s" % [_seg(collection), _seg(document_id)],
			"body": {"data": data, "expected_version": ev}}, MWModels.Document.from_dict)


## One save slot, or null when nothing was written. value: MagicweaveSaveContents or null.
func read_save(slot: String) -> MagicweaveResult:
	return await _model_or_null({"method": "GET", "path": "/v1/saves/%s" % _seg(slot)},
			MagicweaveSaveContents.from_save)


## data: a String (written as UTF-8) or a PackedByteArray. expected_version as for put_document.
## value: MWModels.SaveSummary.
func write_save(slot: String, data: Variant, expected_version: int) -> MagicweaveResult:
	var bytes := PackedByteArray()
	if typeof(data) == TYPE_STRING:
		bytes = (data as String).to_utf8_buffer()
	elif typeof(data) == TYPE_PACKED_BYTE_ARRAY:
		bytes = data
	else:
		return _bad("save data must be a String or a PackedByteArray")
	var ev: Variant = MWJson.normalize(expected_version)
	if typeof(ev) != TYPE_INT:
		return _bad("expected_version must be an int")
	return await _model({"method": "PUT", "path": "/v1/saves/%s" % _seg(slot),
			"body": {"data": Marshalls.raw_to_base64(bytes), "expected_version": ev}}, MWModels.SaveSummary.from_dict)


## The handle for one room's shared state.
func room(room_name: String) -> MagicweaveRoom:
	return MagicweaveRoom.new(self, room_name)


# ------------------------------------------------------------------ profile, consent, Firebase, deletion

## The player's profile, or null when none was set. value: MWModels.PlayerProfile or null.
func profile() -> MagicweaveResult:
	return await _model_or_null({"method": "GET", "path": "/v1/me/profile"}, MWModels.PlayerProfile.from_dict)


## profile: Dictionary with the wire keys. value: MWModels.PlayerProfile.
func set_profile(profile: Dictionary) -> MagicweaveResult:
	return await _model({"method": "PUT", "path": "/v1/me/profile", "body": profile}, MWModels.PlayerProfile.from_dict)


## value: null.
func delete_profile() -> MagicweaveResult:
	return await _done({"method": "DELETE", "path": "/v1/me/profile"})


## A Firebase custom token for this player. 409 and 403 are thrown, never retried. value: MWModels.FirebaseToken.
func firebase_token() -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/me/firebase-token"}, MWModels.FirebaseToken.from_dict)


## Every consent decision on record, any purpose. value: Array[MWModels.Consent].
func consents() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/me/consent"}, "consents", MWModels.Consent.from_array)


## Records a decision for any purpose slug. policy_version "" leaves it off. value: MWModels.Consent.
func set_consent(purpose: String, granted: bool, policy_version: String = "") -> MagicweaveResult:
	var body := {"granted": granted}
	if policy_version != "":
		body["policy_version"] = policy_version
	return await _model({"method": "PUT", "path": "/v1/me/consent/%s" % _seg(purpose), "body": body},
			MWModels.Consent.from_dict)


## Asks for the account to be deleted after the grace period; asking twice gives the same record.
## value: MWModels.AccountDeletion.
func request_account_deletion() -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/account/deletion"}, MWModels.AccountDeletion.from_dict)


## The pending deletion, or null when there is none. value: MWModels.AccountDeletion or null.
func account_deletion() -> MagicweaveResult:
	return await _model_or_null({"method": "GET", "path": "/v1/account/deletion"}, MWModels.AccountDeletion.from_dict)


## Cancels a pending deletion (409 once the grace period has passed). value: MWModels.AccountDeletion.
func cancel_account_deletion() -> MagicweaveResult:
	return await _model({"method": "DELETE", "path": "/v1/account/deletion"}, MWModels.AccountDeletion.from_dict)


# ------------------------------------------------------------------ currencies, events, sessions, ads, entries

## value: Array[MWModels.Currency].
func currencies() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/currencies"}, "currencies", MWModels.Currency.from_array)


## Reports a game event. event: Dictionary with the wire keys; event_id is the idempotency id.
## Only a `reported` answer is a success: a `confirmed` one means a server key shipped in the game build.
## value: MWModels.EventAccepted.
func report(event: Dictionary) -> MagicweaveResult:
	var res := await _model({"method": "POST", "path": "/v1/events", "body": event}, MWModels.EventAccepted.from_dict)
	if not res.ok:
		return res
	if res.value.trust != "reported":
		return MagicweaveResult.failure(MagicweaveError.make(0, "server_credential_in_game_build",
				"This build authenticated with a server key, so its events were confirmed rather than reported.",
				"A server key must not ship inside a game: anyone can read it out of the binary and confirm anything. Issue a client key on the Connect & SDKs screen, and rotate this one."))
	analytics._mirror_report(event, res.value)
	return res


## The run in progress, or null on a 204. value: MWModels.GameSession or null.
func active_session() -> MagicweaveResult:
	return await _model_or_nothing({"method": "GET", "path": "/v1/sessions/active"}, MWModels.GameSession.from_dict)


## Mints an ad ticket. Sent once, never retried. request: Dictionary with the wire keys.
## value: MWModels.AdIntent.
func ad_intent(request: Dictionary) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/ads/intent", "body": request}, MWModels.AdIntent.from_dict, false)


## value: Array[MWModels.EntryCost].
func entry_costs() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/entries/costs"}, "entry_costs", MWModels.EntryCost.from_array)


## value: MWModels.EntryCost.
func entry_cost(cost: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/entries/costs/%s" % _seg(cost)}, MWModels.EntryCost.from_dict)


## Undoes a charge by its entry_id. No request body. value: MWModels.EntryCharge.
func refund(entry_id: String) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/entries/%s/refund" % _seg(entry_id)}, MWModels.EntryCharge.from_dict)


# ------------------------------------------------------------------ items

## value: Array[MWModels.ItemHolding].
func items() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/items"}, "holdings", MWModels.ItemHolding.from_array)


## value: MWModels.ItemHolding.
func item(item: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/items/%s" % _seg(item)}, MWModels.ItemHolding.from_dict)


## value: Array[MWModels.ItemMovement].
func item_history(item: String, limit: int = -1) -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/items/%s/history" % _seg(item), "query": _limit_query(limit)},
			"movements", MWModels.ItemMovement.from_array)


## consume_id is the idempotency id. value: MWModels.ItemMovement.
func consume(item: String, consume_id: String, quantity: int = 1) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/items/%s/consume" % _seg(item),
			"body": {"consume_id": consume_id, "quantity": quantity}}, MWModels.ItemMovement.from_dict)


## No request body. value: MWModels.ItemInstance.
func equip(item: String, instance: String) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/items/%s/instances/%s/equip" % [_seg(item), _seg(instance)]},
			MWModels.ItemInstance.from_dict)


## No request body. value: MWModels.ItemInstance.
func unequip(item: String, instance: String) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/items/%s/instances/%s/unequip" % [_seg(item), _seg(instance)]},
			MWModels.ItemInstance.from_dict)


## use_id is the idempotency id. value: MWModels.ItemMovement.
func use_charge(item: String, instance: String, use_id: String, quantity: int = 1) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/items/%s/instances/%s/use-charge" % [_seg(item), _seg(instance)],
			"body": {"use_id": use_id, "quantity": quantity}}, MWModels.ItemMovement.from_dict)


# ------------------------------------------------------------------ wheels, boxes, streaks

## value: Array[MWModels.Wheel].
func wheels() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/wheels"}, "wheels", MWModels.Wheel.from_array)


## value: MWModels.Wheel.
func wheel(wheel: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/wheels/%s" % _seg(wheel)}, MWModels.Wheel.from_dict)


## spin_id is the idempotency id. value: MWModels.Spin.
func spin(wheel: String, spin_id: String) -> MagicweaveResult:
	var res := await _model({"method": "POST", "path": "/v1/wheels/%s/spin" % _seg(wheel), "body": {"spin_id": spin_id}},
			MWModels.Spin.from_dict)
	if res.ok:
		analytics._mirror_spin(res.value)
	return res


## value: Array[MWModels.Spin].
func wheel_spins(limit: int = -1) -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/wheels/spins", "query": _limit_query(limit)}, "spins",
			MWModels.Spin.from_array)


## value: Array[MWModels.Box].
func boxes() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/boxes"}, "boxes", MWModels.Box.from_array)


## value: MWModels.Box.
func box(box: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/boxes/%s" % _seg(box)}, MWModels.Box.from_dict)


## draw_id is the idempotency id. pulls -1 leaves it off. value: MWModels.BoxDraw.
func open_box(box: String, draw_id: String, pulls: int = -1) -> MagicweaveResult:
	var body := {"draw_id": draw_id}
	if pulls != -1:
		body["pulls"] = pulls
	var res := await _model({"method": "POST", "path": "/v1/boxes/%s/draws" % _seg(box), "body": body},
			MWModels.BoxDraw.from_dict)
	if res.ok:
		analytics._mirror_box(res.value)
	return res


## value: Array[MWModels.BoxDraw].
func box_draws(box: String, limit: int = -1) -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/boxes/%s/draws" % _seg(box), "query": _limit_query(limit)},
			"draws", MWModels.BoxDraw.from_array)


## value: Array[MWModels.Streak].
func streaks() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/streaks"}, "streaks", MWModels.Streak.from_array)


## value: MWModels.Streak.
func streak(rule: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/streaks/%s" % _seg(rule)}, MWModels.Streak.from_dict)


## value: Array[MWModels.StreakCheckIn].
func streak_check_ins(rule: String, limit: int = -1) -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/streaks/%s/history" % _seg(rule), "query": _limit_query(limit)},
			"check_ins", MWModels.StreakCheckIn.from_array)


# ------------------------------------------------------------------ coins and shops

## The MagicCoin wallet. value: MWModels.CoinWallet.
func coins() -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/coins"}, MWModels.CoinWallet.from_dict)


## value: Array[MWModels.Shop].
func shops() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/shops"}, "shops", MWModels.Shop.from_array)


## A shelf. value: {listings: Array[MWModels.ShopListing], coins: int or null (null when the player has no coin wallet)}.
func shop_listings(shop: String) -> MagicweaveResult:
	var res := await _call({"method": "GET", "path": "/v1/shops/%s/listings" % _seg(shop)})
	if not res.ok:
		return res
	var data: Variant = res.value["data"] if typeof(res.value["data"]) == TYPE_DICTIONARY else {}
	var coins: Variant = MWJson.normalize(data.get("coins"))
	return MagicweaveResult.success({"listings": MWModels.ShopListing.from_array(data.get("listings")),
			"coins": coins if typeof(coins) == TYPE_INT else null})


## value: MWModels.ShopListing.
func shop_listing(shop: String, listing: String) -> MagicweaveResult:
	return await _model({"method": "GET", "path": "/v1/shops/%s/listings/%s" % [_seg(shop), _seg(listing)]},
			MWModels.ShopListing.from_dict)


## Buys a listing; the body is exactly {purchase_id}. A 200 is not always a delivery: read it with
## Magicweave.delivered_of(). value: MWModels.ShopPurchase.
func buy(shop: String, listing: String, purchase_id: String) -> MagicweaveResult:
	var res := await _model({"method": "POST", "path": "/v1/shops/%s/listings/%s/purchases" % [_seg(shop), _seg(listing)],
			"body": {"purchase_id": purchase_id}}, MWModels.ShopPurchase.from_dict)
	if res.ok:
		analytics._mirror_purchase(res.value)
	return res


## value: Array[MWModels.ShopPurchase].
func purchases(shop: String, listing: String, limit: int = -1) -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/shops/%s/listings/%s/purchases" % [_seg(shop), _seg(listing)],
			"query": _limit_query(limit)}, "purchases", MWModels.ShopPurchase.from_array)


# ------------------------------------------------------------------ saves and documents

## value: Array[MWModels.SaveSummary].
func list_saves() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/saves"}, "saves", MWModels.SaveSummary.from_array)


## value: null.
func delete_save(slot: String) -> MagicweaveResult:
	return await _done({"method": "DELETE", "path": "/v1/saves/%s" % _seg(slot)})


## value: Array[MWModels.DocumentCollection].
func collections() -> MagicweaveResult:
	return await _list({"method": "GET", "path": "/v1/documents"}, "collections", MWModels.DocumentCollection.from_array)


## One page of a collection. options: {filters: [{field, op, value?}], after: String, limit: int},
## all optional; unknown keys are refused. value: MWModels.DocumentPage (next_cursor is absent on the last page).
func documents(collection: String, options: Dictionary = {}) -> MagicweaveResult:
	for k in options:
		if not (typeof(k) == TYPE_STRING and k in ["filters", "after", "limit"]):
			return _bad("unknown documents option %s" % str(k))
	var parts := PackedStringArray()
	if options.get("filters") != null:
		if typeof(options["filters"]) != TYPE_ARRAY:
			return _bad("documents option filters must be an Array")
		for f in options["filters"]:
			if typeof(f) != TYPE_DICTIONARY:
				return _bad("each filter must be a Dictionary {field, op, value?}")
			var t := MWJson.filter_text(f)
			if not t.ok:
				return t
			parts.append("filter=" + _seg(t.value))
	if options.get("after") != null:
		if typeof(options["after"]) != TYPE_STRING:
			return _bad("documents option after must be a String")
		parts.append("after=" + _seg(options["after"]))
	if options.get("limit") != null:
		var lim: Variant = MWJson.normalize(options["limit"])
		if typeof(lim) != TYPE_INT:
			return _bad("documents option limit must be an int")
		parts.append("limit=%d" % lim)
	return await _model({"method": "GET", "path": "/v1/documents/%s" % _seg(collection), "query": "&".join(parts)},
			MWModels.DocumentPage.from_dict)


## Creates a document; the server picks the id. Sent once, never retried. value: MWModels.Document.
func create_document(collection: String, data: Dictionary) -> MagicweaveResult:
	return await _model({"method": "POST", "path": "/v1/documents/%s" % _seg(collection), "body": {"data": data}},
			MWModels.Document.from_dict, false)


## value: null (204).
func delete_document(collection: String, document_id: String) -> MagicweaveResult:
	return await _done({"method": "DELETE", "path": "/v1/documents/%s/%s" % [_seg(collection), _seg(document_id)]})
