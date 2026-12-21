class_name Pickup
extends StaticBody3D
## Collectable: a crafting material (item) and/or a clue marker (clue).

const MIN_SPAN := 0.65  # v0.5: small models (nails, candlestick, flask) were nearly invisible on the floor: bring the longest side up to this
const MAX_SCALE := 1.8

@export var item: StringName = &""
@export var clue: StringName = &""
var collected := false

func _ready() -> void:
	add_to_group("pickup")
	add_to_group("interactable")
	_enlarge_small_model()
	InteractionSensor.add_glint(self)

func _enlarge_small_model() -> void:
	var mi := get_node_or_null("Model") as MeshInstance3D
	var cs := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if mi == null or mi.mesh == null or cs == null or not cs.shape is BoxShape3D:
		return
	var sz := mi.mesh.get_aabb().size
	var span := maxf(sz.x, maxf(sz.y, sz.z))
	if span <= 0.01 or span >= MIN_SPAN:
		return
	var s := minf(MIN_SPAN / span, MAX_SCALE)
	mi.scale = Vector3.ONE * s
	var box := (cs.shape as BoxShape3D).duplicate() as BoxShape3D
	box.size *= s
	cs.shape = box
	cs.position *= s
