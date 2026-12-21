class_name MinionAttack
extends RefCounted
## Pure contact-attack timing for a minion: idle -> windup (telegraph) -> strike -> cooldown.
## `tick()` returns an event: &"" | &"windup" (started) | &"strike" | &"cancel" (target left before the hit).

const RANGE := 1.7             # starts a windup when the player is this close (metres, horizontal)
const STRIKE_RANGE := 2.1      # the blow only lands if the player is still within this at the end of the windup
const WINDUP := 0.55           # telegraph time before the hit (the minion stops and rears back)
const COOLDOWN := 1.2          # time after a strike before the next windup can start
const WHIFF_COOLDOWN := 0.6    # after a missed blow
const DAMAGE_MIN := 25
const DAMAGE_MAX := 35
const KNOCKBACK := 5.5         # horizontal impulse speed given to the player (m/s)

var phase: StringName = &"idle"  # idle | windup | cooldown
var _t := 0.0

## 0..1 progress of the windup (drives the telegraph pose).
func windup_fraction() -> float:
	return clampf(_t / WINDUP, 0.0, 1.0) if phase == &"windup" else 0.0

func reset() -> void:
	phase = &"idle"
	_t = 0.0

## Holds the minion back for `seconds` (after a shove): no new windup until it runs out.
func delay(seconds: float) -> void:
	phase = &"cooldown"
	_t = seconds

## `distance` = horizontal distance to the target, `can_hit` = chasing and the target is hittable (not hidden).
func tick(delta: float, distance: float, can_hit: bool) -> StringName:
	match phase:
		&"cooldown":
			_t -= delta
			if _t <= 0.0:
				phase = &"idle"
		&"windup":
			if not can_hit:
				reset()
				return &"cancel"
			_t += delta
			if _t >= WINDUP:
				var hit := distance <= STRIKE_RANGE
				phase = &"cooldown"
				_t = COOLDOWN if hit else WHIFF_COOLDOWN
				return &"strike" if hit else &"cancel"
		_:
			if can_hit and distance <= RANGE:
				phase = &"windup"
				_t = 0.0
				return &"windup"
	return &""

static func roll_damage(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(DAMAGE_MIN, DAMAGE_MAX)
