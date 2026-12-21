class_name MWOptions
extends RefCounted
## Option checks, internal. Every check runs before the token store is read and before
## anything is sent. A bad value, a wrong type or an unknown key (also inside sign_in and posthog:
## a typo such as client_secrte must not silently fall back to project settings) gives
## invalid_configuration naming the key. A value is never echoed: the secret and the PostHog key
## must not reach a log through an error message.

const CONNECT_KEYS := ["base_url", "client_id", "client_secret", "sign_in", "token_store", "realtime_url",
		"on_session_ended", "on_store_error", "posthog", "_runtime", "_sender"]
const CREDS_KEYS := ["base_url", "client_id", "client_secret", "_runtime", "_sender"]
const SIGN_IN_KEYS := ["provider", "credential", "identifier"]
const POSTHOG_KEYS := ["key", "host", "consent", "persist"]
const POSTHOG_DEFAULT_HOST := "https://us.i.posthog.com"


static func _bad(message: String) -> MagicweaveResult:
	return MagicweaveResult.failure(MagicweaveError.invalid_configuration(message))


static func _is_text(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING or typeof(v) == TYPE_STRING_NAME


## Checks connect_player's options. value on success: the normalised config Dictionary:
## {base_url, client_id, client_secret, realtime_url, sign_in ({} when absent), token_store (null = default),
##  on_session_ended, on_store_error (Callable, maybe empty), posthog ({} when absent), runtime, sender (null = default)}.
static func check_connect(options: Variant) -> MagicweaveResult:
	var common := _check_common(options, CONNECT_KEYS, "options")
	if not common.ok:
		return common
	var cfg: Dictionary = common.value
	var opts: Dictionary = options

	cfg["realtime_url"] = ""
	var ru: Variant = opts.get("realtime_url")
	if ru == null or (_is_text(ru) and String(ru) == ""):
		ru = ProjectSettings.get_setting("magicweave/realtime_url", "")
	if ru != null and String(ru) != "":
		if not _is_text(ru):
			return _bad("realtime_url must be a String")
		var rs := String(ru)
		if not (rs.begins_with("ws://") or rs.begins_with("wss://")) or rs.length() <= rs.find("://") + 3:
			return _bad("realtime_url must start with ws:// or wss:// and name a host")
		cfg["realtime_url"] = rs

	# Required up front (options are checked before the store is read). A game
	# that leaves it out would work on a machine with a stored session and fail only
	# for new players.
	if opts.get("sign_in") == null:
		return _bad("sign_in is required")
	cfg["sign_in"] = {}
	if true:
		var si: Variant = opts["sign_in"]
		if typeof(si) != TYPE_DICTIONARY:
			return _bad("sign_in must be a Dictionary")
		for k in si:
			if not (_is_text(k) and String(k) in SIGN_IN_KEYS):
				return _bad("unknown option sign_in.%s" % _key_text(k))
		if not si.has("provider") or not _is_text(si["provider"]) or String(si["provider"]) == "":
			return _bad("sign_in.provider must be a non-empty String")
		var norm := {"provider": String(si["provider"])}
		for k2 in ["credential", "identifier"]:
			if si.get(k2) != null:
				if not _is_text(si[k2]):
					return _bad("sign_in.%s must be a String" % k2)
				norm[k2] = String(si[k2])
		cfg["sign_in"] = norm

	cfg["token_store"] = null
	var ts: Variant = opts.get("token_store")
	if ts != null:
		if typeof(ts) != TYPE_OBJECT or not (ts.has_method("load") and ts.has_method("save") and ts.has_method("clear")):
			return _bad("token_store must be an object with load(), save(session) and clear()")
		cfg["token_store"] = ts

	for hk in ["on_session_ended", "on_store_error"]:
		cfg[hk] = Callable()
		var h: Variant = opts.get(hk)
		if h != null:
			if typeof(h) != TYPE_CALLABLE:
				return _bad("%s must be a Callable" % hk)
			cfg[hk] = h

	cfg["posthog"] = {}
	if opts.get("posthog") != null:
		var ph := check_posthog(opts["posthog"])
		if not ph.ok:
			return ph
		cfg["posthog"] = ph.value
	return MagicweaveResult.success(cfg)


## Checks the three credentials of sign_in_providers and request_sign_in_code.
## value on success: {base_url, client_id, client_secret, runtime, sender}.
static func check_creds(creds: Variant) -> MagicweaveResult:
	return _check_common(creds, CREDS_KEYS, "creds")


## base_url, client_id, client_secret (each falls back to the project setting), and the test seams.
static func _check_common(options: Variant, allowed: Array, what: String) -> MagicweaveResult:
	if typeof(options) != TYPE_DICTIONARY:
		return _bad("%s must be a Dictionary" % what)
	for k in options:  # unknown keys first: a typo should not read as a missing key
		if not (_is_text(k) and String(k) in allowed):
			return _bad("unknown option %s" % _key_text(k))
	var cfg := {}
	for key in ["base_url", "client_id", "client_secret"]:
		var v: Variant = options.get(key)
		if v != null and not _is_text(v):
			return _bad("%s must be a String" % key)
		var s := "" if v == null else String(v)
		if s == "":
			s = str(ProjectSettings.get_setting("magicweave/" + key, ""))
		if s == "":
			return _bad("%s is required: pass it, or set the project setting magicweave/%s" % [key, key])
		cfg[key] = s
	var base: String = cfg["base_url"]
	if not (base.begins_with("http://") or base.begins_with("https://")) or base.length() <= base.find("://") + 3:
		return _bad("base_url must start with http:// or https:// and name a host")
	cfg["runtime"] = options.get("_runtime")
	if cfg["runtime"] != null:
		var rt: Variant = cfg["runtime"]
		if typeof(rt) != TYPE_OBJECT or not (rt.has_method("now_ms") and rt.has_method("set_timer") and rt.has_method("random") and rt.has_method("ticks_ms")):
			return _bad("_runtime must have now_ms(), set_timer(ms, kind, fn), random() and ticks_ms()")
	cfg["sender"] = options.get("_sender")
	if cfg["sender"] != null:
		var sd: Variant = cfg["sender"]
		if typeof(sd) != TYPE_OBJECT or not (sd.has_method("send") and sd.has_method("shutdown")):
			return _bad("_sender must have send(request) and shutdown()")
	return MagicweaveResult.success(cfg)


## Key must start with phc_ and is never echoed; host defaults to PostHog's US cloud and must
## be https://, or http:// on loopback (127.0.0.1, localhost) for tests.
## value on success: {key, host, consent, persist}.
static func check_posthog(p: Variant) -> MagicweaveResult:
	if typeof(p) != TYPE_DICTIONARY:
		return _bad("posthog must be a Dictionary")
	for k in p:
		if not (_is_text(k) and String(k) in POSTHOG_KEYS):
			return _bad("unknown option posthog.%s" % _key_text(k))
	if not p.has("key") or not _is_text(p["key"]) or not String(p["key"]).begins_with("phc_"):
		return _bad("posthog.key must be a String starting with phc_")
	var host := POSTHOG_DEFAULT_HOST
	if p.get("host") != null:
		if not _is_text(p["host"]):
			return _bad("posthog.host must be a String")
		host = String(p["host"])
		while host.ends_with("/"):
			host = host.substr(0, host.length() - 1)
		if not _host_ok(host):
			return _bad("posthog.host must start with https:// (http:// only for 127.0.0.1 or localhost)")
	var out := {"key": String(p["key"]), "host": host, "consent": false, "persist": false}
	for bk in ["consent", "persist"]:
		if p.get(bk) != null:
			if typeof(p[bk]) != TYPE_BOOL:
				return _bad("posthog.%s must be a bool" % bk)
			out[bk] = p[bk]
	return MagicweaveResult.success(out)


static func _host_ok(host: String) -> bool:
	if host.begins_with("https://"):
		return host.length() > 8
	for loop in ["http://127.0.0.1", "http://localhost"]:
		if host == loop or host.begins_with(loop + ":") or host.begins_with(loop + "/"):
			return true
	return false


## A key from the caller, shown in an error. Non-text keys are named by type only.
static func _key_text(k: Variant) -> String:
	return String(k) if _is_text(k) else "of type %s" % type_string(typeof(k))
