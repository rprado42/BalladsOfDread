class_name MinionBrain
extends RefCounted
## Pure state machine for minion AI: patrol | investigate | chase | search.

const LOSE_SIGHT_TIME := 5.0
const QUIET_TIME := 8.0
const STUCK_TIMEOUT := 4.0

var state: StringName = &"patrol"
var last_noise := Vector3.ZERO
var _lost_sight := 0.0
var _quiet := 0.0
var _stuck := 0.0

func tick(delta: float, sees_player: bool, heard_noise: Vector3, has_noise: bool) -> StringName:
	if sees_player:
		state = &"chase"
		_lost_sight = 0.0
		_quiet = 0.0
		return state
	if has_noise:
		last_noise = heard_noise
		_quiet = 0.0
		if state != &"chase":
			state = &"investigate"
		return state
	match state:
		&"chase":
			_lost_sight += delta
			if _lost_sight >= LOSE_SIGHT_TIME:
				state = &"search"
				_quiet = 0.0
		&"investigate", &"search":
			_quiet += delta
			if _quiet >= QUIET_TIME:
				state = &"patrol"
	return state

## Call each frame the minion wants to move but cannot (no path / blocked).
## Returns true when the timeout forced a return to patrol.
func report_stuck(delta: float) -> bool:
	if state == &"patrol":
		return false
	_stuck += delta
	if _stuck >= STUCK_TIMEOUT:
		force_patrol()
		return true
	return false

func report_progress() -> void:
	_stuck = 0.0

func force_patrol() -> void:
	state = &"patrol"
	_stuck = 0.0
	_quiet = 0.0
	_lost_sight = 0.0
