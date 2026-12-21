class_name PauseMenu
extends Control
## Pause screen in the same parchment-and-gold frame as the options: a vertical menu on the left
## (Resume, Inventory, Journal, Save, Options, Main Menu; mouse hover / click, keyboard and gamepad) and the
## current goal plus vitals on the right. Esc / gamepad B / Start resume the game.

signal resume_requested
signal inventory_requested
signal journal_requested
signal save_requested
signal options_requested
signal menu_requested

const ENTRIES: Array[Dictionary] = [
	{"id": &"resume", "glyph": &"resume", "key": "pause_resume"},
	{"id": &"inventory", "glyph": &"bag", "key": "pause_inventory"},
	{"id": &"journal", "glyph": &"journal", "key": "pause_journal"},
	{"id": &"save", "glyph": &"save", "key": "pause_save"},
	{"id": &"options", "glyph": &"options", "key": "menu_options"},
	{"id": &"menu", "glyph": &"menu", "key": "pause_menu"}]

var frame: ZFrame
var buttons := {}
var goal_label: Label
var goal_heading: Label
var vitals_heading: Label
var health_bar: ZBar
var stamina_bar: ZBar
var vitals: Vitals

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame = ZFrame.new(false)
	add_child(frame)
	frame.close_button.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 56)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.body.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size = Vector2(430, 0)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left)
	for e in ENTRIES:
		var b := ZButton.new()
		b.glyph_kind = e.glyph
		b.name = "Btn_" + str(e.id)
		b.pressed.connect(_emit.bind(e.id))
		left.add_child(b)
		buttons[e.id] = b
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right)
	goal_heading = _heading(right)
	goal_label = Label.new()
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_label.add_theme_font_size_override("font_size", ZUI.font_size(28))
	goal_label.add_theme_color_override("font_color", ZUI.TEXT)
	goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(goal_label)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 26)
	right.add_child(sp)
	vitals_heading = _heading(right)
	health_bar = ZBar.new()
	health_bar.custom_minimum_size = Vector2(360, 34)
	right.add_child(health_bar)
	stamina_bar = ZBar.new()
	stamina_bar.glyph = &"bolt"
	stamina_bar.color_a = Color(0.95, 0.8, 0.35)
	stamina_bar.color_b = Color(0.55, 0.42, 0.12)
	stamina_bar.custom_minimum_size = Vector2(360, 34)
	right.add_child(stamina_bar)
	retranslate()

func _heading(parent: Node) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", ZUI.title_font())
	l.add_theme_font_size_override("font_size", ZUI.font_size(26))
	l.add_theme_color_override("font_color", ZUI.GOLD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func retranslate() -> void:
	frame.title_label.text = tr("pause_title")
	frame.hint_label.text = tr("pause_hint")
	for e in ENTRIES:
		buttons[e.id].text = tr(e.key)
	goal_heading.text = tr("journal_goal")
	vitals_heading.text = tr("pause_condition")

## Fills the right-hand side and focuses Resume.
func open(goal_text: String, p_vitals: Vitals) -> void:
	retranslate()
	vitals = p_vitals
	goal_label.text = goal_text if goal_text != "" else tr("journal_empty")
	_sync_bars()
	health_bar.snap()
	stamina_bar.snap()
	visible = true
	buttons.resume.grab_focus()

func _sync_bars() -> void:
	if vitals == null:
		return
	health_bar.fraction = vitals.health_fraction()
	health_bar.value_text = "%d / %d" % [ceili(vitals.health), int(Vitals.MAX_HEALTH)]
	stamina_bar.fraction = vitals.stamina_fraction()
	stamina_bar.value_text = "%d / %d" % [ceili(vitals.stamina), int(Vitals.MAX_STAMINA)]

func _emit(id: StringName) -> void:
	match id:
		&"resume": resume_requested.emit()
		&"inventory": inventory_requested.emit()
		&"journal": journal_requested.emit()
		&"save": save_requested.emit()
		&"options": options_requested.emit()
		&"menu": menu_requested.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		ZUI.snd_back()
		resume_requested.emit()
	elif event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		inventory_requested.emit()
	elif event.is_action_pressed(&"journal"):
		get_viewport().set_input_as_handled()
		journal_requested.emit()
