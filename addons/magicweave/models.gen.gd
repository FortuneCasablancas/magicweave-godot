# Generated file. Do not edit.
# One inner class per object schema (91). Fields are the wire keys; a trailing _ marks a keyword clash.
class_name MWModels
extends RefCounted

## Coercion by schema type: a field typed integer is an int and a number is a float, however the
## JSON was written (Godot's parser reads every number as a float). Free-form data is the one
## exception: it goes through MWJson.normalize (whole floats become ints, as in JavaScript).

static func _str(v: Variant) -> String:
	if v is String or v is StringName:
		return String(v)
	return ""


static func _int(v: Variant) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return 0


static func _float(v: Variant) -> float:
	if v is int or v is float:
		return float(v)
	return 0.0


static func _bool(v: Variant) -> bool:
	return v if v is bool else false


static func _dict(v: Variant) -> Dictionary:
	if v is Dictionary:
		return MWJson.normalize(v)
	return {}


static func _arr(v: Variant, read: Callable) -> Array:
	var out := []
	if v is Array:
		for it in v:
			out.append(read.call(it))
	return out


static func _map(v: Variant, read: Callable) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in v:
			out[k] = read.call(v[k])
	return out


## A model, an Array or a Dictionary back to plain JSON-shaped data (a copy; nothing is shared).
static func _ser(v: Variant) -> Variant:
	if v is Object and v.has_method("to_dict"):
		return v.to_dict()
	if v is Array:
		var out := []
		for it in v:
			out.append(_ser(it))
		return out
	if v is Dictionary:
		var outd := {}
		for k in v:
			outd[k] = _ser(v[k])
		return outd
	return v


class RealtimeTicket extends RefCounted:
	## single use, and spent by the handshake that reads it.
	var ticket: String = ""
	## date-time as the wire string
	var expires_at: String = ""
	## Where to dial, when the deployment publishes it. Empty means use the realtime URL your SDK was configured with.
	var url = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> RealtimeTicket:
		var m := RealtimeTicket.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("ticket"):
			m._present["ticket"] = true
			m.ticket = MWModels._str(d["ticket"])
		if d.has("expires_at"):
			m._present["expires_at"] = true
			m.expires_at = MWModels._str(d["expires_at"])
		if d.has("url"):
			m._present["url"] = true
			var v = d["url"]
			m.url = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[RealtimeTicket]:
		var out: Array[RealtimeTicket] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("ticket"):
			d["ticket"] = ticket
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		if _present.has("url"):
			d["url"] = url
		return d


class PresenceReport extends RefCounted:
	## Lower-case letters, digits, hyphen and underscore, up to 64 characters. It means nothing to us — it is how the game nam…
	var room: String = ""
	## False means the player left. That is immediate; letting the lease expire instead takes the full grace period.
	var present = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> PresenceReport:
		var m := PresenceReport.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("room"):
			m._present["room"] = true
			m.room = MWModels._str(d["room"])
		if d.has("present"):
			m._present["present"] = true
			var v = d["present"]
			m.present = null if v == null else MWModels._bool(v)
		return m

	static func from_array(a: Variant) -> Array[PresenceReport]:
		var out: Array[PresenceReport] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("room"):
			d["room"] = room
		if _present.has("present"):
			d["present"] = present
		return d


class PresenceAccepted extends RefCounted:
	## how long to wait before calling again.
	var heartbeat_seconds: int = 0
	## how long this lease survives without another call. Read it rather than hardcoding it: it is the sum of a heartbeat allo…
	var expires_in_seconds: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> PresenceAccepted:
		var m := PresenceAccepted.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("heartbeat_seconds"):
			m._present["heartbeat_seconds"] = true
			m.heartbeat_seconds = MWModels._int(d["heartbeat_seconds"])
		if d.has("expires_in_seconds"):
			m._present["expires_in_seconds"] = true
			m.expires_in_seconds = MWModels._int(d["expires_in_seconds"])
		return m

	static func from_array(a: Variant) -> Array[PresenceAccepted]:
		var out: Array[PresenceAccepted] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("heartbeat_seconds"):
			d["heartbeat_seconds"] = heartbeat_seconds
		if _present.has("expires_in_seconds"):
			d["expires_in_seconds"] = expires_in_seconds
		return d


class Voucher extends RefCounted:
	var key: String = ""
	var name: String = ""
	## Who the voucher is with — "Amazon", "Myntra". Empty when it has no brand behind it.
	var brand = null
	var description = null
	var image_url = null
	## What this costs in one of your own currencies. Absent on a listing priced in MagicCoins — exactly one of `price` and `c…
	var price = null
	## What this costs in MagicCoins, paid out of `/v1/coins`. Absent on a listing priced in one of your own currencies.
	var coin_price = null
	## What this listing is worth, in credits — the unit a coin is priced in. Present with `coin_price` and absent without it.…
	var value_credits = null
	## Where the code comes from. `code_pool` returns one immediately; `provider` may take minutes, and the redemption comes b… (one of "code_pool", "provider"; unknown values are kept)
	var fulfilment: String = ""
	## How many are left, or absent when nothing bounds it.
	var stock = null
	## How many times this may ever be redeemed, and it does not reset. Absent for no limit.
	var limit = null
	## How many times this player has already redeemed it **in this game**.
	var redeemed: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Voucher:
		var m := Voucher.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			m.name = MWModels._str(d["name"])
		if d.has("brand"):
			m._present["brand"] = true
			var v = d["brand"]
			m.brand = null if v == null else MWModels._str(v)
		if d.has("description"):
			m._present["description"] = true
			var v = d["description"]
			m.description = null if v == null else MWModels._str(v)
		if d.has("image_url"):
			m._present["image_url"] = true
			var v = d["image_url"]
			m.image_url = null if v == null else MWModels._str(v)
		if d.has("price"):
			m._present["price"] = true
			var v = d["price"]
			m.price = null if v == null else VoucherPrice.from_dict(v)
		if d.has("coin_price"):
			m._present["coin_price"] = true
			var v = d["coin_price"]
			m.coin_price = null if v == null else MWModels._int(v)
		if d.has("value_credits"):
			m._present["value_credits"] = true
			var v = d["value_credits"]
			m.value_credits = null if v == null else MWModels._int(v)
		if d.has("fulfilment"):
			m._present["fulfilment"] = true
			m.fulfilment = MWModels._str(d["fulfilment"])
		if d.has("stock"):
			m._present["stock"] = true
			var v = d["stock"]
			m.stock = null if v == null else MWModels._int(v)
		if d.has("limit"):
			m._present["limit"] = true
			var v = d["limit"]
			m.limit = null if v == null else MWModels._int(v)
		if d.has("redeemed"):
			m._present["redeemed"] = true
			m.redeemed = MWModels._int(d["redeemed"])
		return m

	static func from_array(a: Variant) -> Array[Voucher]:
		var out: Array[Voucher] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("brand"):
			d["brand"] = brand
		if _present.has("description"):
			d["description"] = description
		if _present.has("image_url"):
			d["image_url"] = image_url
		if _present.has("price"):
			d["price"] = MWModels._ser(price)
		if _present.has("coin_price"):
			d["coin_price"] = coin_price
		if _present.has("value_credits"):
			d["value_credits"] = value_credits
		if _present.has("fulfilment"):
			d["fulfilment"] = fulfilment
		if _present.has("stock"):
			d["stock"] = stock
		if _present.has("limit"):
			d["limit"] = limit
		if _present.has("redeemed"):
			d["redeemed"] = redeemed
		return d


class VoucherPrice extends RefCounted:
	var currency_key: String = ""
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> VoucherPrice:
		var m := VoucherPrice.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[VoucherPrice]:
		var out: Array[VoucherPrice] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class RedeemRequest extends RefCounted:
	## Your own handle for this one press of the redeem button. Reuse it for every retry of that press and never for anything…
	var redemption_id: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> RedeemRequest:
		var m := RedeemRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("redemption_id"):
			m._present["redemption_id"] = true
			m.redemption_id = MWModels._str(d["redemption_id"])
		return m

	static func from_array(a: Variant) -> Array[RedeemRequest]:
		var out: Array[RedeemRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("redemption_id"):
			d["redemption_id"] = redemption_id
		return d


class RedemptionCode extends RefCounted:
	var code: String = ""
	## Present only when the provider issues one beside the code.
	var pin = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> RedemptionCode:
		var m := RedemptionCode.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("code"):
			m._present["code"] = true
			m.code = MWModels._str(d["code"])
		if d.has("pin"):
			m._present["pin"] = true
			var v = d["pin"]
			m.pin = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[RedemptionCode]:
		var out: Array[RedemptionCode] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("code"):
			d["code"] = code
		if _present.has("pin"):
			d["pin"] = pin
		return d


class Redemption extends RefCounted:
	var redemption_id: String = ""
	var voucher: String = ""
	var name = null
	var brand = null
	## What it cost at the time, in one of your own currencies. Editing the catalogue does not rewrite this. Absent on a redem…
	var price = null
	## What it cost in MagicCoins, as the price stood when it was redeemed. Present instead of `price` on a redemption paid fo…
	var coin_price = null
	## Where this redemption has got to. (one of "reserved", "charged", "fulfilling", "fulfilled", "failed", "refunded", "abandoned", "held"; unknown values are kept)
	var state: String = ""
	## Present only once the redemption is `fulfilled`.
	var code = null
	## Why fulfilment did not happen, when it did not.
	var failure = null
	## This redemption id had already been used, so nothing new was started. The redemption in this response is the original o…
	var replayed: bool = false
	## date-time as the wire string
	var requested_at: String = ""
	## date-time as the wire string
	var charged_at = null
	## date-time as the wire string
	var fulfilled_at = null
	## date-time as the wire string
	var refunded_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Redemption:
		var m := Redemption.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("redemption_id"):
			m._present["redemption_id"] = true
			m.redemption_id = MWModels._str(d["redemption_id"])
		if d.has("voucher"):
			m._present["voucher"] = true
			m.voucher = MWModels._str(d["voucher"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("brand"):
			m._present["brand"] = true
			var v = d["brand"]
			m.brand = null if v == null else MWModels._str(v)
		if d.has("price"):
			m._present["price"] = true
			var v = d["price"]
			m.price = null if v == null else VoucherPrice.from_dict(v)
		if d.has("coin_price"):
			m._present["coin_price"] = true
			var v = d["coin_price"]
			m.coin_price = null if v == null else MWModels._int(v)
		if d.has("state"):
			m._present["state"] = true
			m.state = MWModels._str(d["state"])
		if d.has("code"):
			m._present["code"] = true
			var v = d["code"]
			m.code = null if v == null else RedemptionCode.from_dict(v)
		if d.has("failure"):
			m._present["failure"] = true
			var v = d["failure"]
			m.failure = null if v == null else MWModels._str(v)
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		if d.has("requested_at"):
			m._present["requested_at"] = true
			m.requested_at = MWModels._str(d["requested_at"])
		if d.has("charged_at"):
			m._present["charged_at"] = true
			var v = d["charged_at"]
			m.charged_at = null if v == null else MWModels._str(v)
		if d.has("fulfilled_at"):
			m._present["fulfilled_at"] = true
			var v = d["fulfilled_at"]
			m.fulfilled_at = null if v == null else MWModels._str(v)
		if d.has("refunded_at"):
			m._present["refunded_at"] = true
			var v = d["refunded_at"]
			m.refunded_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[Redemption]:
		var out: Array[Redemption] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("redemption_id"):
			d["redemption_id"] = redemption_id
		if _present.has("voucher"):
			d["voucher"] = voucher
		if _present.has("name"):
			d["name"] = name
		if _present.has("brand"):
			d["brand"] = brand
		if _present.has("price"):
			d["price"] = MWModels._ser(price)
		if _present.has("coin_price"):
			d["coin_price"] = coin_price
		if _present.has("state"):
			d["state"] = state
		if _present.has("code"):
			d["code"] = MWModels._ser(code)
		if _present.has("failure"):
			d["failure"] = failure
		if _present.has("replayed"):
			d["replayed"] = replayed
		if _present.has("requested_at"):
			d["requested_at"] = requested_at
		if _present.has("charged_at"):
			d["charged_at"] = charged_at
		if _present.has("fulfilled_at"):
			d["fulfilled_at"] = fulfilled_at
		if _present.has("refunded_at"):
			d["refunded_at"] = refunded_at
		return d


class CoinWallet extends RefCounted:
	## What one human holds in MagicCoins, across every game in the network.
	## Whether this player has linked a MagicCoin account. `false` means they hold nothing and can pay for nothing priced in c…
	var joined: bool = false
	## What is spendable now, summed over the tranches below.
	var coins: int = 0
	## When the earliest tranche lapses, or absent for an empty wallet. Show it beside `coins` — a total on its own is a numbe… (date-time as the wire string)
	var next_expiry = null
	## How many coins die at `next_expiry`. It is what makes "per tranche" mean something: 500 coins losing 20 on Tuesday is a…
	var expiring_next: int = 0
	## The holdings, earliest-expiring first — the order a spend consumes them in.
	var tranches: Array = []
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> CoinWallet:
		var m := CoinWallet.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("joined"):
			m._present["joined"] = true
			m.joined = MWModels._bool(d["joined"])
		if d.has("coins"):
			m._present["coins"] = true
			m.coins = MWModels._int(d["coins"])
		if d.has("next_expiry"):
			m._present["next_expiry"] = true
			var v = d["next_expiry"]
			m.next_expiry = null if v == null else MWModels._str(v)
		if d.has("expiring_next"):
			m._present["expiring_next"] = true
			m.expiring_next = MWModels._int(d["expiring_next"])
		if d.has("tranches"):
			m._present["tranches"] = true
			m.tranches = MWModels._arr(d["tranches"], func(it): return CoinTranche.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[CoinWallet]:
		var out: Array[CoinWallet] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("joined"):
			d["joined"] = joined
		if _present.has("coins"):
			d["coins"] = coins
		if _present.has("next_expiry"):
			d["next_expiry"] = next_expiry
		if _present.has("expiring_next"):
			d["expiring_next"] = expiring_next
		if _present.has("tranches"):
			d["tranches"] = MWModels._ser(tranches)
		return d


class CoinTranche extends RefCounted:
	## How many of this tranche are left.
	var coins: int = 0
	## Who these came from, as it read when they were issued — "Neon Drift". Coins are fungible and issuance is branded, so th…
	var issuer = null
	## date-time as the wire string
	var issued_at = null
	## date-time as the wire string
	var expires_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> CoinTranche:
		var m := CoinTranche.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("coins"):
			m._present["coins"] = true
			m.coins = MWModels._int(d["coins"])
		if d.has("issuer"):
			m._present["issuer"] = true
			var v = d["issuer"]
			m.issuer = null if v == null else MWModels._str(v)
		if d.has("issued_at"):
			m._present["issued_at"] = true
			var v = d["issued_at"]
			m.issued_at = null if v == null else MWModels._str(v)
		if d.has("expires_at"):
			m._present["expires_at"] = true
			m.expires_at = MWModels._str(d["expires_at"])
		return m

	static func from_array(a: Variant) -> Array[CoinTranche]:
		var out: Array[CoinTranche] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("coins"):
			d["coins"] = coins
		if _present.has("issuer"):
			d["issuer"] = issuer
		if _present.has("issued_at"):
			d["issued_at"] = issued_at
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		return d


class Stat extends RefCounted:
	var key: String = ""
	## The stored integer, not a display value. See `decimals`.
	var value: int = 0
	## Where to put the point when showing it. `0` for a count.
	var decimals: int = 0
	## Absent for a stat this player has never moved, which is the same thing as saying `value` is the document's default. (date-time as the wire string)
	var updated_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Stat:
		var m := Stat.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("value"):
			m._present["value"] = true
			m.value = MWModels._int(d["value"])
		if d.has("decimals"):
			m._present["decimals"] = true
			m.decimals = MWModels._int(d["decimals"])
		if d.has("updated_at"):
			m._present["updated_at"] = true
			var v = d["updated_at"]
			m.updated_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[Stat]:
		var out: Array[Stat] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("value"):
			d["value"] = value
		if _present.has("decimals"):
			d["decimals"] = decimals
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		return d


class GameSession extends RefCounted:
	## uuid as the wire string
	var id: String = ""
	var game: String = ""
	var game_version: String = ""
	## one of "active", "finished", "abandoned", "expired"; unknown values are kept
	var status: String = ""
	## one of "claimed", "verified"; unknown values are kept
	var tier: String = ""
	## date-time as the wire string
	var started_at: String = ""
	## date-time as the wire string
	var expires_at = null
	## date-time as the wire string
	var ended_at = null
	var outcome: Dictionary = {}
	var standings: Array = []
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> GameSession:
		var m := GameSession.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("id"):
			m._present["id"] = true
			m.id = MWModels._str(d["id"])
		if d.has("game"):
			m._present["game"] = true
			m.game = MWModels._str(d["game"])
		if d.has("game_version"):
			m._present["game_version"] = true
			m.game_version = MWModels._str(d["game_version"])
		if d.has("status"):
			m._present["status"] = true
			m.status = MWModels._str(d["status"])
		if d.has("tier"):
			m._present["tier"] = true
			m.tier = MWModels._str(d["tier"])
		if d.has("started_at"):
			m._present["started_at"] = true
			m.started_at = MWModels._str(d["started_at"])
		if d.has("expires_at"):
			m._present["expires_at"] = true
			var v = d["expires_at"]
			m.expires_at = null if v == null else MWModels._str(v)
		if d.has("ended_at"):
			m._present["ended_at"] = true
			var v = d["ended_at"]
			m.ended_at = null if v == null else MWModels._str(v)
		if d.has("outcome"):
			m._present["outcome"] = true
			m.outcome = MWModels._dict(d["outcome"])
		if d.has("standings"):
			m._present["standings"] = true
			m.standings = MWModels._arr(d["standings"], func(it): return LeaderboardEntry.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[GameSession]:
		var out: Array[GameSession] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("id"):
			d["id"] = id
		if _present.has("game"):
			d["game"] = game
		if _present.has("game_version"):
			d["game_version"] = game_version
		if _present.has("status"):
			d["status"] = status
		if _present.has("tier"):
			d["tier"] = tier
		if _present.has("started_at"):
			d["started_at"] = started_at
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		if _present.has("ended_at"):
			d["ended_at"] = ended_at
		if _present.has("outcome"):
			d["outcome"] = MWModels._ser(outcome)
		if _present.has("standings"):
			d["standings"] = MWModels._ser(standings)
		return d


class Leaderboard extends RefCounted:
	var leaderboard: String = ""
	## The tier these entries are ranked in. Empty on a board with no leagues, where there is one ranking and everybody is in…
	var league = null
	## The whole ladder, best first, so you can draw it without a second call. Empty on a board with no leagues.
	var leagues = null
	## The cycle this board is in — `2026-W35`, `2026-08-24`, `2026-08`, or `all` for a board that never resets. Deterministic…
	var period: String = ""
	## date-time as the wire string
	var period_started_at = null
	## When this period closes and the next opens: the end the period was opened with, from the board's cycle (the project's g… (date-time as the wire string)
	var period_ends_at = null
	## How many players are ranked in this period, so you can render "9 of 4,312" without a second call.
	var total: int = 0
	var entries: Array = []
	## This player's place, or null if they have never been ranked here. **Null is not last place**, and rendering it as last…
	var standing = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Leaderboard:
		var m := Leaderboard.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("leaderboard"):
			m._present["leaderboard"] = true
			m.leaderboard = MWModels._str(d["leaderboard"])
		if d.has("league"):
			m._present["league"] = true
			var v = d["league"]
			m.league = null if v == null else MWModels._str(v)
		if d.has("leagues"):
			m._present["leagues"] = true
			var v = d["leagues"]
			m.leagues = null if v == null else MWModels._arr(v, func(it): return LeaderboardLeague.from_dict(it))
		if d.has("period"):
			m._present["period"] = true
			m.period = MWModels._str(d["period"])
		if d.has("period_started_at"):
			m._present["period_started_at"] = true
			var v = d["period_started_at"]
			m.period_started_at = null if v == null else MWModels._str(v)
		if d.has("period_ends_at"):
			m._present["period_ends_at"] = true
			var v = d["period_ends_at"]
			m.period_ends_at = null if v == null else MWModels._str(v)
		if d.has("total"):
			m._present["total"] = true
			m.total = MWModels._int(d["total"])
		if d.has("entries"):
			m._present["entries"] = true
			m.entries = MWModels._arr(d["entries"], func(it): return LeaderboardEntry.from_dict(it))
		if d.has("standing"):
			m._present["standing"] = true
			var v = d["standing"]
			m.standing = null if v == null else LeaderboardEntry.from_dict(v)
		return m

	static func from_array(a: Variant) -> Array[Leaderboard]:
		var out: Array[Leaderboard] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("leaderboard"):
			d["leaderboard"] = leaderboard
		if _present.has("league"):
			d["league"] = league
		if _present.has("leagues"):
			d["leagues"] = MWModels._ser(leagues)
		if _present.has("period"):
			d["period"] = period
		if _present.has("period_started_at"):
			d["period_started_at"] = period_started_at
		if _present.has("period_ends_at"):
			d["period_ends_at"] = period_ends_at
		if _present.has("total"):
			d["total"] = total
		if _present.has("entries"):
			d["entries"] = MWModels._ser(entries)
		if _present.has("standing"):
			d["standing"] = MWModels._ser(standing)
		return d


class LeaderboardLeague extends RefCounted:
	var key: String = ""
	## The tier as a player sees it — Gold, Diamond, Division 2.
	var name: String = ""
	## The score that reaches this tier, read in the board's own direction: at least this where the highest score wins, at mos…
	var from = null
	## How many of this tier's best-ranked entries move to the next-better league on every roll, regardless of score. Zero mea…
	var promote_top = null
	## promote_top from the other end: how many of this tier's worst-ranked entries move to the next-worse league on every rol…
	var demote_bottom = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> LeaderboardLeague:
		var m := LeaderboardLeague.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			m.name = MWModels._str(d["name"])
		if d.has("from"):
			m._present["from"] = true
			var v = d["from"]
			m.from = null if v == null else MWModels._int(v)
		if d.has("promote_top"):
			m._present["promote_top"] = true
			var v = d["promote_top"]
			m.promote_top = null if v == null else MWModels._int(v)
		if d.has("demote_bottom"):
			m._present["demote_bottom"] = true
			var v = d["demote_bottom"]
			m.demote_bottom = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[LeaderboardLeague]:
		var out: Array[LeaderboardLeague] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("from"):
			d["from"] = from
		if _present.has("promote_top"):
			d["promote_top"] = promote_top
		if _present.has("demote_bottom"):
			d["demote_bottom"] = demote_bottom
		return d


class LeaderboardEntry extends RefCounted:
	var rank: int = 0
	## Whether `rank` is the number or a floor.
	var rank_exact: bool = false
	## uuid as the wire string
	var player_id: String = ""
	## What this player calls themselves, when they have said. Absent when they have not — **render `player_id` then**, rather…
	var display_name = null
	## The key of an image asset in your release — the same name a document carries as `asset:pilot_avatar`. Resolve it the wa…
	var avatar_asset_key = null
	## The stored integer. See `decimals`.
	var score: int = 0
	## Where to put the point when showing `score`.
	var decimals: int = 0
	## The tier this player is ranked in. Empty on a board with no leagues.
	var league = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> LeaderboardEntry:
		var m := LeaderboardEntry.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("rank"):
			m._present["rank"] = true
			m.rank = MWModels._int(d["rank"])
		if d.has("rank_exact"):
			m._present["rank_exact"] = true
			m.rank_exact = MWModels._bool(d["rank_exact"])
		if d.has("player_id"):
			m._present["player_id"] = true
			m.player_id = MWModels._str(d["player_id"])
		if d.has("display_name"):
			m._present["display_name"] = true
			var v = d["display_name"]
			m.display_name = null if v == null else MWModels._str(v)
		if d.has("avatar_asset_key"):
			m._present["avatar_asset_key"] = true
			var v = d["avatar_asset_key"]
			m.avatar_asset_key = null if v == null else MWModels._str(v)
		if d.has("score"):
			m._present["score"] = true
			m.score = MWModels._int(d["score"])
		if d.has("decimals"):
			m._present["decimals"] = true
			m.decimals = MWModels._int(d["decimals"])
		if d.has("league"):
			m._present["league"] = true
			var v = d["league"]
			m.league = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[LeaderboardEntry]:
		var out: Array[LeaderboardEntry] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("rank"):
			d["rank"] = rank
		if _present.has("rank_exact"):
			d["rank_exact"] = rank_exact
		if _present.has("player_id"):
			d["player_id"] = player_id
		if _present.has("display_name"):
			d["display_name"] = display_name
		if _present.has("avatar_asset_key"):
			d["avatar_asset_key"] = avatar_asset_key
		if _present.has("score"):
			d["score"] = score
		if _present.has("decimals"):
			d["decimals"] = decimals
		if _present.has("league"):
			d["league"] = league
		return d


class ErrorEnvelope extends RefCounted:
	var error: ErrorEnvelopeError
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ErrorEnvelope:
		var m := ErrorEnvelope.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("error"):
			m._present["error"] = true
			m.error = ErrorEnvelopeError.from_dict(d["error"])
		return m

	static func from_array(a: Variant) -> Array[ErrorEnvelope]:
		var out: Array[ErrorEnvelope] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("error"):
			d["error"] = MWModels._ser(error)
		return d


class ErrorEnvelopeError extends RefCounted:
	## Stable and machine-readable. Branch on this. New codes are added without a version change, so treat an unknown code by…
	var code: String = ""
	var message: String = ""
	## What to do about it.
	var hint = null
	var docs_url = null
	## Paste into the console to land on this exact request.
	var request_id = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ErrorEnvelopeError:
		var m := ErrorEnvelopeError.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("code"):
			m._present["code"] = true
			m.code = MWModels._str(d["code"])
		if d.has("message"):
			m._present["message"] = true
			m.message = MWModels._str(d["message"])
		if d.has("hint"):
			m._present["hint"] = true
			var v = d["hint"]
			m.hint = null if v == null else MWModels._str(v)
		if d.has("docs_url"):
			m._present["docs_url"] = true
			var v = d["docs_url"]
			m.docs_url = null if v == null else MWModels._str(v)
		if d.has("request_id"):
			m._present["request_id"] = true
			var v = d["request_id"]
			m.request_id = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[ErrorEnvelopeError]:
		var out: Array[ErrorEnvelopeError] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("code"):
			d["code"] = code
		if _present.has("message"):
			d["message"] = message
		if _present.has("hint"):
			d["hint"] = hint
		if _present.has("docs_url"):
			d["docs_url"] = docs_url
		if _present.has("request_id"):
			d["request_id"] = request_id
		return d


class TokenRequest extends RefCounted:
	var client_id: String = ""
	var client_secret: String = ""
	## Which sign-in provider issued the credential — `guest`, `google`, `apple`, `email`, or whatever else this deployment of…
	var provider: String = ""
	## What the provider issued: the id_token from Google, the identityToken from Apple, the six-digit code for email. Not nee…
	var credential = null
	## Who the credential is for, when the credential does not say. The email address for `email`; the device id for `guest`.…
	var identifier = null
	## The guest device id. Superseded by `identifier`, which does the same job for every provider, and still accepted so buil…
	var device_id = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> TokenRequest:
		var m := TokenRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("client_id"):
			m._present["client_id"] = true
			m.client_id = MWModels._str(d["client_id"])
		if d.has("client_secret"):
			m._present["client_secret"] = true
			m.client_secret = MWModels._str(d["client_secret"])
		if d.has("provider"):
			m._present["provider"] = true
			m.provider = MWModels._str(d["provider"])
		if d.has("credential"):
			m._present["credential"] = true
			var v = d["credential"]
			m.credential = null if v == null else MWModels._str(v)
		if d.has("identifier"):
			m._present["identifier"] = true
			var v = d["identifier"]
			m.identifier = null if v == null else MWModels._str(v)
		if d.has("device_id"):
			m._present["device_id"] = true
			var v = d["device_id"]
			m.device_id = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[TokenRequest]:
		var out: Array[TokenRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("client_id"):
			d["client_id"] = client_id
		if _present.has("client_secret"):
			d["client_secret"] = client_secret
		if _present.has("provider"):
			d["provider"] = provider
		if _present.has("credential"):
			d["credential"] = credential
		if _present.has("identifier"):
			d["identifier"] = identifier
		if _present.has("device_id"):
			d["device_id"] = device_id
		return d


class SignInProvider extends RefCounted:
	## Send this back as `provider` on the token request.
	var provider: String = ""
	## True for `guest`. An anonymous sign-in identifies the install rather than the person, so it cannot be recovered on a ne…
	var anonymous: bool = false
	## The provider's own client ids for this environment, to hand to the provider's SDK when asking it for a credential.
	var audiences = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> SignInProvider:
		var m := SignInProvider.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("provider"):
			m._present["provider"] = true
			m.provider = MWModels._str(d["provider"])
		if d.has("anonymous"):
			m._present["anonymous"] = true
			m.anonymous = MWModels._bool(d["anonymous"])
		if d.has("audiences"):
			m._present["audiences"] = true
			var v = d["audiences"]
			m.audiences = null if v == null else MWModels._arr(v, func(it): return MWModels._str(it))
		return m

	static func from_array(a: Variant) -> Array[SignInProvider]:
		var out: Array[SignInProvider] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("provider"):
			d["provider"] = provider
		if _present.has("anonymous"):
			d["anonymous"] = anonymous
		if _present.has("audiences"):
			d["audiences"] = MWModels._ser(audiences)
		return d


class TokenResponse extends RefCounted:
	var access_token: String = ""
	var refresh_token = null
	## one of "Bearer"; unknown values are kept
	var token_type: String = ""
	var expires_in: int = 0
	## uuid as the wire string
	var player_id = null
	## The environment this token was minted for. An identifier, not a secret. (uuid as the wire string)
	var environment_id = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> TokenResponse:
		var m := TokenResponse.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("access_token"):
			m._present["access_token"] = true
			m.access_token = MWModels._str(d["access_token"])
		if d.has("refresh_token"):
			m._present["refresh_token"] = true
			var v = d["refresh_token"]
			m.refresh_token = null if v == null else MWModels._str(v)
		if d.has("token_type"):
			m._present["token_type"] = true
			m.token_type = MWModels._str(d["token_type"])
		if d.has("expires_in"):
			m._present["expires_in"] = true
			m.expires_in = MWModels._int(d["expires_in"])
		if d.has("player_id"):
			m._present["player_id"] = true
			var v = d["player_id"]
			m.player_id = null if v == null else MWModels._str(v)
		if d.has("environment_id"):
			m._present["environment_id"] = true
			var v = d["environment_id"]
			m.environment_id = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[TokenResponse]:
		var out: Array[TokenResponse] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("access_token"):
			d["access_token"] = access_token
		if _present.has("refresh_token"):
			d["refresh_token"] = refresh_token
		if _present.has("token_type"):
			d["token_type"] = token_type
		if _present.has("expires_in"):
			d["expires_in"] = expires_in
		if _present.has("player_id"):
			d["player_id"] = player_id
		if _present.has("environment_id"):
			d["environment_id"] = environment_id
		return d


class InstallChallengeRequest extends RefCounted:
	## Set exactly one of `client_id` and `install_id`.
	## The environment's public identifier — the same value your build already ships. An identifier, not a credential: enrolme…
	var client_id = null
	## An already-enrolled install, for a refresh challenge. (uuid as the wire string)
	var install_id = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> InstallChallengeRequest:
		var m := InstallChallengeRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("client_id"):
			m._present["client_id"] = true
			var v = d["client_id"]
			m.client_id = null if v == null else MWModels._str(v)
		if d.has("install_id"):
			m._present["install_id"] = true
			var v = d["install_id"]
			m.install_id = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[InstallChallengeRequest]:
		var out: Array[InstallChallengeRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("client_id"):
			d["client_id"] = client_id
		if _present.has("install_id"):
			d["install_id"] = install_id
		return d


class InstallChallenge extends RefCounted:
	## base64url. Sign it as the endpoint you are calling describes, and where the platform supports it hand the same value to…
	var challenge: String = ""
	## A challenge issued for one purpose is refused for the other. They sign different strings. (one of "enrolment", "refresh"; unknown values are kept)
	var purpose: String = ""
	## date-time as the wire string
	var expires_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> InstallChallenge:
		var m := InstallChallenge.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("challenge"):
			m._present["challenge"] = true
			m.challenge = MWModels._str(d["challenge"])
		if d.has("purpose"):
			m._present["purpose"] = true
			m.purpose = MWModels._str(d["purpose"])
		if d.has("expires_at"):
			m._present["expires_at"] = true
			m.expires_at = MWModels._str(d["expires_at"])
		return m

	static func from_array(a: Variant) -> Array[InstallChallenge]:
		var out: Array[InstallChallenge] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("challenge"):
			d["challenge"] = challenge
		if _present.has("purpose"):
			d["purpose"] = purpose
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		return d


class EnrolRequest extends RefCounted:
	var client_id: String = ""
	## The challenge this enrolment answers. Good once.
	var challenge: String = ""
	## base64url of the key's SubjectPublicKeyInfo, DER — your platform's standard exported public key. The private half never…
	var public_key: String = ""
	## What the key you are sending actually is, not what you would like us to use. `ES256` is a P-256 key, which is what Andr… (one of "ES256", "EdDSA"; unknown values are kept)
	var algorithm: String = ""
	## base64url of a signature over `mw-install-enrol-v1\n<client_id>\n<challenge>`. ECDSA signatures are accepted as ASN.1 D…
	var signature: String = ""
	var attestation = null
	## The platform the app runs on, for example `android`, `ios` or `editor`. Used for reporting only.
	var platform = null
	var sdk = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EnrolRequest:
		var m := EnrolRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("client_id"):
			m._present["client_id"] = true
			m.client_id = MWModels._str(d["client_id"])
		if d.has("challenge"):
			m._present["challenge"] = true
			m.challenge = MWModels._str(d["challenge"])
		if d.has("public_key"):
			m._present["public_key"] = true
			m.public_key = MWModels._str(d["public_key"])
		if d.has("algorithm"):
			m._present["algorithm"] = true
			m.algorithm = MWModels._str(d["algorithm"])
		if d.has("signature"):
			m._present["signature"] = true
			m.signature = MWModels._str(d["signature"])
		if d.has("attestation"):
			m._present["attestation"] = true
			var v = d["attestation"]
			m.attestation = null if v == null else AttestationSubmission.from_dict(v)
		if d.has("platform"):
			m._present["platform"] = true
			var v = d["platform"]
			m.platform = null if v == null else MWModels._str(v)
		if d.has("sdk"):
			m._present["sdk"] = true
			var v = d["sdk"]
			m.sdk = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[EnrolRequest]:
		var out: Array[EnrolRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("client_id"):
			d["client_id"] = client_id
		if _present.has("challenge"):
			d["challenge"] = challenge
		if _present.has("public_key"):
			d["public_key"] = public_key
		if _present.has("algorithm"):
			d["algorithm"] = algorithm
		if _present.has("signature"):
			d["signature"] = signature
		if _present.has("attestation"):
			d["attestation"] = MWModels._ser(attestation)
		if _present.has("platform"):
			d["platform"] = platform
		if _present.has("sdk"):
			d["sdk"] = sdk
		return d


class AttestationSubmission extends RefCounted:
	## Evidence for one provider to check. Optional throughout.
	## Which adapter understands `evidence`. It names the format you produced; it is not a claim about the result, which the a…
	var provider: String = ""
	## base64url of the provider's own payload, exactly as the platform emitted it. For `hardware_key_only` that is the key-at…
	var evidence: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> AttestationSubmission:
		var m := AttestationSubmission.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("provider"):
			m._present["provider"] = true
			m.provider = MWModels._str(d["provider"])
		if d.has("evidence"):
			m._present["evidence"] = true
			m.evidence = MWModels._str(d["evidence"])
		return m

	static func from_array(a: Variant) -> Array[AttestationSubmission]:
		var out: Array[AttestationSubmission] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("provider"):
			d["provider"] = provider
		if _present.has("evidence"):
			d["evidence"] = evidence
		return d


class Assurance extends RefCounted:
	## What the platform proved about this install, recorded when we checked it ourselves. Returned here for your information; it is never accepted from a client, because an assurance a client asserted abou…
	## Which adapter checked this, or `none` if nothing was submitted.
	var provider: String = ""
	## The private key was proved to live in hardware the app cannot read. Not that the app using it is unmodified — the keyst…
	var hardware_key: bool = false
	## The platform recognised the calling app. `false` means "not proved", never "proved false": most verifiers never look at…
	var app_genuine: bool = false
	## What the platform said about the device, in the platform's own words. A report, not a verdict.
	var device_state: String = ""
	## date-time as the wire string
	var checked_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Assurance:
		var m := Assurance.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("provider"):
			m._present["provider"] = true
			m.provider = MWModels._str(d["provider"])
		if d.has("hardware_key"):
			m._present["hardware_key"] = true
			m.hardware_key = MWModels._bool(d["hardware_key"])
		if d.has("app_genuine"):
			m._present["app_genuine"] = true
			m.app_genuine = MWModels._bool(d["app_genuine"])
		if d.has("device_state"):
			m._present["device_state"] = true
			m.device_state = MWModels._str(d["device_state"])
		if d.has("checked_at"):
			m._present["checked_at"] = true
			var v = d["checked_at"]
			m.checked_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[Assurance]:
		var out: Array[Assurance] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("provider"):
			d["provider"] = provider
		if _present.has("hardware_key"):
			d["hardware_key"] = hardware_key
		if _present.has("app_genuine"):
			d["app_genuine"] = app_genuine
		if _present.has("device_state"):
			d["device_state"] = device_state
		if _present.has("checked_at"):
			d["checked_at"] = checked_at
		return d


class InstallSession extends RefCounted:
	## uuid as the wire string
	var install_id: String = ""
	## base64url SHA-256 of the public key. Derived rather than assigned, so you can compute the same value without asking us.
	var key_id: String = ""
	var assurance: Assurance
	var access_token: String = ""
	## one of "Bearer"; unknown values are kept
	var token_type: String = ""
	## Minutes, not hours. Refresh on a loop by signing a fresh challenge. There is no refresh token: the device key is the re…
	var expires_in: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> InstallSession:
		var m := InstallSession.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("install_id"):
			m._present["install_id"] = true
			m.install_id = MWModels._str(d["install_id"])
		if d.has("key_id"):
			m._present["key_id"] = true
			m.key_id = MWModels._str(d["key_id"])
		if d.has("assurance"):
			m._present["assurance"] = true
			m.assurance = Assurance.from_dict(d["assurance"])
		if d.has("access_token"):
			m._present["access_token"] = true
			m.access_token = MWModels._str(d["access_token"])
		if d.has("token_type"):
			m._present["token_type"] = true
			m.token_type = MWModels._str(d["token_type"])
		if d.has("expires_in"):
			m._present["expires_in"] = true
			m.expires_in = MWModels._int(d["expires_in"])
		return m

	static func from_array(a: Variant) -> Array[InstallSession]:
		var out: Array[InstallSession] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("install_id"):
			d["install_id"] = install_id
		if _present.has("key_id"):
			d["key_id"] = key_id
		if _present.has("assurance"):
			d["assurance"] = MWModels._ser(assurance)
		if _present.has("access_token"):
			d["access_token"] = access_token
		if _present.has("token_type"):
			d["token_type"] = token_type
		if _present.has("expires_in"):
			d["expires_in"] = expires_in
		return d


class InstallRefreshRequest extends RefCounted:
	## uuid as the wire string
	var install_id: String = ""
	var challenge: String = ""
	## base64url of a signature over `mw-install-token-v1\n<install_id>\n<challenge>`.
	var signature: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> InstallRefreshRequest:
		var m := InstallRefreshRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("install_id"):
			m._present["install_id"] = true
			m.install_id = MWModels._str(d["install_id"])
		if d.has("challenge"):
			m._present["challenge"] = true
			m.challenge = MWModels._str(d["challenge"])
		if d.has("signature"):
			m._present["signature"] = true
			m.signature = MWModels._str(d["signature"])
		return m

	static func from_array(a: Variant) -> Array[InstallRefreshRequest]:
		var out: Array[InstallRefreshRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("install_id"):
			d["install_id"] = install_id
		if _present.has("challenge"):
			d["challenge"] = challenge
		if _present.has("signature"):
			d["signature"] = signature
		return d


class EventSignature extends RefCounted:
	## An optional signature from an enrolled install over this event, made when the event happened rather than when it was sent. That distinction is what makes an offline queue keep its meaning: the bindin…
	## Naming an install you cannot sign for produces a recorded failure rather than an accepted event, so this field carries… (uuid as the wire string)
	var install_id: String = ""
	## Your own counter for this install, incrementing by one per event. It makes gaps, duplicates and reordering visible — an…
	var sequence: int = 0
	## base64url of a signature over
	var signature: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EventSignature:
		var m := EventSignature.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("install_id"):
			m._present["install_id"] = true
			m.install_id = MWModels._str(d["install_id"])
		if d.has("sequence"):
			m._present["sequence"] = true
			m.sequence = MWModels._int(d["sequence"])
		if d.has("signature"):
			m._present["signature"] = true
			m.signature = MWModels._str(d["signature"])
		return m

	static func from_array(a: Variant) -> Array[EventSignature]:
		var out: Array[EventSignature] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("install_id"):
			d["install_id"] = install_id
		if _present.has("sequence"):
			d["sequence"] = sequence
		if _present.has("signature"):
			d["signature"] = signature
		return d


class Player extends RefCounted:
	## uuid as the wire string
	var id: String = ""
	var provider: String = ""
	var status: String = ""
	## date-time as the wire string
	var created_at = null
	## What this player calls themselves, or null if they have never said. Null is the ordinary state of a player who just sig…
	var profile = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Player:
		var m := Player.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("id"):
			m._present["id"] = true
			m.id = MWModels._str(d["id"])
		if d.has("provider"):
			m._present["provider"] = true
			m.provider = MWModels._str(d["provider"])
		if d.has("status"):
			m._present["status"] = true
			m.status = MWModels._str(d["status"])
		if d.has("created_at"):
			m._present["created_at"] = true
			var v = d["created_at"]
			m.created_at = null if v == null else MWModels._str(v)
		if d.has("profile"):
			m._present["profile"] = true
			var v = d["profile"]
			m.profile = null if v == null else PlayerProfile.from_dict(v)
		return m

	static func from_array(a: Variant) -> Array[Player]:
		var out: Array[Player] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("id"):
			d["id"] = id
		if _present.has("provider"):
			d["provider"] = provider
		if _present.has("status"):
			d["status"] = status
		if _present.has("created_at"):
			d["created_at"] = created_at
		if _present.has("profile"):
			d["profile"] = MWModels._ser(profile)
		return d


class PlayerProfile extends RefCounted:
	## At most 32 characters, and not unique — two players may be called the same thing. `id` is what tells them apart.
	var display_name: String = ""
	## The key of an image asset in your release, resolved the way any other asset is. Absent when there is none.
	var avatar_asset_key = null
	## True when this name came from the network pool rather than from this environment — a name the player set elsewhere, sho…
	var pooled: bool = false
	## date-time as the wire string
	var updated_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> PlayerProfile:
		var m := PlayerProfile.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("display_name"):
			m._present["display_name"] = true
			m.display_name = MWModels._str(d["display_name"])
		if d.has("avatar_asset_key"):
			m._present["avatar_asset_key"] = true
			var v = d["avatar_asset_key"]
			m.avatar_asset_key = null if v == null else MWModels._str(v)
		if d.has("pooled"):
			m._present["pooled"] = true
			m.pooled = MWModels._bool(d["pooled"])
		if d.has("updated_at"):
			m._present["updated_at"] = true
			var v = d["updated_at"]
			m.updated_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[PlayerProfile]:
		var out: Array[PlayerProfile] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("display_name"):
			d["display_name"] = display_name
		if _present.has("avatar_asset_key"):
			d["avatar_asset_key"] = avatar_asset_key
		if _present.has("pooled"):
			d["pooled"] = pooled
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		return d


class FirebaseToken extends RefCounted:
	## A Firebase custom token, for `signInWithCustomToken`.
	var token: String = ""
	## Seconds until the token can no longer be redeemed.
	var expires_in: int = 0
	## The Firebase user id the token signs in — this player's id.
	var uid: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> FirebaseToken:
		var m := FirebaseToken.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("token"):
			m._present["token"] = true
			m.token = MWModels._str(d["token"])
		if d.has("expires_in"):
			m._present["expires_in"] = true
			m.expires_in = MWModels._int(d["expires_in"])
		if d.has("uid"):
			m._present["uid"] = true
			m.uid = MWModels._str(d["uid"])
		return m

	static func from_array(a: Variant) -> Array[FirebaseToken]:
		var out: Array[FirebaseToken] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("token"):
			d["token"] = token
		if _present.has("expires_in"):
			d["expires_in"] = expires_in
		if _present.has("uid"):
			d["uid"] = uid
		return d


class PlayerProfileWrite extends RefCounted:
	## Trimmed of surrounding blanks before it is stored, so " Ada " and "Ada" are the same player on the same board. Control…
	var display_name: String = ""
	## The key of an image asset in your release — `pilot_avatar`, not `asset:pilot_avatar` and not a URL. Send an empty strin…
	var avatar_asset_key = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> PlayerProfileWrite:
		var m := PlayerProfileWrite.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("display_name"):
			m._present["display_name"] = true
			m.display_name = MWModels._str(d["display_name"])
		if d.has("avatar_asset_key"):
			m._present["avatar_asset_key"] = true
			var v = d["avatar_asset_key"]
			m.avatar_asset_key = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[PlayerProfileWrite]:
		var out: Array[PlayerProfileWrite] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("display_name"):
			d["display_name"] = display_name
		if _present.has("avatar_asset_key"):
			d["avatar_asset_key"] = avatar_asset_key
		return d


class Consent extends RefCounted:
	## A slug naming what this is about — `analytics` is the one this platform's own code checks today; your own ("marketing",…
	var purpose: String = ""
	var granted: bool = false
	## The privacy policy or consent copy this decision was made under, as you name it. Empty when you did not send one.
	var policy_version = null
	## date-time as the wire string
	var updated_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Consent:
		var m := Consent.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("purpose"):
			m._present["purpose"] = true
			m.purpose = MWModels._str(d["purpose"])
		if d.has("granted"):
			m._present["granted"] = true
			m.granted = MWModels._bool(d["granted"])
		if d.has("policy_version"):
			m._present["policy_version"] = true
			var v = d["policy_version"]
			m.policy_version = null if v == null else MWModels._str(v)
		if d.has("updated_at"):
			m._present["updated_at"] = true
			var v = d["updated_at"]
			m.updated_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[Consent]:
		var out: Array[Consent] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("purpose"):
			d["purpose"] = purpose
		if _present.has("granted"):
			d["granted"] = granted
		if _present.has("policy_version"):
			d["policy_version"] = policy_version
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		return d


class ConsentWrite extends RefCounted:
	var granted: bool = false
	var policy_version = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ConsentWrite:
		var m := ConsentWrite.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("granted"):
			m._present["granted"] = true
			m.granted = MWModels._bool(d["granted"])
		if d.has("policy_version"):
			m._present["policy_version"] = true
			var v = d["policy_version"]
			m.policy_version = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[ConsentWrite]:
		var out: Array[ConsentWrite] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("granted"):
			d["granted"] = granted
		if _present.has("policy_version"):
			d["policy_version"] = policy_version
		return d


class Currency extends RefCounted:
	var key: String = ""
	var name: String = ""
	var symbol = null
	var decimals = null
	var initial_balance = null
	var max_balance = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Currency:
		var m := Currency.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			m.name = MWModels._str(d["name"])
		if d.has("symbol"):
			m._present["symbol"] = true
			var v = d["symbol"]
			m.symbol = null if v == null else MWModels._str(v)
		if d.has("decimals"):
			m._present["decimals"] = true
			var v = d["decimals"]
			m.decimals = null if v == null else MWModels._int(v)
		if d.has("initial_balance"):
			m._present["initial_balance"] = true
			var v = d["initial_balance"]
			m.initial_balance = null if v == null else MWModels._int(v)
		if d.has("max_balance"):
			m._present["max_balance"] = true
			var v = d["max_balance"]
			m.max_balance = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[Currency]:
		var out: Array[Currency] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("symbol"):
			d["symbol"] = symbol
		if _present.has("decimals"):
			d["decimals"] = decimals
		if _present.has("initial_balance"):
			d["initial_balance"] = initial_balance
		if _present.has("max_balance"):
			d["max_balance"] = max_balance
		return d


class Balance extends RefCounted:
	var currency_key: String = ""
	var balance: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Balance:
		var m := Balance.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("balance"):
			m._present["balance"] = true
			m.balance = MWModels._int(d["balance"])
		return m

	static func from_array(a: Variant) -> Array[Balance]:
		var out: Array[Balance] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("balance"):
			d["balance"] = balance
		return d


class LedgerEntry extends RefCounted:
	## uuid as the wire string
	var id: String = ""
	var currency_key: String = ""
	var delta: int = 0
	var requested_amount = null
	var balance_after: int = 0
	var reason: String = ""
	var source = null
	var note = null
	var idempotency_key = null
	var request_id = null
	## date-time as the wire string
	var created_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> LedgerEntry:
		var m := LedgerEntry.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("id"):
			m._present["id"] = true
			m.id = MWModels._str(d["id"])
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("delta"):
			m._present["delta"] = true
			m.delta = MWModels._int(d["delta"])
		if d.has("requested_amount"):
			m._present["requested_amount"] = true
			var v = d["requested_amount"]
			m.requested_amount = null if v == null else MWModels._int(v)
		if d.has("balance_after"):
			m._present["balance_after"] = true
			m.balance_after = MWModels._int(d["balance_after"])
		if d.has("reason"):
			m._present["reason"] = true
			m.reason = MWModels._str(d["reason"])
		if d.has("source"):
			m._present["source"] = true
			var v = d["source"]
			m.source = null if v == null else MWModels._str(v)
		if d.has("note"):
			m._present["note"] = true
			var v = d["note"]
			m.note = null if v == null else MWModels._str(v)
		if d.has("idempotency_key"):
			m._present["idempotency_key"] = true
			var v = d["idempotency_key"]
			m.idempotency_key = null if v == null else MWModels._str(v)
		if d.has("request_id"):
			m._present["request_id"] = true
			var v = d["request_id"]
			m.request_id = null if v == null else MWModels._str(v)
		if d.has("created_at"):
			m._present["created_at"] = true
			m.created_at = MWModels._str(d["created_at"])
		return m

	static func from_array(a: Variant) -> Array[LedgerEntry]:
		var out: Array[LedgerEntry] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("id"):
			d["id"] = id
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("delta"):
			d["delta"] = delta
		if _present.has("requested_amount"):
			d["requested_amount"] = requested_amount
		if _present.has("balance_after"):
			d["balance_after"] = balance_after
		if _present.has("reason"):
			d["reason"] = reason
		if _present.has("source"):
			d["source"] = source
		if _present.has("note"):
			d["note"] = note
		if _present.has("idempotency_key"):
			d["idempotency_key"] = idempotency_key
		if _present.has("request_id"):
			d["request_id"] = request_id
		if _present.has("created_at"):
			d["created_at"] = created_at
		return d


class ItemHolding extends RefCounted:
	var item_key: String = ""
	var quantity: int = 0
	var stackable: bool = false
	## When the next of these runs out. Absent when none of them do. The soonest rather than the latest, because it is the nex… (date-time as the wire string)
	var expires_at = null
	## The single copies, oldest first. Absent for something that stacks, which is one row and a number. The copy at the top i…
	var instances = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ItemHolding:
		var m := ItemHolding.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("item_key"):
			m._present["item_key"] = true
			m.item_key = MWModels._str(d["item_key"])
		if d.has("quantity"):
			m._present["quantity"] = true
			m.quantity = MWModels._int(d["quantity"])
		if d.has("stackable"):
			m._present["stackable"] = true
			m.stackable = MWModels._bool(d["stackable"])
		if d.has("expires_at"):
			m._present["expires_at"] = true
			var v = d["expires_at"]
			m.expires_at = null if v == null else MWModels._str(v)
		if d.has("instances"):
			m._present["instances"] = true
			var v = d["instances"]
			m.instances = null if v == null else MWModels._arr(v, func(it): return ItemInstance.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[ItemHolding]:
		var out: Array[ItemHolding] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("item_key"):
			d["item_key"] = item_key
		if _present.has("quantity"):
			d["quantity"] = quantity
		if _present.has("stackable"):
			d["stackable"] = stackable
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		if _present.has("instances"):
			d["instances"] = MWModels._ser(instances)
		return d


class ItemInstance extends RefCounted:
	## uuid as the wire string
	var instance_id: String = ""
	var item_key: String = ""
	## When this copy runs out. Absent for one that is kept until it is used. (date-time as the wire string)
	var expires_at = null
	## The slot this copy is in, or absent when it is held and not in use.
	var equipped_slot = null
	## Uses left on this copy. Absent for an item that does not track uses — a game cannot draw "3 of 5 uses left" without bei…
	var charges_remaining = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ItemInstance:
		var m := ItemInstance.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("instance_id"):
			m._present["instance_id"] = true
			m.instance_id = MWModels._str(d["instance_id"])
		if d.has("item_key"):
			m._present["item_key"] = true
			m.item_key = MWModels._str(d["item_key"])
		if d.has("expires_at"):
			m._present["expires_at"] = true
			var v = d["expires_at"]
			m.expires_at = null if v == null else MWModels._str(v)
		if d.has("equipped_slot"):
			m._present["equipped_slot"] = true
			var v = d["equipped_slot"]
			m.equipped_slot = null if v == null else MWModels._str(v)
		if d.has("charges_remaining"):
			m._present["charges_remaining"] = true
			var v = d["charges_remaining"]
			m.charges_remaining = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[ItemInstance]:
		var out: Array[ItemInstance] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("instance_id"):
			d["instance_id"] = instance_id
		if _present.has("item_key"):
			d["item_key"] = item_key
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		if _present.has("equipped_slot"):
			d["equipped_slot"] = equipped_slot
		if _present.has("charges_remaining"):
			d["charges_remaining"] = charges_remaining
		return d


class ItemMovement extends RefCounted:
	## uuid as the wire string
	var id: String = ""
	var item_key: String = ""
	## Signed. Positive was given, negative was taken away.
	var delta: int = 0
	## What was asked for, present only when the item's ceiling changed the outcome. The movement says what happened; this say…
	var requested_quantity = null
	var held_after: int = 0
	var reason: String = ""
	var source = null
	var note = null
	## date-time as the wire string
	var created_at: String = ""
	## This id had already been applied, so nothing changed on this call.
	var replayed: bool = false
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ItemMovement:
		var m := ItemMovement.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("id"):
			m._present["id"] = true
			m.id = MWModels._str(d["id"])
		if d.has("item_key"):
			m._present["item_key"] = true
			m.item_key = MWModels._str(d["item_key"])
		if d.has("delta"):
			m._present["delta"] = true
			m.delta = MWModels._int(d["delta"])
		if d.has("requested_quantity"):
			m._present["requested_quantity"] = true
			var v = d["requested_quantity"]
			m.requested_quantity = null if v == null else MWModels._int(v)
		if d.has("held_after"):
			m._present["held_after"] = true
			m.held_after = MWModels._int(d["held_after"])
		if d.has("reason"):
			m._present["reason"] = true
			m.reason = MWModels._str(d["reason"])
		if d.has("source"):
			m._present["source"] = true
			var v = d["source"]
			m.source = null if v == null else MWModels._str(v)
		if d.has("note"):
			m._present["note"] = true
			var v = d["note"]
			m.note = null if v == null else MWModels._str(v)
		if d.has("created_at"):
			m._present["created_at"] = true
			m.created_at = MWModels._str(d["created_at"])
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		return m

	static func from_array(a: Variant) -> Array[ItemMovement]:
		var out: Array[ItemMovement] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("id"):
			d["id"] = id
		if _present.has("item_key"):
			d["item_key"] = item_key
		if _present.has("delta"):
			d["delta"] = delta
		if _present.has("requested_quantity"):
			d["requested_quantity"] = requested_quantity
		if _present.has("held_after"):
			d["held_after"] = held_after
		if _present.has("reason"):
			d["reason"] = reason
		if _present.has("source"):
			d["source"] = source
		if _present.has("note"):
			d["note"] = note
		if _present.has("created_at"):
			d["created_at"] = created_at
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class ConsumeRequest extends RefCounted:
	## Your own id for this one use. Generate it before you send and reuse it on every retry — it is what stops a potion being…
	var consume_id: String = ""
	## How many to use up. One if you leave it out.
	var quantity = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ConsumeRequest:
		var m := ConsumeRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("consume_id"):
			m._present["consume_id"] = true
			m.consume_id = MWModels._str(d["consume_id"])
		if d.has("quantity"):
			m._present["quantity"] = true
			var v = d["quantity"]
			m.quantity = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[ConsumeRequest]:
		var out: Array[ConsumeRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("consume_id"):
			d["consume_id"] = consume_id
		if _present.has("quantity"):
			d["quantity"] = quantity
		return d


class UseChargeRequest extends RefCounted:
	## Your own id for this one use. Generate it before you send and reuse it on every retry — it is what stops a wand's last…
	var use_id: String = ""
	## How many charges to spend. One if you leave it out.
	var quantity = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> UseChargeRequest:
		var m := UseChargeRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("use_id"):
			m._present["use_id"] = true
			m.use_id = MWModels._str(d["use_id"])
		if d.has("quantity"):
			m._present["quantity"] = true
			var v = d["quantity"]
			m.quantity = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[UseChargeRequest]:
		var out: Array[UseChargeRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("use_id"):
			d["use_id"] = use_id
		if _present.has("quantity"):
			d["quantity"] = quantity
		return d


class EventRequest extends RefCounted:
	## Your own id for this event. Generate it before sending and reuse it on every retry — it is what stops a reward being pa…
	var event_id: String = ""
	## What happened, as a dotted name — `session.completed`, `ad.watched`. Declare it to make it available to rules.
	var type: String = ""
	## When it happened on the device. Carried through to analytics, and **ignored by rules** unless your server sent the even… (date-time as the wire string)
	var occurred_at = null
	## Who it is about. Only a server credential holding `event:attest` may set this; otherwise the event is about the token's… (uuid as the wire string)
	var player_id = null
	## The event's own fields — a score, an ad unit, a level.
	var data = null
	## The stage this event puts the player in, per mechanic — `{"wordle_of_the_hour": "solved"}`. Omit it and the event is an…
	var stage = null
	var signature = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EventRequest:
		var m := EventRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("event_id"):
			m._present["event_id"] = true
			m.event_id = MWModels._str(d["event_id"])
		if d.has("type"):
			m._present["type"] = true
			m.type = MWModels._str(d["type"])
		if d.has("occurred_at"):
			m._present["occurred_at"] = true
			var v = d["occurred_at"]
			m.occurred_at = null if v == null else MWModels._str(v)
		if d.has("player_id"):
			m._present["player_id"] = true
			var v = d["player_id"]
			m.player_id = null if v == null else MWModels._str(v)
		if d.has("data"):
			m._present["data"] = true
			var v = d["data"]
			m.data = null if v == null else MWModels._dict(v)
		if d.has("stage"):
			m._present["stage"] = true
			var v = d["stage"]
			m.stage = null if v == null else MWModels._map(v, func(it): return MWModels._str(it))
		if d.has("signature"):
			m._present["signature"] = true
			var v = d["signature"]
			m.signature = null if v == null else EventSignature.from_dict(v)
		return m

	static func from_array(a: Variant) -> Array[EventRequest]:
		var out: Array[EventRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("event_id"):
			d["event_id"] = event_id
		if _present.has("type"):
			d["type"] = type
		if _present.has("occurred_at"):
			d["occurred_at"] = occurred_at
		if _present.has("player_id"):
			d["player_id"] = player_id
		if _present.has("data"):
			d["data"] = MWModels._ser(data)
		if _present.has("stage"):
			d["stage"] = MWModels._ser(stage)
		if _present.has("signature"):
			d["signature"] = MWModels._ser(signature)
		return d


class EventAccepted extends RefCounted:
	var event_id: String = ""
	## When the platform received it. This is what rules evaluate against. (date-time as the wire string)
	var received_at: String = ""
	## `reported` means the game said so and the platform caps what it will pay out on it. `confirmed` means your own server v… (one of "reported", "confirmed"; unknown values are kept)
	var trust: String = ""
	## What actually moved. Empty when nothing did.
	var effects: Array = []
	## Rules that matched this event and declined to pay, each with why. Only rules marked synchronous appear, as with `effect…
	var refused: Array = []
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EventAccepted:
		var m := EventAccepted.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("event_id"):
			m._present["event_id"] = true
			m.event_id = MWModels._str(d["event_id"])
		if d.has("received_at"):
			m._present["received_at"] = true
			m.received_at = MWModels._str(d["received_at"])
		if d.has("trust"):
			m._present["trust"] = true
			m.trust = MWModels._str(d["trust"])
		if d.has("effects"):
			m._present["effects"] = true
			m.effects = MWModels._arr(d["effects"], func(it): return EventEffect.from_dict(it))
		if d.has("refused"):
			m._present["refused"] = true
			m.refused = MWModels._arr(d["refused"], func(it): return EventRefusal.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[EventAccepted]:
		var out: Array[EventAccepted] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("event_id"):
			d["event_id"] = event_id
		if _present.has("received_at"):
			d["received_at"] = received_at
		if _present.has("trust"):
			d["trust"] = trust
		if _present.has("effects"):
			d["effects"] = MWModels._ser(effects)
		if _present.has("refused"):
			d["refused"] = MWModels._ser(refused)
		return d


class EventRefusal extends RefCounted:
	## A rule that matched an event and was not applied. Rules that run after the response (not marked synchronous) are not listed, and neither is a failure on our side: that is a trace and a log line, not…
	## The rule's key.
	var rule: String = ""
	## Why. Today one of: reward_limit_reached, balance_at_maximum, balance_too_low, does_not_hold_enough, currency_not_live,…
	var reason: String = ""
	## Present on `reward_limit_reached`: when the limit reopens, which is the end of the rule's period on the project's game… (date-time as the wire string)
	var reset_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EventRefusal:
		var m := EventRefusal.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("rule"):
			m._present["rule"] = true
			m.rule = MWModels._str(d["rule"])
		if d.has("reason"):
			m._present["reason"] = true
			m.reason = MWModels._str(d["reason"])
		if d.has("reset_at"):
			m._present["reset_at"] = true
			var v = d["reset_at"]
			m.reset_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[EventRefusal]:
		var out: Array[EventRefusal] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("rule"):
			d["rule"] = rule
		if _present.has("reason"):
			d["reason"] = reason
		if _present.has("reset_at"):
			d["reset_at"] = reset_at
		return d


class EventEffect extends RefCounted:
	## What one rule did. A rule may move a balance, hand over items, or both in one go — so the currency fields are absent when it moved no balance, and `items` is absent when it moved no items.
	## The rule that paid this out.
	var rule: String = ""
	var currency_key = null
	## What actually changed, after any cap was applied.
	var delta = null
	var balance_after = null
	## What the player now has more or less of.
	var items = null
	## The mechanic this rule moved the player through. Absent when it moved none.
	var mechanic = null
	## The stage they now stand in. Present with `mechanic`, and a rule may move a player without paying anything at all.
	var stage = null
	var stat_key = null
	## The verb the rule used — add, set, max, or min.
	var stat_op = null
	## What the stat holds now, mirroring balance_after.
	var stat_value_after = null
	## How far the rule moved the stat, after the stat's own bounds and any `within` limit: the points analogue of `delta`, wh…
	var stat_delta = null
	## True when this event had already been applied to this rule and nothing moved. The effect is the original's, returned so…
	var replayed = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EventEffect:
		var m := EventEffect.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("rule"):
			m._present["rule"] = true
			m.rule = MWModels._str(d["rule"])
		if d.has("currency_key"):
			m._present["currency_key"] = true
			var v = d["currency_key"]
			m.currency_key = null if v == null else MWModels._str(v)
		if d.has("delta"):
			m._present["delta"] = true
			var v = d["delta"]
			m.delta = null if v == null else MWModels._int(v)
		if d.has("balance_after"):
			m._present["balance_after"] = true
			var v = d["balance_after"]
			m.balance_after = null if v == null else MWModels._int(v)
		if d.has("items"):
			m._present["items"] = true
			var v = d["items"]
			m.items = null if v == null else MWModels._arr(v, func(it): return ItemEffect.from_dict(it))
		if d.has("mechanic"):
			m._present["mechanic"] = true
			var v = d["mechanic"]
			m.mechanic = null if v == null else MWModels._str(v)
		if d.has("stage"):
			m._present["stage"] = true
			var v = d["stage"]
			m.stage = null if v == null else MWModels._str(v)
		if d.has("stat_key"):
			m._present["stat_key"] = true
			var v = d["stat_key"]
			m.stat_key = null if v == null else MWModels._str(v)
		if d.has("stat_op"):
			m._present["stat_op"] = true
			var v = d["stat_op"]
			m.stat_op = null if v == null else MWModels._str(v)
		if d.has("stat_value_after"):
			m._present["stat_value_after"] = true
			var v = d["stat_value_after"]
			m.stat_value_after = null if v == null else MWModels._int(v)
		if d.has("stat_delta"):
			m._present["stat_delta"] = true
			var v = d["stat_delta"]
			m.stat_delta = null if v == null else MWModels._int(v)
		if d.has("replayed"):
			m._present["replayed"] = true
			var v = d["replayed"]
			m.replayed = null if v == null else MWModels._bool(v)
		return m

	static func from_array(a: Variant) -> Array[EventEffect]:
		var out: Array[EventEffect] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("rule"):
			d["rule"] = rule
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("delta"):
			d["delta"] = delta
		if _present.has("balance_after"):
			d["balance_after"] = balance_after
		if _present.has("items"):
			d["items"] = MWModels._ser(items)
		if _present.has("mechanic"):
			d["mechanic"] = mechanic
		if _present.has("stage"):
			d["stage"] = stage
		if _present.has("stat_key"):
			d["stat_key"] = stat_key
		if _present.has("stat_op"):
			d["stat_op"] = stat_op
		if _present.has("stat_value_after"):
			d["stat_value_after"] = stat_value_after
		if _present.has("stat_delta"):
			d["stat_delta"] = stat_delta
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class ItemEffect extends RefCounted:
	var item_key: String = ""
	## Positive was given, negative was taken.
	var delta: int = 0
	## How many the player holds now.
	var held_after: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ItemEffect:
		var m := ItemEffect.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("item_key"):
			m._present["item_key"] = true
			m.item_key = MWModels._str(d["item_key"])
		if d.has("delta"):
			m._present["delta"] = true
			m.delta = MWModels._int(d["delta"])
		if d.has("held_after"):
			m._present["held_after"] = true
			m.held_after = MWModels._int(d["held_after"])
		return m

	static func from_array(a: Variant) -> Array[ItemEffect]:
		var out: Array[ItemEffect] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("item_key"):
			d["item_key"] = item_key
		if _present.has("delta"):
			d["delta"] = delta
		if _present.has("held_after"):
			d["held_after"] = held_after
		return d


class AdIntentRequest extends RefCounted:
	## The placement key, from the ads section of your release — the same name the reward rule is written against.
	var placement: String = ""
	## The network you are about to ask for an ad, if you know. Recorded and never enforced: mediation picks the network at fi…
	var network = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> AdIntentRequest:
		var m := AdIntentRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("placement"):
			m._present["placement"] = true
			m.placement = MWModels._str(d["placement"])
		if d.has("network"):
			m._present["network"] = true
			var v = d["network"]
			m.network = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[AdIntentRequest]:
		var out: Array[AdIntentRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("placement"):
			d["placement"] = placement
		if _present.has("network"):
			d["network"] = network
		return d


class AdIntent extends RefCounted:
	## Put this in the ad SDK's custom-data field. Do not decode it, store it or reuse it — it is meaningless outside our data…
	var nonce: String = ""
	var placement: String = ""
	## The networks allowed to serve this placement, **in the order to try them**. Ask the first for an ad; on a no-fill, walk…
	var networks: Array = []
	## After this the ticket is dead and the reward will not arrive. If your ads routinely take longer to load than the window… (date-time as the wire string)
	var expires_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> AdIntent:
		var m := AdIntent.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("nonce"):
			m._present["nonce"] = true
			m.nonce = MWModels._str(d["nonce"])
		if d.has("placement"):
			m._present["placement"] = true
			m.placement = MWModels._str(d["placement"])
		if d.has("networks"):
			m._present["networks"] = true
			m.networks = MWModels._arr(d["networks"], func(it): return MWModels._str(it))
		if d.has("expires_at"):
			m._present["expires_at"] = true
			m.expires_at = MWModels._str(d["expires_at"])
		return m

	static func from_array(a: Variant) -> Array[AdIntent]:
		var out: Array[AdIntent] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("nonce"):
			d["nonce"] = nonce
		if _present.has("placement"):
			d["placement"] = placement
		if _present.has("networks"):
			d["networks"] = MWModels._ser(networks)
		if _present.has("expires_at"):
			d["expires_at"] = expires_at
		return d


class AdEligibility extends RefCounted:
	## `true` means at least one reward rule behind this placement would still pay something right now. It is not a promise ab…
	var eligible: bool = false
	## `not_configured` means no reward rule is wired to this placement at all — a release problem, not a player one. `capped`… (one of "not_configured", "capped", "eligible"; unknown values are kept)
	var reason: String = ""
	## When the soonest exhausted limit reopens. Absent when eligible, or when nothing matched is capped. (date-time as the wire string)
	var reset_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> AdEligibility:
		var m := AdEligibility.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("eligible"):
			m._present["eligible"] = true
			m.eligible = MWModels._bool(d["eligible"])
		if d.has("reason"):
			m._present["reason"] = true
			m.reason = MWModels._str(d["reason"])
		if d.has("reset_at"):
			m._present["reset_at"] = true
			var v = d["reset_at"]
			m.reset_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[AdEligibility]:
		var out: Array[AdEligibility] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("eligible"):
			d["eligible"] = eligible
		if _present.has("reason"):
			d["reason"] = reason
		if _present.has("reset_at"):
			d["reset_at"] = reset_at
		return d


class EntryCost extends RefCounted:
	## What you pass as `cost` when charging.
	var key: String = ""
	var name = null
	var currency_key: String = ""
	## Always positive. This is what leaves the balance.
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EntryCost:
		var m := EntryCost.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[EntryCost]:
		var out: Array[EntryCost] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class EntryChargeRequest extends RefCounted:
	## Your own handle for this entry. Persist it before you send it: it is what makes the charge safe to retry, and it is wha…
	var entry_id: String = ""
	## The entry cost key, from `/v1/entries/costs`.
	var cost: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EntryChargeRequest:
		var m := EntryChargeRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("entry_id"):
			m._present["entry_id"] = true
			m.entry_id = MWModels._str(d["entry_id"])
		if d.has("cost"):
			m._present["cost"] = true
			m.cost = MWModels._str(d["cost"])
		return m

	static func from_array(a: Variant) -> Array[EntryChargeRequest]:
		var out: Array[EntryChargeRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("entry_id"):
			d["entry_id"] = entry_id
		if _present.has("cost"):
			d["cost"] = cost
		return d


class EntryCharge extends RefCounted:
	var entry_id: String = ""
	var cost: String = ""
	var currency_key: String = ""
	## What was actually taken, at the price it was taken at. A refund returns this number and not whatever the price list say…
	var amount: int = 0
	## date-time as the wire string
	var charged_at: String = ""
	## Null while the entry is still paid for. (date-time as the wire string)
	var refunded_at = null
	## The balance after this call, so you can redraw the coin counter without reading the wallet again.
	var balance_after = null
	## True when this entry had already been charged, or already been refunded, so nothing moved on this call. The rest of the…
	var replayed: bool = false
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> EntryCharge:
		var m := EntryCharge.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("entry_id"):
			m._present["entry_id"] = true
			m.entry_id = MWModels._str(d["entry_id"])
		if d.has("cost"):
			m._present["cost"] = true
			m.cost = MWModels._str(d["cost"])
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		if d.has("charged_at"):
			m._present["charged_at"] = true
			m.charged_at = MWModels._str(d["charged_at"])
		if d.has("refunded_at"):
			m._present["refunded_at"] = true
			var v = d["refunded_at"]
			m.refunded_at = null if v == null else MWModels._str(v)
		if d.has("balance_after"):
			m._present["balance_after"] = true
			var v = d["balance_after"]
			m.balance_after = null if v == null else MWModels._int(v)
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		return m

	static func from_array(a: Variant) -> Array[EntryCharge]:
		var out: Array[EntryCharge] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("entry_id"):
			d["entry_id"] = entry_id
		if _present.has("cost"):
			d["cost"] = cost
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("amount"):
			d["amount"] = amount
		if _present.has("charged_at"):
			d["charged_at"] = charged_at
		if _present.has("refunded_at"):
			d["refunded_at"] = refunded_at
		if _present.has("balance_after"):
			d["balance_after"] = balance_after
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class Wheel extends RefCounted:
	## What you put in the path when you spin it.
	var key: String = ""
	var name = null
	## What one spin costs. Absent when the wheel is free.
	var cost = null
	## How many spins are left in the current period. Null when the wheel has no allowance and only a price.
	var spins_remaining = null
	## When `spins_remaining` goes back up. (date-time as the wire string)
	var period_ends_at = null
	## In the order they sit on the wheel. Draw them in this order and the index you get back on a spin is the one to stop on.
	var segments: Array = []
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Wheel:
		var m := Wheel.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("cost"):
			m._present["cost"] = true
			var v = d["cost"]
			m.cost = null if v == null else WheelCost.from_dict(v)
		if d.has("spins_remaining"):
			m._present["spins_remaining"] = true
			var v = d["spins_remaining"]
			m.spins_remaining = null if v == null else MWModels._int(v)
		if d.has("period_ends_at"):
			m._present["period_ends_at"] = true
			var v = d["period_ends_at"]
			m.period_ends_at = null if v == null else MWModels._str(v)
		if d.has("segments"):
			m._present["segments"] = true
			m.segments = MWModels._arr(d["segments"], func(it): return WheelSegment.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[Wheel]:
		var out: Array[Wheel] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("cost"):
			d["cost"] = MWModels._ser(cost)
		if _present.has("spins_remaining"):
			d["spins_remaining"] = spins_remaining
		if _present.has("period_ends_at"):
			d["period_ends_at"] = period_ends_at
		if _present.has("segments"):
			d["segments"] = MWModels._ser(segments)
		return d


class WheelCost extends RefCounted:
	var currency_key: String = ""
	## Always positive. This is what leaves the balance.
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> WheelCost:
		var m := WheelCost.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[WheelCost]:
		var out: Array[WheelCost] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class WheelSegment extends RefCounted:
	var key: String = ""
	## What to write on the segment.
	var label = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> WheelSegment:
		var m := WheelSegment.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("label"):
			m._present["label"] = true
			var v = d["label"]
			m.label = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[WheelSegment]:
		var out: Array[WheelSegment] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("label"):
			d["label"] = label
		return d


class SpinRequest extends RefCounted:
	## Your own handle for this one spin. Persist it before you send it: it is what makes the spin safe to retry, and a retry…
	var spin_id: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> SpinRequest:
		var m := SpinRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("spin_id"):
			m._present["spin_id"] = true
			m.spin_id = MWModels._str(d["spin_id"])
		return m

	static func from_array(a: Variant) -> Array[SpinRequest]:
		var out: Array[SpinRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("spin_id"):
			d["spin_id"] = spin_id
		return d


class SpinPrize extends RefCounted:
	## `nothing` is a real outcome and not an absence — the segment came up and it does not pay. (one of "nothing", "currency", "item"; unknown values are kept)
	var kind: String = ""
	## The currency or item won. Absent when nothing was won.
	var key = null
	var amount = null
	## The balance of the currency won, after this spin, so you can redraw the counter without reading the wallet again. Absen…
	var balance_after = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> SpinPrize:
		var m := SpinPrize.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("kind"):
			m._present["kind"] = true
			m.kind = MWModels._str(d["kind"])
		if d.has("key"):
			m._present["key"] = true
			var v = d["key"]
			m.key = null if v == null else MWModels._str(v)
		if d.has("amount"):
			m._present["amount"] = true
			var v = d["amount"]
			m.amount = null if v == null else MWModels._int(v)
		if d.has("balance_after"):
			m._present["balance_after"] = true
			var v = d["balance_after"]
			m.balance_after = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[SpinPrize]:
		var out: Array[SpinPrize] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("kind"):
			d["kind"] = kind
		if _present.has("key"):
			d["key"] = key
		if _present.has("amount"):
			d["amount"] = amount
		if _present.has("balance_after"):
			d["balance_after"] = balance_after
		return d


class Spin extends RefCounted:
	var spin_id: String = ""
	var wheel: String = ""
	## The key of the segment that came up.
	var segment: String = ""
	## Where it sits in the wheel's own `segments` list, so the animation has somewhere to stop without matching on keys.
	var segment_index: int = 0
	var prize: SpinPrize
	var cost = null
	## The balance the price came out of, after this spin.
	var cost_balance_after = null
	## date-time as the wire string
	var spun_at: String = ""
	## True when this `spin_id` had already been spun, so nothing moved on this call. The outcome above is the original one, u…
	var replayed: bool = false
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Spin:
		var m := Spin.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("spin_id"):
			m._present["spin_id"] = true
			m.spin_id = MWModels._str(d["spin_id"])
		if d.has("wheel"):
			m._present["wheel"] = true
			m.wheel = MWModels._str(d["wheel"])
		if d.has("segment"):
			m._present["segment"] = true
			m.segment = MWModels._str(d["segment"])
		if d.has("segment_index"):
			m._present["segment_index"] = true
			m.segment_index = MWModels._int(d["segment_index"])
		if d.has("prize"):
			m._present["prize"] = true
			m.prize = SpinPrize.from_dict(d["prize"])
		if d.has("cost"):
			m._present["cost"] = true
			var v = d["cost"]
			m.cost = null if v == null else WheelCost.from_dict(v)
		if d.has("cost_balance_after"):
			m._present["cost_balance_after"] = true
			var v = d["cost_balance_after"]
			m.cost_balance_after = null if v == null else MWModels._int(v)
		if d.has("spun_at"):
			m._present["spun_at"] = true
			m.spun_at = MWModels._str(d["spun_at"])
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		return m

	static func from_array(a: Variant) -> Array[Spin]:
		var out: Array[Spin] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("spin_id"):
			d["spin_id"] = spin_id
		if _present.has("wheel"):
			d["wheel"] = wheel
		if _present.has("segment"):
			d["segment"] = segment
		if _present.has("segment_index"):
			d["segment_index"] = segment_index
		if _present.has("prize"):
			d["prize"] = MWModels._ser(prize)
		if _present.has("cost"):
			d["cost"] = MWModels._ser(cost)
		if _present.has("cost_balance_after"):
			d["cost_balance_after"] = cost_balance_after
		if _present.has("spun_at"):
			d["spun_at"] = spun_at
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class Shop extends RefCounted:
	## What you put in the path when you read its shelf.
	var key: String = ""
	var name: String = ""
	var description = null
	## An asset key, when the studio gave the card one.
	var icon = null
	## How many listings hang on this card right now.
	var listings: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Shop:
		var m := Shop.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			m.name = MWModels._str(d["name"])
		if d.has("description"):
			m._present["description"] = true
			var v = d["description"]
			m.description = null if v == null else MWModels._str(v)
		if d.has("icon"):
			m._present["icon"] = true
			var v = d["icon"]
			m.icon = null if v == null else MWModels._str(v)
		if d.has("listings"):
			m._present["listings"] = true
			m.listings = MWModels._int(d["listings"])
		return m

	static func from_array(a: Variant) -> Array[Shop]:
		var out: Array[Shop] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("description"):
			d["description"] = description
		if _present.has("icon"):
			d["icon"] = icon
		if _present.has("listings"):
			d["listings"] = listings
		return d


class CoinPrice extends RefCounted:
	## What one purchase costs in MagicCoin. Always positive; the coins leave the player's wallet earliest-expiring first.
	var coins: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> CoinPrice:
		var m := CoinPrice.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("coins"):
			m._present["coins"] = true
			m.coins = MWModels._int(d["coins"])
		return m

	static func from_array(a: Variant) -> Array[CoinPrice]:
		var out: Array[CoinPrice] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("coins"):
			d["coins"] = coins
		return d


class ShopListing extends RefCounted:
	## What you put in the path when you buy it.
	var key: String = ""
	## The card this listing hangs on.
	var shop: String = ""
	var name = null
	var description = null
	## Whose gift card this is, on a Magicweave Shop listing — Amazon, Myntra. Absent on a studio's own listings.
	var brand = null
	## Artwork for the tile, where the listing carries any.
	var image_url = null
	## What it costs in one of the project's own currencies. Exactly one of this or `coin_price` is present — a listing prices…
	var price = null
	## What it costs in MagicCoin, where it takes coins instead.
	var coin_price = null
	## What the player receives, in the order it was written. One line per thing: a currency with an amount, or an item with a…
	var grants: Array = []
	## When it goes on sale. Absent means it always was. A listing outside its window is still on this read — render "coming s… (date-time as the wire string)
	var available_from = null
	## When it leaves the shelf. Absent means it does not. (date-time as the wire string)
	var available_until = null
	## How many times one player may ever buy this. Null for as often as they can afford it. It does not reset.
	var limit = null
	## How many are left across every player, where something bounds it — a Magicweave Shop listing backed by a pool of codes.…
	var stock = null
	## How many times this player has already bought it.
	var bought: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ShopListing:
		var m := ShopListing.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("shop"):
			m._present["shop"] = true
			m.shop = MWModels._str(d["shop"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("description"):
			m._present["description"] = true
			var v = d["description"]
			m.description = null if v == null else MWModels._str(v)
		if d.has("brand"):
			m._present["brand"] = true
			var v = d["brand"]
			m.brand = null if v == null else MWModels._str(v)
		if d.has("image_url"):
			m._present["image_url"] = true
			var v = d["image_url"]
			m.image_url = null if v == null else MWModels._str(v)
		if d.has("price"):
			m._present["price"] = true
			var v = d["price"]
			m.price = null if v == null else ListingPrice.from_dict(v)
		if d.has("coin_price"):
			m._present["coin_price"] = true
			var v = d["coin_price"]
			m.coin_price = null if v == null else CoinPrice.from_dict(v)
		if d.has("grants"):
			m._present["grants"] = true
			m.grants = MWModels._arr(d["grants"], func(it): return ListingGrant.from_dict(it))
		if d.has("available_from"):
			m._present["available_from"] = true
			var v = d["available_from"]
			m.available_from = null if v == null else MWModels._str(v)
		if d.has("available_until"):
			m._present["available_until"] = true
			var v = d["available_until"]
			m.available_until = null if v == null else MWModels._str(v)
		if d.has("limit"):
			m._present["limit"] = true
			var v = d["limit"]
			m.limit = null if v == null else MWModels._int(v)
		if d.has("stock"):
			m._present["stock"] = true
			var v = d["stock"]
			m.stock = null if v == null else MWModels._int(v)
		if d.has("bought"):
			m._present["bought"] = true
			m.bought = MWModels._int(d["bought"])
		return m

	static func from_array(a: Variant) -> Array[ShopListing]:
		var out: Array[ShopListing] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("shop"):
			d["shop"] = shop
		if _present.has("name"):
			d["name"] = name
		if _present.has("description"):
			d["description"] = description
		if _present.has("brand"):
			d["brand"] = brand
		if _present.has("image_url"):
			d["image_url"] = image_url
		if _present.has("price"):
			d["price"] = MWModels._ser(price)
		if _present.has("coin_price"):
			d["coin_price"] = MWModels._ser(coin_price)
		if _present.has("grants"):
			d["grants"] = MWModels._ser(grants)
		if _present.has("available_from"):
			d["available_from"] = available_from
		if _present.has("available_until"):
			d["available_until"] = available_until
		if _present.has("limit"):
			d["limit"] = limit
		if _present.has("stock"):
			d["stock"] = stock
		if _present.has("bought"):
			d["bought"] = bought
		return d


class ShopPurchase extends RefCounted:
	var purchase_id: String = ""
	var shop: String = ""
	var listing: String = ""
	## Where the purchase stands. `completed` means everything is in hand. `processing` is still moving and settles on its own… (one of "processing", "completed", "failed", "refunded", "held"; unknown values are kept)
	var state: String = ""
	## What was actually taken, at the price it was taken at, when the listing priced in a currency. Editing the price afterwa…
	var price = null
	## What was taken in MagicCoin, when the listing took coins.
	var coin_price = null
	## The balance the price came out of, after this purchase, so you can redraw the coin counter without reading the wallet a…
	var price_balance_after = null
	## What the listing handed over, as it was written when it was bought.
	var grants: Array = []
	## The balance of each currency this purchase paid out, after it landed. Absent for an item, which is not a balance.
	var granted_balances = null
	## The gift-card code, on a completed Magicweave Shop purchase whose listing hands one over. Show it to the player and nev…
	var code = null
	## The code's PIN, where the brand issues one.
	var pin = null
	## date-time as the wire string
	var bought_at: String = ""
	## True when this `purchase_id` had already been bought, so nothing moved on this call. The purchase above is the original…
	var replayed: bool = false
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ShopPurchase:
		var m := ShopPurchase.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("purchase_id"):
			m._present["purchase_id"] = true
			m.purchase_id = MWModels._str(d["purchase_id"])
		if d.has("shop"):
			m._present["shop"] = true
			m.shop = MWModels._str(d["shop"])
		if d.has("listing"):
			m._present["listing"] = true
			m.listing = MWModels._str(d["listing"])
		if d.has("state"):
			m._present["state"] = true
			m.state = MWModels._str(d["state"])
		if d.has("price"):
			m._present["price"] = true
			var v = d["price"]
			m.price = null if v == null else ListingPrice.from_dict(v)
		if d.has("coin_price"):
			m._present["coin_price"] = true
			var v = d["coin_price"]
			m.coin_price = null if v == null else CoinPrice.from_dict(v)
		if d.has("price_balance_after"):
			m._present["price_balance_after"] = true
			var v = d["price_balance_after"]
			m.price_balance_after = null if v == null else MWModels._int(v)
		if d.has("grants"):
			m._present["grants"] = true
			m.grants = MWModels._arr(d["grants"], func(it): return ListingGrant.from_dict(it))
		if d.has("granted_balances"):
			m._present["granted_balances"] = true
			var v = d["granted_balances"]
			m.granted_balances = null if v == null else MWModels._arr(v, func(it): return GrantedBalance.from_dict(it))
		if d.has("code"):
			m._present["code"] = true
			var v = d["code"]
			m.code = null if v == null else MWModels._str(v)
		if d.has("pin"):
			m._present["pin"] = true
			var v = d["pin"]
			m.pin = null if v == null else MWModels._str(v)
		if d.has("bought_at"):
			m._present["bought_at"] = true
			m.bought_at = MWModels._str(d["bought_at"])
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		return m

	static func from_array(a: Variant) -> Array[ShopPurchase]:
		var out: Array[ShopPurchase] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("purchase_id"):
			d["purchase_id"] = purchase_id
		if _present.has("shop"):
			d["shop"] = shop
		if _present.has("listing"):
			d["listing"] = listing
		if _present.has("state"):
			d["state"] = state
		if _present.has("price"):
			d["price"] = MWModels._ser(price)
		if _present.has("coin_price"):
			d["coin_price"] = MWModels._ser(coin_price)
		if _present.has("price_balance_after"):
			d["price_balance_after"] = price_balance_after
		if _present.has("grants"):
			d["grants"] = MWModels._ser(grants)
		if _present.has("granted_balances"):
			d["granted_balances"] = MWModels._ser(granted_balances)
		if _present.has("code"):
			d["code"] = code
		if _present.has("pin"):
			d["pin"] = pin
		if _present.has("bought_at"):
			d["bought_at"] = bought_at
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class Listing extends RefCounted:
	## What you put in the path when you buy it.
	var key: String = ""
	var name = null
	var description = null
	var price: ListingPrice
	## What the player receives, in the order it was written. One line per thing: a currency with an amount, or an item with a…
	var grants: Array = []
	## How many times one player may ever buy this. Null for as often as they can afford it. It does not reset.
	var limit = null
	## How many times this player has already bought it.
	var bought: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Listing:
		var m := Listing.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("description"):
			m._present["description"] = true
			var v = d["description"]
			m.description = null if v == null else MWModels._str(v)
		if d.has("price"):
			m._present["price"] = true
			m.price = ListingPrice.from_dict(d["price"])
		if d.has("grants"):
			m._present["grants"] = true
			m.grants = MWModels._arr(d["grants"], func(it): return ListingGrant.from_dict(it))
		if d.has("limit"):
			m._present["limit"] = true
			var v = d["limit"]
			m.limit = null if v == null else MWModels._int(v)
		if d.has("bought"):
			m._present["bought"] = true
			m.bought = MWModels._int(d["bought"])
		return m

	static func from_array(a: Variant) -> Array[Listing]:
		var out: Array[Listing] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("description"):
			d["description"] = description
		if _present.has("price"):
			d["price"] = MWModels._ser(price)
		if _present.has("grants"):
			d["grants"] = MWModels._ser(grants)
		if _present.has("limit"):
			d["limit"] = limit
		if _present.has("bought"):
			d["bought"] = bought
		return d


class ListingPrice extends RefCounted:
	var currency_key: String = ""
	## Always positive. This is what leaves the balance.
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ListingPrice:
		var m := ListingPrice.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[ListingPrice]:
		var out: Array[ListingPrice] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class ListingGrant extends RefCounted:
	## one of "currency", "item"; unknown values are kept
	var kind: String = ""
	## The currency or item handed over.
	var key: String = ""
	## How much, or how many.
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> ListingGrant:
		var m := ListingGrant.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("kind"):
			m._present["kind"] = true
			m.kind = MWModels._str(d["kind"])
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[ListingGrant]:
		var out: Array[ListingGrant] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("kind"):
			d["kind"] = kind
		if _present.has("key"):
			d["key"] = key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class PurchaseRequest extends RefCounted:
	## Your own handle for this one press of the buy button. Persist it before you send it: it is what makes the purchase safe…
	var purchase_id: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> PurchaseRequest:
		var m := PurchaseRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("purchase_id"):
			m._present["purchase_id"] = true
			m.purchase_id = MWModels._str(d["purchase_id"])
		return m

	static func from_array(a: Variant) -> Array[PurchaseRequest]:
		var out: Array[PurchaseRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("purchase_id"):
			d["purchase_id"] = purchase_id
		return d


class Purchase extends RefCounted:
	var purchase_id: String = ""
	var listing: String = ""
	## What was actually taken, at the price it was taken at. Editing the price afterwards does not change this.
	var price: ListingPrice
	## The balance the price came out of, after this purchase, so you can redraw the coin counter without reading the wallet a…
	var price_balance_after = null
	## What the listing handed over, as it was written when it was bought.
	var grants: Array = []
	## The balance of each currency this purchase paid out, after it landed. Absent for an item, which is not a balance.
	var granted_balances = null
	## date-time as the wire string
	var bought_at: String = ""
	## True when this `purchase_id` had already been bought, so nothing moved on this call. The sale above is the original one…
	var replayed: bool = false
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Purchase:
		var m := Purchase.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("purchase_id"):
			m._present["purchase_id"] = true
			m.purchase_id = MWModels._str(d["purchase_id"])
		if d.has("listing"):
			m._present["listing"] = true
			m.listing = MWModels._str(d["listing"])
		if d.has("price"):
			m._present["price"] = true
			m.price = ListingPrice.from_dict(d["price"])
		if d.has("price_balance_after"):
			m._present["price_balance_after"] = true
			var v = d["price_balance_after"]
			m.price_balance_after = null if v == null else MWModels._int(v)
		if d.has("grants"):
			m._present["grants"] = true
			m.grants = MWModels._arr(d["grants"], func(it): return ListingGrant.from_dict(it))
		if d.has("granted_balances"):
			m._present["granted_balances"] = true
			var v = d["granted_balances"]
			m.granted_balances = null if v == null else MWModels._arr(v, func(it): return GrantedBalance.from_dict(it))
		if d.has("bought_at"):
			m._present["bought_at"] = true
			m.bought_at = MWModels._str(d["bought_at"])
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		return m

	static func from_array(a: Variant) -> Array[Purchase]:
		var out: Array[Purchase] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("purchase_id"):
			d["purchase_id"] = purchase_id
		if _present.has("listing"):
			d["listing"] = listing
		if _present.has("price"):
			d["price"] = MWModels._ser(price)
		if _present.has("price_balance_after"):
			d["price_balance_after"] = price_balance_after
		if _present.has("grants"):
			d["grants"] = MWModels._ser(grants)
		if _present.has("granted_balances"):
			d["granted_balances"] = MWModels._ser(granted_balances)
		if _present.has("bought_at"):
			d["bought_at"] = bought_at
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class GrantedBalance extends RefCounted:
	var currency_key: String = ""
	var balance_after: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> GrantedBalance:
		var m := GrantedBalance.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("currency_key"):
			m._present["currency_key"] = true
			m.currency_key = MWModels._str(d["currency_key"])
		if d.has("balance_after"):
			m._present["balance_after"] = true
			m.balance_after = MWModels._int(d["balance_after"])
		return m

	static func from_array(a: Variant) -> Array[GrantedBalance]:
		var out: Array[GrantedBalance] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("currency_key"):
			d["currency_key"] = currency_key
		if _present.has("balance_after"):
			d["balance_after"] = balance_after
		return d


class AccountDeletion extends RefCounted:
	## `pending` is the grace period, and signing in still cancels it. `erasing` means the grace has passed: the player is sig… (one of "pending", "erasing", "erased", "cancelled"; unknown values are kept)
	var status: String = ""
	## Whether the request came from inside the game or from the public deletion page. A store reviewer asks about the second… (one of "in_app", "public"; unknown values are kept)
	var source: String = ""
	## date-time as the wire string
	var requested_at: String = ""
	## When the data is erased. Show it: the retention period is disclosed on the store listing and the two have to agree. (date-time as the wire string)
	var scheduled_purge_at: String = ""
	## date-time as the wire string
	var completed_at = null
	## One entry per part of the platform that holds this player's data. This is the evidence, and it is a list rather than a…
	var modules: Array = []
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> AccountDeletion:
		var m := AccountDeletion.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("status"):
			m._present["status"] = true
			m.status = MWModels._str(d["status"])
		if d.has("source"):
			m._present["source"] = true
			m.source = MWModels._str(d["source"])
		if d.has("requested_at"):
			m._present["requested_at"] = true
			m.requested_at = MWModels._str(d["requested_at"])
		if d.has("scheduled_purge_at"):
			m._present["scheduled_purge_at"] = true
			m.scheduled_purge_at = MWModels._str(d["scheduled_purge_at"])
		if d.has("completed_at"):
			m._present["completed_at"] = true
			var v = d["completed_at"]
			m.completed_at = null if v == null else MWModels._str(v)
		if d.has("modules"):
			m._present["modules"] = true
			m.modules = MWModels._arr(d["modules"], func(it): return DeletionProgress.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[AccountDeletion]:
		var out: Array[AccountDeletion] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("status"):
			d["status"] = status
		if _present.has("source"):
			d["source"] = source
		if _present.has("requested_at"):
			d["requested_at"] = requested_at
		if _present.has("scheduled_purge_at"):
			d["scheduled_purge_at"] = scheduled_purge_at
		if _present.has("completed_at"):
			d["completed_at"] = completed_at
		if _present.has("modules"):
			d["modules"] = MWModels._ser(modules)
		return d


class DeletionProgress extends RefCounted:
	var module: String = ""
	## one of "pending", "done"; unknown values are kept
	var status: String = ""
	## How many times this module has been asked. A number that keeps rising without the status changing is the thing to look…
	var attempts: int = 0
	## Kept even after a later attempt succeeded — "it worked on the fourth try" is the part worth knowing.
	var last_error = null
	## Rows deleted, by whatever the module calls its tables.
	var removed = null
	## What was kept and why. An append-only ledger row is not deleted: it is the evidence that value moved, and it is keyed o…
	var retained = null
	## date-time as the wire string
	var completed_at = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> DeletionProgress:
		var m := DeletionProgress.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("module"):
			m._present["module"] = true
			m.module = MWModels._str(d["module"])
		if d.has("status"):
			m._present["status"] = true
			m.status = MWModels._str(d["status"])
		if d.has("attempts"):
			m._present["attempts"] = true
			m.attempts = MWModels._int(d["attempts"])
		if d.has("last_error"):
			m._present["last_error"] = true
			var v = d["last_error"]
			m.last_error = null if v == null else MWModels._str(v)
		if d.has("removed"):
			m._present["removed"] = true
			var v = d["removed"]
			m.removed = null if v == null else MWModels._map(v, func(it): return MWModels._int(it))
		if d.has("retained"):
			m._present["retained"] = true
			var v = d["retained"]
			m.retained = null if v == null else MWModels._str(v)
		if d.has("completed_at"):
			m._present["completed_at"] = true
			var v = d["completed_at"]
			m.completed_at = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[DeletionProgress]:
		var out: Array[DeletionProgress] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("module"):
			d["module"] = module
		if _present.has("status"):
			d["status"] = status
		if _present.has("attempts"):
			d["attempts"] = attempts
		if _present.has("last_error"):
			d["last_error"] = last_error
		if _present.has("removed"):
			d["removed"] = MWModels._ser(removed)
		if _present.has("retained"):
			d["retained"] = retained
		if _present.has("completed_at"):
			d["completed_at"] = completed_at
		return d


class DocumentCollection extends RefCounted:
	var name: String = ""
	## How many documents you hold in it.
	var documents: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> DocumentCollection:
		var m := DocumentCollection.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("name"):
			m._present["name"] = true
			m.name = MWModels._str(d["name"])
		if d.has("documents"):
			m._present["documents"] = true
			m.documents = MWModels._int(d["documents"])
		return m

	static func from_array(a: Variant) -> Array[DocumentCollection]:
		var out: Array[DocumentCollection] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("name"):
			d["name"] = name
		if _present.has("documents"):
			d["documents"] = documents
		return d


class Document extends RefCounted:
	## uuid as the wire string
	var id: String = ""
	var collection: String = ""
	var document_id: String = ""
	## The record. Always an object.
	var data: Dictionary = {}
	## Bytes, as you sent them. Not the storage footprint — we parse the JSON, so what comes back out is not byte-for-byte wha…
	var size: int = 0
	## Increments on every accepted write. Send it back as `expected_version` on the next write to this document.
	var version: int = 0
	## date-time as the wire string
	var created_at: String = ""
	## date-time as the wire string
	var updated_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Document:
		var m := Document.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("id"):
			m._present["id"] = true
			m.id = MWModels._str(d["id"])
		if d.has("collection"):
			m._present["collection"] = true
			m.collection = MWModels._str(d["collection"])
		if d.has("document_id"):
			m._present["document_id"] = true
			m.document_id = MWModels._str(d["document_id"])
		if d.has("data"):
			m._present["data"] = true
			m.data = MWModels._dict(d["data"])
		if d.has("size"):
			m._present["size"] = true
			m.size = MWModels._int(d["size"])
		if d.has("version"):
			m._present["version"] = true
			m.version = MWModels._int(d["version"])
		if d.has("created_at"):
			m._present["created_at"] = true
			m.created_at = MWModels._str(d["created_at"])
		if d.has("updated_at"):
			m._present["updated_at"] = true
			m.updated_at = MWModels._str(d["updated_at"])
		return m

	static func from_array(a: Variant) -> Array[Document]:
		var out: Array[Document] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("id"):
			d["id"] = id
		if _present.has("collection"):
			d["collection"] = collection
		if _present.has("document_id"):
			d["document_id"] = document_id
		if _present.has("data"):
			d["data"] = MWModels._ser(data)
		if _present.has("size"):
			d["size"] = size
		if _present.has("version"):
			d["version"] = version
		if _present.has("created_at"):
			d["created_at"] = created_at
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		return d


class DocumentPage extends RefCounted:
	var documents: Array = []
	## Pass as `after` for the next page. Absent when this page is the last one. There is no total: counting is a second pass…
	var next_cursor = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> DocumentPage:
		var m := DocumentPage.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("documents"):
			m._present["documents"] = true
			m.documents = MWModels._arr(d["documents"], func(it): return Document.from_dict(it))
		if d.has("next_cursor"):
			m._present["next_cursor"] = true
			var v = d["next_cursor"]
			m.next_cursor = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[DocumentPage]:
		var out: Array[DocumentPage] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("documents"):
			d["documents"] = MWModels._ser(documents)
		if _present.has("next_cursor"):
			d["next_cursor"] = next_cursor
		return d


class DocumentBody extends RefCounted:
	## The record, up to 32768 bytes. An object — an array or a bare value has no fields to filter on and is refused.
	var data: Dictionary = {}
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> DocumentBody:
		var m := DocumentBody.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("data"):
			m._present["data"] = true
			m.data = MWModels._dict(d["data"])
		return m

	static func from_array(a: Variant) -> Array[DocumentBody]:
		var out: Array[DocumentBody] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("data"):
			d["data"] = MWModels._ser(data)
		return d


class DocumentWrite extends RefCounted:
	## The record, up to 32768 bytes. An object — an array or a bare value has no fields to filter on and is refused.
	var data: Dictionary = {}
	## `0` to create, the version you read to write conditionally, `-1` to replace or merge into whatever is there. Required:…
	var expected_version: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> DocumentWrite:
		var m := DocumentWrite.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("data"):
			m._present["data"] = true
			m.data = MWModels._dict(d["data"])
		if d.has("expected_version"):
			m._present["expected_version"] = true
			m.expected_version = MWModels._int(d["expected_version"])
		return m

	static func from_array(a: Variant) -> Array[DocumentWrite]:
		var out: Array[DocumentWrite] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("data"):
			d["data"] = MWModels._ser(data)
		if _present.has("expected_version"):
			d["expected_version"] = expected_version
		return d


class SaveSummary extends RefCounted:
	var slot: String = ""
	## Increments on every accepted write. Send it back as `expected_version` on the next write to that slot.
	var version: int = 0
	## Bytes.
	var size: int = 0
	## date-time as the wire string
	var created_at: String = ""
	## date-time as the wire string
	var updated_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> SaveSummary:
		var m := SaveSummary.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("slot"):
			m._present["slot"] = true
			m.slot = MWModels._str(d["slot"])
		if d.has("version"):
			m._present["version"] = true
			m.version = MWModels._int(d["version"])
		if d.has("size"):
			m._present["size"] = true
			m.size = MWModels._int(d["size"])
		if d.has("created_at"):
			m._present["created_at"] = true
			m.created_at = MWModels._str(d["created_at"])
		if d.has("updated_at"):
			m._present["updated_at"] = true
			m.updated_at = MWModels._str(d["updated_at"])
		return m

	static func from_array(a: Variant) -> Array[SaveSummary]:
		var out: Array[SaveSummary] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("slot"):
			d["slot"] = slot
		if _present.has("version"):
			d["version"] = version
		if _present.has("size"):
			d["size"] = size
		if _present.has("created_at"):
			d["created_at"] = created_at
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		return d


class Save extends RefCounted:
	var slot: String = ""
	## Increments on every accepted write. Send it back as `expected_version` on the next write to that slot.
	var version: int = 0
	## Bytes.
	var size: int = 0
	## date-time as the wire string
	var created_at: String = ""
	## date-time as the wire string
	var updated_at: String = ""
	## The bytes you wrote, base64 encoded. (base64 on the wire)
	var data: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Save:
		var m := Save.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("slot"):
			m._present["slot"] = true
			m.slot = MWModels._str(d["slot"])
		if d.has("version"):
			m._present["version"] = true
			m.version = MWModels._int(d["version"])
		if d.has("size"):
			m._present["size"] = true
			m.size = MWModels._int(d["size"])
		if d.has("created_at"):
			m._present["created_at"] = true
			m.created_at = MWModels._str(d["created_at"])
		if d.has("updated_at"):
			m._present["updated_at"] = true
			m.updated_at = MWModels._str(d["updated_at"])
		if d.has("data"):
			m._present["data"] = true
			m.data = MWModels._str(d["data"])
		return m

	static func from_array(a: Variant) -> Array[Save]:
		var out: Array[Save] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("slot"):
			d["slot"] = slot
		if _present.has("version"):
			d["version"] = version
		if _present.has("size"):
			d["size"] = size
		if _present.has("created_at"):
			d["created_at"] = created_at
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		if _present.has("data"):
			d["data"] = data
		return d


class SaveWrite extends RefCounted:
	## The save, base64 encoded. Up to 524288 bytes once decoded — the limit is on what you stored, not on what the encoding c… (base64 on the wire)
	var data: String = ""
	## `0` to create, the version you read to write conditionally, `-1` to replace whatever is there. Required: there is no va…
	var expected_version: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> SaveWrite:
		var m := SaveWrite.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("data"):
			m._present["data"] = true
			m.data = MWModels._str(d["data"])
		if d.has("expected_version"):
			m._present["expected_version"] = true
			m.expected_version = MWModels._int(d["expected_version"])
		return m

	static func from_array(a: Variant) -> Array[SaveWrite]:
		var out: Array[SaveWrite] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("data"):
			d["data"] = data
		if _present.has("expected_version"):
			d["expected_version"] = expected_version
		return d


class RoomStateEntry extends RefCounted:
	var room: String = ""
	var key: String = ""
	## Any JSON — a scalar, an array or an object, whatever the writer sent.
	var value = null
	## Bytes, as the writer sent them. Not the storage footprint — we parse the JSON, so what comes back out is not byte-for-b…
	var size: int = 0
	## Increments on every accepted write. Send it back as `expected_version` on the next write to this key.
	var version: int = 0
	## The player who made this write. Absent once that player's account has been erased — the state stays; only whose it was… (uuid as the wire string)
	var last_writer = null
	## date-time as the wire string
	var updated_at: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> RoomStateEntry:
		var m := RoomStateEntry.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("room"):
			m._present["room"] = true
			m.room = MWModels._str(d["room"])
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("value"):
			m._present["value"] = true
			var v = d["value"]
			m.value = null if v == null else MWJson.normalize(v)
		if d.has("size"):
			m._present["size"] = true
			m.size = MWModels._int(d["size"])
		if d.has("version"):
			m._present["version"] = true
			m.version = MWModels._int(d["version"])
		if d.has("last_writer"):
			m._present["last_writer"] = true
			var v = d["last_writer"]
			m.last_writer = null if v == null else MWModels._str(v)
		if d.has("updated_at"):
			m._present["updated_at"] = true
			m.updated_at = MWModels._str(d["updated_at"])
		return m

	static func from_array(a: Variant) -> Array[RoomStateEntry]:
		var out: Array[RoomStateEntry] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("room"):
			d["room"] = room
		if _present.has("key"):
			d["key"] = key
		if _present.has("value"):
			d["value"] = MWModels._ser(value)
		if _present.has("size"):
			d["size"] = size
		if _present.has("version"):
			d["version"] = version
		if _present.has("last_writer"):
			d["last_writer"] = last_writer
		if _present.has("updated_at"):
			d["updated_at"] = updated_at
		return d


class RoomStateWrite extends RefCounted:
	## Any JSON, up to 32768 bytes as sent — a scalar, an array or an object. A room key holds a fact a game reasons about, no…
	var value = null
	## `0` to create, the version you read to write conditionally, `-1` to replace whatever is there regardless of who wrote i…
	var expected_version: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> RoomStateWrite:
		var m := RoomStateWrite.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("value"):
			m._present["value"] = true
			var v = d["value"]
			m.value = null if v == null else MWJson.normalize(v)
		if d.has("expected_version"):
			m._present["expected_version"] = true
			m.expected_version = MWModels._int(d["expected_version"])
		return m

	static func from_array(a: Variant) -> Array[RoomStateWrite]:
		var out: Array[RoomStateWrite] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("value"):
			d["value"] = MWModels._ser(value)
		if _present.has("expected_version"):
			d["expected_version"] = expected_version
		return d


class Box extends RefCounted:
	## What you put in the path when you open it.
	var key: String = ""
	var name = null
	var cost: BoxCost
	## The most pulls one press may ask for.
	var max_pulls: int = 0
	## The guarantee this box makes. Absent when it makes none.
	var pity = null
	## How many pulls this player has taken since one last hit the pity floor. Zero on a box with no pity.
	var pity_counter = null
	## How many more pulls until the floor is guaranteed. Null on a box with no pity. This is the number "3 away" is a sentenc…
	var pity_in = null
	## Every prize's share added up. Published so a client can check `probability` rather than trust it.
	var total_weight: int = 0
	## In the order they were authored, which is the order drawn.
	var prizes: Array = []
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Box:
		var m := Box.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("cost"):
			m._present["cost"] = true
			m.cost = BoxCost.from_dict(d["cost"])
		if d.has("max_pulls"):
			m._present["max_pulls"] = true
			m.max_pulls = MWModels._int(d["max_pulls"])
		if d.has("pity"):
			m._present["pity"] = true
			var v = d["pity"]
			m.pity = null if v == null else BoxPity.from_dict(v)
		if d.has("pity_counter"):
			m._present["pity_counter"] = true
			var v = d["pity_counter"]
			m.pity_counter = null if v == null else MWModels._int(v)
		if d.has("pity_in"):
			m._present["pity_in"] = true
			var v = d["pity_in"]
			m.pity_in = null if v == null else MWModels._int(v)
		if d.has("total_weight"):
			m._present["total_weight"] = true
			m.total_weight = MWModels._int(d["total_weight"])
		if d.has("prizes"):
			m._present["prizes"] = true
			m.prizes = MWModels._arr(d["prizes"], func(it): return BoxPrize.from_dict(it))
		return m

	static func from_array(a: Variant) -> Array[Box]:
		var out: Array[Box] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("name"):
			d["name"] = name
		if _present.has("cost"):
			d["cost"] = MWModels._ser(cost)
		if _present.has("max_pulls"):
			d["max_pulls"] = max_pulls
		if _present.has("pity"):
			d["pity"] = MWModels._ser(pity)
		if _present.has("pity_counter"):
			d["pity_counter"] = pity_counter
		if _present.has("pity_in"):
			d["pity_in"] = pity_in
		if _present.has("total_weight"):
			d["total_weight"] = total_weight
		if _present.has("prizes"):
			d["prizes"] = MWModels._ser(prizes)
		return d


class BoxCost extends RefCounted:
	## `item` is the classic shape: the player holds unopened boxes and opening one consumes it. (one of "currency", "item"; unknown values are kept)
	var kind: String = ""
	var key: String = ""
	## Always positive, and **per pull**. A ten-pull costs ten times this.
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> BoxCost:
		var m := BoxCost.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("kind"):
			m._present["kind"] = true
			m.kind = MWModels._str(d["kind"])
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[BoxCost]:
		var out: Array[BoxCost] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("kind"):
			d["kind"] = kind
		if _present.has("key"):
			d["key"] = key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class BoxPity extends RefCounted:
	## The most pulls in a row that may miss the floor. Miss it this many times less one, and the next pull is drawn from the…
	var every: int = 0
	## The rarity that counts as a hit.
	var at_least: String = ""
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> BoxPity:
		var m := BoxPity.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("every"):
			m._present["every"] = true
			m.every = MWModels._int(d["every"])
		if d.has("at_least"):
			m._present["at_least"] = true
			m.at_least = MWModels._str(d["at_least"])
		return m

	static func from_array(a: Variant) -> Array[BoxPity]:
		var out: Array[BoxPity] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("every"):
			d["every"] = every
		if _present.has("at_least"):
			d["at_least"] = at_least
		return d


class BoxPrize extends RefCounted:
	var key: String = ""
	var label = null
	## Your own tag. Its only behaviour is naming the pity floor; nothing else on the platform reads it.
	var rarity = null
	## This prize's share of `total_weight`. A share, not a percentage — adding a prize does not mean editing every other one.
	var weight: int = 0
	## What the share works out to, as a percentage, computed the way the draw computes it. **This is the number to disclose.*…
	var probability: float = 0.0
	var grant: BoxGrant
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> BoxPrize:
		var m := BoxPrize.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("label"):
			m._present["label"] = true
			var v = d["label"]
			m.label = null if v == null else MWModels._str(v)
		if d.has("rarity"):
			m._present["rarity"] = true
			var v = d["rarity"]
			m.rarity = null if v == null else MWModels._str(v)
		if d.has("weight"):
			m._present["weight"] = true
			m.weight = MWModels._int(d["weight"])
		if d.has("probability"):
			m._present["probability"] = true
			m.probability = MWModels._float(d["probability"])
		if d.has("grant"):
			m._present["grant"] = true
			m.grant = BoxGrant.from_dict(d["grant"])
		return m

	static func from_array(a: Variant) -> Array[BoxPrize]:
		var out: Array[BoxPrize] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("key"):
			d["key"] = key
		if _present.has("label"):
			d["label"] = label
		if _present.has("rarity"):
			d["rarity"] = rarity
		if _present.has("weight"):
			d["weight"] = weight
		if _present.has("probability"):
			d["probability"] = probability
		if _present.has("grant"):
			d["grant"] = MWModels._ser(grant)
		return d


class BoxGrant extends RefCounted:
	## one of "currency", "item"; unknown values are kept
	var kind: String = ""
	var key: String = ""
	var amount: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> BoxGrant:
		var m := BoxGrant.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("kind"):
			m._present["kind"] = true
			m.kind = MWModels._str(d["kind"])
		if d.has("key"):
			m._present["key"] = true
			m.key = MWModels._str(d["key"])
		if d.has("amount"):
			m._present["amount"] = true
			m.amount = MWModels._int(d["amount"])
		return m

	static func from_array(a: Variant) -> Array[BoxGrant]:
		var out: Array[BoxGrant] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("kind"):
			d["kind"] = kind
		if _present.has("key"):
			d["key"] = key
		if _present.has("amount"):
			d["amount"] = amount
		return d


class OpenBoxRequest extends RefCounted:
	## Your own handle for this one press of the open button. Persist it before you send it: it is what makes the open safe to…
	var draw_id: String = ""
	## How many at once. Absent means one, and the box's own `max_pulls` is the ceiling. All of them or none.
	var pulls = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> OpenBoxRequest:
		var m := OpenBoxRequest.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("draw_id"):
			m._present["draw_id"] = true
			m.draw_id = MWModels._str(d["draw_id"])
		if d.has("pulls"):
			m._present["pulls"] = true
			var v = d["pulls"]
			m.pulls = null if v == null else MWModels._int(v)
		return m

	static func from_array(a: Variant) -> Array[OpenBoxRequest]:
		var out: Array[OpenBoxRequest] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("draw_id"):
			d["draw_id"] = draw_id
		if _present.has("pulls"):
			d["pulls"] = pulls
		return d


class BoxPull extends RefCounted:
	## Which pull of this press, from zero.
	var index: int = 0
	## The key of the prize that came out.
	var prize: String = ""
	## Where it sits in the box's own `prizes` list, so an animation has somewhere to stop without matching on keys.
	var prize_index: int = 0
	var rarity = null
	var grant: BoxGrant
	## The balance of the currency won, after this pull. Absent for an item, which is not a balance.
	var balance_after = null
	## True when pity forced this pull, so it was drawn from the floor prizes alone. Worth showing: it is the moment the guara…
	var guaranteed: bool = false
	## Where the pity counter stood once this pull was counted.
	var pity_after: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> BoxPull:
		var m := BoxPull.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("index"):
			m._present["index"] = true
			m.index = MWModels._int(d["index"])
		if d.has("prize"):
			m._present["prize"] = true
			m.prize = MWModels._str(d["prize"])
		if d.has("prize_index"):
			m._present["prize_index"] = true
			m.prize_index = MWModels._int(d["prize_index"])
		if d.has("rarity"):
			m._present["rarity"] = true
			var v = d["rarity"]
			m.rarity = null if v == null else MWModels._str(v)
		if d.has("grant"):
			m._present["grant"] = true
			m.grant = BoxGrant.from_dict(d["grant"])
		if d.has("balance_after"):
			m._present["balance_after"] = true
			var v = d["balance_after"]
			m.balance_after = null if v == null else MWModels._int(v)
		if d.has("guaranteed"):
			m._present["guaranteed"] = true
			m.guaranteed = MWModels._bool(d["guaranteed"])
		if d.has("pity_after"):
			m._present["pity_after"] = true
			m.pity_after = MWModels._int(d["pity_after"])
		return m

	static func from_array(a: Variant) -> Array[BoxPull]:
		var out: Array[BoxPull] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("index"):
			d["index"] = index
		if _present.has("prize"):
			d["prize"] = prize
		if _present.has("prize_index"):
			d["prize_index"] = prize_index
		if _present.has("rarity"):
			d["rarity"] = rarity
		if _present.has("grant"):
			d["grant"] = MWModels._ser(grant)
		if _present.has("balance_after"):
			d["balance_after"] = balance_after
		if _present.has("guaranteed"):
			d["guaranteed"] = guaranteed
		if _present.has("pity_after"):
			d["pity_after"] = pity_after
		return d


class BoxDraw extends RefCounted:
	var draw_id: String = ""
	var box: String = ""
	## What the whole press cost, at the moment it cost it — the per-pull price multiplied by the pulls. Editing the price aft…
	var cost: BoxCost
	## The balance the price came out of, after this press. Absent when the box is priced in an item.
	var cost_balance_after = null
	var pulls: Array = []
	## Where the pity counter stands now, which is the last pull's.
	var pity_after: int = 0
	## date-time as the wire string
	var drawn_at: String = ""
	## True when this `draw_id` had already been opened, so nothing moved on this call. The prizes above are the original ones…
	var replayed: bool = false
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> BoxDraw:
		var m := BoxDraw.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("draw_id"):
			m._present["draw_id"] = true
			m.draw_id = MWModels._str(d["draw_id"])
		if d.has("box"):
			m._present["box"] = true
			m.box = MWModels._str(d["box"])
		if d.has("cost"):
			m._present["cost"] = true
			m.cost = BoxCost.from_dict(d["cost"])
		if d.has("cost_balance_after"):
			m._present["cost_balance_after"] = true
			var v = d["cost_balance_after"]
			m.cost_balance_after = null if v == null else MWModels._int(v)
		if d.has("pulls"):
			m._present["pulls"] = true
			m.pulls = MWModels._arr(d["pulls"], func(it): return BoxPull.from_dict(it))
		if d.has("pity_after"):
			m._present["pity_after"] = true
			m.pity_after = MWModels._int(d["pity_after"])
		if d.has("drawn_at"):
			m._present["drawn_at"] = true
			m.drawn_at = MWModels._str(d["drawn_at"])
		if d.has("replayed"):
			m._present["replayed"] = true
			m.replayed = MWModels._bool(d["replayed"])
		return m

	static func from_array(a: Variant) -> Array[BoxDraw]:
		var out: Array[BoxDraw] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("draw_id"):
			d["draw_id"] = draw_id
		if _present.has("box"):
			d["box"] = box
		if _present.has("cost"):
			d["cost"] = MWModels._ser(cost)
		if _present.has("cost_balance_after"):
			d["cost_balance_after"] = cost_balance_after
		if _present.has("pulls"):
			d["pulls"] = MWModels._ser(pulls)
		if _present.has("pity_after"):
			d["pity_after"] = pity_after
		if _present.has("drawn_at"):
			d["drawn_at"] = drawn_at
		if _present.has("replayed"):
			d["replayed"] = replayed
		return d


class Streak extends RefCounted:
	## The reward rule's key, which is what you put in the path.
	var rule: String = ""
	var name = null
	## False when this player has never counted a period on this rule. Not the same as a run of zero, and worth telling apart…
	var found: bool = false
	## one of "hour", "day", "week", "month"; unknown values are kept
	var period: String = ""
	## The count as it stands. Only meaningful when `live`.
	var consecutive: int = 0
	## The best this player has ever reached.
	var longest: int = 0
	## Whether checking in now would continue this run rather than start a new one. Derived at the moment of the call — see th…
	var live: bool = false
	## Whether the player has already counted the current period. A second check-in today is not a second day.
	var counted_this_period: bool = false
	## When the current period rolls. (date-time as the wire string)
	var period_ends_at = null
	## The last moment at which checking in would still continue this run. The same as `period_ends_at` on a rule with no grac… (date-time as the wire string)
	var lapses_after = null
	## When the current run began — what "since Tuesday" reads off. (date-time as the wire string)
	var started_at = null
	## The start of the period this streak last counted. (date-time as the wire string)
	var last_counted_at = null
	## How many missed periods one run may survive in total. Read off the rule now, so raising it reaches players who are mid-…
	var grace: int = 0
	## How much of that this run has already spent.
	var graces_used: int = 0
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> Streak:
		var m := Streak.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("rule"):
			m._present["rule"] = true
			m.rule = MWModels._str(d["rule"])
		if d.has("name"):
			m._present["name"] = true
			var v = d["name"]
			m.name = null if v == null else MWModels._str(v)
		if d.has("found"):
			m._present["found"] = true
			m.found = MWModels._bool(d["found"])
		if d.has("period"):
			m._present["period"] = true
			m.period = MWModels._str(d["period"])
		if d.has("consecutive"):
			m._present["consecutive"] = true
			m.consecutive = MWModels._int(d["consecutive"])
		if d.has("longest"):
			m._present["longest"] = true
			m.longest = MWModels._int(d["longest"])
		if d.has("live"):
			m._present["live"] = true
			m.live = MWModels._bool(d["live"])
		if d.has("counted_this_period"):
			m._present["counted_this_period"] = true
			m.counted_this_period = MWModels._bool(d["counted_this_period"])
		if d.has("period_ends_at"):
			m._present["period_ends_at"] = true
			var v = d["period_ends_at"]
			m.period_ends_at = null if v == null else MWModels._str(v)
		if d.has("lapses_after"):
			m._present["lapses_after"] = true
			var v = d["lapses_after"]
			m.lapses_after = null if v == null else MWModels._str(v)
		if d.has("started_at"):
			m._present["started_at"] = true
			var v = d["started_at"]
			m.started_at = null if v == null else MWModels._str(v)
		if d.has("last_counted_at"):
			m._present["last_counted_at"] = true
			var v = d["last_counted_at"]
			m.last_counted_at = null if v == null else MWModels._str(v)
		if d.has("grace"):
			m._present["grace"] = true
			m.grace = MWModels._int(d["grace"])
		if d.has("graces_used"):
			m._present["graces_used"] = true
			m.graces_used = MWModels._int(d["graces_used"])
		return m

	static func from_array(a: Variant) -> Array[Streak]:
		var out: Array[Streak] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("rule"):
			d["rule"] = rule
		if _present.has("name"):
			d["name"] = name
		if _present.has("found"):
			d["found"] = found
		if _present.has("period"):
			d["period"] = period
		if _present.has("consecutive"):
			d["consecutive"] = consecutive
		if _present.has("longest"):
			d["longest"] = longest
		if _present.has("live"):
			d["live"] = live
		if _present.has("counted_this_period"):
			d["counted_this_period"] = counted_this_period
		if _present.has("period_ends_at"):
			d["period_ends_at"] = period_ends_at
		if _present.has("lapses_after"):
			d["lapses_after"] = lapses_after
		if _present.has("started_at"):
			d["started_at"] = started_at
		if _present.has("last_counted_at"):
			d["last_counted_at"] = last_counted_at
		if _present.has("grace"):
			d["grace"] = grace
		if _present.has("graces_used"):
			d["graces_used"] = graces_used
		return d


class StreakCheckIn extends RefCounted:
	## The period this check-in counted for. (date-time as the wire string)
	var period_start: String = ""
	## When the event that produced it arrived. Later than `period_start` by however long into the period the player checked i… (date-time as the wire string)
	var counted_at: String = ""
	## What the count reached on this check-in.
	var consecutive: int = 0
	var longest: int = 0
	## How many missed periods this check-in forgave.
	var forgiven: int = 0
	## The event that took this period. It is what joins this check-in to its evaluation on the player's timeline.
	var event = null
	## Wire keys that were present when this was read (from_dict). to_dict writes only these.
	var _present: Dictionary = {}

	static func from_dict(d: Variant) -> StreakCheckIn:
		var m := StreakCheckIn.new()
		if typeof(d) != TYPE_DICTIONARY:
			return m
		if d.has("period_start"):
			m._present["period_start"] = true
			m.period_start = MWModels._str(d["period_start"])
		if d.has("counted_at"):
			m._present["counted_at"] = true
			m.counted_at = MWModels._str(d["counted_at"])
		if d.has("consecutive"):
			m._present["consecutive"] = true
			m.consecutive = MWModels._int(d["consecutive"])
		if d.has("longest"):
			m._present["longest"] = true
			m.longest = MWModels._int(d["longest"])
		if d.has("forgiven"):
			m._present["forgiven"] = true
			m.forgiven = MWModels._int(d["forgiven"])
		if d.has("event"):
			m._present["event"] = true
			var v = d["event"]
			m.event = null if v == null else MWModels._str(v)
		return m

	static func from_array(a: Variant) -> Array[StreakCheckIn]:
		var out: Array[StreakCheckIn] = []
		if a is Array:
			for it in a:
				out.append(from_dict(it))
		return out

	func to_dict() -> Dictionary:
		var d := {}
		if _present.has("period_start"):
			d["period_start"] = period_start
		if _present.has("counted_at"):
			d["counted_at"] = counted_at
		if _present.has("consecutive"):
			d["consecutive"] = consecutive
		if _present.has("longest"):
			d["longest"] = longest
		if _present.has("forgiven"):
			d["forgiven"] = forgiven
		if _present.has("event"):
			d["event"] = event
		return d

