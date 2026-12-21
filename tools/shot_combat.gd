extends SceneTree
## Screenshots of the v0.6-B combat HUD and held items (software GL):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/shot_combat.gd -- item=silver_stake out=/tmp/s
##   [phase=idle|windup|recover|apply] [p=0.5] [minion=1] [fire=1] [salt=1] [nails=1] [hp=40] [lang=pt_BR] [screen=inventory]
## item = silver_stake | salt_ring | fire_flask | iron_nails | bandage | none. The hotbar shows every tool, the item is selected.
func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var GS = load("res://scripts/core/game_settings.gd")
	GS.load_settings()
	GS.path = "user://shot_settings.cfg"
	GS.locale = a.get("lang", "en")
	GS.text_size = 0
	GS.save_settings()
	GS.apply()
	var CS = root.get_node("ChapterState")
	CS.reset()
	for id in ["silver_stake", "salt_ring", "fire_flask", "iron_nails", "bandage"]:
		CS.grid.add(StringName(id), 1)
	CS.grid.add(&"fire_flask", 1)
	var item: String = a.get("item", "silver_stake")
	for id in ["silver_stake", "fire_flask", "salt_ring", "bandage"]:
		CS.equip(StringName(id))
	if item == "none":
		CS.hotbar.select(-1)
	elif item != "":
		CS.equip(StringName(item))
	if a.has("hp"):
		CS.vitals.health = float(a.hp)
	var node: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(node)
	current_scene = node
	for i in 8:
		await process_frame
	var p: Node = node.level.get_node("Player")
	p.set_physics_process(false)
	p.combat.set_physics_process(false)
	var ms = node.level.find_child("Minions", true, false)
	if ms != null:
		ms.queue_free()
	if a.has("minion"):
		var m: Node3D = load("res://scenes/minion.tscn").instantiate()
		node.level.add_child(m)
		m.global_position = p.global_position + Vector3(0.0, 0.0, -3.0).rotated(Vector3.UP, p.rotation.y)
		m.set_physics_process(false)
		m.health.damage(30.0)
		m.rig.set_mode(&"idle")
		m.rig.snap()
	if a.has("fire"):
		var z := FireZone.new()
		node.level.add_child(z)
		z.global_position = p.global_position + Vector3(0.0, 0.0, -4.0).rotated(Vector3.UP, p.rotation.y)
	if a.has("salt"):
		var r := SaltRing.new()
		node.level.add_child(r)
		r.global_position = p.global_position
		r.radius = 2.5
	if a.has("nails"):
		var c := Caltrops.new()
		node.level.add_child(c)
		c.global_position = p.global_position + Vector3(0.0, 0.0, -3.0).rotated(Vector3.UP, p.rotation.y)
	if a.get("screen", "") == "inventory":
		node.open_inventory()
		node._inv.session.set_cursor(0, 0)
		node._inv._refresh()
	var phase := StringName(a.get("phase", "idle"))
	var prog := float(a.get("p", "0.5"))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(a.get("wait", "1500")):
		await process_frame
		var id: StringName = CS.hotbar.equipped()
		p.combat.held_view.update(0.016, WeaponRules.style_of(id), phase, prog, 0.0)
	var img := root.get_texture().get_image()
	img.save_png(str(a.get("out", "/tmp/s")) + ".png")
	print("saved ", img.get_size())
	quit()
