## Deterministic calibrated sensor measurement transform.
## Noise is an explicit supplied sample, not hidden RNG.
extends RefCounted

const MAX_ABS_VALUE := 1000000000000
const MAX_GAIN_PERMILLE := 1000000


static func measure(true_value: int, sensor: Dictionary, noise_sample: int = 0) -> Dictionary:
	var gain: int = int(sensor.get("gain_permille", -1))
	var offset: int = int(sensor.get("offset", 0))
	var bias: int = int(sensor.get("bias", 0))
	var uncertainty: int = int(sensor.get("uncertainty", -1))
	var resolution: int = int(sensor.get("resolution", 0))
	var minimum: int = int(sensor.get("minimum", -2147483647))
	var maximum: int = int(sensor.get("maximum", 2147483647))
	var calibration_version: String = str(sensor.get("calibration_version", ""))
	if gain < 0 or gain > MAX_GAIN_PERMILLE or abs(true_value) > MAX_ABS_VALUE or abs(offset) > MAX_ABS_VALUE or abs(bias) > MAX_ABS_VALUE or abs(noise_sample) > MAX_ABS_VALUE or uncertainty < 0 or uncertainty > MAX_ABS_VALUE or resolution <= 0 or resolution > MAX_ABS_VALUE or maximum < minimum or abs(minimum) > MAX_ABS_VALUE or abs(maximum) > MAX_ABS_VALUE or calibration_version.is_empty():
		return {"ok": false, "reason": "invalid-sensor-calibration"}
	var raw := int((true_value * gain) / 1000) + offset + bias + noise_sample
	var saturated := raw < minimum or raw > maximum
	raw = clampi(raw, minimum, maximum)
	var measured := int(raw / resolution) * resolution
	return {
		"ok": true,
		"value": measured,
		"uncertainty": uncertainty,
		"saturated": saturated,
		"calibration_version": calibration_version,
	}
