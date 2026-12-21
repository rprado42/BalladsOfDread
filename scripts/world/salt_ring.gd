class_name SaltRing
extends StaticBody3D
## A circle of salt poured on the ground (Salt Ring item): minions will not cross it for SALT_TIME seconds.
## It is an invisible wall on physics layer WeaponRules.SALT_LAYER which only minions collide with (the player
## walks through). Minions already inside when it is poured are shoved out. Group "salt_rings".

var radius := WeaponRules.SALT_RADIUS
var time_left := WeaponRules.SALT_TIME
var _ring: MeshInstance3D

func _ready() -> void:
	add_to_group("salt_rings")
	collision_layer = WeaponRules.SALT_LAYER
	collision_mask = 0
	var n := 20
	var seg_len := TAU * radius / n * 1.15
	for i in n:
		var a := TAU * i / n
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.3, 1.6, seg_len)
		cs.shape = box
		cs.position = Vector3(cos(a) * radius, 0.8, sin(a) * radius)
		cs.rotation.y = -a
		add_child(cs)
	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	var t := TorusMesh.new()
	t.inner_radius = radius - 0.07
	t.outer_radius = radius + 0.07
	t.rings = 28
	t.ring_segments = 5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.93, 0.88)
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.55, 0.6, 0.7)
	m.emission_energy_multiplier = 0.35  # faint cold glow: it is blessed salt
	t.material = m
	_ring.mesh = t
	_ring.scale = Vector3(1, 0.35, 1)
	_ring.position.y = 0.03
	add_child(_ring)
	push_out_minions()
	AudioManager.play_sfx(&"craft", global_position, -6.0, &"SFX", 1.3)  # placeholder: pouring salt

## Minions caught inside the circle are thrown back out (the salt burns them).
func push_out_minions() -> void:
	for m in get_tree().get_nodes_in_group("minions"):
		if m is Minion and not m.dead and WeaponRules.in_zone(global_position, radius, m.global_position):
			m.shove(global_position, 7.0)
			m.scare(global_position, 1.2)

func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left < 1.5:
		_ring.scale.y = 0.35 * clampf(time_left / 1.5, 0.05, 1.0)
	if time_left <= 0.0:
		queue_free()
