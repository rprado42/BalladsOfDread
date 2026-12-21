class_name AmbienceScheduler
extends RefCounted
## Fires random one-shot names at MIN..MAX second intervals (tick returns a name or &"").

const MIN_INTERVAL := 30.0
const MAX_INTERVAL := 90.0

var sounds: Array[StringName] = []
var rng := RandomNumberGenerator.new()
var _left := 0.0

func _init(p_sounds: Array[StringName] = [], p_seed := -1) -> void:
	sounds = p_sounds
	if p_seed >= 0:
		rng.seed = p_seed
	else:
		rng.randomize()
	_left = next_interval()

func next_interval() -> float:
	return rng.randf_range(MIN_INTERVAL, MAX_INTERVAL)

func time_left() -> float:
	return _left

func tick(delta: float) -> StringName:
	if sounds.is_empty():
		return &""
	_left -= delta
	if _left > 0.0:
		return &""
	_left = next_interval()
	return sounds[rng.randi() % sounds.size()]
