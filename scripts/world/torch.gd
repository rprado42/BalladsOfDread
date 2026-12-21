class_name Torch
extends Node3D
## Wall/standing torch: wooden stick, emissive flame, flickering warm light, ember particles.
## Children are built at runtime (kept out of baked scenes).

@export var light_energy := 1.8
@export var light_range := 9.0
@export var embers := true
var _light: OmniLight3D
var _t := 0.0
var _seed := 0.0

func _ready() -> void:
	add_to_group("runtime_built")
	_seed = randf() * 100.0
	var stick := MeshInstance3D.new()
	stick.name = "Stick"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.07
	cm.height = 1.5
	cm.radial_segments = 6
	cm.rings = 1
	cm.material = KitBuilder.tex_mat("wood", 0.8, Color(0.6, 0.5, 0.45))
	stick.mesh = cm
	stick.position = Vector3(0, 0.75, 0)
	add_child(stick)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var fm := SphereMesh.new()
	fm.radius = 0.11
	fm.height = 0.3
	fm.radial_segments = 6
	fm.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.65, 0.2)
	fm.material = m
	flame.mesh = fm
	flame.position = Vector3(0, 1.62, 0)
	add_child(flame)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.position = Vector3(0, 1.8, 0)
	_light.light_color = Color(1.0, 0.62, 0.28)
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = false
	add_child(_light)
	if embers:
		add_child(_make_embers())

func _make_embers() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Embers"
	p.position = Vector3(0, 1.7, 0)
	p.amount = 10
	p.lifetime = 1.6
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 4, 2))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, 0.15, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.06
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.7, 0.2, 1))
	ramp.set_color(1, Color(0.8, 0.1, 0.0, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.vertex_color_use_as_albedo = true
	qm.albedo_color = Color(1, 0.75, 0.3)
	q.material = qm
	p.draw_pass_1 = q
	return p

func _process(delta: float) -> void:
	_t += delta
	if _light == null:
		return
	var f := 0.82 + 0.12 * sin(_t * 9.0 + _seed) + 0.08 * sin(_t * 23.0 + _seed * 1.7) + 0.05 * sin(_t * 41.0 + _seed * 0.3)
	_light.light_energy = light_energy * f
