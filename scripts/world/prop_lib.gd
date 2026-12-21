class_name PropLib
extends RefCounted
## Runtime access to the baked prop meshes (assets/models/props/<id>.res, made by tools/build_props.gd).

const DIR := "res://assets/models/props/"
const ICON_DIR := "res://assets/ui/icons/"

static var _cache: Dictionary = {}

static func mesh(id: StringName) -> ArrayMesh:
	if not _cache.has(id):
		var path := DIR + str(id) + ".res"
		_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _cache[id]

static func icon_path(id: StringName) -> String:
	return ICON_DIR + "icon_%s.png" % id

## A MeshInstance3D showing the prop, or null if the baked mesh is missing.
static func instance(id: StringName, nm := "Model") -> MeshInstance3D:
	var m := mesh(id)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = m
	return mi

## Box that fits the mesh (centre, size), padded and with a minimum edge so thin props stay clickable.
static func fit_box(id: StringName, pad := 0.1, min_edge := 0.3) -> AABB:
	var m := mesh(id)
	if m == null:
		return AABB(Vector3(0, 0.2, 0), Vector3(0.4, 0.4, 0.4))
	var bb := m.get_aabb()
	var size := Vector3(maxf(bb.size.x + pad, min_edge), maxf(bb.size.y + pad, min_edge), maxf(bb.size.z + pad, min_edge))
	var c := bb.get_center()
	return AABB(c - size * 0.5, size)
