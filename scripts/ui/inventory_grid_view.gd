class_name InventoryGridView
extends Control
## Draws the backpack grid and turns mouse / keyboard / gamepad input into InventorySession calls.
## Mouse: press an item to pick it up, release on another cell (drag) or click again (click-click) to drop;
## right click rotates the held item (uses a bandage otherwise). Keys: arrows / D-pad move the cursor,
## Enter / A grabs and drops, R / X rotates, U / Y uses or starts a combine. Dropping an item on one it
## can be crafted with (or stacked on) crafts (or stacks) it.

signal acted(code: StringName)   # every confirm / rotate / use result, for sounds and messages

const CELL := 64
const GAP := 3

var session: InventorySession
var _t := 0.0
var _press_cell := Vector2i(-1, -1)
var _icons := {}

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP

func bind(s: InventorySession) -> void:
	session = s
	custom_minimum_size = Vector2(s.inv.cols * CELL, s.inv.rows * CELL)
	s.changed.connect(queue_redraw)
	queue_redraw()

func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / CELL), floori(pos.y / CELL))

func cell_rect(x: int, y: int, w := 1, h := 1) -> Rect2:
	return Rect2(Vector2(x * CELL, y * CELL) + Vector2(GAP, GAP) * 0.5, Vector2(w * CELL, h * CELL) - Vector2(GAP, GAP))

func _icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		var path := PropLib.icon_path(id)
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]

func _process(delta: float) -> void:
	if has_focus() or is_visible_in_tree():
		_t += delta
		queue_redraw()

# ---------- input ----------
func _gui_input(event: InputEvent) -> void:
	if session == null:
		return
	if event is InputEventMouseMotion:
		var c := cell_at(event.position)
		if Rect2i(0, 0, session.inv.cols, session.inv.rows).has_point(c) and c != Vector2i(session.cx, session.cy):
			session.set_cursor(c.x, c.y)
			if not session.is_holding():
				ZUI.snd_move()
	elif event is InputEventMouseButton:
		var c := cell_at(event.position)
		if not Rect2i(0, 0, session.inv.cols, session.inv.rows).has_point(c):
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.double_click:  # double-click = equip (the first click had picked the item up: put it back)
				session.cancel()
				session.set_cursor(c.x, c.y)
				acted.emit(session.equip_selected())
				_press_cell = Vector2i(-1, -1)
				accept_event()
				return
			if event.pressed:
				grab_focus()
				session.set_cursor(c.x, c.y)
				_press_cell = c
				acted.emit(session.confirm())
			elif session.is_holding() and c != _press_cell:
				session.set_cursor(c.x, c.y)
				acted.emit(session.confirm())  # drag and drop
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			session.set_cursor(c.x, c.y)
			acted.emit(session.rotate() if session.is_holding() else session.use_selected())
			accept_event()
	elif event.is_action_pressed(&"ui_left"):
		_nav(-1, 0)
	elif event.is_action_pressed(&"ui_right"):
		_nav(1, 0)
	elif event.is_action_pressed(&"ui_up"):
		_nav(0, -1)
	elif event.is_action_pressed(&"ui_down"):
		_nav(0, 1)
	elif event.is_action_pressed(&"ui_accept"):
		acted.emit(session.confirm())
		accept_event()
	elif event.is_action_pressed(&"inv_rotate"):
		acted.emit(session.rotate())
		accept_event()
	elif event.is_action_pressed(&"inv_use"):
		acted.emit(session.use_selected())
		accept_event()
	elif event.is_action_pressed(&"inv_equip"):
		acted.emit(session.equip_selected())
		accept_event()

func _nav(dx: int, dy: int) -> void:
	# at the right edge, ui_right is left alone so focus moves on to the side panel
	if dx > 0 and session.cx >= session.inv.cols - 1 and not session.is_holding():
		return
	if dy > 0 and session.cy >= session.inv.rows - 1 and not session.is_holding():
		return
	var before := Vector2i(session.cx, session.cy)
	session.move_cursor(dx, dy)
	if before != Vector2i(session.cx, session.cy):
		ZUI.snd_move()
	accept_event()

# ---------- drawing ----------
func _draw() -> void:
	if session == null:
		return
	var inv := session.inv
	for y in inv.rows:
		for x in inv.cols:
			var r := cell_rect(x, y)
			draw_rect(r, Color(0, 0, 0, 0.42))
			draw_rect(r, Color(ZUI.GOLD_DIM, 0.55), false, 1.0)
	var sel := session.selected_index() if not session.is_holding() else -1
	for i in inv.entries.size():
		_draw_entry(inv.entries[i], i == sel or i == session.combine_from, i == session.combine_from)
	if session.is_holding():
		var o := session.held_origin()
		var sz := ItemDefs.size_of(session.held.id, session.held.rot)
		var good := session.held_fits()
		var over := inv.overlapping(session.held.id, o.x, o.y, session.held.rot)
		var combine := false
		if not good and over.size() == 1:
			var tg := inv.entries[over[0]]
			combine = (tg.id == session.held.id and int(tg.count) < ItemDefs.max_stack(tg.id)) or Crafting.recipe_for(session.held.id, tg.id) != &""
		var col := Color(0.3, 0.8, 0.35, 0.28) if good else (Color(0.9, 0.75, 0.25, 0.3) if combine else Color(0.85, 0.2, 0.15, 0.3))
		var pr := cell_rect(o.x, o.y, sz.x, sz.y)
		draw_rect(pr, col)
		draw_rect(pr, Color(col, 0.9), false, 2.0)
		_draw_entry({"id": session.held.id, "x": o.x, "y": o.y, "rot": session.held.rot, "count": session.held.count}, true, false, Vector2(-5, -7), 0.92)
	else:
		_draw_cursor()

func _draw_cursor() -> void:
	var a := 0.6 + 0.4 * sin(_t * 5.0)
	var r := cell_rect(session.cx, session.cy)
	var sel := session.selected_index()
	if sel >= 0:
		var e := session.inv.entries[sel]
		var sz := ItemDefs.size_of(e.id, e.rot)
		r = cell_rect(e.x, e.y, sz.x, sz.y)
	draw_rect(r.grow(1), Color(ZUI.GOLD_BRIGHT, a), false, 3.0)
	draw_rect(r.grow(4), Color(ZUI.GOLD_BRIGHT, a * 0.3), false, 2.0)

func _draw_entry(e: Dictionary, highlight: bool, combine_src: bool, shift := Vector2.ZERO, alpha := 1.0) -> void:
	var sz := ItemDefs.size_of(e.id, e.rot)
	var r := cell_rect(e.x, e.y, sz.x, sz.y)
	r.position += shift
	draw_rect(r, Color(0.2, 0.15, 0.08, 0.95 * alpha))
	draw_rect(r.grow(-3), Color(0.32, 0.24, 0.12, 0.45 * alpha), false, 2.0)
	draw_rect(r, Color(ZUI.GOLD if highlight else ZUI.GOLD_DIM, alpha), false, 2.0 if highlight else 1.0)
	if combine_src:
		draw_rect(r.grow(2), Color(0.5, 0.8, 1.0, 0.8 + 0.2 * sin(_t * 8.0)), false, 2.0)
	var tex := _icon(e.id)
	if tex != null:
		var d := minf(r.size.x, r.size.y) * 0.92
		var c := r.get_center()
		if e.rot:
			draw_set_transform(c, PI * 0.5, Vector2.ONE)
			draw_texture_rect(tex, Rect2(Vector2(-d, -d) * 0.5, Vector2(d, d)), false, Color(1, 1, 1, alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(tex, Rect2(c - Vector2(d, d) * 0.5, Vector2(d, d)), false, Color(1, 1, 1, alpha))
	var slot := ChapterState.hotbar.slot_of(e.id)
	if slot >= 0 and alpha >= 1.0:  # in the hotbar: a small gold badge with the slot number (v0.6-B)
		var bf := get_theme_font("font", "Label")
		var bc := r.position + Vector2(r.size.x - 13, 13)
		draw_circle(bc, 11.0, Color(0, 0, 0, 0.8))
		draw_arc(bc, 11.0, 0.0, TAU, 20, ZUI.GOLD_BRIGHT if ChapterState.hotbar.selected == slot else ZUI.GOLD_DIM, 2.0)
		draw_string(bf, bc + Vector2(-4, 6), str(slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ZUI.GOLD_BRIGHT)
	if int(e.count) > 1:
		var f := get_theme_font("font", "Label")
		var txt := "x%d" % int(e.count)
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var p := r.end - Vector2(w + 6, 6)
		draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(0, 0, 0, 1))
		draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ZUI.GOLD_BRIGHT)
