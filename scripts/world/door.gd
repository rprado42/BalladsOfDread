class_name Door
extends Node3D
## A real house door. Local +Z is the outside, -Z the inside; the origin is the centre of the doorway on the floor.
## Door/Hinge (Node3D, turns around Y) / Leaf (DoorLeaf: collision + the kit door model).
## - E opens / closes it (swing 0.5 s, creak / thud sfx). The leaf always swings away from whoever used it.
## - Closed = solid collision (the player cannot pass, minions cannot see through it) and sounds crossing it are
##   muffled (NoiseEmitter x0.5, see noise_factor).
## - From inside, holding E on a closed door bars it; a barred door only gives way to a minion after BREAK_TIME of
##   thumping (an unbarred one after MINION_OPEN_DELAY). Doors are NOT in the navmesh: minions path "through" them.

signal state_changed(open: bool)
signal barred_changed(barred: bool)
signal bar_progress(frac: float)  # 0..1 while the player holds E to bar it; -1 = hide the bar
signal minion_opened(by: Node)

const SWING_DEG := 100.0
const SWING_TIME := 0.5
const MINION_OPEN_DELAY := 1.5
const BREAK_TIME := 6.0
const BAR_HOLD := 1.0
const MUFFLE := 0.5
const MUFFLE_HALF_WIDTH := 1.5
const LEAF_H := 2.3

@export var width := 1.6

var is_open := false  # target state (true while swinging open as well)
var barred := false
var swing_dir := 1.0  # +1: the leaf swings to the inside (-z), -1: to the outside
var _tween: Tween
var _holding := false
var _hold_t := 0.0
var _hold_from := Vector3.ZERO
var _push_t := 0.0
var _thump_t := 0.0

@onready var hinge: Node3D = $Hinge
@onready var leaf: DoorLeaf = $Hinge/Leaf

## Builds the node tree (used by tools/build_village.gd; the scene bakes the result).
static func build(nm: String, pos: Vector3, yaw_deg: float, w := 1.6) -> Door:
	var d := Door.new()
	d.name = nm
	d.position = pos
	d.rotation_degrees.y = yaw_deg
	d.width = w
	var h := Node3D.new()
	h.name = "Hinge"
	h.position = Vector3(-w * 0.5 + 0.06, 0, 0)
	d.add_child(h)
	var l := DoorLeaf.new()
	l.name = "Leaf"
	h.add_child(l)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, LEAF_H, 0.12)
	cs.shape = sh
	cs.position = Vector3(w * 0.5 - 0.06, LEAF_H * 0.5, 0)
	l.add_child(cs)
	var model: Node3D = (load(KitBuilder.DIR + "Door_1_Round.gltf") as PackedScene).instantiate()
	model.name = "Door_1_Round"
	model.scale = Vector3(w / 1.12, 1.0, 1.0)
	l.add_child(model)
	return d

func _ready() -> void:
	add_to_group("doors")
	set_process(true)

func is_closed() -> bool:
	return not is_open

## Which side of the doorway `pos` is on.
func inside(pos: Vector3) -> bool:
	return to_local(pos).z < 0.0

## True when somebody stands in the doorway (closing would trap them).
func zone_occupied() -> bool:
	for n in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("minions"):
		var p := to_local((n as Node3D).global_position)
		if absf(p.x) < width * 0.5 + 0.35 and absf(p.z) < 0.75:
			return true
	return false

## Prompt locale key for a viewer at `from`.
func prompt_key(from: Vector3) -> String:
	if barred:
		return "prompt_door_unbar" if inside(from) else "prompt_door_barred"
	if is_open:
		return "prompt_door_close"
	return "prompt_door_open_hold" if inside(from) else "prompt_door_open"

## The E press. Returns what happened: opened | closed | barred_out | unbarred | blocked | hold.
func press(from: Vector3) -> StringName:
	if barred:
		if inside(from):
			set_barred(false)
			return &"unbarred"
		AudioManager.play_sfx(&"hide_barrel_thud", leaf.global_position, -4.0)
		_shudder()
		return &"barred_out"
	if is_open:
		if zone_occupied():
			AudioManager.play_sfx(&"ui_denied", null, -6.0)
			return &"blocked"
		close()
		return &"closed"
	if inside(from):
		_holding = true  # tap = open, hold = bar (decided in _tick_hold)
		_hold_t = 0.0
		_hold_from = from
		return &"hold"
	open(from)
	return &"opened"

func open(from: Vector3) -> void:
	if is_open:
		return
	barred = false
	swing_dir = -1.0 if inside(from) else 1.0
	is_open = true
	AudioManager.play_sfx(&"door_creak", leaf.global_position, -2.0)
	_animate(deg_to_rad(SWING_DEG) * swing_dir)
	state_changed.emit(true)

func close() -> void:
	if not is_open:
		return
	is_open = false
	_animate(0.0)
	var t := get_tree().create_timer(SWING_TIME * 0.9)
	t.timeout.connect(func() -> void:
		if is_inside_tree() and not is_open:
			AudioManager.play_sfx(&"door_close", leaf.global_position, -4.0))
	state_changed.emit(false)

func set_barred(v: bool) -> void:
	if v and is_open:
		return
	barred = v
	AudioManager.play_sfx(&"door_bar", leaf.global_position, 0.0)
	barred_changed.emit(v)

## Tests / audits: jump to a state without animation or sound.
func set_open_instant(v: bool, dir := 1.0) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	is_open = v
	barred = false
	swing_dir = dir
	hinge.rotation.y = deg_to_rad(SWING_DEG) * dir if v else 0.0
	state_changed.emit(v)

## Current swing angle in degrees (0 = shut).
func angle_deg() -> float:
	return absf(rad_to_deg(hinge.rotation.y))

func _animate(target: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(hinge, "rotation:y", target, SWING_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _shudder() -> void:
	if is_open or hinge == null:
		return
	var tw := create_tween()
	tw.tween_property(hinge, "rotation:y", 0.03, 0.05)
	tw.tween_property(hinge, "rotation:y", -0.02, 0.07)
	tw.tween_property(hinge, "rotation:y", 0.0, 0.07)

func _process(delta: float) -> void:
	_tick_hold(delta, Input.is_action_pressed(&"interact"))

## Hold-to-bar state machine (pure enough to test: feed it delta and whether E is down).
func _tick_hold(delta: float, pressed: bool) -> void:
	if not _holding:
		return
	if is_open or barred:
		_holding = false
		bar_progress.emit(-1.0)
		return
	if pressed:
		_hold_t += delta
		bar_progress.emit(-1.0 if _hold_t < 0.2 else clampf(_hold_t / BAR_HOLD, 0.0, 1.0))
		if _hold_t >= BAR_HOLD:
			_holding = false
			bar_progress.emit(-1.0)
			set_barred(true)
	else:
		_holding = false
		bar_progress.emit(-1.0)
		open(_hold_from)  # released early: it was a tap

func _physics_process(delta: float) -> void:
	tick_minions(delta)

## A minion pressed against the closed door opens it after MINION_OPEN_DELAY (BREAK_TIME when barred).
func tick_minions(delta: float) -> void:
	if is_open:
		_push_t = 0.0
		return
	var pusher: Node3D = null
	for m in get_tree().get_nodes_in_group("minions"):
		var p := to_local((m as Node3D).global_position)
		if absf(p.x) < width * 0.5 + 0.5 and absf(p.z) < 1.3:
			pusher = m
			break
	if pusher == null:
		_push_t = maxf(0.0, _push_t - delta * 2.0)
		return
	_push_t += delta
	_thump_t -= delta
	if _thump_t <= 0.0:
		_thump_t = 0.8 if barred else 1.0
		AudioManager.play_sfx(&"hide_barrel_thud", leaf.global_position, -3.0, &"SFX", 0.8)
		if barred:
			_shudder()
	if _push_t >= (BREAK_TIME if barred else MINION_OPEN_DELAY):
		_push_t = 0.0
		var was_barred := barred
		if was_barred:
			AudioManager.play_sfx(&"impact", leaf.global_position, -2.0)
		open(pusher.global_position)
		minion_opened.emit(pusher)

## How much of a noise made at `a` survives for a listener at `b`: MUFFLE when a closed door lies between them.
static func noise_factor(tree: SceneTree, a: Vector3, b: Vector3) -> float:
	var f := 1.0
	for d in tree.get_nodes_in_group("doors"):
		var door := d as Door
		if door == null or door.is_open or not door.is_inside_tree():
			continue
		var la := door.to_local(a)
		var lb := door.to_local(b)
		if (la.z < 0.0) == (lb.z < 0.0):
			continue
		var t := la.z / (la.z - lb.z)
		if absf(lerpf(la.x, lb.x, t)) <= MUFFLE_HALF_WIDTH:
			f = minf(f, MUFFLE)
	return f
