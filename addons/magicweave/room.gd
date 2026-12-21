class_name MagicweaveRoom
extends RefCounted
## One room's shared state. The names `get`, `set` and `remove` are get_entry, set_entry and
## remove_entry (`get` and `set` are Object's); watch and join ride on realtime.

var name: String

var _client: MagicweaveClient


func _init(client: MagicweaveClient, room_name: String) -> void:
	_client = client
	name = room_name


## Every entry of the room's shared state. value: Array[MWModels.RoomStateEntry].
func state() -> MagicweaveResult:
	return await _client._list({"method": "GET", "path": "/v1/rooms/%s/state" % MWJson.uri_component(name)},
			"entries", MWModels.RoomStateEntry.from_array)


## One entry, or null when the key is not set. value: MWModels.RoomStateEntry or null.
func get_entry(key: String) -> MagicweaveResult:
	return await _client._model_or_null({"method": "GET",
			"path": "/v1/rooms/%s/state/%s" % [MWJson.uri_component(name), MWJson.uri_component(key)]},
			MWModels.RoomStateEntry.from_dict)


## Watches the room's events and roster without being on it (a spectator: no presence lease).
## options: {types?, from?, url?}. Returns a MagicweaveRealtime.
func watch(options: Variant = {}) -> MagicweaveRealtime:
	return _open(options, false)


## Joins the room: watches it and holds a presence lease (heartbeat, `present: false` on close).
## options: {types?, from?, url?}. Returns a MagicweaveRealtime.
func join(options: Variant = {}) -> MagicweaveRealtime:
	return _open(options, true)


func _open(options: Variant, joined: bool) -> MagicweaveRealtime:
	var o: Variant = options
	if typeof(options) == TYPE_DICTIONARY:
		o = (options as Dictionary).duplicate()
		o["room"] = name
		o["join"] = joined
	return _client.realtime(o)


## Writes an entry. expected_version: 0 creates, the version you read updates, -1 replaces.
## value: MWModels.RoomStateEntry.
func set_entry(key: String, value: Variant, expected_version: int) -> MagicweaveResult:
	var ev: Variant = MWJson.normalize(expected_version)
	if typeof(ev) != TYPE_INT:
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("expected_version must be an int"))
	return await _client._model({"method": "PUT",
			"path": "/v1/rooms/%s/state/%s" % [MWJson.uri_component(name), MWJson.uri_component(key)],
			"body": {"value": value, "expected_version": ev}}, MWModels.RoomStateEntry.from_dict)


## Removes an entry (204). value: null.
func remove_entry(key: String) -> MagicweaveResult:
	return await _client._done({"method": "DELETE",
			"path": "/v1/rooms/%s/state/%s" % [MWJson.uri_component(name), MWJson.uri_component(key)]})
