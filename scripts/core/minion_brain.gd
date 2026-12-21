class_name MinionBrain
extends RefCounted
## Pure state machine for minion AI: patrol | investigate | chase | search | check_hide.
## Hiding rules (see HideRules): a hidden player is never a chase target. A minion that saw the player climb into a
## hiding spot (`player_hid(saw_enter=true)`) enters `check_hide` (walk to the spot, linger, maybe find the player);
## otherwise a chaser loses the target, investigates the last-seen place, searches, and returns to patrol.

const LOSE_SIGHT_TIME := 5.0
const QUIET_TIME := HideRules.SEARCH_TIME
const STUCK_TIMEOUT := 4.0

var state: StringName = &"patrol"
var last_noise := Vector3.ZERO
var last_seen := Vector3.ZERO     # where the target was last seen (chasers go here when sight is lost)
var hide_spot := Vector3.ZERO     # check_hide: the spot being inspected
var player_hidden := false        # mirrors the player's flag each tick
var _lost_sight := 0.0
var _quiet := 0.0
var _stuck := 0.0
var _state_t := 0.0
var _check_t := 0.0
var _linger_t := 0.0
var _linger_goal := 0.0

func _go(s: StringName) -> void:
	if s != state:
		state = s
		_state_t = 0.0

func tick(delta: float, sees_player: bool, heard_noise: Vector3, has_noise: bool, p_hidden := false) -> StringName:
	player_hidden = p_hidden
	if p_hidden:
		sees_player = false  # a hidden player is not a valid target, whatever the geometry says
	_state_t += delta
	if sees_player:
		_go(&"chase")
		_lost_sight = 0.0
		_quiet = 0.0
		return state
	if has_noise:
		last_noise = heard_noise
		_quiet = 0.0
		if state != &"chase":
			_go(&"investigate")
		return state
	match state:
		&"chase":
			_lost_sight += delta
			if _lost_sight >= LOSE_SIGHT_TIME:
				_go(&"search")
				_quiet = 0.0
		&"investigate", &"search":
			_quiet += delta
			if _quiet >= QUIET_TIME:
				_go(&"patrol")
	if state != &"patrol" and state != &"chase" and _state_t >= HideRules.NON_PATROL_CAP:
		force_patrol()  # safety net: nothing but a chase may last forever
	return state

## The chaser reached the investigate target: start the timed search from here.
func report_arrived() -> void:
	if state == &"investigate":
		_go(&"search")
		_quiet = 0.0

## The player became hidden. `saw_enter`: this minion saw the climb in (<= HideRules.SAW_ENTER_RANGE, line of sight).
## Returns true when the minion will inspect the spot.
func player_hid(saw_enter: bool, seen_at: Vector3, spot_pos: Vector3, roll: float) -> bool:
	last_seen = seen_at
	player_hidden = true
	if saw_enter:
		_go(&"check_hide")
		hide_spot = spot_pos
		_check_t = 0.0
		_linger_t = 0.0
		_linger_goal = HideRules.linger_time(roll)
		_lost_sight = 0.0
		return true
	if state == &"chase":
		last_noise = seen_at
		_go(&"investigate")  # go to the last-seen place, then search
		_quiet = 0.0
	return false

## While in check_hide: `dist` = distance to the spot. Returns &"" | &"found" | &"done".
func tick_check(delta: float, dist: float, player_holding_breath: bool) -> StringName:
	if state != &"check_hide":
		return &""
	_check_t += delta
	if _check_t >= HideRules.INSPECT_GIVE_UP:
		_finish_check()
		return &"done"
	if dist > HideRules.SPOT_ADJACENT_RANGE:
		return &""
	_linger_t += delta
	if _linger_t >= HideRules.FIND_ADJACENT_TIME or (not player_holding_breath and _linger_t >= HideRules.FIND_UNHELD_TIME):
		_go(&"chase")
		last_seen = hide_spot
		_lost_sight = 0.0
		return &"found"
	if _linger_t >= _linger_goal:
		_finish_check()
		return &"done"
	return &""

func _finish_check() -> void:
	_go(&"search")
	_quiet = 0.0
	_check_t = 0.0
	_linger_t = 0.0

## The player is out in the open next to a minion that was not chasing: notice, chase.
func notice_player(at: Vector3) -> void:
	last_seen = at
	_go(&"chase")
	_lost_sight = 0.0
	_quiet = 0.0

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
	_go(&"patrol")
	_stuck = 0.0
	_quiet = 0.0
	_lost_sight = 0.0
	_check_t = 0.0
	_linger_t = 0.0
