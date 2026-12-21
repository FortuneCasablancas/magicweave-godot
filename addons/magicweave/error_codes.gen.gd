# Generated file. Do not edit.
# Error codes a game SDK can see (49) plus the SDK-only codes (3).
class_name MagicweaveErrorCodes
extends RefCounted

## HTTP 401, retry: false. No token, or one we cannot read. Sign in again.
const UNAUTHENTICATED := "unauthenticated"
## HTTP 401, retry: false. The credential was refused. Check the client id and secret, or ask the person to sign in again.
const INVALID_CREDENTIALS := "invalid_credentials"
## HTTP 401, retry: false. The token has expired. Refresh it, then send again.
const TOKEN_EXPIRED := "token_expired"
## HTTP 403, retry: false. You are signed in, but this caller may not do this. Asking again will not change the answer.
const FORBIDDEN := "forbidden"
## HTTP 403, retry: false. The token is valid but does not carry the scope this call needs.
const INSUFFICIENT_SCOPE := "insufficient_scope"
## HTTP 402, retry: false. The studio's plan does not include this, or has ended. Only the studio's owner can fix it, by changing plan.
const PLAN_LIMIT_REACHED := "plan_limit_reached"
## HTTP 402, retry: false. The studio has onboarded every player its plan allows, so a new player cannot sign up. Players who already exist are not affected.
const PLAYER_LIMIT_REACHED := "player_limit_reached"
## HTTP 422, retry: false. The request was understood but a field is wrong. The hint names it.
const VALIDATION_ERROR := "validation_error"
## HTTP 400, retry: false. The request could not be read. Fix it before sending again.
const BAD_REQUEST := "bad_request"
## HTTP 404, retry: false. There is nothing at this address, or nothing of this name.
const NOT_FOUND := "not_found"
## HTTP 409, retry: false. This Idempotency-Key was already used for a different request. Use a new key for new work.
const IDEMPOTENCY_CONFLICT := "idempotency_conflict"
## HTTP 400, retry: false. This call needs an Idempotency-Key header and none was sent.
const IDEMPOTENCY_KEY_REQUIRED := "idempotency_key_required"
## HTTP 409, retry: false. The request clashes with the current state. Read the current state, then decide.
const CONFLICT := "conflict"
## HTTP 402, retry: false. The player does not have enough of the currency for this.
const INSUFFICIENT_BALANCE := "insufficient_balance"
## HTTP 402, retry: false. The studio is out of issuance capacity. Only the studio can fix it, by minting more.
const QUOTA_EXCEEDED := "quota_exceeded"
## HTTP 402, retry: false. This player has been issued as many MagicCoins as the platform allows in a period. Minting more does not lift it.
const COIN_CEILING_REACHED := "coin_ceiling_reached"
## HTTP 403, retry: false. MagicCoin was asked for outside a production environment. Coins exist only in production.
const NOT_PRODUCTION := "not_production"
## HTTP 404, retry: false. The currency is not in the active release, so it cannot be moved. What the player already holds is still theirs.
const CURRENCY_NOT_IN_RELEASE := "currency_not_in_release"
## HTTP 402, retry: false. The wallet is already at its cap for this currency, so nothing more can be added.
const BALANCE_CAP_EXCEEDED := "balance_cap_exceeded"
## HTTP 402, retry: false. A repeating reward has already paid out everything it may in this period.
const REWARD_LIMIT_REACHED := "reward_limit_reached"
## HTTP 402, retry: false. The player holds fewer of this item than the call asked to give up.
const INSUFFICIENT_ITEMS := "insufficient_items"
## HTTP 404, retry: false. The item is not in the active release, so it cannot be moved. What the player holds is still theirs.
const ITEM_NOT_IN_RELEASE := "item_not_in_release"
## HTTP 422, retry: false. This item's document does not say it may be used up. The studio has to opt it in.
const ITEM_NOT_CONSUMABLE := "item_not_consumable"
## HTTP 422, retry: false. This item's document names no slot, so it cannot be equipped.
const ITEM_NOT_EQUIPPABLE := "item_not_equippable"
## HTTP 422, retry: false. This item's document names no charges, so a use cannot be spent on it.
const ITEM_NOT_CHARGEABLE := "item_not_chargeable"
## HTTP 402, retry: false. The named copy has fewer uses left than the call asked to spend.
const INSUFFICIENT_CHARGES := "insufficient_charges"
## HTTP 404, retry: false. The entry price is not in the active release, so it cannot be charged. A charge already taken is still refundable.
const ENTRY_COST_NOT_IN_RELEASE := "entry_cost_not_in_release"
## HTTP 404, retry: false. A refund named an entry that was never charged.
const ENTRY_NOT_CHARGED := "entry_not_charged"
## HTTP 409, retry: false. This entry was already given back, so it cannot be charged again.
const ENTRY_ALREADY_REFUNDED := "entry_already_refunded"
## HTTP 404, retry: false. The wheel is not in the active release, so it cannot be spun. Past spins are still readable.
const WHEEL_NOT_IN_RELEASE := "wheel_not_in_release"
## HTTP 402, retry: false. The player has used this wheel's spins for the current period. Try again when the period resets.
const NO_SPINS_REMAINING := "no_spins_remaining"
## HTTP 404, retry: false. The listing is not in the active release, so it cannot be bought. Past purchases are still readable.
const LISTING_NOT_IN_RELEASE := "listing_not_in_release"
## HTTP 402, retry: false. The listing has been bought as many times as it may be, and that will not change.
const PURCHASE_LIMIT_REACHED := "purchase_limit_reached"
## HTTP 404, retry: false. The listing is outside its availability window: not on sale yet, or no longer. It may come back.
const LISTING_NOT_AVAILABLE := "listing_not_available"
## HTTP 404, retry: false. The box is not in the active release, so it cannot be opened. Past pulls are still readable.
const BOX_NOT_IN_RELEASE := "box_not_in_release"
## HTTP 400, retry: false. The call asked for more pulls in one press than the box allows. Ask for fewer; the maximum is in the hint.
const TOO_MANY_PULLS := "too_many_pulls"
## HTTP 404, retry: false. The voucher is not in the catalogue, is switched off, or is outside its window.
const VOUCHER_NOT_AVAILABLE := "voucher_not_available"
## HTTP 409, retry: false. There is no code left to hand over. Trying again later is reasonable.
const VOUCHER_OUT_OF_STOCK := "voucher_out_of_stock"
## HTTP 402, retry: false. The player has redeemed this voucher as many times as they may.
const REDEMPTION_LIMIT_REACHED := "redemption_limit_reached"
## HTTP 413, retry: false. The save is over the per-slot size limit. Write less; the limit is in the message.
const SAVE_TOO_LARGE := "save_too_large"
## HTTP 409, retry: false. The player already holds as many save slots as they may. Delete one to make room.
const SAVE_SLOTS_EXHAUSTED := "save_slots_exhausted"
## HTTP 413, retry: false. The document is over the per-document size limit. Send less.
const DOCUMENT_TOO_LARGE := "document_too_large"
## HTTP 409, retry: false. The player already holds as many documents as they may, across every collection. Delete one to make room.
const DOCUMENT_LIMIT_REACHED := "document_limit_reached"
## HTTP 413, retry: false. The value is over the per-key size limit for room state. Send less.
const ROOM_VALUE_TOO_LARGE := "room_value_too_large"
## HTTP 409, retry: false. The room already holds as many keys as it may. Delete one to make room.
const ROOM_KEY_LIMIT_REACHED := "room_key_limit_reached"
## HTTP 409, retry: false. The environment has no active release yet. Publish one first.
const NO_ACTIVE_RELEASE := "no_active_release"
## HTTP 429, retry: true. Too many requests. Wait for the time in Retry-After, then send again.
const RATE_LIMITED := "rate_limited"
## HTTP 500, retry: true. Something failed on our side. Send again with backoff, and quote the request_id if it persists.
const SERVER_ERROR := "server_error"
## HTTP 503, retry: true. We cannot serve this right now, or this feature is not enabled here. Retry with backoff a few times, then stop.
const UNAVAILABLE := "unavailable"
## SDK-only (status 0), retry: true. No HTTP response, including the timeout.
const NETWORK_ERROR := "network_error"
## SDK-only (status 0), retry: false. The options were refused before anything was sent.
const INVALID_CONFIGURATION := "invalid_configuration"
## SDK-only (status 0), retry: false. A server credential is compiled into this game. Issue a client key.
const SERVER_CREDENTIAL_IN_GAME_BUILD := "server_credential_in_game_build"

## Every code above, in spec order.
const ALL: Array[String] = [
	"unauthenticated",
	"invalid_credentials",
	"token_expired",
	"forbidden",
	"insufficient_scope",
	"plan_limit_reached",
	"player_limit_reached",
	"validation_error",
	"bad_request",
	"not_found",
	"idempotency_conflict",
	"idempotency_key_required",
	"conflict",
	"insufficient_balance",
	"quota_exceeded",
	"coin_ceiling_reached",
	"not_production",
	"currency_not_in_release",
	"balance_cap_exceeded",
	"reward_limit_reached",
	"insufficient_items",
	"item_not_in_release",
	"item_not_consumable",
	"item_not_equippable",
	"item_not_chargeable",
	"insufficient_charges",
	"entry_cost_not_in_release",
	"entry_not_charged",
	"entry_already_refunded",
	"wheel_not_in_release",
	"no_spins_remaining",
	"listing_not_in_release",
	"purchase_limit_reached",
	"listing_not_available",
	"box_not_in_release",
	"too_many_pulls",
	"voucher_not_available",
	"voucher_out_of_stock",
	"redemption_limit_reached",
	"save_too_large",
	"save_slots_exhausted",
	"document_too_large",
	"document_limit_reached",
	"room_value_too_large",
	"room_key_limit_reached",
	"no_active_release",
	"rate_limited",
	"server_error",
	"unavailable",
	"network_error",
	"invalid_configuration",
	"server_credential_in_game_build",
]
