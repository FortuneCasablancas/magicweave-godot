class_name MWShopHelpers
extends RefCounted
## The pure shop helpers behind the Magicweave autoload's delivered_of(),
## is_purchase_pending(), is_purchase_settled() and why_not_buyable(). Each takes a model
## (MWModels.ShopPurchase / ShopListing) or the same thing as a Dictionary with the wire keys.


static func _purchase(p: Variant) -> MWModels.ShopPurchase:
	if p is MWModels.ShopPurchase:
		return p
	return MWModels.ShopPurchase.from_dict(p)


static func _listing(l: Variant) -> MWModels.ShopListing:
	if l is MWModels.ShopListing:
		return l
	return MWModels.ShopListing.from_dict(l)


## What a completed purchase delivered: {grants: Array of the purchase's grant models, code?, pin?};
## null for any other state.
static func delivered_of(purchase: Variant) -> Variant:
	var p := _purchase(purchase)
	if p.state != "completed":
		return null
	var out := {"grants": p.grants}  # the models themselves, as purchase.grants holds them
	if p.code != null:
		out["code"] = p.code
	if p.pin != null:
		out["pin"] = p.pin
	return out


## True for `processing` only.
static func is_purchase_pending(purchase: Variant) -> bool:
	return _purchase(purchase).state == "processing"


## Everything but `processing`: stop polling.
static func is_purchase_settled(purchase: Variant) -> bool:
	return not is_purchase_pending(purchase)


## Why a listing cannot be bought now, or null. `coins`: the shelf's coin balance as a number (int; a
## float works too) or null for no coin wallet. Pass the number (`wallet.coins`), not the CoinWallet
## model: a model, like any non-number, reads as no wallet. `now`: an RFC 3339 string; "" is the device clock (the server's clock decides).
## Result: {reason: out_of_stock | limit_reached | not_on_sale_yet | no_longer_on_sale | no_coin_wallet |
## not_enough_coins, ...} with snake_case keys, checked in table order.
static func why_not_buyable(listing: Variant, coins: Variant, now: String = "") -> Variant:
	var l := _listing(listing)
	var now_ms: float = float(MWRuntime.system_now_ms()) if now == "" else _parse_ms(now)
	if l.stock != null and l.stock <= 0:
		return {"reason": "out_of_stock"}
	if l.limit != null and l.bought >= l.limit:
		return {"reason": "limit_reached", "limit": l.limit, "bought": l.bought}
	if l.available_from != null and now_ms < _parse_ms(l.available_from):
		return {"reason": "not_on_sale_yet", "from": l.available_from}
	if l.available_until != null and now_ms >= _parse_ms(l.available_until):
		return {"reason": "no_longer_on_sale", "until": l.available_until}
	if l.coin_price == null:
		return null
	var price: int = l.coin_price.coins
	var have: Variant = MWJson.normalize(coins)
	# Anything that is not a number (a String, a Dictionary, a CoinWallet model, NaN) is no wallet, never a script error.
	if (typeof(have) != TYPE_INT and typeof(have) != TYPE_FLOAT) or (typeof(have) == TYPE_FLOAT and is_nan(have)):
		return {"reason": "no_coin_wallet", "coin_price": price}
	if have < price:
		return {"reason": "not_enough_coins", "coin_price": price, "coins": have}
	return null


static var _rfc3339: RegEx = null
const _DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


## An RFC 3339 timestamp as epoch milliseconds; NaN when it does not parse (a comparison with NaN
## is false, as with an invalid JavaScript Date). The offset is mandatory (`Z` or `+hh:mm`), and
## month, day (leap years included), hour, minute, second (0-59: a leap second is out of range) and
## the offset are range-checked before Time sees them, so an impossible date never becomes a real one.
static func _parse_ms(s: Variant) -> float:
	if _rfc3339 == null:
		_rfc3339 = RegEx.create_from_string("^(\\d{4})-(\\d{2})-(\\d{2})[Tt ](\\d{2}):(\\d{2}):(\\d{2})(?:\\.(\\d+))?([Zz]|[+-]\\d{2}:?\\d{2})$")
	var m := _rfc3339.search(str(s))
	if m == null:
		return NAN
	var year := int(m.get_string(1))
	var month := int(m.get_string(2))
	var day := int(m.get_string(3))
	var hour := int(m.get_string(4))
	var minute := int(m.get_string(5))
	var second := int(m.get_string(6))
	if month < 1 or month > 12 or hour > 23 or minute > 59 or second > 59:
		return NAN
	var leap := (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
	if day < 1 or day > (29 if month == 2 and leap else _DAYS[month - 1]):
		return NAN
	var off := 0.0
	var tz := m.get_string(8)
	if tz != "Z" and tz != "z":
		var digits := tz.substr(1).replace(":", "")
		var oh := int(digits.substr(0, 2))
		var om := int(digits.substr(2, 2))
		if oh > 23 or om > 59:
			return NAN
		off = (1.0 if tz[0] == "+" else -1.0) * float(oh * 60 + om) * 60000.0
	var secs := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day,
			"hour": hour, "minute": minute, "second": second})
	var ms := float(secs) * 1000.0
	var frac := m.get_string(7)
	if frac != "":
		ms += float(int((frac + "00").substr(0, 3)))
	return ms - off
