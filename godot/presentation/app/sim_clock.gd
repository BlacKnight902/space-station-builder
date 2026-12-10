## SimClock (ADR-0011 point 4): turns real time into whole simulation ticks.
## Only whole ticks reach the session, so frame rate and pauses cannot change
## outcomes (tested by the session suite). partial_tick is for interpolation only.
extends Node

signal advanced(ticks: int)

const SPEEDS := [1, 4, 16, 60]  # ticks (game minutes) per real second
const MAX_PER_FRAME := 240

var session: RefCounted
var paused := true
var speed_index := 1
var partial_tick := 0.0  # 0..1, how far real time is into the next tick


func speed() -> int:
	return SPEEDS[speed_index]


func set_speed(i: int) -> void:
	speed_index = clampi(i, 0, SPEEDS.size() - 1)


func _process(delta: float) -> void:
	step(delta)


## Advances by real seconds. Returns the whole ticks advanced.
func step(delta: float) -> int:
	if paused or session == null:
		return 0
	partial_tick += maxf(delta, 0.0) * speed()
	var n := int(partial_tick)
	partial_tick -= n
	n = mini(n, MAX_PER_FRAME)  # a long stall does not fast-forward the world
	if n > 0:
		session.advance(n)
		advanced.emit(n)
	return n


## Advances an exact number of ticks (the +1 minute and +1 hour buttons, tests).
func advance(n: int) -> void:
	if session == null or n <= 0:
		return
	session.advance(n)
	advanced.emit(n)
