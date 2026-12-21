class_name DustMotes
extends GPUParticles3D
## Slow floating dust / pollen specks filling a box. Built at runtime.

@export var extents := Vector3(10, 2, 10)
@export var speck_amount := 60
@export var speck_color := Color(0.8, 0.8, 0.7, 0.35)

func _ready() -> void:
	add_to_group("runtime_built")
	amount = speck_amount
	lifetime = 9.0
	preprocess = 9.0
	local_coords = false
	visibility_aabb = AABB(-extents, extents * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.2, 0.05, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.15
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.3
	process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = speck_color
	q.material = m
	draw_pass_1 = q
