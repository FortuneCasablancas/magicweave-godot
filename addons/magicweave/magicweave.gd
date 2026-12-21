extends Node
## The "Magicweave" autoload: owns the nodes the SDK needs (one HTTPRequest per send, later the
## WebSocketPeer polling) and fans lifecycle notifications out to live clients. No class_name: the
## autoload name is the global. connect_player() returns a MagicweaveClient (RefCounted); the
## autoload keeps clients only as weakrefs.

const Version := preload("version.gd")

enum SaveVersion { EMPTY = 0, REPLACE = -1 }

const OVERWRITE := -1
const MAGICWEAVE_SHOP := "magicweave"
const SDK_ID := "magicweave-godot/" + Version.VERSION
const DRAIN_LIMIT_S := 2.0  # a closing socket gets this long to finish its close handshake

var _clients: Array[WeakRef] = []
var _draining: Array = []  # {peer: WebSocketPeer, t: float}: sockets closing after their client let go


func _init() -> void:
	# A game that pauses its SceneTree must not freeze its SDK.
	process_mode = Node.PROCESS_MODE_ALWAYS


## Polls every realtime socket (WebSocketPeer needs it; no threads). No await in here.
func _process(delta: float) -> void:
	for w in _clients:
		var c: Variant = w.get_ref()
		if c != null:
			c._poll()
	for d in _draining.duplicate():
		var peer: WebSocketPeer = d["peer"]
		peer.poll()
		d["t"] += delta
		if peer.get_ready_state() == WebSocketPeer.STATE_CLOSED or d["t"] > DRAIN_LIMIT_S:
			_draining.erase(d)


## Pause closes sockets 1000 and stops heartbeats; resume reconnects at once.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:  # quitting: the analytics flush, best effort (measured: the batch does not arrive)
		for w in _clients:
			var c: Variant = w.get_ref()
			if c != null:
				c._on_quit()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		for w in _clients:
			var c: Variant = w.get_ref()
			if c != null:
				if what == NOTIFICATION_APPLICATION_PAUSED:
					c._on_pause()
				else:
					c._on_resume()


## A closing socket whose connection has let go: polled until the close handshake ends.
func _drain(peer: WebSocketPeer) -> void:
	_draining.append({"peer": peer, "t": 0.0})


func _exit_tree() -> void:
	# Dropping a RefCounted does not stop what it started: end every live client.
	for w in _clients:
		var c: Variant = w.get_ref()
		if c != null:
			c._shutdown()
	_clients.clear()


## Signs in (or resumes the stored session) and returns the client.
##   var res: MagicweaveResult = await Magicweave.connect_player({"sign_in": {"provider": "guest", "identifier": id}})
## Options are checked first: a bad one returns invalid_configuration before the store is
## read or anything is sent. See the README for the keys.
func connect_player(options: Variant = {}) -> MagicweaveResult:
	var chk := MWOptions.check_connect(options)
	if not chk.ok:
		return chk
	var cfg: Dictionary = chk.value
	var runtime: Variant = cfg["runtime"] if cfg["runtime"] != null else MWRuntime.SystemRuntime.new(self)
	var sender: Variant = cfg["sender"] if cfg["sender"] != null else MWHttpSend.new(self, runtime)
	var store: Variant = cfg["token_store"] if cfg["token_store"] != null else MagicweaveTokenStores.memory()
	var transport := MWTransport.new(cfg["base_url"], SDK_ID, runtime, sender)
	var session := MWSession.new(runtime, transport, store, cfg["on_session_ended"], cfg["on_store_error"])
	var client := MagicweaveClient.new(session, transport)
	client._runtime = runtime
	client._realtime_url = cfg["realtime_url"]
	client._host = self
	client.analytics = MagicweaveAnalytics.new(client, cfg["posthog"], runtime, sender, transport)
	# The pending connect is ended by the client's shutdown like any other call.
	_track(client)
	var res := await session.start(cfg, cfg["sign_in"])
	if not res.ok:
		client._shutdown()
		return res
	# With `persist`, the stored decision is read now (a failure is swallowed).
	await client.analytics._start(cfg["posthog"].get("consent", false))
	return MagicweaveResult.success(client)


## What this environment lets a player sign in with (the secret goes out on this call, never retried).
## creds: {base_url, client_id, client_secret}. value: Array[MWModels.SignInProvider].
func sign_in_providers(creds: Variant) -> MagicweaveResult:
	var res := await _pre_session(creds, "/v1/auth/providers", {})
	if not res.ok:
		return res
	var data: Variant = res.value["data"]
	var list: Variant = data.get("providers") if typeof(data) == TYPE_DICTIONARY else null
	return MagicweaveResult.success(MWModels.SignInProvider.from_array(list))


## Emails a one-time code: the answer is the same whether or not the address is known. value: null.
func request_sign_in_code(creds: Variant, email: Variant) -> MagicweaveResult:
	if typeof(email) != TYPE_STRING or String(email).strip_edges() == "":
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("email must be a non-empty String"))
	var res := await _pre_session(creds, "/v1/auth/code", {"email": email})
	if not res.ok:
		return res
	return MagicweaveResult.success()


func _pre_session(creds: Variant, path: String, extra: Dictionary) -> MagicweaveResult:
	var chk := MWOptions.check_creds(creds)
	if not chk.ok:
		return chk
	var cfg: Dictionary = chk.value
	var runtime: Variant = cfg["runtime"] if cfg["runtime"] != null else MWRuntime.SystemRuntime.new(self)
	var sender: Variant = cfg["sender"] if cfg["sender"] != null else MWHttpSend.new(self, runtime)
	var transport := MWTransport.new(cfg["base_url"], SDK_ID, runtime, sender)
	var body := {"client_id": cfg["client_id"], "client_secret": cfg["client_secret"]}
	body.merge(extra)
	var res := await transport.request({"method": "POST", "path": path, "body": body, "authed": false}, false)
	if cfg["sender"] == null:  # an injected sender belongs to whoever injected it
		transport.shutdown()
	return res


func _track(client: MagicweaveClient) -> void:
	_clients = _clients.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	_clients.append(weakref(client))


## What a completed purchase delivered: {grants, code?, pin?}, or null for any other state.
## purchase: MWModels.ShopPurchase or a Dictionary with the wire keys.
func delivered_of(purchase: Variant) -> Variant:
	return MWShopHelpers.delivered_of(purchase)


## True while the purchase is `processing`: keep polling.
func is_purchase_pending(purchase: Variant) -> bool:
	return MWShopHelpers.is_purchase_pending(purchase)


## True once the purchase is anything but `processing`: stop polling.
func is_purchase_settled(purchase: Variant) -> bool:
	return MWShopHelpers.is_purchase_settled(purchase)


## Why a listing cannot be bought, or null. listing: MWModels.ShopListing or a Dictionary;
## coins: the coin balance from shop_listings() (int) or null; now: RFC 3339 or "" for the device clock.
## Result: {reason, ...} with snake_case keys.
func why_not_buyable(listing: Variant, coins: Variant, now: String = "") -> Variant:
	return MWShopHelpers.why_not_buyable(listing, coins, now)
