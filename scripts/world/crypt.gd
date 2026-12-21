class_name Crypt
extends Node3D
## Timed trap in the crypt: lure -> activate -> close. Pure state machine
## (advance(delta) drives timers) so it is testable without physics.

signal narrator_hint(key: StringName)
signal trap_won
signal leave_requested
signal autocraft_offered(recipes: Array)  # materials in the pack that crafting would turn into a win

const LURE_WINDOW := 20.0
const ACTIVATE_WINDOW := 4.0
const CLOSE_WINDOW := 3.0

var stage: StringName = &"idle"  # idle, lure, activate, close, won
var items: Array[Dictionary] = []
## Optional hooks set by the game: current crafted items, and the recipes worth auto-crafting (no softlock).
var items_provider := Callable()
var autocraft_provider := Callable()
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

## Altar interaction: refreshes the crafted items, and offers to auto-craft when the pack holds the
## materials of a win that was never crafted (the player cannot get stuck by skipping the backpack).
func begin_at_altar() -> void:
	if stage != &"idle":
		return
	if items_provider.is_valid():
		var fresh: Array = items_provider.call()
		items.assign(fresh)
	if autocraft_provider.is_valid():
		var recipes: Array = autocraft_provider.call()
		if not recipes.is_empty():
			autocraft_offered.emit(recipes)
			return
	begin_attempt(items)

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

## The Strigoi himself, visible while the trap runs (lure -> activate -> close): he rises at the far end of the
## crypt and closes in as the trap advances. Built at runtime from the baked boss parts.
const APPARITION_Z := {&"lure": -7.8, &"activate": -5.2, &"close": -3.4}
var apparition: CreatureRig
var _app_light: OmniLight3D

func _build_apparition() -> void:
	apparition = CreatureRig.new()
	apparition.name = "Strigoi"
	add_child(apparition)
	apparition.build(&"strigoi", &"", 99)
	apparition.position = Vector3(0, 0, APPARITION_Z[&"lure"])
	apparition.rotation.y = PI  # faces +Z, towards the altar and the player
	apparition.set_mode(&"idle")
	apparition.snap()
	apparition.visible = false
	_app_light = OmniLight3D.new()
	_app_light.light_color = Color(1.0, 0.2, 0.15)
	_app_light.light_energy = 0.0
	_app_light.omni_range = 5.0
	apparition.add_child(_app_light)
	_app_light.position = Vector3(0, 1.6, -0.5)

func _update_apparition(delta: float) -> void:
	if apparition == null:
		return
	var want := APPARITION_Z.has(stage)
	apparition.visible = want or stage == &"won"
	if stage == &"won":
		return
	if want:
		apparition.position.z = lerpf(apparition.position.z, APPARITION_Z[stage], minf(1.0, 0.8 * delta))
		apparition.set_mode(&"walk" if absf(apparition.position.z - APPARITION_Z[stage]) > 0.3 else &"idle")
		apparition.speed = 0.5
		var before := apparition.position.z
		apparition.update(delta, absf(APPARITION_Z[stage] - before) * 0.02 + 0.0)
		_app_light.light_energy = lerpf(_app_light.light_energy, 0.9, minf(1.0, 2.0 * delta))
	else:
		_app_light.light_energy = 0.0

func _ready() -> void:
	if PropLib.mesh(&"strigoi_torso") != null:
		_build_apparition()
	for c in get_children():
		if c.has_meta("crypt_action"):
			c.add_to_group("interactable")
	var p := get_node_or_null("Player")
	if p != null:
		p.interacted.connect(_on_interacted)

## Inventory items (crafted, with `effective`) are handed over by the game state.
func _on_interacted(target: Node) -> void:
	match target.get_meta("crypt_action", &""):
		"begin": begin_at_altar()
		"lure": interact_lure()
		"activate": interact_activate()
		"close": interact_close()
		"exit": leave()

func _process(delta: float) -> void:
	advance(delta)
	_update_apparition(delta)
