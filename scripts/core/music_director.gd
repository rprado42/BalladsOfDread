class_name MusicDirector
extends RefCounted
## Decides which track should play: base track, chase override while any minion
## chases, and a lock (bard song) that nothing overrides.

var base: StringName = &""
var locked := false
var _chasers := {}  # instance id -> true

func set_base(name: StringName, lock := false) -> void:
	base = name
	locked = lock

func set_chasing(id: int, on: bool) -> void:
	if on:
		_chasers[id] = true
	else:
		_chasers.erase(id)

func clear_chasers() -> void:
	_chasers.clear()

func chaser_count() -> int:
	return _chasers.size()

func effective() -> StringName:
	if not locked and not _chasers.is_empty():
		return &"chase"
	return base
