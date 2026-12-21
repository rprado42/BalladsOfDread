class_name FootstepTimer
extends RefCounted
## Accumulates travelled distance; step() is true each time a footstep is due.

const STRIDE_WALK := 1.7
const STRIDE_CROUCH := 1.2
const LOUDNESS_WALK := 0.35    # NoiseEmitter loudness (x hearing_range)
const LOUDNESS_CROUCH := 0.1
const VOLUME_DB_WALK := -6.0
const VOLUME_DB_CROUCH := -16.0

var _dist := 0.0

## `moved` = metres travelled this frame. Returns true when a step sound is due.
func advance(moved: float, crouching: bool, on_floor: bool) -> bool:
	if not on_floor or moved <= 0.0001:
		_dist = 0.0 if not on_floor else _dist
		return false
	_dist += moved
	var stride := STRIDE_CROUCH if crouching else STRIDE_WALK
	if _dist >= stride:
		_dist -= stride
		return true
	return false

static func loudness(crouching: bool) -> float:
	return LOUDNESS_CROUCH if crouching else LOUDNESS_WALK

static func volume_db(crouching: bool) -> float:
	return VOLUME_DB_CROUCH if crouching else VOLUME_DB_WALK
