class_name InventoryScreen
extends Control
## Backpack screen (Resident Evil 4 / Zelda style): tabs Backpack | Clues, an 8x5 grid with drag and drop,
## an item card with Use / Combine / Rotate, and the recipe list. Opens with I or Tab (gamepad Select);
## closes with the same keys, Esc / B or the Close button. Logic lives in GridInventory / InventorySession.

signal closed

var frame: ZFrame
var session: InventorySession
var grid_view: InventoryGridView
var card_icon: TextureRect
var card_name: Label
var card_kind: Label
var card_count: Label
var card_desc: Label
var msg_label: Label
var btn_use: ZButton
var btn_equip: ZButton
var btn_combine: ZButton
var btn_rotate: ZButton
var recipe_buttons := {}
var recipes_heading: Label
var clues_box: VBoxContainer
var _page_backpack: Control
var _page_clues: Control
var _closing := false
var _msg_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session = InventorySession.new(ChapterState.grid, ChapterState.vitals, ChapterState.hotbar)
	session.crafted.connect(_on_crafted)
	session.used.connect(_on_used)
	session.changed.connect(_refresh)
	frame = ZFrame.new(true)
	add_child(frame)
	frame.close_pressed.connect(close)
	frame.tabs.setup([{"glyph": &"bag", "text": "inv_tab_backpack"}, {"glyph": &"clues", "text": "inv_tab_clues"}])
	frame.tabs.tab_selected.connect(show_page)
	_build_backpack()
	_build_clues()
	retranslate()
	show_page(0)
	_refresh()

func _build_backpack() -> void:
	_page_backpack = HBoxContainer.new()
	_page_backpack.add_theme_constant_override("separation", 30)
	_page_backpack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.body.add_child(_page_backpack)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_backpack.add_child(left)
	grid_view = InventoryGridView.new()
	grid_view.name = "Grid"
	grid_view.bind(session)
	grid_view.acted.connect(_on_acted)
	left.add_child(grid_view)
	msg_label = Label.new()
	msg_label.custom_minimum_size = Vector2(0, 28)
	msg_label.add_theme_font_size_override("font_size", ZUI.font_size(22))
	msg_label.add_theme_color_override("font_color", ZUI.GOLD_BRIGHT)
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(msg_label)
	var scroll := ScrollContainer.new()  # large text may not fit: the side panel scrolls (follows focus)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_page_backpack.add_child(scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(right)
	# item card
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ZUI.box(Color(0, 0, 0, 0.35), Color(ZUI.GOLD_DIM, 0.8), 1))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(card)
	var cm := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		cm.add_theme_constant_override("margin_" + s, 12)
	cm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(cm)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cm.add_child(cv)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(top)
	var ib := PanelContainer.new()
	ib.add_theme_stylebox_override("panel", ZUI.box(Color(0.2, 0.15, 0.08, 0.95), ZUI.GOLD, 2))
	ib.custom_minimum_size = Vector2(80, 80)
	ib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(ib)
	card_icon = TextureRect.new()
	card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_icon.custom_minimum_size = Vector2(72, 72)
	card_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ib.add_child(card_icon)
	var nv := VBoxContainer.new()
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(nv)
	card_name = Label.new()
	card_name.add_theme_font_override("font", ZUI.title_font())
	card_name.add_theme_font_size_override("font_size", ZUI.font_size(28))
	card_name.add_theme_color_override("font_color", ZUI.GOLD_BRIGHT)
	card_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.add_child(card_name)
	card_kind = Label.new()
	card_kind.add_theme_font_size_override("font_size", ZUI.font_size(22))
	card_kind.add_theme_color_override("font_color", ZUI.TEXT_DIM)
	card_kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.add_child(card_kind)
	card_count = Label.new()
	card_count.add_theme_font_size_override("font_size", ZUI.font_size(22))
	card_count.add_theme_color_override("font_color", ZUI.TEXT)
	card_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.add_child(card_count)
	card_desc = Label.new()
	card_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_desc.custom_minimum_size = Vector2(0, 54)
	card_desc.add_theme_font_size_override("font_size", ZUI.font_size(22))
	card_desc.add_theme_color_override("font_color", ZUI.TEXT)
	card_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(card_desc)
	# actions (under the grid)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	acts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(acts)
	btn_use = _small_button(acts, &"resume", func() -> void: _on_acted(session.use_selected()))
	btn_equip = _small_button(acts, &"", func() -> void: _on_acted(session.equip_selected()))
	btn_combine = _small_button(acts, &"options", func() -> void: _on_acted(session.begin_combine()))
	btn_rotate = _small_button(acts, &"video", func() -> void: _on_acted(session.rotate()))
	recipes_heading = Label.new()
	recipes_heading.add_theme_font_override("font", ZUI.title_font())
	recipes_heading.add_theme_font_size_override("font_size", ZUI.font_size(22))
	recipes_heading.add_theme_color_override("font_color", ZUI.GOLD)
	recipes_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(recipes_heading)
	for r in Crafting.ORDER:
		var b := _small_button(right, &"", func() -> void: _on_acted(session.craft(r)))
		b.add_theme_font_size_override("font_size", ZUI.font_size(20))
		for st in ["normal", "hover", "focus", "pressed", "disabled"]:
			(b.get_theme_stylebox(st) as StyleBoxFlat).content_margin_top = 1
			(b.get_theme_stylebox(st) as StyleBoxFlat).content_margin_bottom = 1
		recipe_buttons[r] = b
	# focus wiring: grid <-> action buttons (below) and recipe list (right); see _refresh_focus_links
	for b in [btn_use, btn_equip, btn_combine, btn_rotate]:
		b.focus_neighbor_top = b.get_path_to(grid_view)
	for r in recipe_buttons:
		recipe_buttons[r].focus_neighbor_left = recipe_buttons[r].get_path_to(grid_view)

func _small_button(parent: Node, glyph: StringName, cb: Callable) -> ZButton:
	var b := ZButton.new()
	b.glyph_kind = &""
	b.pressed.connect(cb)
	b.add_theme_font_size_override("font_size", ZUI.font_size(21))
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st)
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		sb.content_margin_left = 14
		sb.content_margin_right = 14
	parent.add_child(b)
	return b

func _build_clues() -> void:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.visible = false
	frame.body.add_child(sc)
	_page_clues = sc
	clues_box = VBoxContainer.new()
	clues_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clues_box.add_theme_constant_override("separation", 10)
	sc.add_child(clues_box)

func retranslate() -> void:
	frame.title_label.text = tr("inv_title")
	frame.set_close_text(tr("ui_close"))
	frame.hint_label.text = tr("inv_hint")
	frame.tabs.retranslate([tr("inv_tab_backpack"), tr("inv_tab_clues")])
	btn_use.text = tr("inv_use")
	btn_combine.text = tr("inv_combine")
	_refresh_equip_button()
	btn_rotate.text = tr("inv_rotate")
	recipes_heading.text = tr("inv_craft")
	_fill_clues()

## Refreshes card, recipe buttons and button states from the session.
func _refresh() -> void:
	if card_name == null:
		return
	var e := session.held if session.is_holding() else session.selected()
	if e.is_empty():
		card_icon.texture = null
		card_name.text = tr("inv_empty_slot")
		card_kind.text = ""
		card_count.text = ""
		card_desc.text = tr("inv_empty_desc")
	else:
		var id: StringName = e.id
		var path := PropLib.icon_path(id)
		card_icon.texture = load(path) if ResourceLoader.exists(path) else null
		card_name.text = tr(ItemDefs.name_key(id))
		card_kind.text = tr(ItemDefs.kind_key(id))
		var cnt := "x%d" % int(e.count) if int(e.count) > 1 else ""
		var slot := ChapterState.hotbar.slot_of(id)
		if slot >= 0:
			cnt = ("%s   " % cnt if cnt != "" else "") + tr("inv_in_slot") % (slot + 1)
		if id == &"silver_stake" and ChapterState.hotbar.uses_left(id) >= 0:
			cnt += ("   " if cnt != "" else "") + tr("inv_uses_left") % ChapterState.hotbar.uses_left(id)
		card_count.text = cnt
		card_desc.text = tr(ItemDefs.desc_key(id))
	var have := session.inv.totals()
	for r in recipe_buttons:
		var b: ZButton = recipe_buttons[r]
		var ing: Dictionary = Crafting.def_of(r).ingredients
		var parts: Array[String] = []
		for k in ing:
			parts.append(("%dx " % ing[k] if int(ing[k]) > 1 else "") + tr(ItemDefs.name_key(StringName(k))))
		b.text = "%s  -  %s" % [tr(ItemDefs.name_key(r)), " + ".join(parts)]
		b.disabled = not Crafting.can_craft(r, have)
	var sel := session.selected()
	var can_act := not session.is_holding() and not sel.is_empty()
	var first_recipe: Control = null
	for r in Crafting.ORDER:
		if not recipe_buttons[r].disabled:
			first_recipe = recipe_buttons[r]
			break
	grid_view.focus_neighbor_right = grid_view.get_path_to(first_recipe) if first_recipe != null else NodePath()
	grid_view.focus_neighbor_bottom = grid_view.get_path_to(btn_use) if can_act else NodePath()
	btn_use.disabled = not can_act
	btn_combine.disabled = not can_act
	btn_rotate.disabled = e.is_empty()
	_refresh_equip_button()

## The Equip button: "Equip" / "Unequip" for the selected tool; disabled for materials.
func _refresh_equip_button() -> void:
	if btn_equip == null:
		return
	var can := not session.is_holding() and session.is_selected_equippable()
	btn_equip.disabled = not can
	btn_equip.text = tr("inv_unequip") if can and session.is_selected_equipped() else tr("inv_equip")

func _on_acted(code: StringName) -> void:
	var text := ""
	match code:
		&"picked", &"placed", &"merged", &"rotated", &"none":
			if code == &"rotated" or code == &"merged":
				ZUI.snd_move()
			elif code == &"picked":
				AudioManager.play_sfx(&"ui_move", null, -5.0)
			elif code == &"placed":
				ZUI.snd_confirm()
		&"crafted":
			text = tr("inv_msg_crafted") % tr(ItemDefs.name_key(session.event_arg))
		&"used":
			text = tr("inv_msg_used")
		&"equipped":
			text = tr("inv_msg_equipped") % tr(ItemDefs.name_key(session.event_arg))
			if WeaponRules.is_trap_critical(session.event_arg):
				text += " " + tr("inv_msg_trap_item")
			ZUI.snd_confirm()
		&"unequipped":
			text = tr("inv_msg_unequipped") % tr(ItemDefs.name_key(session.event_arg))
			ZUI.snd_back()
		&"combine_start":
			text = tr("inv_msg_combine")
			ZUI.snd_move()
		&"blocked":
			text = tr("inv_msg_blocked")
			ZUI.snd_denied()
		&"full":
			text = tr("inv_msg_full")
			ZUI.snd_denied()
		&"full_health":
			text = tr("inv_msg_healthy")
			ZUI.snd_denied()
		&"unusable":
			text = tr("inv_msg_unusable")
			ZUI.snd_denied()
	if text != "":
		msg_label.text = text
		_msg_t = 3.0

func _on_crafted(recipe: StringName) -> void:
	ChapterState.note_crafted(recipe)
	AudioManager.play_sfx(&"craft")

func _on_used(_id: StringName, _healed: float) -> void:
	AudioManager.play_sfx(&"pickup", null, -4.0)

func _process(delta: float) -> void:
	if _msg_t > 0.0:
		_msg_t -= delta
		msg_label.modulate.a = clampf(_msg_t, 0.0, 1.0)
		if _msg_t <= 0.0:
			msg_label.text = ""
			msg_label.modulate.a = 1.0

func _fill_clues() -> void:
	for c in clues_box.get_children():
		c.queue_free()
	var entries := ChapterState.journal.entries()
	if entries.is_empty():
		var l := Label.new()
		l.text = tr("journal_empty")
		l.add_theme_font_size_override("font_size", ZUI.font_size(26))
		l.add_theme_color_override("font_color", ZUI.TEXT_DIM)
		clues_box.add_child(l)
		return
	for e in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var is_note := Journal.NOTES.has(e) or e == &"trail"
		var ib := PanelContainer.new()
		ib.add_theme_stylebox_override("panel", ZUI.box(Color(0.2, 0.15, 0.08, 0.95), ZUI.GOLD_DIM, 1))
		ib.custom_minimum_size = Vector2(64, 64)
		var t := TextureRect.new()
		t.texture = load(PropLib.icon_path(&"scroll" if is_note else &"clue_stone"))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(56, 56)
		ib.add_child(t)
		row.add_child(ib)
		var l := Label.new()
		l.text = tr(Journal.entry_key(e))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", ZUI.font_size(24))
		l.add_theme_color_override("font_color", ZUI.TEXT)
		row.add_child(l)
		clues_box.add_child(row)

func show_page(i: int) -> void:
	_page_backpack.visible = i == 0
	_page_clues.visible = i == 1
	frame.tabs.current = i
	if i == 0:
		grid_view.grab_focus()
	else:
		_fill_clues()

func close() -> void:
	if _closing:
		return
	_closing = true
	session.cancel()  # a held item goes back where it came from
	ZUI.snd_back()
	closed.emit()

func _input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"inventory"):  # Tab would otherwise move the focus
		get_viewport().set_input_as_handled()
		close()

func _unhandled_input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if not session.cancel():
			close()
	elif frame.tabs.handle_input(event):
		get_viewport().set_input_as_handled()
