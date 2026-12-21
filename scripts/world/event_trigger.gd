class_name EventTrigger
extends Area3D
## Fires `triggered(event)` once when the player walks in (e.g. the blood trail).

signal triggered(event: StringName)

@export var event: StringName = &""
var fired := false

func _ready() -> void:
	add_to_group("event_trigger")
	body_entered.connect(_on_body)

func _on_body(b: Node) -> void:
	if b is Player:
		fire()

func fire() -> void:
	if fired:
		return
	fired = true
	triggered.emit(event)
