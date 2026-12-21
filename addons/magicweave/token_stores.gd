class_name MagicweaveTokenStores
extends RefCounted
## Token stores. A store is any object with load(), save(session: Dictionary) and
## clear(); each may be a coroutine (the SDK always awaits). A session is the snake_case
## Dictionary. A method fails by returning a MagicweaveStoreFailure instead of its value.
## memory() is the default; file(), browser() and platform() are durable. See file_store.gd and
## browser_store.gd for how each fails.


## The default: the session lives as long as the client's process.
static func memory() -> MemoryStore:
	return MemoryStore.new()


## Desktop and Android: one encrypted file in user://magicweave/<key>.session, replaced atomically
## (the encryption is obfuscation, not a vault).
static func file(key: String) -> MWFileStore:
	return MWFileStore.new(key)


## Web: window.localStorage under "magicweave:<key>" (readable by any script on the page).
static func browser(key: String) -> MWBrowserStore:
	return MWBrowserStore.new(key)


## The browser store on web, the file store everywhere else.
static func platform(key: String) -> Variant:
	if OS.has_feature("web"):
		return MWBrowserStore.new(key)
	return MWFileStore.new(key)


class MemoryStore extends RefCounted:
	var _session: Variant = null

	func load() -> Variant:
		return _session

	func save(session: Dictionary) -> Variant:
		_session = session.duplicate()
		return null

	func clear() -> Variant:
		_session = null
		return null
