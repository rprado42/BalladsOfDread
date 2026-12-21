class_name CombatHud
extends Control
## v0.6-B HUD layer: crosshair dot, hit marker, the four hotbar slots (bottom centre: icon, count, key number,
## selected slot highlighted), the action ring while a swing / bandage is in progress, and a small health pip over a
## minion that was hurt in the last seconds (never permanent bars). Draws everything itself.

const SLOT := 64.0
const GAP := 8.0
const BOTTOM := 18.0

var hotbar: Hotbar
var player: Player
var _combat: PlayerCombat
var _icons := {}
var _pulse := 0.0

func _init(p_hotbar: Hotbar = null) -> void:
	hotbar = p_hotbar
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name = "CombatHud"
	add_to_group("combat_hud")

func bind(p: Player) -> void:
	player = p
	_combat = p.combat if p != null else null

## Screen rectangle of slot i.
func slot_rect(i: int) -> Rect2:
	var total := WeaponRules.SLOT_COUNT * SLOT + (WeaponRules.SLOT_COUNT - 1) * GAP
	var x0 := (size.x - total) * 0.5
	return Rect2(Vector2(x0 + i * (SLOT + GAP), size.y - BOTTOM - SLOT), Vector2(SLOT, SLOT))

func bar_rect() -> Rect2:
	var a := slot_rect(0)
	var b := slot_rect(WeaponRules.SLOT_COUNT - 1)
	return Rect2(a.position, Vector2(b.end.x - a.position.x, SLOT))

func _icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		var path := PropLib.icon_path(id)
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]

func _process(delta: float) -> void:
	_pulse += delta
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	if hotbar == null:
		return
	_draw_hotbar()
	_draw_crosshair()
	_draw_pips()

func _draw_hotbar() -> void:
	var f := get_theme_font("font", "Label")
	for i in WeaponRules.SLOT_COUNT:
		var r := slot_rect(i)
		var sel := i == hotbar.selected
		var id := hotbar.slots[i]
		draw_rect(r, Color(ZUI.PARCH_DEEP, 0.82))
		if sel:
			draw_rect(r.grow(-2), Color(ZUI.GOLD, 0.12 + 0.05 * sin(_pulse * 4.0)))
		draw_rect(r, ZUI.GOLD_BRIGHT if sel else Color(ZUI.GOLD_DIM, 0.9), false, 3.0 if sel else 1.5)
		if id != &"":
			var tex := _icon(id)
			if tex != null:
				draw_texture_rect(tex, r.grow(-8), false, Color(1, 1, 1, 1.0 if sel else 0.75))
			var n := ChapterState.grid.count_of(id)
			if n > 1:
				var txt := "x%d" % n
				draw_string_outline(f, r.end - Vector2(6 + f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.95))
				draw_string(f, r.end - Vector2(6 + f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ZUI.TEXT)
			var left := hotbar.uses_left(id)
			if left >= 0:  # stake durability: a thin bar along the bottom edge
				var fr := float(left) / WeaponRules.STAKE_DURABILITY
				draw_rect(Rect2(r.position + Vector2(5, SLOT - 8), Vector2((SLOT - 10), 3)), Color(0, 0, 0, 0.7))
				draw_rect(Rect2(r.position + Vector2(5, SLOT - 8), Vector2((SLOT - 10) * fr, 3)), ZUI.GREEN.lerp(ZUI.RED, 1.0 - fr))
		var key := str(i + 1)
		draw_string_outline(f, r.position + Vector2(6, 17), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.95))
		draw_string(f, r.position + Vector2(6, 17), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ZUI.GOLD_BRIGHT if sel else ZUI.TEXT_DIM)

func _draw_crosshair() -> void:
	var c := size * 0.5
	draw_circle(c, 3.0, Color(0, 0, 0, 0.55))
	draw_circle(c, 1.8, Color(1, 1, 1, 0.8))
	if _combat == null:
		return
	if _combat.weapon.phase == &"windup" or _combat.weapon.phase == &"apply":  # swing / bandage progress ring
		var p := _combat.weapon.progress()
		var col := ZUI.GREEN if _combat.weapon.phase == &"apply" else ZUI.GOLD_BRIGHT
		draw_arc(c, 17.0, -PI * 0.5, -PI * 0.5 + TAU * p, 32, Color(0, 0, 0, 0.7), 5.0)
		draw_arc(c, 17.0, -PI * 0.5, -PI * 0.5 + TAU * p, 32, col, 3.0)
	if _combat.hit_marker > 0.0:
		var a := clampf(_combat.hit_marker / 0.22, 0.0, 1.0)
		var col2 := Color(1.0, 0.25, 0.2, a) if _combat.hit_kill else Color(1, 1, 1, a)
		var near := 7.0 + (1.0 - a) * 4.0
		var far := near + 7.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * near, c + d * far, Color(0, 0, 0, a * 0.8), 5.0)
			draw_line(c + d * near, c + d * far, col2, 2.5)

func _draw_pips() -> void:
	if player == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for m in get_tree().get_nodes_in_group("minions"):
		if not (m is Minion) or not m.health.pip_visible():
			continue
		var head: Vector3 = m.global_position + Vector3(0, 2.1, 0)
		if cam.is_position_behind(head):
			continue
		var sp := cam.unproject_position(head)
		var r := Rect2(sp - Vector2(26, 4), Vector2(52, 7))
		draw_rect(r.grow(2), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(r.position, Vector2(r.size.x * m.health.fraction(), r.size.y)), Color(0.78, 0.14, 0.11))
		if m.health.is_burning():
			draw_rect(Rect2(r.position, Vector2(r.size.x * m.health.fraction(), 2)), Color(1.0, 0.7, 0.2))
		draw_rect(r, Color(ZUI.GOLD_DIM, 0.9), false, 1.0)
