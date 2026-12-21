class_name CombatFx
extends RefCounted
## Small procedural effects of the v0.6-B combat: hit burst (no blood decals: a few dark flecks), dust puff.

static var _mat: StandardMaterial3D

static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.albedo_color = Color(1, 1, 1)
	return _mat

## One-shot burst of dark flecks at `pos`; frees itself.
static func hit_burst(owner_node: Node, pos: Vector3, color := Color(0.32, 0.05, 0.05), amount := 8) -> CPUParticles3D:
	if owner_node == null or not owner_node.is_inside_tree():
		return null
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.8
	p.gravity = Vector3(0, -9.0, 0)
	p.color = color
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 0.05)
	b.material = _material()
	p.mesh = b
	var host: Node = owner_node.get_parent() if owner_node.get_parent() != null else owner_node
	host.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	return p
