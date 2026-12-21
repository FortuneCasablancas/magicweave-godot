class_name MWBrowserStore
extends RefCounted
## The browser token store, web: window.localStorage under "magicweave:<key>", reached
## through JavaScriptBridge (no eval: a page CSP without unsafe-eval blocks it). localStorage writes
## synchronously, so a tab closed right after a refresh keeps the rotated pair (user:// on web lives in
## IndexedDB, synced later). Readable by any script on the page.
##
## Every access is guarded. Storage that is missing (null), blocked (reading the property throws,
## which the bridge reports as null) or full or throwing (a JS call that throws is a null result, so
## save() reads back what it wrote) is a MagicweaveStoreFailure, never a crash and never a sign-out.
## clear() is the one soft spot: in a release export a throwing removeItem may be reported as success with
## nothing removed (the helper's null result is not told apart there), so clear() can report success while
## the session stays in storage. That is accepted: sign_out() and the calls after it
## still work, and the stale pair is overwritten by the next sign-in.
##
## Corrupt or transient: only a stored value that is text but not a session is marked corrupt (the
## next save replaces it). Storage that is missing or blocked, and a value that is not text, are
## unmarked: the SDK then signs in but writes nothing to storage for that client's life, so the stored
## session is still there next launch. Known blind spot: a getItem that throws looks the same as "nothing
## stored" (the bridge returns null for both), so it cannot be told apart and the normal rules apply.
## Note: the bridge reports a JS exception in a method call as a GDScript runtime error and returns
## null; the helpers below are tiny functions so that the failure ends only that helper.

const PREFIX := "magicweave:"

var _key: String
var _provider: Callable


## `provider` is a seam for tests (returns the storage object, or null); games use
## MagicweaveTokenStores.browser(key).
func _init(key: String, provider: Callable = Callable()) -> void:
	_key = PREFIX + key
	_provider = provider if provider.is_valid() else _window_local_storage


func storage_key() -> String:
	return _key


## window.localStorage, or null. Read as a field of `window` (the bridge catches a throwing getter and
## gives null), not through get_interface("localStorage"), whose lookup does not.
static func _window_local_storage() -> Variant:
	if not OS.has_feature("web"):
		return null
	var window: Variant = JavaScriptBridge.get_interface("window")
	if window == null:
		return null
	return window["localStorage"]


func load() -> Variant:
	var s: Variant = _provider.call()
	if s == null:
		return MagicweaveStoreFailure.new("browser storage is not available")
	var raw: Variant = _get_item(s)
	if raw == null:
		return null  # no session stored (a failing getItem looks the same; save() is where it shows)
	if typeof(raw) != TYPE_STRING:
		return MagicweaveStoreFailure.new("the stored session is not text")  # odd, but not proof the entry is lost: not marked corrupt
	var d: Variant = MWSessionCodec.decode(raw)
	if d == null:
		return MagicweaveStoreFailure.new("the stored session is corrupt", true)  # bad bytes: replaced by the next save
	return d


func save(session: Dictionary) -> Variant:
	var s: Variant = _provider.call()
	if s == null:
		return MagicweaveStoreFailure.new("browser storage is not available")
	var text := MWSessionCodec.encode(session)
	if text == "":
		return MagicweaveStoreFailure.new("the session could not be written as JSON")
	if _set_item(s, text) != true:
		return MagicweaveStoreFailure.new("browser storage refused the write (blocked, full or throwing)")
	var back: Variant = _get_item(s)  # a throwing setItem is a null result: read back to tell
	if typeof(back) != TYPE_STRING or back != text:
		return MagicweaveStoreFailure.new("browser storage did not keep the write (blocked or full)")
	return null


func clear() -> Variant:
	var s: Variant = _provider.call()
	if s == null:
		return MagicweaveStoreFailure.new("browser storage is not available")
	if _remove_item(s) != true or _get_item(s) != null:
		return MagicweaveStoreFailure.new("browser storage could not remove the session")
	return null


# Each helper is one call; if the bridge raises (a JS exception), the helper ends and returns null.

func _get_item(s: Variant) -> Variant:
	return s.getItem(_key)


func _set_item(s: Variant, text: String) -> Variant:
	s.setItem(_key, text)
	return true


func _remove_item(s: Variant) -> Variant:
	s.removeItem(_key)
	return true
