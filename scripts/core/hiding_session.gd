class_name HidingSession
extends RefCounted
## Pure phase machine of the player being inside a hiding spot: out -> entering -> in -> exiting -> out.
## Only `request_exit()` (E / click) leaves, and only once fully inside; `force_exit()` is for a minion that found
## the player or a respawn. `tick` returns an event: &"" | &"entered" | &"exited".

var phase: StringName = &"out"
var breath := BreathMeter.new()
var _t := 0.0

func is_active() -> bool:
	return phase != &"out"

## True from the moment the player starts climbing in until the moment the climb out starts.
func is_hidden() -> bool:
	return phase == &"entering" or phase == &"in"

func holding_breath() -> bool:
	return phase == &"in" and breath.holding

## 0..1 of the current transition (1 while fully inside, 0 when out).
func progress() -> float:
	match phase:
		&"entering": return clampf(_t / HideRules.ENTER_TIME, 0.0, 1.0)
		&"in": return 1.0
		&"exiting": return 1.0 - clampf(_t / HideRules.EXIT_TIME, 0.0, 1.0)
	return 0.0

func enter() -> bool:
	if phase != &"out":
		return false
	phase = &"entering"
	_t = 0.0
	breath.reset()
	return true

## E pressed inside. Refused while still climbing in (the exit is a short, deliberate action).
func request_exit() -> bool:
	if phase != &"in":
		return false
	phase = &"exiting"
	_t = 0.0
	return true

func force_exit() -> void:
	if phase == &"entering" or phase == &"in":
		phase = &"exiting"
		_t = 0.0

func abort() -> void:
	phase = &"out"
	_t = 0.0
	breath.reset()

func tick(delta: float, wants_hold_breath: bool) -> StringName:
	match phase:
		&"entering":
			_t += delta
			if _t >= HideRules.ENTER_TIME:
				phase = &"in"
				return &"entered"
		&"in":
			breath.tick(delta, wants_hold_breath)
		&"exiting":
			breath.tick(delta, false)
			_t += delta
			if _t >= HideRules.EXIT_TIME:
				phase = &"out"
				_t = 0.0
				return &"exited"
	return &""
