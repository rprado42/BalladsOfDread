class_name WeaponRules
extends RefCounted
## v0.6-B defensive combat: every tuning number and the pure rules (no nodes) in one place.
## The player is a weak peasant: avoidance and stealth stay better than fighting. A fight is short and costly:
## a thrall (60-90 health) falls to 2-3 stake hits, but it still hits back for 25-35 (MinionAttack, windup 0.55 s).
## Items live in the backpack (GridInventory); the hotbar (Hotbar) only references them.

## ---- tuning ----
const SLOT_COUNT := 4
const STAKE_DAMAGE := 35.0          # vs thralls (the Strigoi is never hurt this way: the trap is his only end)
const STAKE_WINDUP := 0.35          # s from pressing the button to the blow landing
const STAKE_RECOVER := 0.65         # s of recovery after the blow (no new action)
const STAKE_STAMINA := 20.0
const STAKE_REACH := 2.3            # m
const STAKE_HALF_ARC_DEG := 50.0    # strike arc is 100 degrees wide in front of the camera
const STAKE_DURABILITY := 12        # hits before it breaks
const STAKE_KNOCKBACK := 3.0        # m/s impulse on the target
const STAKE_STAGGER := 0.25         # s the target cannot act (interrupts its windup)
const SHOVE_COOLDOWN := 0.6
const SHOVE_STAMINA := 15.0
const SHOVE_REACH := 1.9
const SHOVE_KNOCKBACK := 6.0        # no damage: it only buys a step of distance and cancels a windup
const SHOVE_DELAY := 0.12           # s before the push lands
const THROW_WINDUP := 0.3
const THROW_RECOVER := 0.45
const THROW_SPEED := 11.0           # m/s (flask), lobbed slightly upwards
const NAILS_THROW_SPEED := 7.5
const PLACE_WINDUP := 0.4           # salt ring: kneel and pour
const PLACE_RECOVER := 0.4
const BANDAGE_APPLY_TIME := 1.2     # hold the button; releasing (or being hit) cancels
const FIRE_ZONE_TIME := 5.0
const FIRE_ZONE_RADIUS := 2.2
const BURN_DPS := 10.0
const BURN_TIME := 3.0              # burning outlasts the contact by this long
const SCARE_TIME := 2.5             # a minion that touches fire runs away from it for this long
const SALT_RADIUS := 2.5
const SALT_TIME := 12.0
const NAILS_RADIUS := 1.6
const NAILS_TIME := 25.0
const NAILS_DAMAGE := 12.0          # once per minion per patch
const NAILS_SLOW := 0.45            # speed multiplier while slowed
const NAILS_SLOW_TIME := 3.0
const SALT_LAYER := 8               # physics layer bit (4th layer) of the salt-ring wall: minions collide, the player does not
const NOISE_HIT := 1.0              # loud: the whole neighbourhood hears a fight
const NOISE_WHIFF := 0.7
const MINION_HEALTH := {&"farmer": 60.0, &"miller": 75.0, &"acolyte": 90.0}
const DEFAULT_MINION_HEALTH := 75.0

## Items that can sit in the hotbar.
const EQUIPPABLE: Array[StringName] = [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails", &"bandage"]
## Usage style: melee | throw | place | scatter | heal
const STYLE := {
	&"silver_stake": &"melee", &"fire_flask": &"throw", &"salt_ring": &"place", &"iron_nails": &"scatter", &"bandage": &"heal",
}
## Items the final trap needs (silver / salt): spending them in a fight can cost the player the ending.
const TRAP_CRITICAL: Array[StringName] = [&"silver_stake", &"salt_ring"]

static func is_equippable(id: StringName) -> bool:
	return EQUIPPABLE.has(id)

static func style_of(id: StringName) -> StringName:
	return STYLE.get(id, &"")

static func is_trap_critical(id: StringName) -> bool:
	return TRAP_CRITICAL.has(id)

static func stamina_cost(id: StringName) -> float:
	match style_of(id):
		&"melee":
			return STAKE_STAMINA
		&"throw", &"place", &"scatter":
			return 0.0  # throwing and pouring are slow, not tiring
	return 0.0

static func windup_of(id: StringName) -> float:
	match style_of(id):
		&"melee":
			return STAKE_WINDUP
		&"place":
			return PLACE_WINDUP
		&"throw", &"scatter":
			return THROW_WINDUP
		&"heal":
			return BANDAGE_APPLY_TIME
	return 0.0

static func recover_of(id: StringName) -> float:
	match style_of(id):
		&"melee":
			return STAKE_RECOVER
		&"place":
			return PLACE_RECOVER
		&"throw", &"scatter":
			return THROW_RECOVER
	return 0.0

## Health of a thrall variant.
static func minion_health(variant: StringName) -> float:
	return float(MINION_HEALTH.get(variant, DEFAULT_MINION_HEALTH))

## True when `target` (a position) lies inside the strike arc of an attacker at `origin` facing `forward`.
static func in_strike_arc(origin: Vector3, forward: Vector3, target: Vector3, reach := STAKE_REACH, half_arc_deg := STAKE_HALF_ARC_DEG) -> bool:
	var to := target - origin
	to.y = 0.0
	var f := Vector3(forward.x, 0.0, forward.z)
	if to.length() > reach:
		return false
	if to.length() < 0.35 or f.length() < 0.001:
		return true  # practically on top of the attacker
	return rad_to_deg(f.normalized().angle_to(to.normalized())) <= half_arc_deg

## Does a salt ring (centre, radius) stop a minion stepping from `from` to `to`? It blocks crossing the circle
## in either direction (moving inside the circle is not blocked: a minion caught inside is pushed out by the wall).
static func salt_blocks(center: Vector3, radius: float, from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x - center.x, from.z - center.z).length() <= radius
	var b := Vector2(to.x - center.x, to.z - center.z).length() <= radius
	return a != b

## Fire / caltrop zone membership (flat distance).
static func in_zone(center: Vector3, radius: float, pos: Vector3) -> bool:
	return Vector2(pos.x - center.x, pos.z - center.z).length() <= radius
