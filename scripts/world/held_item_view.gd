class_name HeldItemView
extends CanvasLayer
## First-person held item. Rendered by its own camera in a small transparent SubViewport that is composited on top
## of the 3D scene (and under the retro PostFX layer), so the model never clips into walls. Idle sway, walking bob and
## per-style swing / throw / pour / bandage poses come from HeldPose. Items reuse the baked prop models
## (scripts/world/prop_models.gd); the forearm and the bandage roll are held_arm / held_bandage.

const RES_DIV := 2  # the viewmodel renders at half resolution (cheap, matches the pixelated look)
const REST := Vector3(0.24, -0.19, -0.62)

var vp: SubViewport
var cam: Camera3D
var rig: Node3D            # the hand + item, posed each frame
var grip: Node3D           # holds the item model
var light: DirectionalLight3D
var fill: OmniLight3D
var shown_id: StringName = &""
var _rect: TextureRect
var _t := 0.0
var _draw_t := 1.0
var _hand_parts: Array[Node3D] = []

func _init() -> void:
	layer = -2
	name = "HeldItemView"

func _ready() -> void:
	vp = SubViewport.new()
	vp.name = "Viewmodel"
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.size = Vector2i(640, 360)
	add_child(vp)
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.02
	cam.far = 5.0
	cam.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.42, 0.36)
	env.ambient_light_energy = 0.8
	cam.environment = env
	vp.add_child(cam)
	light = DirectionalLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.62)
	light.light_energy = 0.9
	light.rotation_degrees = Vector3(-35, -25, 0)
	vp.add_child(light)
	fill = OmniLight3D.new()  # the torch the player carries: warm, flickers with it
	fill.light_color = Color(1.0, 0.62, 0.3)
	fill.omni_range = 3.0
	fill.position = Vector3(-0.2, 0.2, 0.2)
	vp.add_child(fill)
	rig = Node3D.new()
	rig.name = "Rig"
	cam.add_child(rig)
	grip = Node3D.new()
	grip.name = "Grip"
	rig.add_child(grip)
	_build_hand()
	_rect = TextureRect.new()
	_rect.name = "Screen"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rect.texture = vp.get_texture()
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(host)
	host.add_child(_rect)
	visible = false

func _build_hand() -> void:
	var arm := PropLib.instance(&"held_arm", "Arm")
	if arm == null:
		return  # baked mesh missing (tools/build_props.gd): the item floats without a hand
	arm.rotation_degrees = Vector3(24, 14, 0)
	arm.position = Vector3(0.0, -0.01, 0.0)
	arm.scale = Vector3.ONE * 0.9
	rig.add_child(arm)
	_hand_parts = [arm]

## Which item to show ("" = hands free: the view hides itself and stops rendering).
func set_item(id: StringName) -> void:
	if id == shown_id:
		return
	shown_id = id
	for c in grip.get_children():
		c.queue_free()
	if id == &"":
		visible = false
		if vp != null:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var model := make_model(id)
	grip.add_child(model)
	visible = true
	_draw_t = 0.0
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

## The model of `id` laid out around the grip point (origin = the fist), pointing away from the camera (-Z).
static func make_model(id: StringName) -> Node3D:
	var root := Node3D.new()
	root.name = "Item_" + str(id)
	var mi: MeshInstance3D = null
	if id == &"bandage":
		mi = PropLib.instance(&"held_bandage")
		if mi != null:
			mi.position = Vector3(0.0, 0.0, -0.06)
			mi.scale = Vector3.ONE * 0.85
			root.add_child(mi)
		return root
	mi = PropLib.instance(id)
	if mi == null:
		return root  # baked mesh missing: shows nothing rather than a placeholder box
	var holder := Node3D.new()
	root.add_child(holder)
	holder.add_child(mi)
	match id:
		&"silver_stake":  # the model is drawn diagonally for its icon: stand it up, grip at the cloth wrap
			mi.rotation_degrees = Vector3(0, 0, 62)
			mi.position = Vector3(0.0, -0.2, 0.0)
			holder.rotation_degrees = Vector3(-72, 0, 0)
			holder.scale = Vector3.ONE * 1.0
		&"fire_flask":
			mi.position = Vector3(0.0, -0.14, 0.0)
			holder.rotation_degrees = Vector3(-18, 0, 0)
			holder.scale = Vector3.ONE * 0.7
		&"salt_ring":  # a flat burlap pouch of salt: held up in front of the chest
			mi.position = Vector3(0.0, -0.01, 0.0)
			holder.rotation_degrees = Vector3(-60, 0, 0)
			holder.scale = Vector3.ONE * 0.5
		&"iron_nails":
			mi.position = Vector3(0.0, -0.1, 0.0)
			holder.rotation_degrees = Vector3(-35, 0, 0)
			holder.scale = Vector3.ONE * 1.05
	return root

## Advances the pose. `style/phase/progress` from the combat state; `speed` 0..1; `torch` = light energy of the player.
func update(delta: float, style: StringName, phase: StringName, progress: float, speed: float, torch := 1.2) -> void:
	if shown_id == &"" or vp == null:
		return
	_t += delta
	_draw_t += delta
	var sz := Vector2i(get_viewport().get_visible_rect().size / RES_DIV) if get_viewport() != null else Vector2i(640, 360)
	if sz.x > 0 and sz.y > 0 and vp.size != sz:
		vp.size = sz
	var o := HeldPose.pose(style, phase, progress, _t, speed)
	rig.position = REST + o.pos + HeldPose.draw_offset(_draw_t)
	rig.rotation_degrees = o.rot
	fill.light_energy = clampf(torch * 0.6, 0.2, 1.6)
