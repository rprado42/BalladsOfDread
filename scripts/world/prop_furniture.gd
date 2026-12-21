class_name PropFurniture
extends RefCounted
## v0.6 house interiors: table, bed, chest, shelf, cupboard, stool, crate, barrel-with-lid. Procedural low-poly props
## built with PropMesh like every other prop (PropModels.build routes the furn_* ids here; tools/build_props.gd bakes them).
## Models stand on y = 0 and face +Z (the front / open side).

const IDS: Array[StringName] = [&"furn_table", &"furn_bed", &"furn_chest", &"furn_shelf", &"furn_cupboard", &"furn_stool", &"furn_crate"]

static func build(id: StringName, m: PropMesh) -> void:
	match id:
		&"furn_table": _table(m)
		&"furn_bed": _bed(m)
		&"furn_chest": _chest(m)
		&"furn_shelf": _shelf(m)
		&"furn_cupboard": _cupboard(m)
		&"furn_stool": _stool(m)
		&"furn_crate": _crate(m)
		_: push_error("unknown furniture " + str(id))

static func _table(m: PropMesh) -> void:
	m.box(&"wood", Vector3(1.4, 0.07, 0.8), Vector3(0, 0.745, 0), 0.5)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			m.box(&"wood_dark", Vector3(0.08, 0.71, 0.08), Vector3(sx * 0.62, 0.355, sz * 0.32), 0.4)
	m.box(&"wood_dark", Vector3(1.2, 0.09, 0.04), Vector3(0, 0.66, 0.34), 0.4)
	m.box(&"wood_dark", Vector3(1.2, 0.09, 0.04), Vector3(0, 0.66, -0.34), 0.4)
	m.box(&"cloth_stained", Vector3(0.9, 0.01, 0.3), Vector3(0.05, 0.785, 0.0), 0.4)  # a runner
	m.at(Vector3(-0.38, 0.78, 0.1))  # clay bowl
	m.lathe(&"wood_dark", PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.11, 0.06), Vector2(0.115, 0.075), Vector2(0.1, 0.07), Vector2(0, 0.04)]), 10)
	m.pop()
	m.at(Vector3(0.42, 0.78, -0.1))  # candle stub on an iron dish
	m.lathe(&"iron", PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.06, 0.012), Vector2(0.02, 0.03), Vector2(0, 0.03)]), 8)
	m.tube(&"wax", Vector3(0, 0.03, 0), Vector3(0, 0.15, 0), 0.02, 0.018, 6)
	m.pop()

static func _bed(m: PropMesh) -> void:
	for sx in [-1, 1]:
		m.box(&"wood_dark", Vector3(0.08, 0.3, 2.0), Vector3(sx * 0.5, 0.31, 0), 0.4)
		for sz in [-1, 1]:
			m.box(&"wood", Vector3(0.1, 0.42, 0.1), Vector3(sx * 0.5, 0.21, sz * 0.95), 0.4)
	m.box(&"wood", Vector3(1.1, 0.75, 0.07), Vector3(0, 0.52, -0.99), 0.5)  # headboard
	m.box(&"wood", Vector3(1.1, 0.34, 0.06), Vector3(0, 0.37, 0.99), 0.5)  # footboard
	m.box(&"burlap", Vector3(0.92, 0.16, 1.9), Vector3(0, 0.44, 0), 0.4)  # straw mattress
	m.box(&"cloth_blue", Vector3(0.96, 0.06, 1.15), Vector3(0, 0.55, 0.35), 0.4)  # blanket
	m.box(&"cloth_stained", Vector3(0.5, 0.1, 0.3), Vector3(0, 0.59, -0.72), 0.3)  # pillow

static func _chest(m: PropMesh) -> void:
	m.box(&"wood", Vector3(0.9, 0.34, 0.5), Vector3(0, 0.17, 0), 0.4)
	m.box(&"wood_dark", Vector3(0.94, 0.12, 0.54), Vector3(0, 0.4, 0), 0.4, Vector2(0.92, 0.84))  # lid, tapering a little
	for sx in [-1, 1]:
		m.box(&"iron", Vector3(0.06, 0.5, 0.56), Vector3(sx * 0.3, 0.25, 0), 0.3)
	m.box(&"iron", Vector3(0.1, 0.14, 0.03), Vector3(0, 0.34, 0.27), 0.2)  # lock plate
	for sx in [-1, 1]:
		m.box(&"wood_dark", Vector3(0.09, 0.05, 0.09), Vector3(sx * 0.38, 0.025, 0.18), 0.2)  # feet
		m.box(&"wood_dark", Vector3(0.09, 0.05, 0.09), Vector3(sx * 0.38, 0.025, -0.18), 0.2)
		m.box(&"iron", Vector3(0.05, 0.05, 0.05), Vector3(sx * 0.18, 0.47, 0.0), 0.1)  # hinge knuckles
	m.box(&"wood", Vector3(0.7, 0.02, 0.12), Vector3(0, 0.466, 0.12), 0.3)  # lid planks
	m.box(&"wood", Vector3(0.7, 0.02, 0.12), Vector3(0, 0.466, -0.12), 0.3)

static func _shelf(m: PropMesh) -> void:
	for sx in [-1, 1]:
		m.box(&"wood", Vector3(0.05, 1.9, 0.38), Vector3(sx * 0.575, 0.95, 0), 0.4)
	m.box(&"wood_dark", Vector3(1.2, 1.9, 0.03), Vector3(0, 0.95, -0.175), 0.4)
	for y in [0.28, 0.8, 1.3, 1.88]:
		m.box(&"wood", Vector3(1.1, 0.04, 0.36), Vector3(0, y, 0.0), 0.4)
	for k in 3:  # clay jars
		m.at(Vector3(-0.35 + k * 0.17, 0.82, 0.02))
		m.lathe(&"wood_dark", PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.08, 0.1), Vector2(0.05, 0.19), Vector2(0.04, 0.22), Vector2(0, 0.22)]), 8)
		m.pop()
	for k in 4:  # books
		m.box(&"leather", Vector3(0.05, 0.22, 0.16), Vector3(0.12 + k * 0.06, 1.43, 0.02), 0.2)
	m.box(&"burlap", Vector3(0.4, 0.2, 0.26), Vector3(-0.3, 0.4, 0.0), 0.3)  # grain sack
	m.box(&"cloth_dark", Vector3(0.5, 0.1, 0.3), Vector3(0.2, 0.34, 0.0), 0.3)  # folded cloth
	m.tube(&"glass_amber", Vector3(0.1, 1.32, 0.04), Vector3(0.1, 1.46, 0.04), 0.05, 0.05, 8)

static func _cupboard(m: PropMesh) -> void:
	m.box(&"wood_dark", Vector3(1.0, 1.8, 0.5), Vector3(0, 0.9, 0), 0.5)
	m.box(&"wood", Vector3(0.46, 1.6, 0.03), Vector3(-0.24, 0.9, 0.26), 0.4)
	m.box(&"wood", Vector3(0.46, 1.6, 0.03), Vector3(0.24, 0.9, 0.26), 0.4)
	m.box(&"wood_dark", Vector3(1.08, 0.08, 0.56), Vector3(0, 1.84, 0), 0.4)
	m.box(&"iron", Vector3(0.03, 0.18, 0.03), Vector3(-0.05, 0.9, 0.29), 0.1)
	m.box(&"iron", Vector3(0.03, 0.18, 0.03), Vector3(0.05, 0.9, 0.29), 0.1)

static func _stool(m: PropMesh) -> void:
	m.lathe(&"wood", PackedVector2Array([Vector2(0, 0.42), Vector2(0.19, 0.42), Vector2(0.2, 0.46), Vector2(0.18, 0.48), Vector2(0, 0.48)]), 10)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		m.tube(&"wood_dark", Vector3(cos(a) * 0.16, 0.0, sin(a) * 0.16), Vector3(cos(a) * 0.12, 0.43, sin(a) * 0.12), 0.03, 0.025, 6)

static func _crate(m: PropMesh) -> void:
	m.box(&"wood", Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0), 0.4)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			m.box(&"wood_dark", Vector3(0.09, 0.84, 0.09), Vector3(sx * 0.36, 0.42, sz * 0.36), 0.3)
	m.box(&"wood_dark", Vector3(0.84, 0.08, 0.84), Vector3(0, 0.8, 0), 0.4)
	m.box(&"iron", Vector3(0.16, 0.05, 0.05), Vector3(0, 0.6, 0.41), 0.2)
