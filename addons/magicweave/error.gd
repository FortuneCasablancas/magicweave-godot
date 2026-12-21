class_name MagicweaveError
extends RefCounted
## The one error every failed call carries. Branch on `code`, never on `message`.
## Codes are constants: MagicweaveErrorCodes.INSUFFICIENT_BALANCE.

## HTTP status; 0 when there was no response or when the SDK refused an answer.
var status: int = 0
var code: String = ""
var message: String = ""
## Empty when the server sent none.
var hint: String = ""
var docs_url: String = ""
var request_id: String = ""
## Seconds from a Retry-After header, or null.
var retry_after: Variant = null
## Set by the session when a refresh was refused.
var is_session_ended: bool = false

## A 5xx, rate_limited, or no HTTP response at all (network_error). Nothing else.
## Never when the session has ended, whatever the status.
var is_retryable: bool:
	get:
		if is_session_ended:
			return false
		return status >= 500 or code == "rate_limited" or (status == 0 and code == "network_error")

## Status 401, or code unauthenticated / token_expired.
var is_auth_failure: bool:
	get:
		return status == 401 or code == "unauthenticated" or code == "token_expired"

## Code forbidden or insufficient_scope.
var is_permission_failure: bool:
	get:
		return code == "forbidden" or code == "insufficient_scope"


static func make(p_status: int, p_code: String, p_message: String, p_hint: String = "",
		p_docs_url: String = "", p_request_id: String = "", p_retry_after: Variant = null) -> MagicweaveError:
	var e := MagicweaveError.new()
	e.status = p_status
	e.code = p_code
	e.message = p_message
	e.hint = p_hint
	e.docs_url = p_docs_url
	e.request_id = p_request_id
	e.retry_after = p_retry_after
	return e


## No HTTP response, including the timeout.
static func network_error(p_message: String) -> MagicweaveError:
	return make(0, "network_error", p_message)


## The options or an argument were refused before anything was sent. Never put a secret in the message.
static func invalid_configuration(p_message: String, p_hint: String = "") -> MagicweaveError:
	return make(0, "invalid_configuration", p_message, p_hint)


func is_code(other: String) -> bool:
	return code == other


## Snake_case wire shape: absent fields are left out, never null.
func to_dict() -> Dictionary:
	var d := {"status": status, "code": code, "message": message}
	if hint != "":
		d["hint"] = hint
	if docs_url != "":
		d["docs_url"] = docs_url
	if request_id != "":
		d["request_id"] = request_id
	if retry_after != null:
		d["retry_after"] = retry_after
	d["is_retryable"] = is_retryable
	d["is_auth_failure"] = is_auth_failure
	d["is_permission_failure"] = is_permission_failure
	d["is_session_ended"] = is_session_ended
	return d


func _to_string() -> String:
	return "MagicweaveError(%s, status %d: %s)" % [code, status, message]
