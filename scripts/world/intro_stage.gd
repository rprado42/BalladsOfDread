class_name IntroStage
extends Node3D
## 3D set for the opening: a clearing at night, the campfire, the wandering Bard beside it, strumming his lute.
## Everything is built at runtime. The camera makes a very slow push-in.

var fire: Campfire
var bard: BardModel
var cam: Camera3D
var _t := 0.0
const CAM_FROM := Vector3(0.2, 1.5, 5.4)
const CAM_TO := Vector3(0.6, 1.5, 4.5)
const LOOK_AT := Vector3(0.9, 0.85, 0.0)

func _ready() -> void:
	add_to_group("runtime_built")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.1, 0.13, 0.24)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.1)
	env.fog_density = 0.035
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	we.environment = env
	add_child(we)
	# cold moonlight from behind, for a rim on the Bard and the trees
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.5, 0.6, 0.95)
	moon.light_energy = 0.3
	moon.rotation_degrees = Vector3(-35, 160, 0)
	add_child(moon)
	# ground
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	pm.material = KitBuilder.tex_mat("dirt", 0.35, Color(0.55, 0.5, 0.45))
	ground.mesh = pm
	add_child(ground)
	# dark forest ring (conifer silhouettes)
	var tree_mat := StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.03, 0.05, 0.05)
	tree_mat.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 34:
		var a := rng.randf() * TAU
		var d := rng.randf_range(7.0, 20.0)
		var t := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = rng.randf_range(0.9, 1.6)
		cm.height = rng.randf_range(5.0, 9.0)
		cm.radial_segments = 6
		cm.rings = 1
		cm.material = tree_mat
		t.mesh = cm
		t.position = Vector3(cos(a) * d, cm.height * 0.5, -absf(sin(a)) * d - 3.0)
		add_child(t)
	# logs to sit on
	var wood := KitBuilder.tex_mat("wood", 0.9, Color(0.5, 0.4, 0.33))
	var seat := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.16
	sm.bottom_radius = 0.18
	sm.height = 1.6
	sm.radial_segments = 8
	sm.material = wood
	seat.mesh = sm
	seat.position = Vector3(-2.2, 0.18, 0.7)
	seat.rotation = Vector3(0.0, 0.5, deg_to_rad(90))
	add_child(seat)
	fire = Campfire.new()
	fire.shadows = false
	add_child(fire)
	bard = BardModel.new()
	bard.position = Vector3(1.9, 0.0, 0.2)
	bard.rotation.y = atan2(-1.0, 0.1)  # face the fire
	bard.strummed.connect(_on_strum)
	add_child(bard)
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.current = true
	cam.position = CAM_FROM
	add_child(cam)
	cam.look_at(LOOK_AT)

## Soft lute pluck on every stroke of the Bard (a chord on the first stroke of a phrase, single notes after).
func _on_strum(strength: float) -> void:
	if strength >= 1.0:
		AudioManager.play_sfx(&"lute_strum", null, -14.0)
	else:
		AudioManager.play_sfx(StringName("lute_pluck_%d" % (1 + bard.strum_count % 3)), null, -15.0)

func _process(delta: float) -> void:
	_t += delta
	var k := smoothstep(0.0, 1.0, clampf(_t / 90.0, 0.0, 1.0))
	if cam != null and cam.is_inside_tree():
		cam.position = CAM_FROM.lerp(CAM_TO, k) + Vector3(0.05 * sin(_t * 0.3), 0.02 * sin(_t * 0.5), 0)
		cam.look_at(LOOK_AT)
