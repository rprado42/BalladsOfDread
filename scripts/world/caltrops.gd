class_name Caltrops
extends Node3D
## Iron Nails scattered on the ground: each minion that crosses the patch takes NAILS_DAMAGE once and is slowed
## (NAILS_SLOW for NAILS_SLOW_TIME, renewed while it stands in the patch). Group "caltrops".

var radius := WeaponRules.NAILS_RADIUS
var time_left := WeaponRules.NAILS_TIME
var _hurt := {}  # minion instance id -> true

func _ready() -> void:
	add_to_group("caltrops")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 100.0) ^ int(global_position.z * 100.0)
	for k in 14:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var nail := PropLib.instance(&"iron_nails", "Nail%d" % k)
		if nail == null:
			nail = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.004
			cm.bottom_radius = 0.012
			cm.height = 0.12
			nail.mesh = cm
		nail.scale = Vector3.ONE * 0.5
		nail.position = Vector3(cos(a) * r, 0.02, sin(a) * r)
		nail.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		add_child(nail)

func _physics_process(delta: float) -> void:
	time_left -= delta
	cross_check()
	if time_left <= 0.0:
		queue_free()

## Hurts / slows minions inside the patch (exposed for tests).
func cross_check() -> void:
	if not is_inside_tree():
		return
	for m in get_tree().get_nodes_in_group("minions"):
		if not (m is Minion) or m.dead or not WeaponRules.in_zone(global_position, radius, m.global_position):
			continue
		m.slow(WeaponRules.NAILS_SLOW, WeaponRules.NAILS_SLOW_TIME)
		var id := m.get_instance_id()
		if not _hurt.has(id):
			_hurt[id] = true
			m.take_damage(WeaponRules.NAILS_DAMAGE, global_position, 0.0, 0.0)
