class_name Campfire
extends Node3D
## Camp fire: stone ring, crossed logs, glowing coal bed, layered flame
## particles (FlameFX), and a flickering OmniLight3D. Built at runtime.

@export var light_energy := 5.0
@export var light_range := 11.0
@export var shadows := false
var light: OmniLight3D
var flames: Node3D
var _t := 0.0
var _seed := 0.0
var _coals: MeshInstance3D
var _sway: Array[Node3D] = []

func _ready() -> void:
	add_to_group("runtime_built")
	_seed = randf() * 50.0
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.32, 0.31, 0.3)
	stone_mat.roughness = 1.0
	# stone ring: squashed low-poly spheres, varied size and tilt
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var a := TAU * float(i) / 9.0 + rng.randf_range(-0.12, 0.12)
		var st := MeshInstance3D.new()
		st.name = "Stone%d" % i
		var sm := SphereMesh.new()
		sm.radius = 0.17
		sm.height = 0.26
		sm.radial_segments = 7
		sm.rings = 4
		sm.material = stone_mat
		st.mesh = sm
		st.position = Vector3(cos(a) * 0.62, 0.07, sin(a) * 0.62)
		st.scale = Vector3(rng.randf_range(0.9, 1.35), rng.randf_range(0.8, 1.1), rng.randf_range(0.9, 1.3))
		st.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		add_child(st)
	# logs: five cylinders leaning inward, charred ends
	var wood := KitBuilder.tex_mat("wood", 0.9, Color(0.55, 0.42, 0.34))
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.3
		var lg := MeshInstance3D.new()
		lg.name = "Log%d" % i
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.08
		cm.height = 0.9
		cm.radial_segments = 7
		cm.rings = 1
		cm.material = wood
		lg.mesh = cm
		lg.position = Vector3(cos(a) * 0.2, 0.14, sin(a) * 0.2)
		lg.rotation = Vector3(0, -a, deg_to_rad(68))  # tipped toward the middle
		add_child(lg)
	# coal bed: glowing disc under the logs
	_coals = MeshInstance3D.new()
	_coals.name = "Coals"
	var dm := CylinderMesh.new()
	dm.top_radius = 0.42
	dm.bottom_radius = 0.46
	dm.height = 0.05
	dm.radial_segments = 12
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.15, 0.04, 0.02)
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.32, 0.06)
	cmat.emission_energy_multiplier = 1.6
	dm.material = cmat
	_coals.mesh = dm
	_coals.position = Vector3(0, 0.05, 0)
	add_child(_coals)
	# flames
	flames = FlameFX.build(1.3, true)
	flames.position = Vector3(0, 0.22, 0)
	add_child(flames)
	for c in flames.get_children():
		_sway.append(c)
	# light
	light = OmniLight3D.new()
	light.name = "Light"
	light.position = Vector3(0, 0.9, 0)
	light.light_color = Color(1.0, 0.55, 0.22)
	light.light_energy = light_energy
	light.omni_range = light_range
	light.omni_attenuation = 1.2
	light.shadow_enabled = shadows
	add_child(light)

func _process(delta: float) -> void:
	step(delta)

## Advances flicker + sway; separated so tests/screens can drive it.
func step(delta: float) -> void:
	_t += delta
	if light == null:
		return
	var f := FlameFX.flicker(_t, _seed)
	light.light_energy = light_energy * f
	light.light_color = FlameFX.flicker_color(_t, _seed)
	light.position = Vector3(0.05 * sin(_t * 3.1 + _seed), 0.9 + 0.08 * (f - 1.0), 0.05 * cos(_t * 2.6))
	var cm := _coals.mesh.material as StandardMaterial3D if _coals != null and _coals.mesh != null else null
	if cm != null:
		cm.emission_energy_multiplier = 1.3 + 0.9 * f
	# lateral turbulence: layers wobble so that world-space particles trail in S-curves
	var i := 0
	for n in _sway:
		var w := 0.09 if n.name != &"Smoke" else 0.05
		n.position.x = w * sin(_t * (4.0 + i) + _seed + i)
		n.position.z = w * cos(_t * (3.3 + i * 0.7) + _seed)
		i += 1
