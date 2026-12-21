class_name MWSessionCodec
extends RefCounted
## One stored session as text and back, internal. Shared by the file and browser stores.
## Never put a token in an error message: reasons here name the problem, not the value.


## The session as JSON text, or "" when it cannot be written (a non-finite number).
static func encode(session: Dictionary) -> String:
	var r := MWJson.encode(session)
	return r.value if r.ok else ""


## A session Dictionary, or null when `text` is not one: not JSON, not an object, or no non-empty
## access_token String. expires_at comes back as an int (JSON parsing reads every number as a float).
static func decode(text: String) -> Variant:
	var p := MWJson.parse(text)
	if not p["ok"] or typeof(p["value"]) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = p["value"]
	if typeof(d.get("access_token")) != TYPE_STRING or d["access_token"] == "":
		return null
	if typeof(d.get("expires_at")) == TYPE_FLOAT:
		d["expires_at"] = int(d["expires_at"])
	return d
