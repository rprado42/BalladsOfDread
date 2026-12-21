class_name HidingSpot
extends Node3D
## A barrel (or any spot) the player can climb into. Entering LOCKS the player inside (Player.begin_hide): no walking,
## no world collision, camera in the spot with a limited look arc. Only the exit action leaves. Minions never treat a
## hidden player as a target; see HideRules for who may inspect the spot.

signal entered(player: Node)
signal left(player: Node)

const SEE_DISTANCE := 1.5

var occupied := false
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("hiding_spot")
	_rng.randomize()
	var body := get_node_or_null("Body")
	if body != null:
		body.add_to_group("interactable")  # the collider the player aims at

static func can_be_seen(player_hidden: bool, distance: float) -> bool:
	return not player_hidden or distance <= SEE_DISTANCE

## Where the player's body sits while inside (the spot's centre, on the floor).
func hide_point() -> Vector3:
	return global_position

## World direction the hatch / gap faces (the way the player looks out from inside).
func gap_direction() -> Vector3:
	var body := get_node_or_null("Body") as Node3D
	var d := (body.global_transform.basis.z if body != null else global_transform.basis.z)
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK

func enter(player: Node) -> void:
	if occupied:
		return
	occupied = true
	# minions judge what they saw BEFORE the player's collision/hidden state changes
	if is_inside_tree():
		var pp: Vector3 = (player as Node3D).global_position if player is Node3D else global_position
		get_tree().call_group("minions", "on_player_hid", global_position, pp, _rng.randf())
	if player.has_method("begin_hide"):
		player.begin_hide(self)
	else:
		player.hidden = true
	entered.emit(player)

func exit(player: Node) -> void:
	if not occupied:
		return
	var pp: Vector3 = (player as Node3D).global_position if player is Node3D else global_position
	occupied = false
	if player.has_method("end_hide"):
		player.end_hide()
	else:
		player.hidden = false
	if is_inside_tree():
		get_tree().call_group("minions", "on_player_exit", pp)
	left.emit(player)

func toggle(player: Node) -> void:
	if occupied:
		if player.has_method("can_exit_hide") and not player.can_exit_hide():
			return  # still climbing in
		exit(player)
	else:
		enter(player)
