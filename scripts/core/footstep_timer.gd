class_name FootstepTimer
extends RefCounted
## Accumulates travelled distance; step() is true each time a footstep is due.

const STRIDE_WALK := 1.7
const STRIDE_CROUCH := 1.2
const LOUDNESS_WALK := 0.35    # NoiseEmitter loudness (x hearing_range)
const LOUDNESS_CROUCH := 0.1
const VOLUME_DB_WALK := -6.0
const VOLUME_DB_CROUCH := -16.0
const STRIDE_SPRINT := 2.3
const LOUDNESS_SPRINT := 0.8   # sprinting is heard from far away (more than twice the walking range)
const VOLUME_DB_SPRINT := -1.0

var _dist := 0.0

## `moved` = metres travelled this frame. Returns true when a step sound is due.
func advance(moved: float, crouching: bool, on_floor: bool, sprinting := false) -> bool:
	if not on_floor or moved <= 0.0001:
		_dist = 0.0 if not on_floor else _dist
		return false
	_dist += moved
	var stride := STRIDE_SPRINT if sprinting and not crouching else (STRIDE_CROUCH if crouching else STRIDE_WALK)
	if _dist >= stride:
		_dist -= stride
		return true
	return false

static func loudness(crouching: bool, sprinting := false) -> float:
	if sprinting and not crouching:
		return LOUDNESS_SPRINT
	return LOUDNESS_CROUCH if crouching else LOUDNESS_WALK

static func volume_db(crouching: bool, sprinting := false) -> float:
	if sprinting and not crouching:
		return VOLUME_DB_SPRINT
	return VOLUME_DB_CROUCH if crouching else VOLUME_DB_WALK
