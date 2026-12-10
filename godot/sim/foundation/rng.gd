## Named random streams (mulberry32), one per system, each seeded from the
## master seed and the stream's name. Stream state lives in the world state, so
## it is saved, loaded and hashed with everything else.
extends RefCounted

const Bits = preload("res://sim/foundation/bits.gd")
const MASK := 0xFFFFFFFF


static func create_streams(seed_text: String, names: Array) -> Dictionary:
	var rng := {}
	for n in names:
		rng[n] = {"s": Bits.fnv1a(seed_text + ":" + n)}
	return rng


## Next value from stream `name`, in 0..n-1. Mirrors Foundation.rand() exactly.
static func next(f: Dictionary, name: String, n: int) -> int:
	assert(f.rng.has(name), "Unknown RNG stream: " + name)
	var st: Dictionary = f.rng[name]
	var t: int = (st.s + 0x6d2b79f5) & MASK
	st.s = t
	t = Bits.imul32(t ^ (t >> 15), t | 1)
	t = t ^ ((t + Bits.imul32(t ^ (t >> 7), t | 61)) & MASK)
	return ((t ^ (t >> 14)) & MASK) % n
