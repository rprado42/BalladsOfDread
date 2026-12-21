class_name MinionHealth
extends RefCounted
## Pure health + status effects of one minion: damage, death, burning (damage over time) and slow.
## `since_hit` feeds the HUD health pip (shown only for a few seconds after a hit).

signal died

const PIP_SHOW_TIME := 3.0

var max_health := 75.0
var health := 75.0
var dead := false
var burn_left := 0.0
var slow_left := 0.0
var slow_factor := 1.0
var since_hit := 99.0

func _init(p_max := 75.0) -> void:
	max_health = p_max
	health = p_max

static func for_variant(variant: StringName) -> MinionHealth:
	return MinionHealth.new(WeaponRules.minion_health(variant))

func fraction() -> float:
	return clampf(health / max_health, 0.0, 1.0)

func is_burning() -> bool:
	return burn_left > 0.0 and not dead

func is_slowed() -> bool:
	return slow_left > 0.0 and not dead

## True while the HUD should show this minion's pip.
func pip_visible() -> bool:
	return not dead and since_hit < PIP_SHOW_TIME

## Applies damage; returns the amount really taken (0 when already dead).
func damage(n: float) -> float:
	if n <= 0.0 or dead:
		return 0.0
	var applied := minf(n, health)
	health -= applied
	since_hit = 0.0
	if health <= 0.0:
		dead = true
		burn_left = 0.0
		slow_left = 0.0
		died.emit()
	return applied

## Sets the minion alight (or refreshes the burn to at least `seconds`).
func ignite(seconds := WeaponRules.BURN_TIME) -> void:
	if not dead:
		burn_left = maxf(burn_left, seconds)

func slow(factor: float, seconds: float) -> void:
	if dead:
		return
	slow_factor = minf(slow_factor if slow_left > 0.0 else 1.0, factor)
	slow_left = maxf(slow_left, seconds)

## Movement multiplier from slows.
func speed_scale() -> float:
	return slow_factor if slow_left > 0.0 else 1.0

## Advances statuses; returns the burn damage dealt this tick (also applied).
func tick(delta: float) -> float:
	if dead:
		return 0.0
	since_hit += delta
	var dot := 0.0
	if burn_left > 0.0:
		var dt := minf(delta, burn_left)
		burn_left -= delta
		dot = damage(WeaponRules.BURN_DPS * dt)
	if slow_left > 0.0:
		slow_left -= delta
		if slow_left <= 0.0:
			slow_factor = 1.0
	return dot
