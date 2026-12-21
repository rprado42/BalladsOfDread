extends GutTest

func _rows() -> Dictionary:
	var out := {}
	var f := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	assert_not_null(f)
	var header := f.get_csv_line()
	assert_eq(header, PackedStringArray(["keys", "en", "pt_BR"]))
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() >= 3 and r[0] != "":
			out[r[0]] = r
	return out

func _scan(dir: String, acc: Dictionary) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var txt := FileAccess.get_file_as_string(dir.path_join(f))
			var rx := RegEx.create_from_string("(?:tr\\(|hint\\(|emit_with_hint\\(|say\\()\\s*&?\"([a-z0-9_]+)\"")
			for m in rx.search_all(txt):
				acc[m.get_string(1)] = true
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), acc)

func test_every_key_has_en_and_ptbr() -> void:
	for k in _rows():
		var r: PackedStringArray = _rows()[k]
		assert_ne(r[1].strip_edges(), "", "%s en" % k)
		assert_ne(r[2].strip_edges(), "", "%s pt_BR" % k)

func test_all_keys_used_in_code_exist() -> void:
	var rows := _rows()
	var used := {}
	_scan("res://scripts", used)
	for k in used:
		assert_true(rows.has(k), "missing key %s" % k)
	var needed: Array[StringName] = [&"trap_missing_weakness", &"trap_partial", &"trap_too_slow", &"death_hint", &"crypt_enter", &"pause_saved"]
	needed.append_array(Narrator.INTRO_KEYS)
	needed.append_array(Narrator.ENDING_KEYS)
	needed.append_array(Narrator.SONG_KEYS)
	for id in StrigoiData.CLUE_WEAKNESS:
		needed.append(StringName("clue_" + str(id)))
	for k in needed:
		assert_true(rows.has(str(k)), "missing key %s" % k)

func test_translation_server_switches_language() -> void:
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	assert_eq(tr("menu_new"), "Novo Jogo")
	assert_eq(tr("trap_partial"), _rows()["trap_partial"][2])
	TranslationServer.set_locale("en")
	assert_eq(tr("menu_new"), "New Game")
	TranslationServer.set_locale(old)
