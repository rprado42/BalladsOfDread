class_name CreatureAnim
extends RefCounted
## Pure procedural animation for the thralls and the Strigoi: `pose(mode, p)` returns target joint angles (radians).
## Axes: x = pitch (a hanging limb swings FORWARD, towards -Z, with +x; the spine leans forward with -x),
## y = yaw, z = roll (a right limb, +X side, abducts with +z). Joints: spine, neck, head, sh_l/r (shoulders), hip_l/r,
## hips (Vector3); jaw, el_l/el_r (elbows), knee_l/knee_r (floats); hips_y (m), root_pitch (rad, whole body lunge).
## Modes: idle | walk | run | search | inspect | windup | strike | stagger | flinch | died.
## Inputs in `p`: t (s), gait (rad, advances with distance walked), speed 0..1, u 0..1 (progress of a timed mode,
## windup fraction for windup), tilt (head roll bias), look (head yaw, search), boss (bool).

const MODES: Array[StringName] = [&"idle", &"walk", &"run", &"search", &"inspect", &"windup", &"strike", &"stagger", &"flinch"]
## Seconds the one-shot modes take.
const STRIKE_TIME := 0.32
const STAGGER_TIME := 0.9
const FLINCH_TIME := 0.45

static func empty_pose() -> Dictionary:
	return {"hips_y": 0.0, "root_pitch": 0.0, "hips": Vector3.ZERO, "spine": Vector3.ZERO, "neck": Vector3.ZERO, "head": Vector3.ZERO,
		"jaw": 0.0, "sh_l": Vector3.ZERO, "sh_r": Vector3.ZERO, "el_l": 0.0, "el_r": 0.0,
		"hip_l": Vector3.ZERO, "hip_r": Vector3.ZERO, "knee_l": 0.0, "knee_r": 0.0, "cloak": Vector3.ZERO}

static func joint_names() -> Array:
	return empty_pose().keys()

static func pose(mode: StringName, p: Dictionary) -> Dictionary:
	var t: float = p.get("t", 0.0)
	var gait: float = p.get("gait", 0.0)
	var s: float = clampf(p.get("speed", 0.0), 0.0, 1.0)
	var u: float = clampf(p.get("u", 0.0), 0.0, 1.0)
	var tilt: float = p.get("tilt", 0.0)
	var boss: bool = p.get("boss", false)
	var hunch := 0.22 if boss else 1.0  # the Strigoi stands tall
	var o := empty_pose()
	# ---- rest: hunched, arms hanging forward with bent elbows, head lolling to one side
	var breathe := sin(t * 1.7)
	o.spine = Vector3(-0.3 * hunch + 0.015 * breathe, 0.0, 0.03 * sin(t * 0.8))
	o.neck = Vector3(-0.16 * hunch - 0.05 * (1.0 - hunch), 0.0, 0.0)
	o.head = Vector3(0.0, 0.0, tilt)
	o.jaw = (0.1 if not boss else 0.03) + 0.05 * (0.5 + 0.5 * breathe) * hunch
	o.sh_l = Vector3(0.12, 0.0, -0.06)
	o.sh_r = Vector3(0.1, 0.0, 0.06)
	o.el_l = 0.4 if not boss else 0.18
	o.el_r = 0.34 if not boss else 0.18
	o.cloak = Vector3(0.05 + 0.04 * sin(t * 0.9), 0.0, 0.03 * sin(t * 0.6 + 1.0))
	match mode:
		&"idle":
			o.sh_l.x += 0.05 * sin(t * 0.9)
			o.sh_r.x -= 0.05 * sin(t * 0.9 + 0.7)
			o.hips.z = 0.02 * sin(t * 0.8)
		&"walk", &"run":
			var run := mode == &"run"
			var amp := (0.85 if run else 0.5) * (0.4 + 0.6 * s)
			var sa := sin(gait)
			var sb := sin(gait + PI)
			# shambling: the right leg drags (shorter swing, foot lifted less), the body lurches towards it
			o.hip_l = Vector3(sa * amp, 0.0, 0.0)
			o.hip_r = Vector3(sb * amp * 0.72, 0.0, 0.0)
			o.knee_l = -(maxf(0.0, cos(gait)) * (1.1 if run else 0.7)) * (0.5 + 0.5 * s)
			o.knee_r = -(maxf(0.0, cos(gait + PI)) * (0.9 if run else 0.45)) * (0.5 + 0.5 * s)
			o.hips_y = -absf(sa) * (0.05 if run else 0.03) - (0.04 if run else 0.0)
			o.hips.z = 0.06 * sa * (1.0 if not run else 0.5)
			o.hips.y = 0.1 * sa
			o.spine.y = -0.14 * sa
			o.spine.z += -0.05 * sa
			if run:
				o.spine.x = -0.6 * hunch - 0.1 * absf(sa)
				o.neck.x = -0.35 * hunch
				o.sh_l = Vector3(-0.9 * sa - 0.3, 0.0, -0.25)
				o.sh_r = Vector3(0.9 * sa - 0.3, 0.0, 0.25)
				o.el_l = 1.2
				o.el_r = 1.2
				o.jaw = 0.55 + 0.15 * sin(t * 18.0)
			else:
				o.sh_l = Vector3(-0.35 * sa + 0.12, 0.0, -0.08)
				o.sh_r = Vector3(0.28 * sa + 0.1, 0.0, 0.08)
				o.neck.x += 0.04 * sin(gait * 2.0)
				o.head.y = 0.1 * sin(gait + 1.0)
		&"search":
			var look := sin(t * 0.9) * 0.9 + 0.35 * sin(t * 2.3)
			o.head.y = look
			o.neck.y = look * 0.25
			var sn := maxf(0.0, sin(t * 7.0)) * maxf(0.0, sin(t * 0.7 + 1.0))
			o.neck.x -= 0.16 * sn  # sniffing bursts
			o.jaw = 0.18 + 0.12 * sn
			o.spine.x = -0.36 * hunch
			o.spine.y = look * 0.3
			o.hips_y = -0.05
			o.hip_l.x = 0.2
			o.hip_r.x = -0.12
			o.knee_l = -0.35
			o.knee_r = -0.25
			o.sh_l = Vector3(0.25, 0.0, -0.1)
			o.sh_r = Vector3(0.2, 0.0, 0.1)
		&"inspect":  # leaning over the hiding place, sniffing, one hand reaching
			o.spine.x = -0.62 * hunch
			o.neck.x = -0.3 * hunch
			o.head.x = -0.1
			o.head.y = 0.25 * sin(t * 1.4)
			var sn2 := maxf(0.0, sin(t * 6.0))
			o.neck.x -= 0.1 * sn2
			o.jaw = 0.3 + 0.1 * sn2
			o.sh_r = Vector3(0.7 + 0.1 * sin(t * 1.1), 0.0, 0.1)
			o.el_r = 0.6
			o.sh_l = Vector3(0.3, 0.0, -0.1)
			o.hips_y = -0.04
			o.hip_l.x = 0.15
			o.knee_l = -0.25
		&"windup":
			var w := u
			var q := sin(t * 38.0) * 0.03 * w
			o.spine = Vector3(lerpf(-0.3 * hunch, 0.3, w), 0.0, 0.0)
			o.neck.x = lerpf(-0.16 * hunch, 0.45, w)
			o.head.z = tilt * (1.0 - 0.5 * w) + q
			o.jaw = lerpf(0.1, 1.05, w)
			o.sh_l = Vector3(lerpf(0.12, -1.3, w), 0.0, lerpf(-0.06, -1.0, w))
			o.sh_r = Vector3(lerpf(0.1, -1.3, w), 0.0, lerpf(0.06, 1.0, w))
			o.el_l = lerpf(0.4, 1.3, w)
			o.el_r = lerpf(0.34, 1.3, w)
			o.hips_y = -0.1 * w
			o.hip_l.x = 0.3 * w
			o.hip_r.x = -0.2 * w
			o.knee_l = -0.5 * w
			o.knee_r = -0.35 * w
			o.root_pitch = 0.12 * w + q
		&"strike":
			var k := sin(u * PI)  # 0 -> 1 -> 0
			var snap := clampf(u * 3.0, 0.0, 1.0)  # arms get there fast
			o.spine.x = lerpf(0.3, -0.95, snap) * (1.0 - 0.0) + (0.0 if u < 0.7 else (u - 0.7) * 1.2)
			o.neck.x = lerpf(0.4, -0.35, snap)
			o.jaw = 0.9 - 0.4 * u
			o.sh_l = Vector3(lerpf(-1.3, 1.15, snap), 0.0, lerpf(-1.0, -0.3, snap))
			o.sh_r = Vector3(lerpf(-1.3, 1.25, snap), 0.0, lerpf(1.0, 0.3, snap))
			o.el_l = lerpf(1.3, 0.3, snap)
			o.el_r = lerpf(1.3, 0.25, snap)
			o.hips_y = -0.12 * k
			o.hip_l.x = 0.7 * k
			o.hip_r.x = -0.3 * k
			o.knee_l = -0.6 * k
			o.root_pitch = -0.28 * k
		&"stagger":
			var k2 := 1.0 - u
			var wob := sin(u * 14.0)
			o.spine.x = lerpf(-0.3 * hunch, 0.5, k2) + 0.08 * wob * k2
			o.spine.z = 0.2 * wob * k2
			o.neck.x = lerpf(-0.16 * hunch, 0.5, k2)
			o.head.z = tilt + 0.35 * wob * k2
			o.jaw = 0.1 + 0.7 * k2
			o.sh_l = Vector3(-0.4 * k2 + 0.12, 0.0, -1.0 * k2 - 0.06)
			o.sh_r = Vector3(-0.4 * k2 + 0.1, 0.0, 1.0 * k2 + 0.06)
			o.el_l = 0.4 + 0.8 * k2
			o.el_r = 0.34 + 0.8 * k2
			o.hips_y = -0.16 * k2
			o.hip_l.x = -0.35 * k2 * wob
			o.hip_r.x = 0.35 * k2 * wob
			o.knee_l = -0.55 * k2
			o.knee_r = -0.55 * k2
			o.root_pitch = 0.2 * k2
		&"flinch":
			var k3 := sin(u * PI)
			o.spine.x = lerpf(-0.3 * hunch, -0.62, k3)
			o.neck.x = lerpf(-0.16 * hunch, -0.4, k3)
			o.head.y = 0.55 * k3
			o.head.z = tilt - 0.2 * k3
			o.jaw = 0.1 * (1.0 - k3)
			o.sh_l = Vector3(lerpf(0.12, -1.25, k3), 0.0, -0.3 * k3 - 0.06)
			o.sh_r = Vector3(lerpf(0.1, -1.25, k3), 0.0, 0.3 * k3 + 0.06)
			o.el_l = lerpf(0.4, 1.7, k3)
			o.el_r = lerpf(0.34, 1.7, k3)
			o.hips_y = -0.06 * k3
			o.knee_l = -0.3 * k3
			o.knee_r = -0.3 * k3
	return o

## Next head-tilt target: the creepy "wrong" angle snaps to another side every few seconds. `roll` in 0..1.
static func next_tilt(prev: float, roll: float, boss := false) -> float:
	var mag := lerpf(0.18, 0.46, roll) * (0.55 if boss else 1.0)
	return -mag if prev > 0.0 else mag

## Seconds until the next head snap for a roll in 0..1.
static func tilt_interval(roll: float) -> float:
	return lerpf(2.2, 6.0, roll)

## Which mode a minion brain state + movement speed + attack phase should show. Timed modes (strike, stagger, flinch)
## are chosen by the caller while their timer runs.
static func mode_for(state: StringName, speed: float, attack_phase: StringName, at_spot := false) -> StringName:
	if attack_phase == &"windup":
		return &"windup"
	match state:
		&"chase":
			return &"run" if speed > 0.3 else &"idle"
		&"check_hide":
			return &"inspect" if at_spot else (&"walk" if speed > 0.15 else &"idle")
		&"search":
			return &"search"
		&"investigate":
			return &"walk" if speed > 0.15 else &"search"
		_:
			return &"walk" if speed > 0.15 else &"idle"
