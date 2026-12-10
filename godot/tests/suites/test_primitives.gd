## Foundation primitives against vectors exported from the JavaScript reference.
extends RefCounted

const H = preload("res://tests/harness.gd")
const Bits = preload("res://sim/foundation/bits.gd")
const Canon = preload("res://sim/foundation/canon.gd")
const Foundation = preload("res://sim/foundation/foundation.gd")
const Rng = preload("res://sim/foundation/rng.gd")
const JsonData = preload("res://sim/persistence/json_data.gd")

var fast := false
var completed := false


func run(t) -> void:
	var p = JsonData.read_file(H.repo_path("reference/fixtures/primitives.json"))
	t.begin("fnv1a")
	for v in p.fnv:
		t.eq(Bits.fnv1a(v.input), v.hash, "fnv1a(%s)" % JSON.stringify(v.input))
	t.begin("canonical json")
	for v in p.canon:
		t.eq(Canon.canon(v.input), v.canon, "canon text")
		t.eq(Canon.hash_of(v.input), v.hash, "canon hash")
	t.begin("rng streams")
	var f := Foundation.create("slice-1")
	for name in p.rng:
		t.eq(f.rng[name].s, p.rng[name].seedState, name + " seed state")
		var got := []
		for i in p.rng[name].values.size():
			got.append(Rng.next(f, name, 4294967296))
		t.eq(got, p.rng[name].values, name + " first 16 values")
	t.begin("imul32 edge cases")
	# Values computed with JavaScript Math.imul(a, b) >>> 0
	t.eq(Bits.imul32(0xFFFFFFFF, 0xFFFFFFFF), 1, "(-1)*(-1)")
	t.eq(Bits.imul32(0x80000000, 2), 0, "overflow to zero")
	t.eq(Bits.imul32(0x12345678, 0x9abcdef0), 0x242d2080, "mixed")
	t.eq(Bits.imul32(0x7fffffff, 0x7fffffff), 1, "max positive squared")
	t.begin("json numbers")
	var d = JsonData.parse("{\"a\": 4294967295, \"b\": -2147483648, \"c\": [1, 2.0]}")
	t.eq(typeof(d.a), TYPE_INT, "whole numbers parse as int")
	t.eq(d.a, 4294967295, "uint32 max survives")
	t.eq(typeof(d.c[1]), TYPE_INT, "2.0 normalised to int")
	completed = true
