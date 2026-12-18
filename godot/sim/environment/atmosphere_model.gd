## Deterministic compartment gas-inventory kernel.
## This is a pure Environment model primitive. It is not yet wired into World state.
extends RefCounted

const GAS_CONSTANT_MILLI := 8314
const MAX_TOTAL_SPECIES_UMOL := 1000000000
const MAX_TEMPERATURE_MK := 1000000
const MAX_VOLUME_L := 1000000000


static func _valid_species_inventory(compartment: Dictionary) -> bool:
	var species: Dictionary = compartment.get("species_umol", {})
	if species.is_empty():
		return false
	var total := 0
	for species_id in species:
		if typeof(species[species_id]) != TYPE_INT or int(species[species_id]) < 0:
			return false
		total += int(species[species_id])
		if total > MAX_TOTAL_SPECIES_UMOL:
			return false
	return true


static func _sorted_keys(value: Dictionary) -> Array:
	var keys := value.keys()
	keys.sort()
	return keys


## Apply simultaneous species transfers. All amounts are micromoles.
## Transfer records: {from: compartment_id, to: compartment_id,
## species: "O2", amount_umol: integer}. Both endpoints are explicit
## control volumes; external boundaries must be represented as such.
static func transfer(compartments: Dictionary, transfers: Array) -> Dictionary:
	var next := compartments.duplicate(true)
	var outgoing := {}
	var incoming := {}
	for transfer_record in transfers:
		if typeof(transfer_record) != TYPE_DICTIONARY:
			return {"ok": false, "reason": "invalid-transfer"}
		var source: String = str(transfer_record.get("from", ""))
		var target: String = str(transfer_record.get("to", ""))
		var species: String = str(transfer_record.get("species", ""))
		var amount_value = transfer_record.get("amount_umol", -1)
		if typeof(amount_value) != TYPE_INT:
			return {"ok": false, "reason": "non-integer-transfer"}
		var amount: int = int(amount_value)
		if not compartments.has(source) or not compartments.has(target):
			return {"ok": false, "reason": "unknown-compartment"}
		if source == target or species.is_empty() or amount < 0:
			return {"ok": false, "reason": "invalid-transfer"}
		if not _valid_species_inventory(compartments[source]) or not _valid_species_inventory(compartments[target]):
			return {"ok": false, "reason": "missing-species-inventory"}
		if not compartments[source].species_umol.has(species):
			return {"ok": false, "reason": "unknown-source-species"}
		var source_key := source + "\u001f" + species
		var target_key := target + "\u001f" + species
		outgoing[source_key] = int(outgoing.get(source_key, 0)) + amount
		incoming[target_key] = int(incoming.get(target_key, 0)) + amount
	for key in _sorted_keys(outgoing):
		var parts: PackedStringArray = str(key).split("\u001f")
		var source: String = parts[0]
		var species: String = parts[1]
		if int(compartments[source].species_umol[species]) < int(outgoing[key]) or int(outgoing[key]) > MAX_TOTAL_SPECIES_UMOL:
			return {"ok": false, "reason": "insufficient-species-inventory"}
	for key in _sorted_keys(outgoing):
		var parts: PackedStringArray = str(key).split("\u001f")
		next[parts[0]].species_umol[parts[1]] -= int(outgoing[key])
	for key in _sorted_keys(incoming):
		if int(incoming[key]) > MAX_TOTAL_SPECIES_UMOL:
			return {"ok": false, "reason": "incoming-species-overflow"}
		var parts: PackedStringArray = str(key).split("\u001f")
		if not next[parts[0]].species_umol.has(parts[1]):
			next[parts[0]].species_umol[parts[1]] = 0
		next[parts[0]].species_umol[parts[1]] += int(incoming[key])
	for compartment_id in next:
		if not _valid_species_inventory(next[compartment_id]):
			return {"ok": false, "reason": "compartment-species-overflow"}
	return {"ok": true, "compartments": next}


## Derive total and partial pressure in millipascals from micromoles,
## millikelvin and integer litres. The gas constant is rounded to 0.001 J/mol/K.
static func pressures(compartment: Dictionary) -> Dictionary:
	var volume_l: int = int(compartment.get("volume_l", 0))
	var temperature_mk: int = int(compartment.get("temperature_mk", 0))
	var species: Dictionary = compartment.get("species_umol", {})
	if volume_l <= 0 or volume_l > MAX_VOLUME_L or temperature_mk <= 0 or temperature_mk > MAX_TEMPERATURE_MK or not _valid_species_inventory(compartment):
		return {"ok": false, "reason": "invalid-compartment-state"}
	var partial := {}
	var total_umol := 0
	for species_id in _sorted_keys(species):
		var amount: int = int(species[species_id])
		if amount < 0:
			return {"ok": false, "reason": "negative-species-inventory"}
		total_umol += amount
		partial[species_id] = int((amount * GAS_CONSTANT_MILLI * temperature_mk) / (1000000 * volume_l))
	var total := int((total_umol * GAS_CONSTANT_MILLI * temperature_mk) / (1000000 * volume_l))
	return {"ok": true, "total_pressure_mpa": total, "partial_pressure_mpa": partial}
