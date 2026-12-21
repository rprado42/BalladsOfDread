class_name CreatureRig
extends Node3D
## A jointed creature built from the baked parts (CreatureModels): thrall (farmer | miller | acolyte) or strigoi.
## Pivots follow the part origins, so posing is just setting rotations. `update()` takes the CreatureAnim mode and
## blends smoothly toward its pose. Creatures face -Z; the node's origin is at the feet.

const SPECS := {
	&"thrall": {"hips_y": 0.92, "hip_x": 0.1, "thigh": 0.46, "sh_x": 0.2, "sh_y": 0.5, "neck_y": 0.6, "uarm": 0.29, "jaw": Vector3(0, 0.045, 0.072)},
	&"strigoi": {"hips_y": 1.08, "hip_x": 0.11, "thigh": 0.54, "sh_x": 0.23, "sh_y": 0.6, "neck_y": 0.72, "uarm": 0.34, "jaw": Vector3(0, 0.05, 0.072)},
}
const FOLLOW := 11.0  # pose smoothing (1/s)

var kind: StringName = &"thrall"
var variant: StringName = &"farmer"
var joints := {}           # name -> Node3D pivot
var meshes: Array[MeshInstance3D] = []
var mode: StringName = &"idle"
var gait := 0.0
var speed := 0.0           # 0..1
var u := 0.0               # progress / fraction for timed modes and windup
var look := 0.0
var tilt_roll := 0.5       # per-instance random 0..1
var _tilt := 0.3
var _tilt_cur := 0.3
var _tilt_timer := 2.0
var _t := 0.0
var _cur := {}
var _rng := RandomNumberGenerator.new()

func build(p_kind: StringName, p_variant: StringName, seed := 1, tint := Color.WHITE) -> CreatureRig:
	kind = p_kind
	variant = p_variant
	_rng.seed = seed
	tilt_roll = _rng.randf()
	_t = _rng.randf() * 10.0
	_tilt = CreatureAnim.next_tilt(-1.0 if _rng.randf() < 0.5 else 1.0, tilt_roll, kind == &"strigoi")
	_tilt_cur = _tilt
	_tilt_timer = CreatureAnim.tilt_interval(_rng.randf())
	var sp: Dictionary = SPECS[kind]
	var pre := "thrall_" if kind == &"thrall" else "strigoi_"
	var vp := "%s%s_" % [pre, variant] if kind == &"thrall" else pre
	var hips := _joint(self, "hips", Vector3(0, sp.hips_y, 0))
	var spine := _joint(hips, "spine", Vector3.ZERO)
	_mesh(spine, vp + "torso")
	var neck := _joint(spine, "neck", Vector3(0, sp.neck_y, 0.01))
	var head := _joint(neck, "head", Vector3.ZERO)
	_mesh(head, vp + "head")
	head.scale = Vector3.ONE * (1.22 if kind == &"thrall" else 1.1)
	var jaw := _joint(head, "jaw", sp.jaw)
	_mesh(jaw, pre + "jaw")
	if kind == &"strigoi":
		var cl := _joint(spine, "cloak", Vector3(0, 0, 0))
		_mesh(cl, "strigoi_cloak")
	for sd in [["l", -1.0], ["r", 1.0]]:
		var n: String = sd[0]
		var sx: float = sd[1]
		var sh := _joint(spine, "sh_" + n, Vector3(sx * sp.sh_x, sp.sh_y, 0.0))
		_mesh(sh, vp + "uarm_" + n)
		var el := _joint(sh, "el_" + n, Vector3(0, -sp.uarm, 0))
		_mesh(el, pre + "farm_" + n)
		var hp := _joint(hips, "hip_" + n, Vector3(sx * sp.hip_x, 0, 0))
		_mesh(hp, pre + "thigh_" + n)
		var kn := _joint(hp, "knee_" + n, Vector3(0, -sp.thigh, 0))
		_mesh(kn, pre + "shin_" + n)
	apply_tint(tint)
	for k in CreatureAnim.joint_names():
		_cur[k] = CreatureAnim.empty_pose()[k]
	return self

func _joint(parent: Node3D, nm: String, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = nm
	j.position = pos
	parent.add_child(j)
	joints[nm] = j
	return j

func _mesh(parent: Node3D, id: String) -> void:
	var mi := PropLib.instance(StringName(id), id)
	if mi == null:
		push_warning("CreatureRig: missing baked part " + id)
		return
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	meshes.append(mi)

## Per-instance colour variation: every surface gets its own material copy multiplied by `tint`.
func apply_tint(tint: Color) -> void:
	for mi in meshes:
		var mesh := mi.mesh
		for s in mesh.get_surface_count():
			var src := mesh.surface_get_material(s) as StandardMaterial3D
			if src == null:
				continue
			var mat := src.duplicate() as StandardMaterial3D
			mat.albedo_color = tint
			mi.set_surface_override_material(s, mat)

func set_mode(m: StringName) -> void:
	mode = m

## Advance the animation. `dist` = metres walked this frame (drives the gait).
func update(delta: float, dist := 0.0) -> void:
	_t += delta
	if dist > 0.0:
		gait += dist * (3.6 if mode != &"run" else 2.5)  # run strides are longer
	_tilt_timer -= delta
	if _tilt_timer <= 0.0:
		_tilt = CreatureAnim.next_tilt(_tilt, _rng.randf(), kind == &"strigoi")
		_tilt_timer = CreatureAnim.tilt_interval(_rng.randf())
		_tilt_cur += signf(_tilt) * -0.12  # the jerk overshoots before settling
	_tilt_cur = lerpf(_tilt_cur, _tilt, minf(1.0, 14.0 * delta))
	var target := CreatureAnim.pose(mode, {"t": _t, "gait": gait, "speed": speed, "u": u, "tilt": _tilt_cur, "look": look, "boss": kind == &"strigoi"})
	var k := minf(1.0, (FOLLOW * (3.0 if mode == &"strike" else 1.0)) * delta)
	for name in target:
		_cur[name] = lerp(_cur[name], target[name], k)
	_apply()

## Snap to the target pose instantly (screenshots, tests).
func snap() -> void:
	var target := CreatureAnim.pose(mode, {"t": _t, "gait": gait, "speed": speed, "u": u, "tilt": _tilt_cur, "look": look, "boss": kind == &"strigoi"})
	for name in target:
		_cur[name] = target[name]
	_apply()

func _apply() -> void:
	var sp: Dictionary = SPECS[kind]
	(joints["hips"] as Node3D).position.y = sp.hips_y + _cur.hips_y
	(joints["hips"] as Node3D).rotation = _cur.hips
	rotation.x = _cur.root_pitch
	for n in ["spine", "neck", "head", "sh_l", "sh_r", "hip_l", "hip_r", "cloak"]:
		if joints.has(n):
			(joints[n] as Node3D).rotation = _cur[n]
	(joints["jaw"] as Node3D).rotation.x = -float(_cur.jaw)
	for n in ["el_l", "el_r", "knee_l", "knee_r"]:
		(joints[n] as Node3D).rotation.x = _cur[n]
