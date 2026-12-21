class_name MagicweaveStoreFailure
extends RefCounted
## What a token store method returns instead of its value when it fails: GDScript has no
## exceptions, so this is how a store says "threw". Never put a token in the message.
##
## `corrupt` is how a store marks a failed load() as "the entry exists and can never be read" (bad
## bytes, a key that is gone for good). The SDK then reports it and saves the new session over the
## entry. Leave it false (the default) for everything else: an I/O error, a locked or busy file,
## a permission or quota problem, anything unknown. After an unmarked load() failure the SDK signs in
## but never calls save() or clear() on that store again for the life of the client, so the entry the
## store could not read is still there next launch. A store that cannot tell the difference leaves
## `corrupt` false. The field means nothing on a failed save() or clear().

var message: String = ""
var corrupt: bool = false


func _init(p_message: String = "", p_corrupt: bool = false) -> void:
	message = p_message
	corrupt = p_corrupt
