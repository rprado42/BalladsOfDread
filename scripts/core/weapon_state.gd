class_name WeaponState
extends RefCounted
## Pure action timing of the player's combat: idle -> windup -> recover, plus the hold-to-apply bandage and the
## unarmed shove. The node layer (PlayerCombat) turns the returned events into world effects.
## `begin(id, vitals, held)` -> &"started" | &"busy" | &"exhausted" | &"none".  `tick(delta, held)` -> event:
## &"" | &"fire" (the windup finished: strike / throw / pour) | &"applied" (bandage done) | &"cancelled" | &"ready".

var phase: StringName = &"idle"  # idle | windup | recover | apply
var id: StringName = &""
var _t := 0.0
var _total := 0.0
var shove_cooldown := 0.0
var shove_pending := 0.0  # > 0: a shove was started and lands when it reaches 0
var last_denied: StringName = &""

func is_busy() -> bool:
	return phase != &"idle"

func progress() -> float:
	return clampf(_t / _total, 0.0, 1.0) if _total > 0.0 and phase != &"idle" else 0.0

func begin(item: StringName, vitals: Vitals, held := true) -> StringName:
	last_denied = &""
	if not WeaponRules.is_equippable(item):
		return &"none"
	if phase != &"idle":
		return &"busy"
	var style := WeaponRules.style_of(item)
	if style == &"heal":
		if not held:
			return &"none"
		phase = &"apply"
		id = item
		_t = 0.0
		_total = WeaponRules.BANDAGE_APPLY_TIME
		return &"started"
	var cost := WeaponRules.stamina_cost(item)
	if cost > 0.0:
		if vitals.exhausted or vitals.stamina < cost:
			last_denied = &"exhausted"
			return &"exhausted"
		vitals.spend(cost)
	phase = &"windup"
	id = item
	_t = 0.0
	_total = WeaponRules.windup_of(item)
	return &"started"

## Getting hit (or any interruption) breaks a windup / bandage: no refund of the stamina already spent.
func interrupt() -> bool:
	if phase == &"windup" or phase == &"apply":
		phase = &"recover"
		_t = 0.0
		_total = 0.3
		return true
	return false

func tick(delta: float, held := true) -> StringName:
	shove_cooldown = maxf(0.0, shove_cooldown - delta)
	var ev: StringName = &""
	if shove_pending > 0.0:
		shove_pending -= delta
		if shove_pending <= 0.0:
			shove_pending = 0.0
			ev = &"shove"
	match phase:
		&"windup":
			_t += delta
			if _t >= _total:
				phase = &"recover"
				_t = 0.0
				_total = WeaponRules.recover_of(id)
				if _total <= 0.0:
					phase = &"idle"
				return &"fire"
		&"apply":
			if not held:
				phase = &"idle"
				_t = 0.0
				return &"cancelled"
			_t += delta
			if _t >= _total:
				phase = &"idle"
				_t = 0.0
				return &"applied"
		&"recover":
			_t += delta
			if _t >= _total:
				phase = &"idle"
				_t = 0.0
				return &"ready" if ev == &"" else ev
	return ev

## Unarmed shove: allowed while idle (or recovering), cooldown 0.6 s, stamina 15. Returns &"started" | &"cooldown" |
## &"exhausted" | &"busy". The push lands SHOVE_DELAY later (`tick` returns &"shove").
func try_shove(vitals: Vitals) -> StringName:
	last_denied = &""
	if phase == &"windup" or phase == &"apply":
		return &"busy"
	if shove_cooldown > 0.0 or shove_pending > 0.0:
		return &"cooldown"
	if vitals.exhausted or vitals.stamina < WeaponRules.SHOVE_STAMINA:
		last_denied = &"exhausted"
		return &"exhausted"
	vitals.spend(WeaponRules.SHOVE_STAMINA)
	shove_cooldown = WeaponRules.SHOVE_COOLDOWN
	shove_pending = WeaponRules.SHOVE_DELAY
	return &"started"
