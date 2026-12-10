## Station audio (presentation only). An ambient bed per room type, quieter at night
## and rougher as the room's equipment wears; one-shot sounds from event cues.
## All sound is synthesised here (no asset files yet). Space is silent: every
## sound is what the crew would hear inside the hull.
extends Node

const RATE := 22050
const SHOTS := ["alarm", "warn", "chime", "door", "tool", "toll", "click"]

var ambient_player: AudioStreamPlayer
var shot_players: Array = []
var _shots: Dictionary = {}
var _playback: AudioStreamGeneratorPlayback
var _phase := 0.0
var _noise := 0.0
var _seed := 1
## Set by the app from read models.
var room_type := ""
var night := false
var wear := 0.0  # 0 = like new, 1 = worn out
var muted := false
var last_shot := ""


var _built := false


func _ready() -> void:
	setup()


## Builds the nodes once. Called by the app directly as well, because nodes added
## before the main loop starts (headless tests) are not readied by the engine.
func setup() -> void:
	if _built:
		return
	_built = true
	for n in SHOTS:
		_shots[n] = _make_shot(n)
	ambient_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.25
	ambient_player.stream = gen
	ambient_player.volume_db = -18.0
	add_child(ambient_player)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		shot_players.append(p)


func play(name: String) -> void:
	last_shot = name
	if muted or not _shots.has(name):
		return
	for p in shot_players:
		if not p.playing:
			p.stream = _shots[name]
			p.play()
			return


func set_room(type: String) -> void:
	room_type = type
	if type == "" or muted:
		ambient_player.stop()
		_playback = null
		return
	if not ambient_player.playing:
		ambient_player.play()
		_playback = ambient_player.get_stream_playback()


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var base: float = {"farm": 60.0, "workshop": 50.0, "common": 70.0, "habitat": 55.0}.get(room_type, 58.0)
	var level := (0.25 if night else 0.4) * (1.0 + wear)
	var frames := _playback.get_frames_available()
	for i in frames:
		_phase = fmod(_phase + base / RATE, 1.0)
		_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
		_noise = _noise * 0.97 + (float(_seed) / 0x7fffffff - 0.5) * 0.03
		var hum := sin(_phase * TAU) * 0.5 + sin(_phase * TAU * 2.0) * 0.2
		var rattle := sin(_phase * TAU * 7.0) * 0.08 * wear
		var v := (hum + rattle + _noise * 6.0) * level * 0.3
		_playback.push_frame(Vector2(v, v))


static func _make_shot(name: String) -> AudioStreamWAV:
	var parts: Array = {
		"alarm": [[880.0, 0.18], [660.0, 0.18], [880.0, 0.18], [660.0, 0.18]],
		"warn": [[520.0, 0.12], [0.0, 0.06], [520.0, 0.12]],
		"chime": [[660.0, 0.12], [880.0, 0.12], [1320.0, 0.3]],
		"door": [[-1.0, 0.25]],
		"tool": [[-2.0, 0.08], [0.0, 0.05], [-2.0, 0.08]],
		"toll": [[196.0, 1.2]],
		"click": [[1200.0, 0.03]],
	}[name]
	var data := PackedByteArray()
	var seed := 7
	for p in parts:
		var n := int(p[1] * RATE)
		for i in n:
			var t := float(i) / RATE
			var env := minf(1.0, t * 80.0) * minf(1.0, (p[1] - t) * 20.0)
			var v := 0.0
			if p[0] > 0.0:
				v = sin(t * p[0] * TAU) * env * (exp(-t * 2.5) if name == "toll" else 1.0)
			elif p[0] < 0.0:
				seed = (seed * 1103515245 + 12345) & 0x7fffffff
				var noise := float(seed) / 0x7fffffff * 2.0 - 1.0
				v = noise * env * exp(-t * (14.0 if p[0] == -1.0 else 40.0)) * (0.8 if p[0] == -1.0 else 0.5)
			var s := int(clampf(v * 0.6, -1.0, 1.0) * 32767.0)
			data.append(s & 0xff)
			data.append((s >> 8) & 0xff)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
