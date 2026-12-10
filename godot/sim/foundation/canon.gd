## Canonical JSON: sorted keys at every level, no whitespace.
## Byte-identical to Foundation.canon() in the JavaScript reference for the value
## types the simulation stores (int, bool, null, String, Array, Dictionary).
extends RefCounted

const Bits = preload("res://sim/foundation/bits.gd")


static func canon(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT:
			return str(v)
		TYPE_FLOAT:
			# The simulation is integer-only; a float here is a bug upstream.
			assert(false, "Float in simulation state: %s" % v)
			return str(int(v))
		TYPE_STRING, TYPE_STRING_NAME:
			return quote(String(v))
		TYPE_ARRAY:
			var parts := PackedStringArray()
			for item in v:
				parts.append(canon(item))
			return "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			var keys: Array = v.keys()
			for k in keys:
				assert(typeof(k) == TYPE_STRING, "Non-string key in simulation state")
			keys.sort()
			var parts := PackedStringArray()
			for k in keys:
				parts.append(quote(k) + ":" + canon(v[k]))
			return "{" + ",".join(parts) + "}"
	assert(false, "Unsupported type in simulation state: %d" % typeof(v))
	return "null"


static var _special: RegEx


## JSON.stringify(string) for the escapes JavaScript emits.
static func quote(s: String) -> String:
	if _special == null:
		_special = RegEx.create_from_string("[\\x00-\\x1f\"\\\\]")
	if _special.search(s) == null:
		return "\"" + s + "\""
	var out := "\""
	for i in s.length():
		var c := s.unicode_at(i)
		match c:
			0x22: out += "\\\""
			0x5C: out += "\\\\"
			0x08: out += "\\b"
			0x0C: out += "\\f"
			0x0A: out += "\\n"
			0x0D: out += "\\r"
			0x09: out += "\\t"
			_:
				if c < 0x20:
					out += "\\u%04x" % c
				else:
					out += String.chr(c)
	return out + "\""


static func hash_of(v: Variant) -> String:
	return Bits.hex8(Bits.fnv1a(canon(v)))
