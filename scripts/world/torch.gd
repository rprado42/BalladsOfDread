class_name Torch
extends Node3D
## Standing torch: wooden pole planted in stones, layered particle flame (FlameFX), flickering warm light, ember particles.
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
	var stand := PropLib.instance(&"torch_stand", "Stand")  # pole, iron rings, wrapped head, packed stones
	stand.rotation_degrees.y = _seed * 37.0
	add_child(stand)
	var flame := FlameFX.build(0.42, false, 0.6)  # layered billboard flame, no smoke
	flame.name = "Flame"
	flame.position = Vector3(0, 1.52, 0)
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

func _process(delta: float) -> void:
	_t += delta
	if _light == null:
		return
	_light.light_energy = light_energy * 0.85 * FlameFX.flicker(_t, _seed)
	_light.light_color = FlameFX.flicker_color(_t, _seed)
