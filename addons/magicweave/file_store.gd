class_name MWFileStore
extends RefCounted
## The file token store, desktop and Android: one session in
## `user://magicweave/<key>.session`, encrypted with FileAccess.open_encrypted_with_pass (this is
## obfuscation, not a vault), replaced atomically.
##
## save(): write `<name>.tmp`, read it back, then move the temp over the main file. A `.tmp` therefore
## survives only a crash in the middle of a save, or a failed move that already removed the main file
## (every other failure path deletes it), and then it holds the newest verified pair. load() tries `.tmp` first, then the main file, taking the first that decrypts and
## parses. When a file is there but none of them reads, that is a storage failure: load() returns a
## MagicweaveStoreFailure, never a thrown error and never a token in its message, and the caller
## treats the store as empty, so a guest signs in again. A store with no file at all loads null (nothing was
## ever saved), which is not a failure.
##
## Corrupt or transient. The failure is marked `corrupt` only when every file that is there can never
## be read: Godot says the bytes are not an encrypted file (ERR_FILE_UNRECOGNIZED: garbage, a truncated or
## empty file), or that the password does not match (ERR_FILE_CORRUPT: the device id changed, or a flipped
## byte; not when `OS.get_unique_id()` is empty, see `_id_known`), or the file decrypts but is not a session. The SDK then saves the new session over it. Any other
## reason a file could not be opened (no permission, busy, cannot open: ERR_FILE_NO_PERMISSION,
## ERR_FILE_CANT_OPEN, anything else) is unmarked, and so is a failure mixed with one: the SDK then writes
## nothing to the store for that client's life, and the file is left exactly as it was. load() never deletes
## a file.
##
## There is no `.bak`. An older pair is no fallback: the server rotates the refresh token on every refresh,
## so the previous pair's refresh token is usually spent already and it would only delay the forced
## sign-in by about an hour. A `.bak` left by an earlier version is never read; the next successful save()
## and clear() delete it.
##
## Limits: keys that differ only by case name the same file on macOS and Windows (case-insensitive file
## systems). Two clients or instances with the same key share one `.tmp` (and one file); a game uses one
## client per key.

const DEFAULT_DIR := "user://magicweave"

var _base: String  # path without extension
var _password: String
## False when the platform gave no device id (`OS.get_unique_id()` is empty): the password is then derived from the key alone, and
## "the password does not match" cannot be told from a device that merely did not answer, so it is never marked corrupt.
var _id_known := true


## `dir` is a seam for tests; games use MagicweaveTokenStores.file(key).
func _init(key: String, dir: String = DEFAULT_DIR) -> void:
	_base = dir.trim_suffix("/") + "/" + file_name(key)
	var id := OS.get_unique_id()
	_id_known = id != ""
	_password = (id + key).sha256_text()


## The key as a safe file name: letters, digits, `_` and `-` stay; every other byte (a dot and a
## slash included, so no key can leave the directory) becomes %XX. An empty key is "%.session": a name the
## escaper never produces (a % is always followed by two hex digits), so it never shares a file with
## the key "default".
static func file_name(key: String) -> String:
	if key == "":
		return "%.session"
	var out := ""
	for b in key.to_utf8_buffer():
		var c := char(b)
		if (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or c == "_" or c == "-":
			out += c
		else:
			out += "%%%02X" % b
	return out + ".session"


func main_path() -> String:
	return _base


## The file an earlier version kept beside the main one. Never read or written now; save() and clear()
## delete it.
func backup_path() -> String:
	return _base + ".bak"


func temp_path() -> String:
	return _base + ".tmp"


func load() -> Variant:
	var tried := false
	var maybe_transient := false
	for path in [temp_path(), _base]:
		if not FileAccess.file_exists(path):
			continue
		tried = true
		var r := _try_read(path)
		if r["session"] != null:
			return r["session"]
		if not r["corrupt"]:
			maybe_transient = true
	if tried:
		if maybe_transient:
			return MagicweaveStoreFailure.new("the stored session file could not be read just now")
		return MagicweaveStoreFailure.new("the stored session file is corrupt", true)
	return null


func save(session: Dictionary) -> Variant:
	var text := MWSessionCodec.encode(session)
	if text == "":
		return MagicweaveStoreFailure.new("the session could not be written as JSON")
	var err := DirAccess.make_dir_recursive_absolute(_base.get_base_dir())
	if err != OK:
		return MagicweaveStoreFailure.new("cannot create the store directory: %s" % error_string(err))
	var tmp := temp_path()
	var f := FileAccess.open_encrypted_with_pass(tmp, FileAccess.WRITE, _password)
	if f == null:
		return MagicweaveStoreFailure.new("cannot write the session file: %s" % error_string(FileAccess.get_open_error()))
	f.store_string(text)
	f.close()  # an encrypted file is written on close, so there is no error to ask for before it
	if OS.get_name() != "Windows":  # the session is a credential: owner only (the result is ignored)
		FileAccess.set_unix_permissions(tmp, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	# The read-back is the real guard against a write that did not happen: what was written must read
	# back before it replaces anything.
	if _read(tmp) == null:
		DirAccess.remove_absolute(tmp)
		return MagicweaveStoreFailure.new("the session file did not read back after writing")
	var rerr := DirAccess.rename_absolute(tmp, _base)
	if rerr != OK:
		# Keep the .tmp when the main file is already gone: Godot's rename on Windows deletes the
		# destination before the move, so a failed move would otherwise leave no session at all.
		if FileAccess.file_exists(_base):
			DirAccess.remove_absolute(tmp)
		return MagicweaveStoreFailure.new("cannot replace the session file: %s" % error_string(rerr))
	if FileAccess.file_exists(backup_path()):
		DirAccess.remove_absolute(backup_path())  # a leftover of an earlier version; best effort
	return null


func clear() -> Variant:
	var failed := ""
	for path in [_base, backup_path(), temp_path()]:
		if FileAccess.file_exists(path):
			var err := DirAccess.remove_absolute(path)
			if err != OK:
				failed = error_string(err)
	if failed != "":
		return MagicweaveStoreFailure.new("cannot remove the session file: %s" % failed)
	return null


## {session, corrupt}: the session in `path`, or null with corrupt true when the bytes can never be read
## (see the header), false when the file could not be opened for a reason that may pass.
func _try_read(path: String) -> Dictionary:
	var f := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, _password)
	if f == null:
		var err := FileAccess.get_open_error()
		# ERR_FILE_CORRUPT (wrong password) proves a lost entry only when the device id was available; with no id it may be a
		# platform that did not answer this time, so it is protected, not marked.
		return {"session": null, "corrupt": err == ERR_FILE_UNRECOGNIZED or (err == ERR_FILE_CORRUPT and _id_known)}
	var text := f.get_as_text()
	f.close()
	var s: Variant = MWSessionCodec.decode(text)
	return {"session": s, "corrupt": true}


## The session in `path`, or null when it is missing, does not decrypt, or is not a session.
func _read(path: String) -> Variant:
	var f := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, _password)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	return MWSessionCodec.decode(text)
