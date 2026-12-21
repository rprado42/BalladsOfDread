class_name FlameFX
extends RefCounted
## Procedural fire look shared by the campfire and the torches: soft flame
## texture, layered additive billboard CPUParticles3D, embers, sparks, smoke.
## No external art: textures are generated at runtime.

static var _flame_tex: ImageTexture
static var _dot_tex: ImageTexture

## Soft teardrop flame (white, alpha shaped); colour comes from each layer's ramp.
static func flame_texture() -> ImageTexture:
	if _flame_tex != null:
		return _flame_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		var v := float(y) / float(n - 1)  # 0 = tip, 1 = base
		# half-width profile: pointed tip, bulbous low belly, rounded base
		var w := pow(sin(clampf(v, 0.0, 1.0) * PI * 0.5), 0.85)
		if v > 0.7:  # rounded base
			w *= sqrt(maxf(1.0 - pow((v - 0.7) / 0.3, 2.0), 0.0))
		w = maxf(w * 0.92, 0.0001)
		for x in n:
			var u := (float(x) / float(n - 1)) * 2.0 - 1.0
			var d := absf(u) / w
			var a := clampf(1.0 - d * d, 0.0, 1.0)
			a = pow(a, 1.35)
			a *= clampf(v * 4.0, 0.0, 1.0)  # fade the very tip
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_flame_tex = ImageTexture.create_from_image(img)
	return _flame_tex

## Soft round dot (embers, sparks, smoke puffs).
static func dot_texture() -> ImageTexture:
	if _dot_tex != null:
		return _dot_tex
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.6)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex

static func _material(tex: Texture2D, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.disable_receive_shadows = true
	m.no_depth_test = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _ramp(cols: Array, offs: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	return g

static func _curve(pts: Array) -> Curve:
	var c := Curve.new()
	for p in pts:
		c.add_point(p)
	return c

static func _layer(nm: String, tex: Texture2D, additive: bool, size: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = nm
	p.local_coords = false
	p.emitting = true
	p.one_shot = false
	p.explosiveness = 0.0
	p.randomness = 0.6
	p.fixed_fps = 0
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var q := QuadMesh.new()
	q.size = size
	q.material = _material(tex, additive)
	p.mesh = q
	p.direction = Vector3(0, 1, 0)
	return p

## Builds the flame stack. `s` scales everything (1.0 = campfire, ~0.3 = torch).
## Returns a Node3D "Flames"; layers are children (Outer, Mid, Core, Tongues, Embers, Sparks, Smoke).
static func build(s: float, with_smoke := true, quality := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Flames"
	var ft := flame_texture()
	var dt := dot_texture()
	# --- Outer body: deep red-orange, wide and slow
	var outer := _layer("Outer", ft, true, Vector2(0.9, 1.2) * s)
	outer.amount = maxi(int(14 * quality), 5)
	outer.lifetime = 0.95
	outer.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	outer.emission_sphere_radius = 0.22 * s
	outer.spread = 14.0
	outer.initial_velocity_min = 0.35 * s
	outer.initial_velocity_max = 0.8 * s
	outer.gravity = Vector3(0, 0.4 * s, 0)
	outer.angle_min = -10.0
	outer.angle_max = 10.0
	outer.scale_amount_min = 0.75
	outer.scale_amount_max = 1.2
	outer.scale_amount_curve = _curve([Vector2(0, 0.55), Vector2(0.25, 1.0), Vector2(1, 0.15)])
	outer.color_ramp = _ramp([Color(1.0, 0.45, 0.1, 0.0), Color(0.95, 0.3, 0.05, 0.75), Color(0.7, 0.12, 0.02, 0.35), Color(0.2, 0.03, 0.0, 0.0)], [0.0, 0.18, 0.65, 1.0])
	root.add_child(outer)
	# --- Mid: orange to yellow
	var mid := _layer("Mid", ft, true, Vector2(0.62, 0.95) * s)
	mid.amount = maxi(int(12 * quality), 4)
	mid.lifetime = 0.75
	mid.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mid.emission_sphere_radius = 0.14 * s
	mid.spread = 10.0
	mid.initial_velocity_min = 0.45 * s
	mid.initial_velocity_max = 0.95 * s
	mid.gravity = Vector3(0, 0.55 * s, 0)
	mid.angle_min = -8.0
	mid.angle_max = 8.0
	mid.scale_amount_curve = _curve([Vector2(0, 0.6), Vector2(0.3, 1.0), Vector2(1, 0.1)])
	mid.color_ramp = _ramp([Color(1.0, 0.7, 0.15, 0.0), Color(1.0, 0.62, 0.12, 0.85), Color(1.0, 0.38, 0.05, 0.4), Color(0.6, 0.1, 0.0, 0.0)], [0.0, 0.15, 0.6, 1.0])
	root.add_child(mid)
	# --- Core: small white-yellow heart
	var core := _layer("Core", ft, true, Vector2(0.34, 0.55) * s)
	core.amount = maxi(int(8 * quality), 3)
	core.lifetime = 0.5
	core.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	core.emission_sphere_radius = 0.08 * s
	core.spread = 6.0
	core.initial_velocity_min = 0.3 * s
	core.initial_velocity_max = 0.6 * s
	core.gravity = Vector3(0, 0.5 * s, 0)
	core.scale_amount_curve = _curve([Vector2(0, 0.8), Vector2(0.2, 1.0), Vector2(1, 0.05)])
	core.color_ramp = _ramp([Color(1.0, 1.0, 0.8, 0.0), Color(1.0, 0.95, 0.6, 0.9), Color(1.0, 0.75, 0.25, 0.4), Color(1.0, 0.4, 0.05, 0.0)], [0.0, 0.2, 0.6, 1.0])
	root.add_child(core)
	# --- Tongues: thin licks that dart upward
	var tongue := _layer("Tongues", ft, true, Vector2(0.22, 0.9) * s)
	tongue.amount = maxi(int(7 * quality), 3)
	tongue.lifetime = 0.6
	tongue.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	tongue.emission_sphere_radius = 0.2 * s
	tongue.spread = 22.0
	tongue.initial_velocity_min = 0.8 * s
	tongue.initial_velocity_max = 1.5 * s
	tongue.gravity = Vector3(0, 0.3 * s, 0)
	tongue.angle_min = -15.0
	tongue.angle_max = 15.0
	tongue.scale_amount_min = 0.7
	tongue.scale_amount_max = 1.3
	tongue.scale_amount_curve = _curve([Vector2(0, 0.7), Vector2(0.3, 1.0), Vector2(1, 0.0)])
	tongue.color_ramp = _ramp([Color(1.0, 0.6, 0.1, 0.0), Color(1.0, 0.5, 0.1, 0.7), Color(0.9, 0.2, 0.02, 0.0)], [0.0, 0.2, 1.0])
	root.add_child(tongue)
	# --- Embers: slow glowing specks that drift up and away
	var emb := _layer("Embers", dt, true, Vector2(0.05, 0.05) * maxf(s, 0.5))
	emb.amount = maxi(int(18 * quality), 5)
	emb.lifetime = 2.6
	emb.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emb.emission_sphere_radius = 0.2 * s
	emb.spread = 40.0
	emb.initial_velocity_min = 0.6 * s
	emb.initial_velocity_max = 1.4 * s
	emb.gravity = Vector3(0.1, 0.35 * s, 0.05)
	emb.damping_min = 0.1
	emb.damping_max = 0.4
	emb.scale_amount_min = 0.5
	emb.scale_amount_max = 1.4
	emb.color_ramp = _ramp([Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.5, 0.1, 0.95), Color(0.8, 0.15, 0.02, 0.0)], [0.0, 0.5, 1.0])
	root.add_child(emb)
	# --- Sparks: tiny, fast, short-lived white-hot flecks
	var sp := _layer("Sparks", dt, true, Vector2(0.025, 0.025) * maxf(s, 0.5))
	sp.amount = maxi(int(8 * quality), 3)
	sp.lifetime = 1.0
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.15 * s
	sp.spread = 55.0
	sp.initial_velocity_min = 1.4 * s
	sp.initial_velocity_max = 2.8 * s
	sp.gravity = Vector3(0, -1.2 * s, 0)
	sp.color_ramp = _ramp([Color(1.0, 1.0, 0.8, 1.0), Color(1.0, 0.7, 0.2, 1.0), Color(1.0, 0.3, 0.05, 0.0)], [0.0, 0.4, 1.0])
	root.add_child(sp)
	# --- Smoke: dim grey puffs high above the fire (normal blend)
	if with_smoke:
		var sm := _layer("Smoke", dt, false, Vector2(0.9, 0.9) * s)
		sm.amount = maxi(int(9 * quality), 4)
		sm.lifetime = 4.0
		sm.position = Vector3(0, 0.9 * s, 0)
		sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sm.emission_sphere_radius = 0.2 * s
		sm.spread = 12.0
		sm.initial_velocity_min = 0.5 * s
		sm.initial_velocity_max = 0.9 * s
		sm.gravity = Vector3(0.12, 0.1, 0.05)
		sm.angle_min = 0.0
		sm.angle_max = 360.0
		sm.scale_amount_curve = _curve([Vector2(0, 0.4), Vector2(1, 2.4)])
		sm.color_ramp = _ramp([Color(0.25, 0.22, 0.2, 0.0), Color(0.22, 0.2, 0.19, 0.28), Color(0.1, 0.1, 0.11, 0.0)], [0.0, 0.25, 1.0])
		root.add_child(sm)
	return root

## Flicker factor around 1.0 for a light: layered sines plus noise-like jumps. Deterministic in (t, seed).
static func flicker(t: float, seed_v := 0.0) -> float:
	var f := 1.0
	f += 0.10 * sin(t * 7.3 + seed_v)
	f += 0.07 * sin(t * 13.1 + seed_v * 1.7)
	f += 0.05 * sin(t * 29.0 + seed_v * 0.3)
	# hash-based "gust" that changes ~12 times a second
	var k := floorf(t * 12.0)
	var h := fposmod(sin(k * 12.9898 + seed_v * 78.233) * 43758.5453, 1.0)
	f += (h - 0.5) * 0.16
	return clampf(f, 0.55, 1.4)

## Warm colour that drifts between deep orange and amber with the same flicker.
static func flicker_color(t: float, seed_v := 0.0) -> Color:
	var k := 0.5 + 0.5 * sin(t * 5.1 + seed_v * 2.0) * sin(t * 2.3 + seed_v)
	return Color(1.0, 0.5, 0.2).lerp(Color(1.0, 0.68, 0.3), k)
