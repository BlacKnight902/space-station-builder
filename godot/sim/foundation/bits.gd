## 32-bit unsigned integer arithmetic that matches JavaScript bit for bit.
## GDScript ints are signed 64-bit; every result here is masked back to 0..2^32-1.
extends RefCounted

const MASK := 0xFFFFFFFF


## Math.imul(a, b) >>> 0, computed in 16-bit halves so no product exceeds 2^48.
static func imul32(a: int, b: int) -> int:
	a &= MASK
	b &= MASK
	var a_lo := a & 0xFFFF
	var a_hi := a >> 16
	var b_lo := b & 0xFFFF
	var b_hi := b >> 16
	var mid := ((a_hi * b_lo + a_lo * b_hi) & 0xFFFF) << 16
	return (a_lo * b_lo + mid) & MASK


## FNV-1a over UTF-16 code units, as the JavaScript reference hashes charCodeAt().
static func fnv1a(text: String) -> int:
	var h := 0x811c9dc5
	var buf := text.to_utf16_buffer()
	var i := 0
	var n := buf.size()
	while i < n:
		h ^= buf[i] | (buf[i + 1] << 8)
		# h * 16777619 mod 2^32, where 16777619 = 2^24 + 403
		h = ((h << 24) + h * 403) & MASK
		i += 2
	return h


static func hex8(v: int) -> String:
	return "%08x" % (v & MASK)
