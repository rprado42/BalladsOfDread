class_name InteractionSensor
extends Node
## Child of the Player. Every physics frame it picks the interactable the player is close to and looking at
## (InteractFocus: distance + view angle, plus a line-of-sight ray), exposes it as `target`, and puts a subtle
## pulsing glow (material_overlay) on the focused object. Pickups additionally carry a faint always-on glint so they
## stay findable in the dark.

signal focus_changed(target: Node)

const GROUP := &"interactable"

var target: Node = null
var forced_target: Node = null  # set while the player is hidden: the exit prompt must stay on the hiding spot
var _player: Node3D
var _camera: Camera3D
var _glow_nodes: Array[MeshInstance3D] = []
var _t := 0.0
static var _focus_mat: StandardMaterial3D
static var _glint_mat: StandardMaterial3D

static func focus_material() -> StandardMaterial3D:
	if _focus_mat == null:
		_focus_mat = _glow_material(0.012)
	return _focus_mat

static func glint_material() -> StandardMaterial3D:
	if _glint_mat == null:
		_glint_mat = _glow_material(0.0)
		_glint_mat.grow = false
	return _glint_mat

static func _glow_material(grow_amount: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.72, 0.34, 0.25)
	m.no_depth_test = false
	m.grow = grow_amount > 0.0
	m.grow_amount = grow_amount
	return m

func _ready() -> void:
	_player = get_parent() as Node3D
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _physics_process(_delta: float) -> void:
	if _player == null or not _player.is_inside_tree():
		return
	if _camera == null:
		_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
		if _camera == null:
			return
	set_target(forced_target if forced_target != null and is_instance_valid(forced_target) else _find_target())

func _process(delta: float) -> void:
	_t += delta
	# one shared material: pulse it (focus glow) and a softer glint for idle pickups
	focus_material().albedo_color.a = 0.20 + 0.10 * sin(_t * 5.0)
	glint_material().albedo_color.a = 0.15 + 0.08 * sin(_t * 2.2)

func set_target(t: Node) -> void:
	if t == target:
		return
	_apply_glow(false)
	target = t
	_apply_glow(true)
	focus_changed.emit(target)

func _apply_glow(on: bool) -> void:
	if not on:
		for mi in _glow_nodes:
			if is_instance_valid(mi):
				mi.material_overlay = glint_material() if mi.get_meta("glint", false) else null
		_glow_nodes.clear()
		return
	if target == null:
		return
	for mi in _meshes_of(target):
		mi.material_overlay = focus_material()
		_glow_nodes.append(mi)

static func _meshes_of(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		elif c is Node3D and not c is StaticBody3D and not c.is_in_group("runtime_built"):
			out.append_array(_meshes_of(c))
	return out

## Faint idle glint for things worth picking up (called by Pickup._ready).
static func add_glint(n: Node) -> void:
	for mi in _meshes_of(n):
		mi.set_meta("glint", true)
		mi.material_overlay = glint_material()

func _find_target() -> Node:
	var eye := _camera.global_position
	var fwd := -_camera.global_transform.basis.z
	var cands: Array = []
	for n in get_tree().get_nodes_in_group(GROUP):
		var nd := n as Node3D
		if nd == null or not nd.is_inside_tree() or not nd.is_visible_in_tree():
			continue
		if not InteractInfo.is_active(nd):
			continue
		var cs := _shape_of(nd)
		var pt: Vector3
		if cs != null and cs.shape is BoxShape3D and not cs.disabled:
			pt = InteractFocus.nearest_point(eye, cs.global_transform, (cs.shape as BoxShape3D).size * 0.5)
		else:
			pt = nd.global_position
		cands.append({"node": nd, "pos": pt})
	var order := InteractFocus.rank(eye, fwd, cands)
	if order.is_empty():
		return null
	var space := _player.get_world_3d().direct_space_state
	for i in order:
		var c: Dictionary = cands[i]
		var q := PhysicsRayQueryParameters3D.create(eye, eye + (c.pos - eye) * 1.03 + (c.pos - eye).normalized() * 0.05)
		q.exclude = [(_player as CollisionObject3D).get_rid()] if _player is CollisionObject3D else []
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider == c.node or (hit.collider as Node).is_ancestor_of(c.node) or (c.node as Node).is_ancestor_of(hit.collider):
			return c.node
	return null

static func _shape_of(n: Node) -> CollisionShape3D:
	for c in n.get_children():
		if c is CollisionShape3D:
			return c
	return null
