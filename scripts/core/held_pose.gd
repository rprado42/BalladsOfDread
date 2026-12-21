class_name HeldPose
extends RefCounted
## Pure first-person pose of the held item (offset from the resting pose, in the viewmodel camera space).
## `style` = WeaponRules.style_of(id); `phase` = WeaponState.phase; `p` = progress 0..1 of that phase; `t` = time (s);
## `speed` = walking speed 0..1 (adds bob). Returns {pos: Vector3, rot: Vector3 (degrees)}.

static func idle(t: float, speed: float) -> Dictionary:
	var bob := sin(t * (1.6 + 5.0 * speed))
	return {
		"pos": Vector3(0.004 * sin(t * 0.9) + 0.01 * speed * sin(t * 3.4), 0.006 * bob - 0.012 * speed * absf(sin(t * 3.4)), 0.0),
		"rot": Vector3(1.2 * sin(t * 1.1), 1.0 * sin(t * 0.7), 0.8 * sin(t * 0.9 + 1.0)),
	}

static func pose(style: StringName, phase: StringName, p: float, t: float, speed: float) -> Dictionary:
	var o := idle(t, speed)
	var pos: Vector3 = o.pos
	var rot: Vector3 = o.rot
	p = clampf(p, 0.0, 1.0)
	match style:
		&"melee":
			if phase == &"windup":  # wind back: tip rises, hand draws to the shoulder
				var e := p * p
				pos += Vector3(0.05, 0.07, 0.16) * e
				rot += Vector3(40.0, -12.0, 10.0) * e
			elif phase == &"recover":  # thrust, then settle
				var thrust := sin(clampf(p / 0.35, 0.0, 1.0) * PI * 0.5) * (1.0 - clampf((p - 0.35) / 0.65, 0.0, 1.0))
				pos += Vector3(-0.08, -0.02, -0.16) * thrust
				rot += Vector3(-38.0, 14.0, -8.0) * thrust
		&"throw", &"scatter":
			if phase == &"windup":
				var e2 := p * p
				pos += Vector3(0.1, 0.12, 0.2) * e2
				rot += Vector3(30.0, 0.0, 22.0) * e2
			elif phase == &"recover":
				var f := 1.0 - p
				pos += Vector3(-0.06, 0.02, -0.25) * f
				rot += Vector3(-30.0, 0.0, -10.0) * f
		&"place":
			if phase == &"windup":
				pos += Vector3(-0.1, -0.1, -0.05) * p
				rot += Vector3(-50.0, 0.0, 15.0) * p
			elif phase == &"recover":
				pos += Vector3(-0.1, -0.1, -0.05) * (1.0 - p)
				rot += Vector3(-50.0, 0.0, 15.0) * (1.0 - p)
		&"heal":
			if phase == &"apply":  # brings the roll to the middle and winds it round the wound
				var e3 := minf(p * 4.0, 1.0)
				pos += Vector3(-0.22, 0.05, 0.02) * e3
				rot += Vector3(-15.0, 0.0, 0.0) * e3 + Vector3(0.0, 0.0, 14.0 * sin(t * 11.0)) * e3
	return {"pos": pos, "rot": rot}

## 0..1 "draw" animation when an item is first equipped (rises from below the screen).
static func draw_offset(draw_t: float) -> Vector3:
	var k := 1.0 - clampf(draw_t / 0.28, 0.0, 1.0)
	return Vector3(0.05, -0.45, 0.1) * (k * k)
