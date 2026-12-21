class_name HideRules
extends RefCounted
## Every tunable of the hiding mechanic in ONE place (pure data + tiny pure functions, unit tested).
##
## Player side: pressing E at a hiding spot locks the player INSIDE it (no movement, no world collision, camera in the
## spot with a limited look arc). Only E / click on the prompt leaves. Holding breath (Space or Shift) drains a meter.
## Minion side: a hidden player is never a chase target. A minion that SAW the player climb in (<= SAW_ENTER_RANGE,
## line of sight) walks to the spot and lingers; otherwise it searches the last-seen place and gives up.

# --- transitions (seconds)
const ENTER_TIME := 0.45
const EXIT_TIME := 0.4
# --- look arc from inside the spot (degrees, relative to the direction the player faced when entering)
const LOOK_YAW_DEG := 38.0
const LOOK_PITCH_UP_DEG := 18.0
const LOOK_PITCH_DOWN_DEG := 14.0
const EYE_HEIGHT := 1.15  # camera height inside a barrel
# --- held breath
const BREATH_CAPACITY := 6.0   # seconds of held breath from a full meter
const BREATH_DRAIN := 1.0      # meter units per second while holding
const BREATH_REGEN := 0.75     # per second while breathing
const BREATH_RESUME := 1.5     # after the meter hits zero the player must recover this much before holding again
# --- minion inspecting a hiding spot
const SAW_ENTER_RANGE := 6.0        # a minion only suspects the spot when it saw the player enter within this range (m)
const SPOT_ADJACENT_RANGE := 1.6    # counts as "at the spot" (barrel radius + minion radius + margin)
const INSPECT_LINGER_MIN := 5.0     # lingers at the spot this long (s) ...
const INSPECT_LINGER_MAX := 8.0     # ... up to this long (roll biased to the short end)
const FIND_UNHELD_TIME := 1.5       # adjacent for this long while the player is NOT holding breath -> found
const FIND_ADJACENT_TIME := 6.0     # adjacent for this long -> found even if the player holds breath
const INSPECT_GIVE_UP := 25.0       # hard cap for the whole check, walking included (no softlock)
const SEARCH_TIME := 8.0            # searching after losing the target / after the check, then back to patrol
const NON_PATROL_CAP := 30.0        # no investigate/search/check state may last longer than this (no softlock)
# --- leaving the spot
const EXIT_DANGER_RANGE := 2.5      # a minion this close notices the player climbing out (leaving is always possible)

## Linger duration for a roll in 0..1 (squared: shorter lingers are likelier than long ones).
static func linger_time(roll: float) -> float:
	var r := clampf(roll, 0.0, 1.0)
	return lerpf(INSPECT_LINGER_MIN, INSPECT_LINGER_MAX, r * r)

## True when a minion at `dist` that had `line_of_sight` saw the player climb in.
static func saw_enter(dist: float, line_of_sight: bool) -> bool:
	return line_of_sight and dist <= SAW_ENTER_RANGE

## Does a minion in `state` at `dist` notice the player coming out?
static func exit_notices(dist: float, state: StringName) -> bool:
	return dist <= EXIT_DANGER_RANGE and state != &"chase"

## Clamp a look offset (radians) to the arc: x = yaw offset, y = pitch.
static func clamp_look(yaw_off: float, pitch: float) -> Vector2:
	return Vector2(clampf(yaw_off, -deg_to_rad(LOOK_YAW_DEG), deg_to_rad(LOOK_YAW_DEG)),
		clampf(pitch, -deg_to_rad(LOOK_PITCH_DOWN_DEG), deg_to_rad(LOOK_PITCH_UP_DEG)))
