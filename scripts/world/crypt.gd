class_name Crypt
extends Node3D
## Timed trap in the crypt: lure -> activate -> close. Pure state machine
## (advance(delta) drives timers) so it is testable without physics.

signal narrator_hint(key: StringName)
signal trap_won
signal leave_requested

const LURE_WINDOW := 20.0
const ACTIVATE_WINDOW := 4.0
const CLOSE_WINDOW := 3.0

var stage: StringName = &"idle"  # idle, lure, activate, close, won
var items: Array[Dictionary] = []
var _timer := 0.0
var _second_chance_used := false

## The player may always walk back to the village (no softlock).
func can_leave() -> bool:
	return stage != &"won"

func begin_attempt(p_items: Array[Dictionary]) -> void:
	if stage != &"idle":
		return
	items = p_items
	match TrapSequence.resolve(p_items):
		&"win":
			_enter(&"lure", LURE_WINDOW)
		&"partial":
			if _second_chance_used:
				narrator_hint.emit(&"trap_missing_weakness")
			else:
				_second_chance_used = true
				narrator_hint.emit(&"trap_partial")
		_:
			narrator_hint.emit(&"trap_missing_weakness")

func interact_lure() -> bool:
	return _step(&"lure", &"activate", ACTIVATE_WINDOW)

func interact_activate() -> bool:
	var ok := _step(&"activate", &"close", CLOSE_WINDOW)
	if ok:
		AudioManager.play_sfx(&"trap_trigger")
	return ok

func interact_close() -> bool:
	if stage != &"close":
		return false
	stage = &"won"
	AudioManager.play_sfx(&"impact")
	trap_won.emit()
	return true

func advance(delta: float) -> void:
	if stage == &"idle" or stage == &"won":
		return
	_timer -= delta
	if _timer <= 0.0:
		stage = &"idle"
		narrator_hint.emit(&"trap_too_slow")

func leave() -> void:
	if can_leave():
		stage = &"idle"
		AudioManager.play_sfx(&"door_close")
		leave_requested.emit()

func _step(from: StringName, to: StringName, window: float) -> bool:
	if stage != from:
		return false
	_enter(to, window)
	return true

func _enter(s: StringName, window: float) -> void:
	stage = s
	_timer = window

func _ready() -> void:
	for c in get_children():
		if c.has_meta("crypt_action"):
			c.add_to_group("interactable")
	var p := get_node_or_null("Player")
	if p != null:
		p.interacted.connect(_on_interacted)

## Inventory items (crafted, with `effective`) are handed over by the game state.
func _on_interacted(target: Node) -> void:
	match target.get_meta("crypt_action", &""):
		"begin": begin_attempt(items)
		"lure": interact_lure()
		"activate": interact_activate()
		"close": interact_close()
		"exit": leave()

func _process(delta: float) -> void:
	advance(delta)
