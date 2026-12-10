## Simulation foundation: time, identity, randomness, causal history and the
## player's command log. Depends on nothing outside sim/foundation.
extends RefCounted

const Rng = preload("res://sim/foundation/rng.gd")

const FORMAT_VERSION := 1
const DAY := 1440  # 1 tick = 1 game minute
const STREAMS := ["civ.panic", "civ.perception", "offstage.earth"]


static func create(seed_text: String) -> Dictionary:
	return {
		"seed": seed_text,
		"tick": 0,
		"rng": Rng.create_streams(seed_text, STREAMS),
		"ids": {"P": 0, "E": 0, "H": 0, "I": 0},
		"log": [],
		"pending": [],
		"commandLog": [],
	}
