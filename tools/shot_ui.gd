extends SceneTree
## Screenshots of the game HUD and menus (software GL):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/shot_ui.gd -- screen=inventory out=/tmp/s [tab=1] [lang=pt_BR] [large=1] [seed=1] [say=<key>] [focus=<NodeName>]
## screen = hud | hurt | pause | options | inventory | clues | confirm | title_options. seed=1 fills the backpack and some clues.
func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var GS = load("res://scripts/core/game_settings.gd")
	GS.load_settings()
	GS.path = "user://shot_settings.cfg"  # Game reloads the settings file on start: save the wanted ones there
	GS.locale = a.get("lang", "en")
	GS.text_size = 1 if a.has("large") else 0
	GS.save_settings()
	GS.apply()
	var CS = root.get_node("ChapterState")
	CS.reset()
	if a.has("seed"):
		for id in ["silver", "salt", "salt", "wood", "wood", "cloth", "cloth", "cloth", "oil", "iron"]:
			CS.grid.add(StringName(id), 1)
		CS.grid.add(&"bandage")
		CS.grid.add(&"silver_stake")
		for c in [&"silver_pistol_mark", &"salt_circle_door"]:
			CS.registry.add(c)
		for e in [&"woke", &"trail", &"note_door", &"note_scratch"]:
			CS.journal.record(e)
	var scr: String = a.get("screen", "hud")
	var node: Node
	if scr == "title_options":
		node = load("res://scenes/main_menu.tscn").instantiate()
	else:
		node = load("res://scenes/game.tscn").instantiate()
	root.add_child(node)
	current_scene = node
	for i in 8:
		await process_frame
	if scr != "title_options":
		var g: Node = node
		var p: Node = g.level.get_node("Player")
		p.set_physics_process(false)
		var ms = g.level.find_child("Minions", true, false)
		if ms != null:
			ms.queue_free()
		if a.has("hp"):
			CS.vitals.health = float(a.hp)
		if a.has("stam"):
			CS.vitals.stamina = float(a.stam)
		match scr:
			"hurt":
				g._flash.hit(30.0)
			"pause":
				g.set_paused(true)
			"options":
				g.set_paused(true)
				g._on_options()
				if a.has("tab"):
					g._opts.frame.tabs.select(int(a.tab))
			"inventory", "clues":
				g.open_inventory()
				if scr == "clues":
					g._inv.frame.tabs.select(1)
				if a.has("hold"):
					g._inv.session.set_cursor(0, 0)
					g._inv.session.confirm()
					g._inv.session.set_cursor(3, 3)
			"confirm":
				g._confirm_open = true
				g._confirm.open(g.tr("autocraft_title"), g.tr("autocraft_text") % "Silver Stake, Salt Ring", g.tr("autocraft_yes"), g.tr("autocraft_no"))
		if a.has("say"):  # the Bard speaks a locale key (subtitle plate + portrait)
			g.narrator.say(StringName(a["say"]))
		if a.has("focus"):  # show the interaction prompt for a node of the level (name), e.g. focus=Salt
			var tgt: Node = g.level.find_child(str(a["focus"]), true, false)
			p.sensor.set_physics_process(false)
			p.sensor.set_target(tgt)
		if a.has("toast"):
			g._toasts.push(g.tr("toast_picked") % g.tr("item_salt"))
			g._toasts.push(g.tr("toast_full"), Color(1.0, 0.55, 0.45))
	else:
		node._on_options()
		if a.has("tab"):
			node._opts.frame.tabs.select(int(a.tab))
	var t0 := Time.get_ticks_msec()
	while true:
		await process_frame
		if Time.get_ticks_msec() - t0 > int(a.get("wait", "1400")):
			break
	var img := root.get_texture().get_image()
	img.save_png(str(a.get("out", "/tmp/s")) + ".png")
	print("saved ", img.get_size())
	quit()
