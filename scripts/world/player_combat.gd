class_name PlayerCombat
extends Node
## Child of the Player: the defensive combat of v0.6-B. Reads the hotbar keys / wheel / bumpers, the use button
## (left click / RT: strike, throw, pour, hold-to-bandage) and the unarmed shove (right click / F / X), and turns the
## timing of WeaponState into world effects. Rules and numbers: WeaponRules, WeaponState, Hotbar, MinionHealth.
## Equipment lives in ChapterState (hotbar + backpack). Blocking does not exist: avoidance is still best.

signal struck(minion: Node, killed: bool)   # a stake hit landed (hit marker)
signal shoved(count: int)                   # a shove connected with `count` minions
signal swung(hit: bool)                     # the stake swing resolved
signal item_spent(id: StringName)           # consumed (thrown, poured, bandaged, broken)
signal stake_broke
signal denied(reason: StringName)           # &"exhausted" | &"healthy" | &"hidden"
signal equipped_changed(id: StringName)

var player: Player
var hotbar: Hotbar
var weapon := WeaponState.new()
var held_view: HeldItemView
var use_down := false
var hit_marker := 0.0          # seconds the HUD hit marker stays (0 = hidden)
var hit_kill := false
var enabled := true            # false while a menu is open / the player is dead
var _noise := NoiseEmitter.new()
var _last_equipped: StringName = &"?"

func _ready() -> void:
	player = get_parent() as Player
	hotbar = ChapterState.hotbar
	add_child(_noise)
	held_view = HeldItemView.new()
	add_child(held_view)
	hotbar.changed.connect(_on_hotbar_changed)
	player.hurt.connect(_on_player_hurt)
	_on_hotbar_changed()

func _exit_tree() -> void:
	if hotbar != null and hotbar.changed.is_connected(_on_hotbar_changed):
		hotbar.changed.disconnect(_on_hotbar_changed)

func equipped() -> StringName:
	return hotbar.equipped()

func is_blocked() -> bool:
	return not enabled or player.vitals.is_dead() or player.hidden or player.hide_session.is_active() or not is_inside_tree()

func _on_hotbar_changed() -> void:
	var id := hotbar.equipped()
	if id != _last_equipped:
		if weapon.phase == &"windup" or weapon.phase == &"apply":
			weapon.interrupt()
		_last_equipped = id
		equipped_changed.emit(id)
		if held_view != null:
			held_view.set_item(id)
			if id != &"":
				AudioManager.play_sfx(&"ui_move", null, -8.0, &"SFX", 1.4)

## Called by Player._unhandled_input first; true = consumed (the interact action must not also fire).
func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"use_item") and not event.is_echo():
		if hotbar.equipped() == &"":
			return false  # hands free: left click still interacts, as before
		use_down = true
		use_pressed()
		return true
	if event.is_action_released(&"use_item"):
		var was := use_down
		use_down = false
		return was
	if event.is_action_pressed(&"shove") and not event.is_echo():
		shove()
		return true
	for i in WeaponRules.SLOT_COUNT:
		if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))) and not event.is_echo():
			select_slot(i)
			return true
	if event.is_action_pressed(&"hotbar_next") and not event.is_echo():
		cycle(1)
		return true
	if event.is_action_pressed(&"hotbar_prev") and not event.is_echo():
		cycle(-1)
		return true
	return false

func select_slot(i: int) -> void:
	if is_blocked():
		return
	hotbar.select(i)

func cycle(dir: int) -> void:
	if is_blocked() or weapon.phase == &"windup" or weapon.phase == &"apply":
		return
	hotbar.cycle(dir)

## The use button went down with an item in hand.
func use_pressed() -> StringName:
	var id := hotbar.equipped()
	if is_blocked() or id == &"":
		return &"none"
	if WeaponRules.style_of(id) == &"heal" and player.vitals.health >= Vitals.MAX_HEALTH:
		denied.emit(&"healthy")
		return &"healthy"
	var r := weapon.begin(id, player.vitals, use_down)
	if r == &"exhausted":
		denied.emit(&"exhausted")
		AudioManager.play_sfx(&"whisper", null, -14.0)
	elif r == &"started" and WeaponRules.style_of(id) != &"heal":
		AudioManager.play_sfx(&"creak", null, -14.0, &"SFX", 1.8)  # placeholder: the swish of the swing
	return r

func shove() -> StringName:
	if is_blocked():
		return &"none"
	var r := weapon.try_shove(player.vitals)
	if r == &"exhausted":
		denied.emit(&"exhausted")
	return r

func _physics_process(delta: float) -> void:
	hit_marker = maxf(0.0, hit_marker - delta)
	if is_blocked():
		if weapon.phase == &"windup" or weapon.phase == &"apply":
			weapon.interrupt()
		weapon.shove_pending = 0.0
	var ev := weapon.tick(delta, use_down)
	match ev:
		&"fire":
			_fire(weapon.id)
		&"applied":
			_apply_bandage()
		&"shove":
			_do_shove()
	if held_view != null:
		var spd := clampf(Vector2(player.velocity.x, player.velocity.z).length() / (player.walk_speed * player.sprint_multiplier), 0.0, 1.0)
		var id := hotbar.equipped()
		var style := WeaponRules.style_of(id)
		held_view.update(delta, style, weapon.phase, weapon.progress(), spd, player.torch.light_energy if player.torch != null else 1.2)

func _on_player_hurt(_amount: float, _killed: bool) -> void:
	if weapon.interrupt():
		AudioManager.play_sfx(&"whisper", null, -10.0)

# ---------------------------------------------------------------- effects

func _forward() -> Vector3:
	return -player.camera.global_transform.basis.z

func _origin() -> Vector3:
	return player.global_position

func _fire(id: StringName) -> void:
	match WeaponRules.style_of(id):
		&"melee":
			strike()
		&"throw", &"scatter":
			_throw(id)
		&"place":
			_pour(id)

## Stake strike: the nearest living minion inside the arc takes damage and staggers. Returns the minion hit or null.
func strike() -> Node:
	var best: Minion = null
	var best_d := INF
	var fwd := _forward()
	for m in get_tree().get_nodes_in_group("minions"):
		if m is Minion and not m.dead and WeaponRules.in_strike_arc(_origin(), fwd, m.global_position):
			var d: float = _origin().distance_to(m.global_position)
			if d < best_d:
				best_d = d
				best = m
	var hit := best != null
	if hit:
		var killed := best.take_damage(WeaponRules.STAKE_DAMAGE, _origin(), WeaponRules.STAKE_KNOCKBACK, WeaponRules.STAKE_STAGGER)
		hit_marker = 0.22
		hit_kill = killed
		struck.emit(best, killed)
		if hotbar.wear_hit(&"silver_stake", ChapterState.grid):
			stake_broke.emit()
			item_spent.emit(&"silver_stake")
			AudioManager.play_sfx(&"impact", null, -2.0, &"SFX", 0.6)  # placeholder: wood snapping
	_noise.emit_at(_origin(), WeaponRules.NOISE_HIT if hit else WeaponRules.NOISE_WHIFF)
	swung.emit(hit)
	return best

func _spawn_parent() -> Node:
	return player.get_parent() if player.get_parent() != null else player

func _throw(id: StringName) -> void:
	var t := ThrownItem.new()
	t.kind = id
	t.thrower = player
	var spd := WeaponRules.THROW_SPEED if id == &"fire_flask" else WeaponRules.NAILS_THROW_SPEED
	var fwd := _forward()
	t.velocity = fwd * spd + Vector3.UP * 2.2
	_spawn_parent().add_child(t)
	t.global_position = player.camera.global_position + fwd * 0.5 + Vector3.DOWN * 0.15
	_spend(id)

func _pour(id: StringName) -> void:
	var ring := SaltRing.new()
	_spawn_parent().add_child(ring)
	var p := _origin()
	ring.global_position = Vector3(p.x, 0.0, p.z)
	_noise.emit_at(_origin(), 0.35)
	_spend(id)

func _apply_bandage() -> void:
	player.vitals.heal(Vitals.BANDAGE_HEAL)
	AudioManager.play_sfx(&"pickup", null, -4.0)
	_spend(&"bandage")

## Uses up one copy of `id` (removes it from the backpack; the hotbar slot empties when the last one is gone).
func _spend(id: StringName) -> void:
	hotbar.consume(id, ChapterState.grid)
	item_spent.emit(id)

func _do_shove() -> void:
	var hit := 0
	var fwd := _forward()
	for m in get_tree().get_nodes_in_group("minions"):
		if m is Minion and not m.dead and WeaponRules.in_strike_arc(_origin(), fwd, m.global_position, WeaponRules.SHOVE_REACH, 65.0):
			m.shove(_origin())
			hit += 1
	if hit > 0:
		hit_marker = 0.15
		hit_kill = false
		shoved.emit(hit)
		_noise.emit_at(_origin(), 0.8)
	else:
		_noise.emit_at(_origin(), 0.3)
