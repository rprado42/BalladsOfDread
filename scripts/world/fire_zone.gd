class_name FireZone
extends Node3D
## Burning ground left by a Fire Flask: for FIRE_ZONE_TIME seconds any minion standing in it catches fire
## (damage over time, Minion.ignite) and runs away from it (Minion.scare). Group "fire_zones".

var radius := WeaponRules.FIRE_ZONE_RADIUS
var time_left := WeaponRules.FIRE_ZONE_TIME
var light: OmniLight3D
var _t := 0.0

func _ready() -> void:
	add_to_group("fire_zones")
	var scorch := MeshInstance3D.new()
	scorch.name = "Scorch"
	var d := CylinderMesh.new()
	d.top_radius = radius * 0.95
	d.bottom_radius = radius * 0.95
	d.height = 0.01
	d.radial_segments = 20
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.03, 0.02, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	d.material = m
	scorch.mesh = d
	scorch.position.y = 0.012
	add_child(scorch)
	var main := FlameFX.build(0.8, false, 0.7)
	add_child(main)
	for k in 6:
		var a := TAU * k / 6.0
		var f := FlameFX.build(0.45, false, 0.5)
		f.position = Vector3(cos(a), 0.0, sin(a)) * radius * 0.7
		add_child(f)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.omni_range = 8.0
	light.position.y = 0.8
	add_child(light)
	AudioManager.play_sfx(&"torch_ignite", global_position, -2.0)

func _physics_process(delta: float) -> void:
	_t += delta
	time_left -= delta
	light.light_energy = clampf(time_left, 0.0, 1.0) * (2.4 + 0.4 * sin(_t * 17.0))
	burn_minions()
	if time_left <= 0.0:
		queue_free()

## Sets every minion inside the zone alight and scares it (exposed for tests).
func burn_minions() -> void:
	if not is_inside_tree():
		return
	for m in get_tree().get_nodes_in_group("minions"):
		if m is Minion and not m.dead and WeaponRules.in_zone(global_position, radius, m.global_position):
			m.ignite()
			m.scare(global_position)
