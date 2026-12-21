extends SceneTree
## Screenshot helper (software GL is fine):
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/shot.gd -- scene=res://scenes/intro.tscn out=/tmp/s times=2,2.5,3
## Saves <out>_<n>.png at each listed time (seconds, cumulative). Optional: lang=pt_BR, large=1, call=method
## (a method name invoked on the scene after the first frame), click=x,y (left click at that point).
func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var scene: String = a.get("scene", "res://scenes/intro.tscn")
	var out: String = a.get("out", "/tmp/shot")
	var times: PackedStringArray = str(a.get("times", "2")).split(",")
	var GS = load("res://scripts/core/game_settings.gd")
	GS.load_settings()
	if a.has("lang"):
		GS.locale = a["lang"]
	if a.has("large"):
		GS.text_size = 1
	GS.apply()
	var node: Node = load(scene).instantiate()
	root.add_child(node)
	current_scene = node
	await process_frame
	if a.has("call"):
		for m in str(a["call"]).split(","):
			node.call(m)
	if a.has("say"):  # make a Game's narrator speak a locale key
		node.narrator.say(StringName(a["say"]))
	var t0 := Time.get_ticks_msec()
	var elapsed := 0.0
	var n := 0
	for ts in times:
		var target := float(ts)
		while elapsed < target:
			await process_frame
			elapsed = (Time.get_ticks_msec() - t0) / 1000.0
		await process_frame
		var img := root.get_texture().get_image()
		img.save_png("%s_%d.png" % [out, n])
		print("saved ", out, "_", n, " t=", snappedf(elapsed, 0.01), " ", img.get_size())
		n += 1
	quit()
