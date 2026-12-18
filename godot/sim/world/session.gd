## The session: the only object presentation holds (ADR-0011).
## It owns the world and is the only way for anything outside the simulation to
## advance time, issue commands, save and load, read state, or follow events.
## Presentation never receives the world dictionary; every read is a fresh copy.
extends RefCounted

const World = preload("res://sim/world/world.gd")
const Views = preload("res://sim/world/views.gd")
const ReadModels = preload("res://sim/world/read_models.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")
const Profiles = preload("res://sim/environment/profiles.gd")
const Canon = preload("res://sim/foundation/canon.gd")

const SessionScript = preload("res://sim/world/session.gd")

var _world: Dictionary
var _scenario := ""  # the founding data path this world was made from ("" = default)
var _header := {}  # the header of the save this session was loaded from, if any


## A new world. founding_path "" uses the default founding (the breach slice).
static func create(seed_text: String, founding_path: String = "") -> RefCounted:
	var s = SessionScript.new()
	s._world = World.create(seed_text, Scenarios.founding(founding_path) if founding_path != "" else {})
	s._scenario = founding_path
	return s


## A hash of the data a world is made from: its founding file and the station profiles.
## A save made with different data still loads, but the mismatch is reported.
static func content_hash(founding_path: String) -> String:
	var path := founding_path if founding_path != "" else Scenarios.DEFAULT_FOUNDING
	return Canon.hash_of({"founding": Scenarios.founding(path), "profiles": Profiles.all()})


## A session from save text. Returns {ok, session} or {ok: false, error}.
static func from_save(text: String) -> Dictionary:
	var r := Persistence.load_text(text)
	if not r.ok:
		return r
	var s = SessionScript.new()
	s._world = r.world
	s._header = r.header
	s._scenario = str(r.header.get("scenario", ""))
	return {"ok": true, "session": s, "header": r.header.duplicate(true), "content_matches": s.content_matches()}


# ---------------------------------------------------------------- time

func tick() -> int:
	return _world.foundation.tick


## Advances n whole ticks. The only way time moves.
func advance(n: int) -> void:
	for i in n:
		World.tick(_world)


## Advances to an absolute tick (no-op if already there or past it).
func run_to(to_tick: int) -> void:
	World.run(_world, to_tick)


# ---------------------------------------------------------------- commands

## A player command for the next tick, through the one command pipeline.
## Returns a copy of the queued command.
func issue(type: String, args: Dictionary) -> Dictionary:
	return World.issue(_world, type, args).duplicate(true)


# ---------------------------------------------------------------- saving

## Save text with a header. game_version is supplied by the application.
func save_text(game_version: String = "") -> String:
	return Persistence.save_with_header(_world, {
		"format": _world.format,
		"gameVersion": game_version,
		"savedAtTick": _world.foundation.tick,
		"seed": _world.foundation.seed,
		"scenario": _scenario,
		"contentHash": content_hash(_scenario),
	})


## The header of the save this session came from ({} for a new world).
func header() -> Dictionary:
	return _header.duplicate(true)


## False when this world was saved from different founding or profile data than
## the build now has. True for new worlds and for saves without a header.
func content_matches() -> bool:
	if not _header.has("contentHash"):
		return true
	return _header.contentHash == content_hash(_scenario)


## Replaces this session's world from save text. Returns {ok} or {ok: false, error}.
## Callers following events should reset their cursor to latest_cursor() afterwards.
func load_text(text: String) -> Dictionary:
	var r := Persistence.load_text(text)
	if not r.ok:
		return r
	_world = r.world
	_header = r.header
	_scenario = str(r.header.get("scenario", ""))
	return {"ok": true, "content_matches": content_matches()}


# ---------------------------------------------------------------- identity of state

## Full canonical hash of the world (tests, diagnostics).
func state_hash() -> String:
	return World.full_hash(_world)


## Cheaper hash shown in the console.
func quick_hash() -> String:
	return World.quick_hash(_world)


# ---------------------------------------------------------------- read models

## Station overview: places, doors, equipment, stocks, headcounts, alerts.
func station() -> Dictionary:
	return ReadModels.station(_world)


## One place: its conditions, occupants with activity, equipment and doors.
func room(place: String) -> Dictionary:
	return ReadModels.room(_world, place)


## One piece of equipment.
func equipment(id: String) -> Dictionary:
	return ReadModels.equipment(_world, id)


## Work tasks, available offers and assignment states for Mission Control.
func work() -> Dictionary:
	return World.conditions(_world).get("work", {}).duplicate(true)


## Mission Control's view of everyone. All Mission Control reads pass through
## here, so a later knowledge filter (owner decision O4) has one place to go.
func mission() -> Dictionary:
	return Views.mission(_world)


## What one person knows, plus their needs and relationships.
func person(id: String) -> Dictionary:
	return Views.crew_member(_world, id)


## The most recent events (person.moved excluded), newest first.
func record(limit: int) -> Array:
	return Views.record(_world, limit)


## The chain of causes behind an event.
func because(event_id: String) -> Array:
	return Views.because(_world, event_id)


# ---------------------------------------------------------------- event feed

## The cursor after the newest committed event. A view that starts (or a game
## that was just loaded) begins here, so old events are not replayed as cues.
func latest_cursor() -> int:
	return _world.foundation.log.size()


## Committed events after `cursor`, oldest first, as copies.
## Returns {events, cursor}; pass the returned cursor next time.
## Events are committed in id order and never change, so each is delivered once.
func events_since(cursor: int, limit: int = 1000) -> Dictionary:
	var log: Array = _world.foundation.log
	var start := clampi(cursor, 0, log.size())
	var stop := mini(log.size(), start + maxi(limit, 0))
	var out := []
	for i in range(start, stop):
		out.append(log[i].duplicate(true))
	return {"events": out, "cursor": stop}
