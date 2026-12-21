class_name PropModels
extends RefCounted
## Every hand-made prop: pickups, puzzle objects, story props, crypt furniture, barrels, torch stand.
## Models stand on y = 0, face +Z, and are built with PropMesh (flat-shaded low poly, procedural textures).
## tools/build_props.gd bakes them into assets/models/props/<id>.res; PropLib loads them at runtime.

## Gameplay item id -> model id (pickups the player collects).
const ITEM_MODEL := {
	&"silver": &"silver",
	&"salt": &"salt",
	&"iron": &"iron",
	&"oil": &"oil",
	&"wood": &"wood",
	&"cloth": &"cloth",
}
const CLUE_MODEL := {&"silver_pistol_mark": &"clue_stone"}
## Crafted results (inventory icons only; they are never placed in the world).
const CRAFTED_IDS: Array[StringName] = [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails"]
const WORLD_IDS: Array[StringName] = [
	&"silver", &"salt", &"iron", &"oil", &"wood", &"cloth", &"clue_stone",
	&"cask_wine", &"cask_ale", &"cask_oil", &"bell_small", &"bell_great", &"bell_cracked", &"gear_iron", &"gear_wood", &"gear_stone",
	&"barrel", &"barrel_hide", &"torch_stand", &"note_table", &"note_wool", &"note_horse", &"board_scratch", &"board_tally",
	&"lectern_book", &"altar", &"sigil_pedestal", &"winch", &"crypt_door", &"crypt_gate", &"lantern",
	# v0.6: animated parts of the puzzle objects (frame + swinging bell, stand + turning wheel)
	&"bell_frame_small", &"bell_frame_great", &"bell_frame_cracked", &"bell_swing_small", &"bell_swing_great", &"bell_swing_cracked",
	&"gear_stand", &"gear_wheel_iron", &"gear_wheel_wood", &"gear_wheel_stone",
	# v0.6 house furniture (PropFurniture)
	&"furn_table", &"furn_bed", &"furn_chest", &"furn_shelf", &"furn_cupboard", &"furn_stool", &"furn_crate",
]
## v0.6-B first-person parts (scripts/world/held_item_view.gd): the right forearm + fist, and the bandage roll.
const HELD_IDS: Array[StringName] = [&"held_arm", &"held_bandage"]
const ICON_IDS: Array[StringName] = [&"silver", &"salt", &"iron", &"oil", &"wood", &"cloth", &"clue_stone", &"scroll",
	&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails"]

static func all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(WORLD_IDS)
	out.append_array(CRAFTED_IDS)
	out.append_array(HELD_IDS)
	out.append(&"scroll")
	out.append_array(CreatureModels.all_ids())  # articulated thrall / Strigoi parts
	return out

static func build(id: StringName) -> PropMesh:
	var m := PropMesh.new()
	if CreatureModels.is_creature_id(id):
		CreatureModels.build(id, m)
		return m
	if PropFurniture.IDS.has(id):
		PropFurniture.build(id, m)
		return m
	match id:
		&"silver": _silver(m)
		&"salt": _salt(m)
		&"iron": _iron(m)
		&"oil": _oil(m)
		&"wood": _wood(m)
		&"cloth": _cloth(m)
		&"clue_stone": _clue_stone(m)
		&"cask_wine": _cask(m, &"label_red")
		&"cask_ale": _cask(m, &"label_amber")
		&"cask_oil": _cask(m, &"label_green")
		&"bell_small": _bell_frame(m, 0.72, &"bronze")
		&"bell_great": _bell_frame(m, 1.2, &"bronze")
		&"bell_cracked": _bell_frame(m, 0.95, &"bronze_cracked", 5.0)
		&"bell_frame_small": _bell_frame(m, 0.72, &"bronze", 0.0, &"frame")
		&"bell_frame_great": _bell_frame(m, 1.2, &"bronze", 0.0, &"frame")
		&"bell_frame_cracked": _bell_frame(m, 0.95, &"bronze_cracked", 5.0, &"frame")
		&"bell_swing_small": _bell_frame(m, 0.72, &"bronze", 0.0, &"bell")
		&"bell_swing_great": _bell_frame(m, 1.2, &"bronze", 0.0, &"bell")
		&"bell_swing_cracked": _bell_frame(m, 0.95, &"bronze_cracked", 5.0, &"bell")
		&"gear_stand": _gear(m, &"iron", &"iron", &"stand")
		&"gear_wheel_iron": _gear(m, &"iron", &"iron", &"wheel")
		&"gear_wheel_wood": _gear(m, &"wood", &"wood_dark", &"wheel")
		&"gear_wheel_stone": _gear(m, &"stone", &"stone_dark", &"wheel")
		&"gear_iron": _gear(m, &"iron", &"iron")
		&"gear_wood": _gear(m, &"wood", &"wood_dark")
		&"gear_stone": _gear(m, &"stone", &"stone_dark")
		&"barrel": _barrel(m, 0.38, 0.9)
		&"barrel_hide": _hide_barrel(m)
		&"torch_stand": _torch_stand(m)
		&"note_table": _note_table(m)
		&"note_wool": _note_wool(m)
		&"note_horse": _note_horse(m)
		&"board_scratch": _board(m, &"board_scratch")
		&"board_tally": _board(m, &"board_tally")
		&"lectern_book": _lectern(m)
		&"altar": _altar(m)
		&"sigil_pedestal": _sigil_pedestal(m)
		&"winch": _winch(m)
		&"crypt_door": _crypt_door(m)
		&"crypt_gate": _crypt_gate(m)
		&"lantern": _lantern(m)
		&"silver_stake": _silver_stake(m)
		&"salt_ring": _salt_ring(m)
		&"fire_flask": _fire_flask(m)
		&"iron_nails": _iron_nails(m)
		&"scroll": _scroll(m)
		&"held_arm": _held_arm(m)
		&"held_bandage": _held_bandage(m)
		_: push_error("unknown prop " + str(id))
	return m

# ---------------------------------------------------------------- helpers

static func _bulge(t: float) -> float:
	var k := 2.0 * t - 1.0
	return 0.86 + 0.14 * (1.0 - k * k)

static func _hoop(m: PropMesh, r: float, y: float, w := 0.03, segs := 12) -> void:
	var prof := PackedVector2Array([Vector2(r * 0.985, y - w), Vector2(r * 1.045, y - w), Vector2(r * 1.045, y + w), Vector2(r * 0.985, y + w)])
	m.lathe(&"iron", prof, segs, false, 0.3, Vector2.ONE, 0.0, 1, [], 0.5)

static func _barrel(m: PropMesh, r: float, h: float, segs := 12) -> void:
	var prof := PackedVector2Array([Vector2(0, 0)])
	var ps: Array = [&"wood_dark"]
	for t in [0.0, 0.14, 0.3, 0.5, 0.7, 0.86, 1.0]:
		prof.append(Vector2(r * _bulge(t), h * t))
		if t > 0.0:
			ps.append(&"wood")
	var rt := r * _bulge(1.0)
	prof.append(Vector2(rt * 0.93, h))
	ps.append(&"wood_dark")
	prof.append(Vector2(rt * 0.93, h - 0.04))
	ps.append(&"wood_dark")
	prof.append(Vector2(0, h - 0.04))
	ps.append(&"wood")
	m.lathe(&"wood", prof, segs, false, 0.5, Vector2.ONE, 0.0, 1, ps, 0.5, 6)
	for t in [0.1, 0.3, 0.7, 0.9]:
		_hoop(m, r * _bulge(t), h * t, 0.03, segs)

static func _hide_barrel(m: PropMesh) -> void:
	var r := 0.52
	var h := 1.6
	_barrel(m, r, h)
	# a hinged hatch on the front: the barrel is large enough to crouch in
	var zf := r * _bulge(0.5) * cos(PI / 12.0) + 0.012
	m.box(&"wood_dark", Vector3(0.42, 0.82, 0.03), Vector3(0, h * 0.5, zf), 0.4)
	m.box(&"iron", Vector3(0.5, 0.07, 0.04), Vector3(0, h * 0.5 + 0.28, zf + 0.012), 0.3)
	m.box(&"iron", Vector3(0.5, 0.07, 0.04), Vector3(0, h * 0.5 - 0.28, zf + 0.012), 0.3)
	m.ring(&"iron", Vector3(0, h * 0.5, zf + 0.04), Vector3.BACK, 0.06, 0.012)
	m.box(&"iron", Vector3(0.1, 0.1, 0.03), Vector3(0.0, h * 0.5 + 0.02, zf + 0.025), 0.3)

static func _cask(m: PropMesh, label: StringName) -> void:
	var r := 0.3
	var h := 0.8
	_barrel(m, r, h)
	var zf := r * _bulge(0.55) * cos(PI / 12.0)
	m.box(label, Vector3(0.2, 0.14, 0.02), Vector3(0, h * 0.62, zf + 0.008), 0.2)
	m.tube(&"iron", Vector3(0, h * 0.3, zf - 0.02), Vector3(0, h * 0.3, zf + 0.14), 0.026, 0.02, 6)
	m.box(&"iron", Vector3(0.1, 0.025, 0.025), Vector3(0, h * 0.3 + 0.035, zf + 0.12), 0.1)

static func _torch_stand(m: PropMesh) -> void:
	var pole := PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.0), Vector2(0.048, 0.25), Vector2(0.04, 1.05), Vector2(0.05, 1.3), Vector2(0.0, 1.3)])
	m.lathe(&"wood_dark", pole, 6, false, 0.5, Vector2.ONE, 0.0, 1, [&"wood_dark", &"wood_dark", &"wood_dark", &"wood_dark", &"wood_dark"], 0.0, 2)
	var head := PackedVector2Array([Vector2(0.0, 1.27), Vector2(0.06, 1.27), Vector2(0.095, 1.34), Vector2(0.105, 1.43), Vector2(0.08, 1.5), Vector2(0.0, 1.52)])
	m.lathe(&"torch_wrap", head, 8, false, 0.3, Vector2.ONE, 0.04, 3)
	m.ring(&"iron", Vector3(0, 1.28, 0), Vector3.UP, 0.075, 0.014, 8)
	m.ring(&"iron", Vector3(0, 1.43, 0), Vector3.UP, 0.11, 0.012, 8)
	m.ring(&"iron", Vector3(0, 0.55, 0), Vector3.UP, 0.05, 0.012, 6)
	# stones packed around the foot
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		m.push(PropMesh.xf(Vector3(cos(a) * 0.13, 0, sin(a) * 0.13), Vector3(0, k * 40.0, 0)))
		m.lathe(&"stone", PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.09, 0.08), Vector2(0.05, 0.13), Vector2(0, 0.14)]), 6, false, 0.3, Vector2(1, 0.8), 0.2, 20 + k)
		m.pop()

# ---------------------------------------------------------------- pickups

static func _silver(m: PropMesh) -> void:
	var prof := PackedVector2Array([
		Vector2(0, 0), Vector2(0.085, 0), Vector2(0.09, 0.015), Vector2(0.065, 0.03), Vector2(0.03, 0.055), Vector2(0.022, 0.085),
		Vector2(0.04, 0.105), Vector2(0.024, 0.13), Vector2(0.022, 0.19), Vector2(0.035, 0.215), Vector2(0.022, 0.24),
		Vector2(0.055, 0.275), Vector2(0.05, 0.295), Vector2(0.03, 0.29), Vector2(0.0, 0.29)])
	m.at(Vector3(-0.1, 0, 0.0))
	m.lathe(&"silver", prof, 10, true, 0.3)
	m.lathe(&"wax", PackedVector2Array([Vector2(0, 0.285), Vector2(0.024, 0.285), Vector2(0.022, 0.37), Vector2(0.012, 0.385), Vector2(0, 0.38)]), 8, true, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 1)
	m.tube(&"wick", Vector3(0, 0.38, 0), Vector3(0, 0.41, 0), 0.004, 0.002, 4)
	m.pop()
	# two ingots, one lying across the other
	m.box(&"silver", Vector3(0.17, 0.045, 0.075), Vector3(0.12, 0.0225, 0.04), 0.2, Vector2(0.82, 0.8))
	m.at(Vector3(0.12, 0.045, 0.04), Vector3(0, 70, 0))
	m.box(&"silver", Vector3(0.15, 0.04, 0.07), Vector3(0, 0.02, 0), 0.2, Vector2(0.82, 0.8))
	m.pop()

static func _salt(m: PropMesh) -> void:
	var prof := PackedVector2Array([
		Vector2(0, 0), Vector2(0.12, 0.0), Vector2(0.175, 0.04), Vector2(0.21, 0.12), Vector2(0.2, 0.2), Vector2(0.15, 0.27),
		Vector2(0.085, 0.31), Vector2(0.05, 0.335), Vector2(0.085, 0.38), Vector2(0.06, 0.4), Vector2(0.0, 0.385)])
	m.lathe(&"burlap", prof, 10, true, 0.3, Vector2(1.0, 0.85), 0.05, 5)
	m.ring(&"rope", Vector3(0, 0.335, 0), Vector3.UP, 0.058, 0.013, 8, 4, Vector2(1.0, 0.85))
	m.at(Vector3(0.24, 0, 0.12))  # spilled salt at the foot
	m.lathe(&"salt_white", PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.07, 0.025), Vector2(0.03, 0.05), Vector2(0, 0.055)]), 8, false, 0.2, Vector2.ONE, 0.2, 9)
	m.pop()

static func _nail(m: PropMesh, a: Vector3, dir: Vector3, length := 0.2) -> void:
	var b := a + dir.normalized() * length
	m.tube(&"iron", a, b, 0.021, 0.005, 4)
	m.push(Transform3D(PropMesh.basis_y(dir), a))
	m.lathe(&"iron", PackedVector2Array([Vector2(0, -0.022), Vector2(0.055, -0.022), Vector2(0.055, 0.0), Vector2(0.02, 0.0), Vector2(0, 0.0)]), 6)
	m.pop()

static func _horseshoe(m: PropMesh, r: float, y: float) -> void:
	var path := PackedVector3Array()
	for k in 15:
		var a := deg_to_rad(-55.0 + 290.0 * k / 14.0)
		path.append(Vector3(cos(a) * r, y, sin(a) * r))
	m.sweep(&"iron", path, PropMesh.rect_section(0.04, 0.018), Vector3.UP, false, false, 0.2)
	for k in 6:  # nail heads
		var a2 := deg_to_rad(-30.0 + 240.0 * k / 5.0)
		m.box(&"plain_dark", Vector3(0.012, 0.006, 0.012), Vector3(cos(a2) * r, y + 0.011, sin(a2) * r), 0.1)

static func _iron(m: PropMesh) -> void:
	m.at(Vector3(-0.07, 0, 0.0), Vector3(0, 20, 0))
	_horseshoe(m, 0.105, 0.012)
	m.pop()
	for k in 5:
		_nail(m, Vector3(0.14 + k * 0.006, 0.012 + (k % 2) * 0.014, -0.06 + k * 0.03), Vector3(0.0, 0.0, 1.0) + Vector3(0.05 * (k - 2), 0, 0), 0.2)
	m.ring(&"rope", Vector3(0.15, 0.02, 0.0), Vector3(0, 0, 1), 0.03, 0.009, 8, 4, Vector2(1.0, 1.6))

static func _oil(m: PropMesh) -> void:
	var prof := PackedVector2Array([
		Vector2(0, 0), Vector2(0.065, 0), Vector2(0.1, 0.03), Vector2(0.118, 0.085), Vector2(0.105, 0.145), Vector2(0.065, 0.195),
		Vector2(0.04, 0.23), Vector2(0.036, 0.285), Vector2(0.047, 0.305), Vector2(0.047, 0.32), Vector2(0.0, 0.32)])
	m.lathe(&"glass_amber", prof, 12, true, 0.3, Vector2.ONE, 0.0, 1, [], 0.0, 1)
	m.lathe(&"cork", PackedVector2Array([Vector2(0, 0.3), Vector2(0.03, 0.3), Vector2(0.036, 0.355), Vector2(0.0, 0.36)]), 8, false, 0.1, Vector2.ONE, 0.0, 1, [], 0.0, 1)
	m.ring(&"leather", Vector3(0, 0.255, 0), Vector3.UP, 0.042, 0.009, 8, 4)
	m.box(&"leather", Vector3(0.012, 0.05, 0.012), Vector3(0.036, 0.23, 0.0), 0.1)

static func _wood(m: PropMesh) -> void:
	var logs := [
		[Vector3(0, 0.058, -0.115), 0.46, 0.058], [Vector3(0.01, 0.058, 0.0), 0.42, 0.06], [Vector3(-0.012, 0.058, 0.115), 0.45, 0.056],
		[Vector3(0.0, 0.165, -0.058), 0.44, 0.055], [Vector3(0.015, 0.165, 0.062), 0.41, 0.057]]
	var i := 0
	for l in logs:
		var c: Vector3 = l[0]
		m.tube(&"log", c - Vector3(l[1] * 0.5, 0, 0), c + Vector3(l[1] * 0.5, 0.0, 0.01 * (i - 2)), l[2], l[2] * 0.97, 8, &"log_end", false, 0.25, 0.06, 40 + i)
		i += 1
	for x in [-0.12, 0.12]:
		var path := PackedVector3Array()
		for k in 14:
			var a := TAU * k / 14.0
			path.append(Vector3(x, 0.11 + cos(a) * 0.125, sin(a) * 0.19))
		m.sweep(&"rope", path, PropMesh.circle_section(0.012, 5), Vector3.RIGHT, true, true, 0.2)

static func _cloth(m: PropMesh) -> void:
	m.tube(&"cloth_blue", Vector3(-0.19, 0.09, 0), Vector3(0.19, 0.09, 0), 0.088, 0.088, 10, &"cloth_blue_end", true, 0.3)
	m.tube(&"pine", Vector3(-0.215, 0.09, 0), Vector3(0.215, 0.09, 0), 0.02, 0.02, 6)
	for x in [-0.08, 0.1]:
		m.ring(&"rope", Vector3(x, 0.09, 0), Vector3.RIGHT, 0.092, 0.01, 10, 4)
	# the loose end unrolled over the floor
	var pts: Array = []
	for i in 6:
		var row: Array = []
		var t := float(i) / 5.0
		for j in 5:
			var x := -0.17 + 0.34 * j / 4.0
			var ang := PI * 0.5 * t
			row.append(Vector3(x + 0.01 * sin(i * 1.7 + j), maxf(0.006, 0.09 + 0.085 * cos(ang * 1.1) - 0.1 * t * t) * (1.0 - t * 0.0), 0.075 + 0.26 * t + 0.01 * sin(j * 2.1)))
		pts.append(row)
	m.grid(&"cloth_blue", pts, 0.5, true)

static func _clue_stone(m: PropMesh) -> void:
	# the old stone with silver scars, and two smaller stones leaning on it
	m.lathe(&"stone_scar", PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.21, 0.15), Vector2(0.17, 0.35), Vector2(0.13, 0.52), Vector2(0.06, 0.58), Vector2(0, 0.6)]),
			7, false, 0.4, Vector2(1.0, 0.7), 0.1, 3)
	m.at(Vector3(0.3, 0, 0.1), Vector3(0, 40, 0))
	m.lathe(&"stone_scar", PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.12, 0.12), Vector2(0.08, 0.22), Vector2(0, 0.26)]), 6, false, 0.3, Vector2(1, 0.8), 0.15, 8)
	m.pop()
	m.at(Vector3(-0.27, 0, 0.14), Vector3(0, -20, 0))
	m.lathe(&"stone_scar", PackedVector2Array([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.1, 0.1), Vector2(0.06, 0.17), Vector2(0, 0.19)]), 6, false, 0.3, Vector2(1, 0.8), 0.15, 12)
	m.pop()

# ---------------------------------------------------------------- crafted-result icons

static func _silver_stake(m: PropMesh) -> void:
	m.at(Vector3(0, 0.03, 0), Vector3(0, 0, -62))
	m.tube(&"pine", Vector3(0, 0, 0), Vector3(0, 0.46, 0), 0.032, 0.028, 6, &"log_end")
	m.tube(&"silver", Vector3(0, 0.46, 0), Vector3(0, 0.66, 0), 0.034, 0.003, 6)
	m.lathe(&"cloth_blue", PackedVector2Array([Vector2(0.036, 0.1), Vector2(0.04, 0.12), Vector2(0.04, 0.26), Vector2(0.036, 0.28)]), 8, false, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 1)
	m.pop()

static func _salt_ring(m: PropMesh) -> void:
	m.box(&"burlap", Vector3(0.42, 0.012, 0.42), Vector3(0, 0.006, 0), 0.2)
	m.ring(&"salt_white", Vector3(0, 0.035, 0), Vector3.UP, 0.15, 0.032, 14, 6)
	m.ring(&"salt_white", Vector3(0, 0.03, 0), Vector3.UP, 0.11, 0.022, 12, 5)

static func _fire_flask(m: PropMesh) -> void:
	_oil(m)
	m.at(Vector3(0, 0.36, 0), Vector3(12, 0, -10))
	m.lathe(&"cloth_dark", PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.026, -0.03), Vector2(0.034, 0.05), Vector2(0.018, 0.12), Vector2(0, 0.13)]), 6, false, 0.2, Vector2.ONE, 0.2, 4)
	m.at(Vector3(0, 0.1, 0))
	m.lathe(&"flame", PackedVector2Array([Vector2(0, 0.0), Vector2(0.03, 0.01), Vector2(0.028, 0.05), Vector2(0.012, 0.11), Vector2(0, 0.15)]), 6, true, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 1)
	m.pop()
	m.pop()

static func _iron_nails(m: PropMesh) -> void:
	for k in 7:
		var a := TAU * k / 7.0
		_nail(m, Vector3(cos(a) * 0.012, 0.0, sin(a) * 0.012), Vector3(cos(a) * 0.09, 0.9, sin(a) * 0.09), 0.3)
	m.ring(&"rope", Vector3(0, 0.1, 0), Vector3.UP, 0.04, 0.011, 8, 4)
	m.ring(&"rope", Vector3(0, 0.17, 0), Vector3.UP, 0.044, 0.01, 8, 4)

## Right forearm + fist for the first-person view: the fist is at the origin, the sleeve runs back along +Z.
static func _held_arm(m: PropMesh) -> void:
	m.tube(&"burlap", Vector3(0, 0, 0.1), Vector3(0, 0, 0.75), 0.052, 0.075, 8, &"burlap", true, 0.3)  # linen sleeve
	m.tube(&"leather", Vector3(0, 0, 0.1), Vector3(0, 0, 0.17), 0.058, 0.058, 8, &"leather", true, 0.3)  # cuff strap
	m.box(&"skin", Vector3(0.085, 0.07, 0.1), Vector3(0, 0, 0.03), 0.3)  # back of the hand
	for k in 4:  # curled fingers
		var x := -0.032 + 0.0213 * k
		m.box(&"skin", Vector3(0.021, 0.028, 0.065), Vector3(x, -0.026, -0.045), 0.2)
		m.box(&"skin", Vector3(0.02, 0.05, 0.026), Vector3(x, -0.052, -0.07), 0.2)
	m.at(Vector3(0.048, 0.0, -0.01), Vector3(0, -25, -20))
	m.box(&"skin", Vector3(0.026, 0.026, 0.07), Vector3(0, 0, -0.03), 0.2)  # thumb
	m.pop()

static func _held_bandage(m: PropMesh) -> void:
	m.tube(&"cloth_stained", Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), 0.065, 0.065, 10, &"cloth_stained", true, 0.3)
	m.tube(&"pine", Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0), 0.014, 0.014, 6)
	m.ring(&"rope", Vector3(0.05, 0, 0), Vector3.RIGHT, 0.068, 0.008, 10, 4)
	m.box(&"cloth_stained", Vector3(0.17, 0.006, 0.12), Vector3(0.0, -0.062, 0.1), 0.3)  # the loose end

static func _scroll(m: PropMesh) -> void:
	m.at(Vector3(0, 0.06, 0))
	m.tube(&"parchment", Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), 0.055, 0.055, 10, &"parchment", true, 0.2)
	m.tube(&"pine", Vector3(-0.22, 0, 0), Vector3(0.22, 0, 0), 0.016, 0.016, 6)
	m.ring(&"rope", Vector3(0.02, 0, 0), Vector3.RIGHT, 0.058, 0.012, 10, 4)
	m.box(&"leather", Vector3(0.035, 0.03, 0.01), Vector3(0.02, -0.03, 0.062), 0.1)
	m.pop()

# ---------------------------------------------------------------- puzzle objects

## part: "all" (whole object), "frame" (A-frame only) or "bell" (bell + yoke, origin on the crossbeam: it swings around x).
static func _bell_frame(m: PropMesh, s: float, slot: StringName, tilt := 0.0, part := &"all") -> void:
	var post_h := 0.62 * s + 0.62
	var w := 0.62 * s + 0.4
	var lip_y := 0.2
	if part != &"bell":
		_bell_posts(m, s, post_h, w)
	if part == &"frame":
		return
	if part == &"bell":
		m.at(Vector3(0, -post_h, 0))
	_bell_body(m, s, slot, tilt, post_h, lip_y)
	if part == &"bell":
		m.pop()

static func _bell_posts(m: PropMesh, _s: float, post_h: float, w: float) -> void:
	var s := _s
	# A-frame: two posts, crossbeam, feet and braces
	for sx in [-1, 1]:
		m.box(&"wood", Vector3(0.1, post_h, 0.1), Vector3(sx * w * 0.5, post_h * 0.5, 0), 0.4)
		m.box(&"wood_dark", Vector3(0.1, 0.09, 0.62 * s + 0.2), Vector3(sx * w * 0.5, 0.045, 0), 0.4)
		m.at(Vector3(sx * w * 0.5, post_h * 0.35, 0), Vector3(0, 0, -sx * 32.0))
		m.box(&"wood", Vector3(0.06, 0.5 * s + 0.2, 0.06), Vector3(sx * -0.1, 0, 0), 0.4)
		m.pop()
	m.box(&"wood", Vector3(w + 0.22, 0.12, 0.12), Vector3(0, post_h, 0), 0.4)
	m.box(&"iron", Vector3(w + 0.06, 0.03, 0.14), Vector3(0, post_h + 0.06, 0), 0.3)

static func _bell_body(m: PropMesh, s: float, slot: StringName, tilt: float, post_h: float, lip_y: float) -> void:
	# the bell
	m.at(Vector3(0, lip_y, 0), Vector3(0, 0, tilt), Vector3(s, s, s))
	var prof := PackedVector2Array([
		Vector2(0, 0.5), Vector2(0.1, 0.47), Vector2(0.17, 0.3), Vector2(0.285, 0.02), Vector2(0.34, 0.0),
		Vector2(0.31, 0.07), Vector2(0.24, 0.21), Vector2(0.19, 0.34), Vector2(0.16, 0.46), Vector2(0.11, 0.55), Vector2(0.06, 0.6), Vector2(0, 0.62)])
	var pss: Array = [&"plain_dark", &"plain_dark", &"plain_dark", slot, slot, slot, slot, slot, slot, slot, slot]
	m.lathe(slot, prof, 12, false, 1.3, Vector2.ONE, 0.0, 1, pss, 0.0, 1)
	m.lathe(&"iron", PackedVector2Array([Vector2(0, 0.5), Vector2(0.012, 0.5), Vector2(0.012, 0.1), Vector2(0.04, 0.07), Vector2(0.043, 0.03), Vector2(0.03, 0.0), Vector2(0, -0.005)]), 6)
	m.pop()
	# yoke and strap from the beam down to the crown
	var crown := lip_y + 0.62 * s
	var beam_low := post_h - 0.06
	m.box(&"wood_dark", Vector3(0.26, 0.06, 0.09), Vector3(0, crown + 0.03, 0), 0.3)
	m.box(&"iron", Vector3(0.03, beam_low - crown - 0.06, 0.03), Vector3(0, crown + 0.06 + (beam_low - crown - 0.06) * 0.5, 0), 0.1)

## part: "all", "wheel" (disc + hub + spokes, origin on the axle: spins around z) or "stand" (uprights, sill, crank).
static func _gear(m: PropMesh, slot: StringName, cap: StringName, part := &"all") -> void:
	var gy := 0.78
	if part == &"wheel":
		m.at(Vector3(0, -gy, 0))
	if part != &"stand":
		_gear_wheel(m, slot, cap, gy)
	if part == &"wheel":
		m.pop()
		return
	_gear_stand(m, gy)

static func _gear_wheel(m: PropMesh, slot: StringName, cap: StringName, gy: float) -> void:
	var teeth := 12
	var ro := 0.36
	var ri := 0.285
	var poly := PackedVector2Array()
	var step := TAU / teeth
	for k in teeth:
		var a := k * step
		poly.append(Vector2(cos(a), sin(a)) * ri)
		poly.append(Vector2(cos(a + 0.13 * step), sin(a + 0.13 * step)) * ro)
		poly.append(Vector2(cos(a + 0.40 * step), sin(a + 0.40 * step)) * ro)
		poly.append(Vector2(cos(a + 0.53 * step), sin(a + 0.53 * step)) * ri)
	m.extrude(slot, poly, 0.1, 0.4, Vector3(0, gy, 0), cap)
	# hub, axle, spokes dressed on the face
	m.tube(&"iron", Vector3(0, gy, -0.17), Vector3(0, gy, 0.17), 0.05, 0.05, 8)
	m.tube(&"iron", Vector3(0, gy, -0.4), Vector3(0, gy, 0.4), 0.025, 0.025, 6)
	for k in 3:
		m.at(Vector3(0, gy, 0.058), Vector3(0, 0, k * 60.0 + 15.0))
		m.box(cap, Vector3(0.56, 0.05, 0.02), Vector3.ZERO, 0.3)
		m.pop()

static func _gear_stand(m: PropMesh, gy: float) -> void:
	# stand: two uprights with bearings, a sill, braces and a crank handle
	for sz in [-1, 1]:
		m.box(&"wood", Vector3(0.1, 1.08, 0.1), Vector3(0, 0.54, sz * 0.24), 0.4)
		m.box(&"iron", Vector3(0.14, 0.06, 0.14), Vector3(0, gy, sz * 0.24), 0.3)
		m.box(&"wood_dark", Vector3(0.7, 0.08, 0.14), Vector3(0, 0.04, sz * 0.24), 0.4)
	m.box(&"wood_dark", Vector3(0.12, 0.08, 0.7), Vector3(0, 0.04, 0), 0.4)
	m.box(&"wood", Vector3(0.1, 0.1, 0.56), Vector3(0, 1.1, 0), 0.4)
	m.box(&"iron", Vector3(0.05, 0.3, 0.04), Vector3(0.0, gy - 0.12, 0.44), 0.2)
	m.tube(&"wood_dark", Vector3(0, gy - 0.27, 0.44), Vector3(0, gy - 0.27, 0.56), 0.03, 0.03, 6)

# ---------------------------------------------------------------- notes / story props

static func _note_table(m: PropMesh) -> void:
	var top_y := 0.62
	m.lathe(&"wood", PackedVector2Array([Vector2(0, top_y - 0.05), Vector2(0.4, top_y - 0.05), Vector2(0.42, top_y - 0.02), Vector2(0.42, top_y), Vector2(0, top_y)]), 12, false, 0.4, Vector2.ONE, 0.0, 1, [&"wood_dark", &"wood_dark", &"wood", &"wood"], 0.0, 4)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		m.tube(&"wood_dark", Vector3(cos(a) * 0.22, 0, sin(a) * 0.22), Vector3(cos(a) * 0.3, top_y - 0.04, sin(a) * 0.3), 0.035, 0.03, 6)
	m.ring(&"wood_dark", Vector3(0, 0.22, 0), Vector3.UP, 0.19, 0.016, 9, 4)
	for sx in [-1, 1]:  # two bowls of soup, skinned with ice
		m.at(Vector3(sx * 0.2, top_y, sx * 0.0))
		m.lathe(&"wood_dark", PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.1, 0.05), Vector2(0.105, 0.065), Vector2(0.092, 0.062), Vector2(0.0, 0.04)]), 10, false, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 2)
		m.lathe(&"salt_white", PackedVector2Array([Vector2(0.0, 0.055), Vector2(0.092, 0.055)]), 10, false, 0.2)
		m.box(&"wood", Vector3(0.012, 0.01, 0.12), Vector3(0.0, 0.004, 0.17 * sx), 0.1)
		m.pop()
	m.at(Vector3(0, top_y, 0.02))  # unlit candle
	m.lathe(&"iron", PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.012), Vector2(0.015, 0.03), Vector2(0.015, 0.045), Vector2(0.03, 0.06), Vector2(0, 0.06)]), 8)
	m.tube(&"wax", Vector3(0, 0.05, 0), Vector3(0, 0.17, 0), 0.02, 0.018, 6)
	m.pop()
	# a shawl hanging from the table edge
	var pts: Array = []
	for i in 6:
		var row: Array = []
		for j in 5:
			var t := float(i) / 5.0
			var ang := -0.5 + 1.0 * j / 4.0
			var rr := 0.42 + 0.04 * sin(j * 2.0 + i)
			row.append(Vector3(sin(ang + 1.2) * rr * (1.0 + t * 0.08) + 0.0, top_y + 0.005 - minf(t * 0.62, 0.6) + 0.0, cos(ang + 1.2) * rr * (1.0 + t * 0.08)))
		pts.append(row)
	m.at(Vector3(0, 0, 0), Vector3(0, 40, 0))
	m.grid(&"cloth_dark", pts, 0.5, true)
	m.pop()

static func _note_wool(m: PropMesh) -> void:
	# torn strip of stained blue wool snagged on a coil of well rope
	var pts: Array = []
	for i in 9:
		var row: Array = []
		for j in 3:
			var t := float(i) / 8.0
			row.append(Vector3(-0.42 + 0.84 * t + 0.02 * sin(j * 3.0), 0.012 + 0.03 * sin(t * 9.0 + j) * 0.7 + 0.01 * j, -0.09 + 0.09 * j + 0.1 * sin(t * 5.0)))
		pts.append(row)
	m.grid(&"cloth_stained", pts, 0.5, true)
	m.at(Vector3(0.36, 0.0, 0.2), Vector3(0, 30, 0))
	for k in 3:
		m.ring(&"rope", Vector3(0, 0.02 + k * 0.02, 0), Vector3.UP, 0.12 - k * 0.012, 0.016, 10, 4)
	m.pop()
	m.at(Vector3(-0.02, 0.0, -0.22), Vector3(0, 10, 0))  # the dropped wooden bucket handle
	m.ring(&"iron", Vector3(0, 0.02, 0), Vector3.UP, 0.09, 0.008, 10, 4)
	m.pop()

static func _note_horse(m: PropMesh) -> void:
	# a child's pull-along wooden horse on wheels, lying on its side in the mud
	m.at(Vector3(0, 0.06, 0), Vector3(90, 22, 0))
	m.box(&"wood_dark", Vector3(0.34, 0.02, 0.1), Vector3(0, 0.01, 0), 0.2)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			m.at(Vector3(sx * 0.11, 0.012, sz * 0.058), Vector3(90, 0, 0))
			m.lathe(&"wood_dark", PackedVector2Array([Vector2(0, -0.012), Vector2(0.04, -0.012), Vector2(0.04, 0.012), Vector2(0, 0.012)]), 8)
			m.pop()
	var sil := PackedVector2Array([
		Vector2(-0.14, 0.12), Vector2(0.10, 0.12), Vector2(0.14, 0.16), Vector2(0.18, 0.21), Vector2(0.25, 0.215), Vector2(0.31, 0.215),
		Vector2(0.32, 0.245), Vector2(0.30, 0.27), Vector2(0.26, 0.31), Vector2(0.235, 0.33), Vector2(0.2, 0.30), Vector2(0.13, 0.225),
		Vector2(-0.10, 0.22), Vector2(-0.15, 0.2)])
	m.extrude(&"pine", sil, 0.045, 0.3, Vector3(0, 0, 0), &"pine")
	for lx in [-0.11, 0.075]:
		for sz in [-1, 1]:
			m.box(&"pine", Vector3(0.034, 0.105, 0.028), Vector3(lx, 0.07, sz * 0.024), 0.2)
	m.box(&"pine", Vector3(0.018, 0.05, 0.014), Vector3(0.232, 0.355, 0.012), 0.1)  # ears
	m.box(&"pine", Vector3(0.018, 0.05, 0.014), Vector3(0.232, 0.355, -0.012), 0.1)
	m.box(&"wood_dark", Vector3(0.04, 0.012, 0.05), Vector3(0.265, 0.292, 0), 0.1)  # bridle band
	m.box(&"wood_dark", Vector3(0.05, 0.05, 0.05), Vector3(-0.15, 0.17, 0), 0.1)  # tail
	m.tube(&"rope", Vector3(0.0, 0.035, 0.0), Vector3(-0.3, 0.02, 0.18), 0.007, 0.007, 5)
	m.pop()

static func _board(m: PropMesh, face: StringName) -> void:
	# a salvaged board propped on two feet, its face marked
	m.box(&"wood_dark", Vector3(0.62, 1.0, 0.06), Vector3(0, 0.62, 0), 0.4, Vector2.ONE, {"+z": face})
	for sx in [-1, 1]:
		m.box(&"wood_dark", Vector3(0.07, 1.0, 0.05), Vector3(sx * 0.35, 0.62, -0.005), 0.4)
		m.box(&"wood_dark", Vector3(0.09, 0.09, 0.3), Vector3(sx * 0.3, 0.045, -0.05), 0.4)
	m.box(&"iron", Vector3(0.7, 0.04, 0.02), Vector3(0, 1.0, 0.04), 0.2)

static func _lectern(m: PropMesh) -> void:
	m.box(&"wood_dark", Vector3(0.52, 0.07, 0.46), Vector3(0, 0.035, 0), 0.4)
	m.lathe(&"wood", PackedVector2Array([Vector2(0.09, 0.07), Vector2(0.075, 0.3), Vector2(0.06, 0.55), Vector2(0.085, 0.82), Vector2(0.09, 0.86)]), 6, false, 0.4, Vector2.ONE, 0.0, 1, [], 0.0, 3)
	m.at(Vector3(0, 0.92, 0), Vector3(24, 0, 0))
	m.box(&"wood", Vector3(0.62, 0.05, 0.46), Vector3(0, 0.0, 0), 0.4)
	m.box(&"wood_dark", Vector3(0.62, 0.05, 0.03), Vector3(0, 0.045, 0.22), 0.4)
	m.box(&"leather", Vector3(0.5, 0.035, 0.34), Vector3(0, 0.043, -0.01), 0.3)
	for sx in [-1, 1]:
		m.at(Vector3(sx * 0.115, 0.072, -0.01), Vector3(0, 0, -sx * 4.0))
		m.box(&"book_pages", Vector3(0.22, 0.03, 0.31), Vector3.ZERO, 0.4, Vector2.ONE, {"+y": &"book_pages"})
		m.pop()
	m.box(&"leather", Vector3(0.012, 0.012, 0.31), Vector3(0, 0.07, -0.01), 0.1)
	m.pop()
	m.at(Vector3(0.18, 0.0, 0.14))  # a dry inkwell and quill on the base
	m.lathe(&"plain_dark", PackedVector2Array([Vector2(0, 0.07), Vector2(0.03, 0.07), Vector2(0.034, 0.1), Vector2(0.02, 0.115), Vector2(0, 0.115)]), 7)
	m.tube(&"parchment", Vector3(0.0, 0.11, 0), Vector3(0.05, 0.22, 0.04), 0.004, 0.0015, 4)
	m.pop()

# ---------------------------------------------------------------- crypt furniture

static func _altar(m: PropMesh) -> void:
	m.box(&"stone_dark", Vector3(1.8, 0.16, 1.0), Vector3(0, 0.08, 0), 0.5)
	m.box(&"stone", Vector3(1.5, 0.72, 0.76), Vector3(0, 0.52, 0), 0.5, Vector2.ONE, {"+z": &"sigil_carved"})
	m.box(&"stone_dark", Vector3(1.78, 0.14, 0.96), Vector3(0, 0.95, 0), 0.5, Vector2(0.98, 0.98))
	m.box(&"stone", Vector3(1.7, 0.05, 0.86), Vector3(0, 1.045, 0), 0.5)
	for sx in [-1, 1]:  # corner pillars carved like torn pages of stone
		m.box(&"stone_dark", Vector3(0.14, 0.76, 0.84), Vector3(sx * 0.76, 0.54, 0), 0.5, Vector2(0.9, 1.0))
	# offering bowl, two candles, an old open book
	m.at(Vector3(-0.35, 1.07, 0.05))
	m.lathe(&"iron", PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.15, 0.08), Vector2(0.16, 0.1), Vector2(0.145, 0.1), Vector2(0.0, 0.03)]), 10, false, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 2)
	m.pop()
	for sx in [0.62, -0.7]:
		m.at(Vector3(sx, 1.07, -0.05))
		m.lathe(&"iron", PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.015), Vector2(0.02, 0.04), Vector2(0.02, 0.07), Vector2(0.04, 0.085), Vector2(0, 0.085)]), 8)
		m.lathe(&"wax", PackedVector2Array([Vector2(0, 0.08), Vector2(0.03, 0.08), Vector2(0.028, 0.34), Vector2(0.016, 0.37), Vector2(0, 0.36)]), 7, true, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 1)
		m.tube(&"wick", Vector3(0, 0.36, 0), Vector3(0, 0.39, 0), 0.004, 0.002, 4)
		m.pop()
	m.at(Vector3(0.25, 1.075, 0.1), Vector3(0, -15, 0))
	m.box(&"leather", Vector3(0.36, 0.035, 0.27), Vector3.ZERO, 0.3)
	for sx in [-1, 1]:
		m.box(&"book_pages", Vector3(0.16, 0.03, 0.23), Vector3(sx * 0.085, 0.03, 0), 0.4, Vector2.ONE, {"+y": &"book_pages"})
	m.pop()

static func _sigil_pedestal(m: PropMesh) -> void:
	m.box(&"stone_dark", Vector3(1.0, 0.18, 1.0), Vector3(0, 0.09, 0), 0.5, Vector2(0.9, 0.9))
	m.lathe(&"stone", PackedVector2Array([Vector2(0.34, 0.18), Vector2(0.3, 0.5), Vector2(0.27, 0.8), Vector2(0.34, 0.9)]), 8, false, 0.5, Vector2.ONE, 0.0, 1, [], 0.0, 3)
	m.at(Vector3(0, 1.05, 0.0), Vector3(22, 0, 0))
	m.box(&"stone_dark", Vector3(1.12, 0.14, 1.12), Vector3(0, 0, 0), 0.5, Vector2.ONE, {"+y": &"sigil_glow"})
	m.pop()
	for sx in [-1, 1]:  # iron brackets
		m.box(&"iron", Vector3(0.04, 0.36, 0.5), Vector3(sx * 0.33, 0.7, 0), 0.3)

static func _winch(m: PropMesh) -> void:
	var gy := 0.95
	for sx in [-1, 1]:
		m.box(&"wood", Vector3(0.14, 1.3, 0.14), Vector3(sx * 0.52, 0.65, 0), 0.4)
		m.box(&"wood_dark", Vector3(0.14, 0.1, 0.9), Vector3(sx * 0.52, 0.05, 0), 0.4)
		m.at(Vector3(sx * 0.52, 0.45, 0.2), Vector3(-34, 0, 0))
		m.box(&"wood_dark", Vector3(0.09, 0.62, 0.07), Vector3.ZERO, 0.4)
		m.pop()
		m.at(Vector3(sx * 0.52, 0.45, -0.2), Vector3(34, 0, 0))
		m.box(&"wood_dark", Vector3(0.09, 0.62, 0.07), Vector3.ZERO, 0.4)
		m.pop()
		m.box(&"iron", Vector3(0.18, 0.1, 0.18), Vector3(sx * 0.52, gy, 0), 0.3)
	m.tube(&"wood", Vector3(-0.48, gy, 0), Vector3(0.48, gy, 0), 0.17, 0.17, 10, &"wood_dark")
	m.tube(&"rope", Vector3(-0.3, gy, 0), Vector3(0.3, gy, 0), 0.2, 0.2, 10, &"rope", true, 0.15)
	m.tube(&"iron", Vector3(-0.6, gy, 0), Vector3(0.78, gy, 0), 0.028, 0.028, 6)
	# crank
	m.box(&"iron", Vector3(0.06, 0.46, 0.05), Vector3(0.74, gy - 0.2, 0), 0.2)
	m.tube(&"wood_dark", Vector3(0.74, gy - 0.43, -0.02), Vector3(0.74, gy - 0.43, 0.2), 0.035, 0.03, 6)
	# ratchet wheel + pawl
	var poly := PackedVector2Array()
	for k in 8:
		var a := TAU * k / 8.0
		poly.append(Vector2(cos(a), sin(a)) * 0.15)
		poly.append(Vector2(cos(a + 0.4), sin(a + 0.4)) * 0.2)
	m.extrude(&"iron", poly, 0.04, 0.3, Vector3(-0.62, gy, 0), &"iron")
	# the chain hanging to the floor
	for k in 6:
		var axis := Vector3.RIGHT if k % 2 == 0 else Vector3.BACK
		m.ring(&"iron", Vector3(0, gy - 0.2 - k * 0.1, 0.17), axis, 0.045, 0.01, 8, 4, Vector2(1.0, 1.5))

static func _crypt_door(m: PropMesh) -> void:
	# arched plank door set in a stone jamb, facing +Z
	var poly := PackedVector2Array()
	var w := 0.7
	poly.append(Vector2(-w, -1.0))
	poly.append(Vector2(w, -1.0))
	for k in 9:
		var a := PI * k / 8.0
		poly.append(Vector2(cos(a) * w, 0.75 + sin(a) * w))
	m.extrude(&"wood", poly, 0.14, 0.5, Vector3(0, 1.0, 0), &"wood")
	for y in [0.35, 1.05, 1.6]:
		m.box(&"iron", Vector3(1.38, 0.1, 0.03), Vector3(0, y, 0.085), 0.3)
		m.box(&"iron", Vector3(0.16, 0.16, 0.035), Vector3(-0.64, y, 0.09), 0.3)
		m.box(&"iron", Vector3(0.16, 0.16, 0.035), Vector3(0.64, y, 0.09), 0.3)
	m.ring(&"iron", Vector3(0.38, 1.05, 0.12), Vector3.BACK, 0.07, 0.014, 10)
	m.box(&"iron", Vector3(0.12, 0.12, 0.03), Vector3(0.38, 1.05, 0.1), 0.2)
	m.box(&"iron", Vector3(0.05, 0.14, 0.03), Vector3(0.18, 1.05, 0.1), 0.2)  # keyhole plate
	# stone jamb and voussoirs
	for sx in [-1, 1]:
		m.box(&"stone", Vector3(0.26, 1.78, 0.34), Vector3(sx * 0.84, 0.89, -0.02), 0.5)
	for k in 9:
		var a := PI * k / 8.0
		m.at(Vector3(cos(a) * 0.9, 1.75 + sin(a) * 0.9, -0.02), Vector3(0, 0, rad_to_deg(a) - 90.0))
		m.box(&"stone", Vector3(0.28, 0.3, 0.34), Vector3.ZERO, 0.5)
		m.pop()

static func _crypt_gate(m: PropMesh) -> void:
	# two heavy leaves under a stone lintel, 6 m wide x 3 m, facing +Z (collider: 6 x 2.8 x 0.6)
	for sx in [-1, 1]:
		m.box(&"stone", Vector3(0.62, 3.0, 0.56), Vector3(sx * 2.69, 0.0, 0), 0.5)
		for k in 5:  # planks, slightly uneven
			var px: float = sx * (0.1 + 0.5 * k + 0.25) 
			var hh := 2.5 + 0.04 * ((k * 3) % 3)
			m.box(&"wood", Vector3(0.49, hh, 0.14), Vector3(px, -1.4 + hh * 0.5 + 0.02, 0.1), 0.5)
		for y in [-0.9, -0.2, 0.55, 1.0]:
			m.box(&"iron", Vector3(2.5, 0.13, 0.04), Vector3(sx * 1.35, y, 0.2), 0.3)
			m.box(&"iron", Vector3(0.22, 0.22, 0.045), Vector3(sx * 2.45, y, 0.205), 0.3)
		m.ring(&"iron", Vector3(sx * 0.4, -0.3, 0.27), Vector3.BACK, 0.12, 0.022, 12)
		m.box(&"iron", Vector3(0.2, 0.2, 0.05), Vector3(sx * 0.4, -0.3, 0.22), 0.2)
	m.box(&"stone", Vector3(6.0, 0.5, 0.56), Vector3(0, 1.25, 0), 0.5)
	m.box(&"stone_dark", Vector3(6.2, 0.16, 0.7), Vector3(0, 1.58, 0.0), 0.5)
	m.box(&"iron", Vector3(5.0, 0.12, 0.08), Vector3(0, 0.1, 0.27), 0.3)  # the great bar
	for sx in [-1, 1]:
		m.box(&"iron", Vector3(0.3, 0.32, 0.12), Vector3(sx * 2.3, 0.1, 0.25), 0.3)
	m.box(&"stone", Vector3(0.9, 0.9, 0.2), Vector3(0, 1.0, 0.33), 0.5, Vector2.ONE, {"+z": &"sigil_carved"})

## Hanging cage lantern shown by the idle-hint guidance (origin at the base).
static func _lantern(m: PropMesh) -> void:
	m.lathe(&"iron", PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.11, 0.03), Vector2(0.08, 0.05), Vector2(0, 0.05)]), 8)
	m.lathe(&"lantern_glow", PackedVector2Array([Vector2(0, 0.05), Vector2(0.07, 0.07), Vector2(0.085, 0.17), Vector2(0.06, 0.27), Vector2(0, 0.29)]), 8, true, 0.2, Vector2.ONE, 0.0, 1, [], 0.0, 1)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		m.tube(&"iron", Vector3(cos(a) * 0.1, 0.03, sin(a) * 0.1), Vector3(cos(a) * 0.085, 0.3, sin(a) * 0.085), 0.012, 0.012, 5)
	m.lathe(&"iron", PackedVector2Array([Vector2(0.13, 0.3), Vector2(0.115, 0.31), Vector2(0.06, 0.37), Vector2(0.02, 0.4), Vector2(0, 0.4)]), 8, false, 0.2)
	m.ring(&"iron", Vector3(0, 0.43, 0), Vector3.BACK, 0.05, 0.009, 10, 4)
