class_name MagicweaveResult
extends RefCounted
## What every network call returns. GDScript has no exceptions, so a failure is a value:
##   var res: MagicweaveResult = await mw.wallet()
##   if not res.ok: show(res.error.message); return
## `value` is a model, an Array of models, null where the contract says "absent", or the
## client from connect_player. `error` is null when ok.

var ok: bool = false
var value: Variant = null
var error: MagicweaveError = null


static func success(v: Variant = null) -> MagicweaveResult:
	var r := MagicweaveResult.new()
	r.ok = true
	r.value = v
	return r


static func failure(e: MagicweaveError) -> MagicweaveResult:
	var r := MagicweaveResult.new()
	r.ok = false
	r.error = e
	return r
