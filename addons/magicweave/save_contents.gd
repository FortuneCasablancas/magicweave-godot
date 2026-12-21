class_name MagicweaveSaveContents
extends RefCounted
## What read_save() returns: the save's summary fields plus the bytes and their UTF-8 text.

var slot: String = ""
var version: int = 0
var size: int = 0
var created_at: String = ""
var updated_at: String = ""
## What was written, base64 as on the wire.
var data: String = ""
var bytes: PackedByteArray = PackedByteArray()
## The bytes read as UTF-8 (empty when they are not text).
var text: String = ""


static func from_save(d: Variant) -> MagicweaveSaveContents:
	var s := MWModels.Save.from_dict(d)
	var c := MagicweaveSaveContents.new()
	c.slot = s.slot
	c.version = s.version
	c.size = s.size
	c.created_at = s.created_at
	c.updated_at = s.updated_at
	c.data = s.data
	c.bytes = Marshalls.base64_to_raw(s.data)
	c.text = c.bytes.get_string_from_utf8()
	return c


## The summary keys, then data and text.
func to_dict() -> Dictionary:
	return {"slot": slot, "version": version, "size": size, "created_at": created_at,
			"updated_at": updated_at, "data": data, "text": text}
