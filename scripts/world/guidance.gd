class_name Guidance
extends Node3D
## Soft guidance: a faint flickering lantern placed at the anchor of the
## current objective. Anchors are Marker3D children named after objective ids.
## No UI, no minimap; it only shows after the player has idled for a while.

var light: OmniLight3D
var lantern: MeshInstance3D
var target: StringName = &""
var _t := 0.0

func _ready() -> void:
	light = OmniLight3D.new()
	light.name = "Glow"
	light.light_color = Color(1.0, 0.7, 0.35)
	light.omni_range = 5.0
	light.light_energy = 0.0
	add_child(light)
	lantern = MeshInstance3D.new()
	lantern.name = "Lantern"
	var m := BoxMesh.new()
	m.size = Vector3(0.18, 0.28, 0.18)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.75, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.2)
	m.material = mat
	lantern.mesh = m
	add_child(lantern)
	lantern.visible = false
	set_process(false)

func anchor_for(objective: StringName) -> Node3D:
	return get_node_or_null("Anchors/" + str(objective)) as Node3D

## Shows the cue at the objective's anchor; returns false when it has none.
func show_for(objective: StringName) -> bool:
	var a := anchor_for(objective)
	if a == null:
		hide_cue()
		return false
	target = objective
	global_position = a.global_position + Vector3(0, 1.0, 0)
	lantern.visible = true
	set_process(true)
	return true

func hide_cue() -> void:
	target = &""
	if lantern != null:
		lantern.visible = false
	if light != null:
		light.light_energy = 0.0
	set_process(false)

func is_showing() -> bool:
	return target != &""

func _process(delta: float) -> void:
	_t += delta
	light.light_energy = 0.5 + 0.25 * sin(_t * 9.0) + 0.15 * sin(_t * 21.3)
