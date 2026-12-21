class_name MWJson
extends RefCounted
## Our own JSON layer Internal: games use models, not this.
##
## Why not JSON.stringify: it writes 2.0 for a whole float and loses digits on others. Godot's
## parser also reads every number as a float, so decoding is only half the story:
##   decode  parse() gives raw data; a model's from_dict coerces by schema type. Only free-form
##           data (event data, document data, room value, session outcome) goes through
##           normalize(): a whole float with |x| <= 2^53 becomes int, as 2.0 and 2 are one value
##           in JavaScript. A consequence games must know: int / int truncates in GDScript.
##   encode  a hand-written writer: keys in insertion order; strings escaped per RFC 8259; int as
##           digits; a whole float with |x| <= 2^53 as an integer; every other float by the
##           shortest text that parses back bit-equal, in JavaScript's Number.toString form.
##           NaN, infinity and unsupported types are refused as invalid_configuration.
## Integers beyond 2^53 survive the writer exactly (GDScript int is 64-bit) but not the parser.

## 2^53. Whole floats up to here are exact integers.
const MAX_SAFE := 9007199254740992.0
const MAX_DEPTH := 64
const FILTER_OPS := ["eq", "ne", "gt", "gte", "lt", "lte"]

static var _needs_escape: RegEx = null
static var _fail_reason := ""
static var _fail_path := PackedStringArray()


# ---------------------------------------------------------------- decode

## Raw parse. {ok: bool, value: Variant}. Numbers are floats; hand the value to a model's
## from_dict, or to normalize() when it is free-form.
static func parse(text: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK:
		return {"ok": false, "value": null}
	return {"ok": true, "value": j.data}


## The whole-number rule for free-form data. Returns a copy; the input is not changed.
static func normalize(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			if is_finite(v) and absf(v) <= MAX_SAFE and v == floorf(v):
				return int(v)
			return v
		TYPE_ARRAY:
			var out := []
			for it in v:
				out.append(normalize(it))
			return out
		TYPE_DICTIONARY:
			var outd := {}
			for k in v:
				outd[k] = normalize(v[k])
			return outd
	return v


# ---------------------------------------------------------------- encode

## Writes `v` as JSON text. value: String. A refusal names the path, never the value (it may be a secret).
static func encode(v: Variant) -> MagicweaveResult:
	_fail_reason = ""
	_fail_path = PackedStringArray()
	var parts := PackedStringArray()
	if not _enc(v, parts, 0):
		var path := "$"
		for i in range(_fail_path.size() - 1, -1, -1):
			path += _fail_path[i]
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("cannot write JSON at %s: %s" % [path, _fail_reason]))
	return MagicweaveResult.success("".join(parts))


## The same, as UTF-8 bytes (value: PackedByteArray), the form a request body is sent in.
static func encode_utf8(v: Variant) -> MagicweaveResult:
	var r := encode(v)
	if r.ok:
		r.value = (r.value as String).to_utf8_buffer()
	return r


static func _fail(reason: String) -> bool:
	_fail_reason = reason
	return false


static func _enc(v: Variant, parts: PackedStringArray, depth: int) -> bool:
	if depth > MAX_DEPTH:
		return _fail("nested deeper than %d levels (a cycle?)" % MAX_DEPTH)
	match typeof(v):
		TYPE_NIL:
			parts.append("null")
		TYPE_BOOL:
			parts.append("true" if v else "false")
		TYPE_INT:
			parts.append(str(v))
		TYPE_FLOAT:
			var t := number_text(v)
			if t == "":
				return _fail("NaN, infinity and numbers that cannot be written exactly are not valid JSON")
			parts.append(t)
		TYPE_STRING, TYPE_STRING_NAME:
			parts.append(quote(String(v)))
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, \
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			var arr: Array = Array(v)
			parts.append("[")
			for i in arr.size():
				if i > 0:
					parts.append(",")
				if not _enc(arr[i], parts, depth + 1):
					_fail_path.append("[%d]" % i)
					return false
			parts.append("]")
		TYPE_DICTIONARY:
			parts.append("{")
			var first := true
			for k in v:
				if typeof(k) != TYPE_STRING and typeof(k) != TYPE_STRING_NAME:
					return _fail("object keys must be strings")
				if not first:
					parts.append(",")
				first = false
				parts.append(quote(String(k)))
				parts.append(":")
				if not _enc(v[k], parts, depth + 1):
					_fail_path.append("." + String(k))
					return false
			parts.append("}")
		TYPE_OBJECT:
			if is_instance_valid(v) and v.has_method("to_dict"):
				return _enc(v.to_dict(), parts, depth + 1)
			return _fail("an object that is not a model cannot be written")
		_:
			return _fail("%s cannot be written as JSON" % type_string(typeof(v)))
	return true


## A JSON string literal: `"`, `\` and control characters escaped (controls as \u00xx),
## everything else left as it is (the body is UTF-8).
static func quote(s: String) -> String:
	if _needs_escape == null:
		_needs_escape = RegEx.create_from_string("[\\x01-\\x1f\"\\\\]")
	if _needs_escape.search(s) == null:
		return "\"" + s + "\""
	var out := s.replace("\\", "\\\\").replace("\"", "\\\"")
	for i in range(1, 32):
		out = out.replace(char(i), "\\u%04x" % i)
	return "\"" + out + "\""


# ---------------------------------------------------------------- numbers

## JavaScript's Number.prototype.toString for a finite double; "" when x is NaN or infinite.
static func number_text(x: float) -> String:
	if not is_finite(x):
		return ""
	if x == 0.0:
		return "0"  # also -0.0
	var neg := x < 0.0
	var a := absf(x)
	var sign_text := "-" if neg else ""
	if a <= MAX_SAFE and a == floorf(a):
		return sign_text + str(int(a))
	var found := _shortest(a)
	return sign_text + _js_form(found[0], found[1])


## The shortest digit string that reads back as exactly `a`, and the decimal exponent of its first
## digit: [digits, exp10], meaning d.ddd x 10^exp10. Tries 1 to 17 significant digits and keeps the
## first whose nearest decimal lies inside the rounding interval of `a`. Done in exact integer
## arithmetic (base 1e9 limbs) rather than by printing and parsing back, because Godot's own
## String.num caps its decimals and its text-to-float is not exactly rounded at large exponents,
## so a parse-back test would pass or fail on the wrong double.
static func _shortest(a: float) -> Array:
	var buf := PackedByteArray()
	buf.resize(8)
	buf.encode_double(0, a)
	var bits := buf.decode_u64(0)
	var be := (bits >> 52) & 0x7ff
	var frac := bits & 0xfffffffffffff
	var m := frac if be == 0 else (frac | (1 << 52))
	var q := -1074 if be == 0 else be - 1075
	# a = m * 2^q. Work in units of 2^(q-2): a = 4m, the halfway points to the neighbours are 4m +- 2
	# (the lower one is 4m - 1 at a power of two, where the gap below is half as wide).
	var q2 := q - 2
	var n_low := 4 * m - (1 if (frac == 0 and be > 1) else 2)
	var scale := maxi(0, -q2)  # the exact value is K * 10^-scale
	var ka := _exact(4 * m, q2)
	var kl := _exact(n_low, q2)
	var kh := _exact(4 * m + 2, q2)
	var inclusive := m % 2 == 0  # ties in the reader round to even
	var width := ka.length()
	var wide := maxi(width, kh.length()) + 1  # every number below is zero-padded to this, then compared as text
	kl = kl.lpad(wide, "0")
	kh = kh.lpad(wide, "0")
	var top := width - 1 - scale  # decimal exponent of the first digit of a
	var max_p := mini(17, width)
	for p in range(1, max_p + 1):
		var head := ka.substr(0, p)
		var rest := ka.substr(p)
		var drop := width - p
		var down := head + "0".repeat(drop)
		var up_head := _incr(head)
		var up := up_head + "0".repeat(drop)
		var up_first := false
		if drop > 0:
			var half := "5" + "0".repeat(drop - 1)
			up_first = rest > half or (rest == half and int(head[head.length() - 1]) % 2 == 1)
		var order: Array = [up, down] if up_first else [down, up]
		for cand in order:
			if _inside((cand as String).lpad(wide, "0"), kl, kh, inclusive):
				var is_up: bool = cand == up and cand != down
				var digits: String = up_head if is_up else head
				var e := top + (1 if digits.length() > p else 0)
				digits = digits.rstrip("0")
				return [digits if digits != "" else "0", e]
	# Unreachable for a finite double: at p == width the candidate is `a` itself.
	return [ka.rstrip("0"), top]


static func _inside(c: String, low: String, high: String, inclusive: bool) -> bool:
	if inclusive:
		return c >= low and c <= high
	return c > low and c < high


## Decimal string of n * 2^e (the integer part's digits scaled so the value is K * 10^-max(0,-e)):
## for e >= 0 it is n * 2^e; for e < 0 it is n * 5^-e (n * 2^e = n * 5^-e / 10^-e).
static func _exact(n: int, e: int) -> String:
	var limbs := PackedInt64Array()
	var rest := n
	while rest > 0:
		limbs.append(rest % 1000000000)
		rest /= 1000000000
	var factor := 2 if e >= 0 else 5
	var times := absi(e)
	# the largest power of the factor that keeps limb * chunk + carry inside int64
	var step := 30 if factor == 2 else 13
	while times > 0:
		var k := mini(step, times)
		_mul_small(limbs, int(pow(factor, k)))
		times -= k
	var s := str(limbs[limbs.size() - 1])
	for i in range(limbs.size() - 2, -1, -1):
		s += "%09d" % limbs[i]
	return s


static func _mul_small(limbs: PackedInt64Array, mul: int) -> void:
	var carry := 0
	for i in limbs.size():
		var v := limbs[i] * mul + carry
		limbs[i] = v % 1000000000
		carry = v / 1000000000
	while carry > 0:
		limbs.append(carry % 1000000000)
		carry /= 1000000000


## A decimal digit string plus one (the string may grow by a digit).
static func _incr(digits: String) -> String:
	var i := digits.length() - 1
	var out := digits
	while i >= 0:
		if out[i] == "9":
			out = out.substr(0, i) + "0" + out.substr(i + 1)
			i -= 1
		else:
			return out.substr(0, i) + str(int(out[i]) + 1) + out.substr(i + 1)
	return "1" + out


## Number.prototype.toString layout for `digits` x 10^(e - n + 1): plain decimal when 1e-7 < |x| < 1e21,
## else exponent form (1e-7, 1e+21).
static func _js_form(digits: String, e: int) -> String:
	var n := digits.length()
	var k := e + 1  # position of the decimal point relative to the first digit
	if n <= k and k <= 21:
		return digits + "0".repeat(k - n)
	if 0 < k and k <= 21:
		return digits.substr(0, k) + "." + digits.substr(k)
	if -6 < k and k <= 0:
		return "0." + "0".repeat(-k) + digits
	var mant := digits.substr(0, 1) + ("." + digits.substr(1) if n > 1 else "")
	var e10 := k - 1
	return mant + "e" + ("+" if e10 >= 0 else "-") + str(absi(e10))


# ---------------------------------------------------------------- query and path text

## encodeURIComponent, exactly: letters, digits and - _ . ! ~ * ' ( ) stay, every other UTF-8
## byte is %XX (so "/" is %2F and a space %20). String.uri_encode() escapes !'()*, so it is not used.
static func uri_component(s: String) -> String:
	var out := PackedStringArray()
	for b in s.to_utf8_buffer():
		if (b >= 0x30 and b <= 0x39) or (b >= 0x41 and b <= 0x5a) or (b >= 0x61 and b <= 0x7a) \
				or b == 0x2d or b == 0x5f or b == 0x2e or b == 0x21 or b == 0x7e or b == 0x2a \
				or b == 0x27 or b == 0x28 or b == 0x29:
			out.append(char(b))
		else:
			out.append("%%%02X" % b)
	return "".join(out)


## One document filter as the `filter` query value, before URL-encoding:
## `field:op:<JSON of value>`, or `field:exists` (no value). value: String.
static func filter_text(f: Dictionary) -> MagicweaveResult:
	var field: Variant = f.get("field", null)
	var op: Variant = f.get("op", null)
	if typeof(field) != TYPE_STRING or field == "":
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("a filter needs a string \"field\""))
	if typeof(op) != TYPE_STRING or not (op == "exists" or op in FILTER_OPS):
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("filter op must be one of eq ne gt gte lt lte exists"))
	if op == "exists":
		return MagicweaveResult.success("%s:exists" % field)
	if not f.has("value"):
		return MagicweaveResult.failure(MagicweaveError.invalid_configuration("filter op %s needs a \"value\"" % op))
	var j := encode(f["value"])
	if not j.ok:
		return j
	return MagicweaveResult.success("%s:%s:%s" % [field, op, j.value])
