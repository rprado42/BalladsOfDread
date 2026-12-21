class_name Vitals
extends RefCounted
## Pure health + stamina rules (no nodes, no input). The Player feeds it `tick(delta, wants_sprint)`;
## minions call `damage(n)`. Health is persisted by ChapterState; stamina always restarts full.

signal health_changed(health: float)
signal exhausted_started
signal died

## ---- tuning (all numbers live here) ----
const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const SPRINT_DRAIN := 22.0       # stamina per second while sprinting (about 4.5 s from full)
const REGEN_RATE := 18.0         # stamina per second while recovering
const REGEN_DELAY := 1.0         # seconds after the last sprint before regeneration starts
const EXHAUST_RECOVER := 30.0    # once exhausted, sprinting is locked until stamina reaches this
const SPRINT_START_MIN := 8.0    # cannot start a sprint with less than this (avoids 1-frame sprints)
const LOW_HEALTH_FRACTION := 0.4 # below this the heartbeat swells (AudioManager)
const BANDAGE_HEAL := 40.0       # restored by the bandage item

var health := MAX_HEALTH
var stamina := MAX_STAMINA
var exhausted := false
var sprinting := false           # true when the last tick actually sprinted
var _since_sprint := 99.0

func is_dead() -> bool:
	return health <= 0.0

func health_fraction() -> float:
	return health / MAX_HEALTH

func stamina_fraction() -> float:
	return stamina / MAX_STAMINA

## 0 at LOW_HEALTH_FRACTION and above, 1 at zero health.
func low_health_factor() -> float:
	return clampf(1.0 - health_fraction() / LOW_HEALTH_FRACTION, 0.0, 1.0)

func can_sprint() -> bool:
	return not exhausted and stamina >= SPRINT_START_MIN

## Advances stamina. Returns true when the player really sprints this tick.
func tick(delta: float, wants_sprint: bool) -> bool:
	var active := wants_sprint and not is_dead() and (sprinting and not exhausted and stamina > 0.0 or can_sprint())
	sprinting = active
	if active:
		_since_sprint = 0.0
		stamina = maxf(0.0, stamina - SPRINT_DRAIN * delta)
		if stamina <= 0.0:
			exhausted = true
			sprinting = false
			exhausted_started.emit()
		return sprinting
	_since_sprint += delta
	if _since_sprint >= REGEN_DELAY:
		stamina = minf(MAX_STAMINA, stamina + REGEN_RATE * delta)
	if exhausted and stamina >= EXHAUST_RECOVER:
		exhausted = false
	return false

## Spends stamina on an action (strike, shove). False (nothing spent) when exhausted or not enough is left.
## Regeneration restarts after REGEN_DELAY; hitting zero exhausts, exactly like a sprint.
func spend(n: float) -> bool:
	if is_dead() or exhausted or stamina < n or n <= 0.0:
		return n <= 0.0 and not is_dead()
	stamina = maxf(0.0, stamina - n)
	_since_sprint = 0.0
	if stamina <= 0.0:
		exhausted = true
		sprinting = false
		exhausted_started.emit()
	return true

## Returns the damage actually applied. Emits `died` when health reaches zero.
func damage(n: float) -> float:
	if n <= 0.0 or is_dead():
		return 0.0
	var applied := minf(n, health)
	health -= applied
	health_changed.emit(health)
	if health <= 0.0:
		died.emit()
	return applied

## Returns the amount healed.
func heal(n: float) -> float:
	if n <= 0.0:
		return 0.0
	var applied := minf(n, MAX_HEALTH - health)
	health += applied
	if applied > 0.0:
		health_changed.emit(health)
	return applied

func reset_full() -> void:
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	exhausted = false
	sprinting = false
	_since_sprint = 99.0
	health_changed.emit(health)

func to_dict() -> Dictionary:
	return {"health": health}

## Tolerant: returns false (state untouched) on malformed data. A saved 0 health means full (respawn).
func from_dict(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY or not (d.get("health") is float or d.get("health") is int):
		return false
	var h := clampf(float(d.health), 0.0, MAX_HEALTH)
	health = MAX_HEALTH if h <= 0.0 else h
	stamina = MAX_STAMINA
	exhausted = false
	health_changed.emit(health)
	return true
