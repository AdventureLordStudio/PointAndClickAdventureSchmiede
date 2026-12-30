class_name TestV20Part2PopupsAndPlayer
extends RefCounted

## Umfassende Tests für Teil 2 von 2 ("Point&Click Adventure Schmiede v2.0 Relaise 001"):
## 1. Genau 8 feste Aktionen (Gehe..Schließe + Weiter) + automatische 7-Button-Sperre bei Dialog & Sequenz
## 2. Lizenzfreie Schriften + eigene Projekt-Schriftdatei + pro-Zeile & pro-Charakter Schrift/Farbe/Umrandung
## 3. Prolog, Epilog, einzeln gespeicherte Zwischensequenzen (<projekt>/cutscenes/<name>.json),
##    Direkt-Test einzelner Sequenzen & "Nur Epilog testen" (saubere Rückkehr)
## 4. Datengetriebenes Startmenü (<projekt>/startmenu.json) nur für den Player inkl. Laufgeschwindigkeit & 0..N Kapitel
## 5. Alle 5 klassischen 90er-Inventar-Schablonen (10–12 Slots) + 16 Audio-Kategorie-Ordner + pitch_scale
## 6. Speicherbare Rätsel-Profile (<projekt>/profiles/*.json): Typ Reihenfolge (15 Schritte) & Typ Slot-Einsetzen (7 Kristalle)


static func run(assert_fn: Callable, tmp_base: String, lock_mgr: Node, tree_root: Node) -> void:
	print("\n[41] v2.0 Relaise 001 (Teil 2): 8 Aktionen+Sperre, Schriften, Prolog/Epilog/Sequenzen, Startmenü, 5 90er-Stile, Audio & Rätsel-Profile")
	var tmp_dir := tmp_base.path_join("test_v20_part2_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	var res := ProjectRepository.create_new_project(tmp_dir, "V2 Part2 Test", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	assert_fn.call(bool(res["ok"]), "Projekt für Teil-2-Tests angelegt")
	var bundle: Dictionary = res["bundle"]

	# 1. Alle 16 Audio-Kategorie-Ordner wurden automatisch im Projekt angelegt
	for sub in AppConstants.AUDIO_FOLDER_CATEGORIES:
		var rel_folder := str(sub["folder"])
		assert_fn.call(DirAccess.dir_exists_absolute(tmp_dir.path_join(rel_folder)), "Audio-Ordner existiert: %s" % rel_folder)

	# 2. Alle 5 klassischen 90er-Inventar-Schablonen + 10..12 Slots
	var styles := UiStyleDocument.get_styles(bundle)
	assert_fn.call(styles.size() >= 5, "Mindestens 5 sofort wählbare 90er-Inventar-Schablonen vorhanden")
	var style_names: Array[String] = []
	for st in styles:
		style_names.append(str(st.get("name", "")))
	for expected in ["Ocker-Stein", "Dunkelblau-Metall", "Holz-Pergament", "Fantasy", "Horror"]:
		var found := false
		for sn in style_names:
			if sn.find(expected) >= 0:
				found = true
				break
		assert_fn.call(found, "90er-Inventar-Schablone vorhanden: %s" % expected)
	assert_fn.call(int(styles[0].get("inventory_slot_count", 0)) >= 10 and int(styles[0].get("inventory_slot_count", 0)) <= 12, "Standard-Slotanzahl im Bereich 10–12")

	# 3. Prolog, Epilog & einzeln gespeicherte Zwischensequenz mit eigener Schrift/Farbe/Umrandung pro Zeile
	var prolog := StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
	var pstep := StorySequenceDocument.add_step(prolog, "Vor langer Zeit begann ein Abenteuer …")
	pstep["font_id"] = "classic_serif"
	pstep["font_size"] = 26
	pstep["text_color"] = "#FFE066"
	pstep["outline_color"] = "#111111"
	pstep["outline_size"] = 4

	var epilog := StorySequenceDocument.get_chapter_epilog(bundle, "chap_01")
	var estep := StorySequenceDocument.add_step(epilog, "Und so fand die Reise ein glückliches Ende.")
	estep["font_id"] = "fantasy_serif"
	estep["font_size"] = 24
	estep["text_color"] = "#86EFAC"
	estep["outline_color"] = "#052E16"
	estep["outline_size"] = 3

	var named_cut := StorySequenceDocument.create_named_cutscene(bundle, "Geheimtuer Oeffnet")
	var cut_id := str(named_cut["id"])
	named_cut["steps"][0]["text"] = "Die geheime Wand schiebt sich lautlos beiseite."
	named_cut["steps"][0]["font_id"] = "horror_brush"
	named_cut["steps"][0]["outline_size"] = 5

	# 4. Startmenü (<projekt>/startmenu.json) mit 2 Kapiteln & Laufgeschwindigkeit
	var sm := StartMenuDocument.ensure_startmenu(bundle)
	sm["title_text"] = "Das Geheimnis der Insel"
	sm["background_color"] = "#0F172A"
	sm["button_texts"]["new_game"] = "Abenteuer starten"
	sm["show_walk_speed_option"] = true
	sm["default_walk_speed"] = "fast"
	sm["chapters"] = [
		{"chapter_id": "chap_01", "label": "Kapitel 1 – Der Strand", "allow_prolog_start": true, "allow_load_save": true},
		{"chapter_id": "chap_02", "label": "Kapitel 2 – Der Turm", "allow_prolog_start": false, "allow_load_save": true},
	]

	# 5. Speicherbare Rätsel-Profile (<projekt>/profiles/*.json): Reihenfolge (15 Schritte) & Slot-Einsetzen (7 Kristalle)
	var seq_prof := PuzzleProfileDocument.create_sequence_profile("Zwei Saeulen 15")
	var seq_pid := PuzzleProfileDocument.upsert_profile(bundle, seq_prof)
	var slot_prof := PuzzleProfileDocument.create_slot_insert_profile("Sieben Kristalle")
	var slot_pid := PuzzleProfileDocument.upsert_profile(bundle, slot_prof)

	# Projekt speichern & komplett neu laden -> Dateien müssen exakt auf Platte existieren!
	var save_res := ProjectRepository.save_project(bundle)
	assert_fn.call(bool(save_res["ok"]), "Teil-2-Projekt erfolgreich gespeichert")
	assert_fn.call(FileAccess.file_exists(tmp_dir.path_join("startmenu.json")), "startmenu.json wurde gespeichert")
	assert_fn.call(FileAccess.file_exists(tmp_dir.path_join("chapters/kapitel_01/prolog.json")), "chapters/kapitel_01/prolog.json gespeichert")
	assert_fn.call(FileAccess.file_exists(tmp_dir.path_join("chapters/kapitel_01/epilog.json")), "chapters/kapitel_01/epilog.json gespeichert")
	assert_fn.call(FileAccess.file_exists(tmp_dir.path_join("cutscenes/%s.json" % cut_id)), "Einzelne Zwischensequenz cutscenes/<name>.json gespeichert")
	assert_fn.call(FileAccess.file_exists(tmp_dir.path_join("profiles/%s.json" % seq_pid)), "Reihenfolge-Rätselprofil profiles/<name>.json gespeichert")
	assert_fn.call(FileAccess.file_exists(tmp_dir.path_join("profiles/%s.json" % slot_pid)), "Slot-Rätselprofil profiles/<name>.json gespeichert")

	var reload_res := ProjectRepository.load_project(tmp_dir)
	assert_fn.call(bool(reload_res["ok"]), "Teil-2-Projekt sauber neu geladen")
	var rb: Dictionary = reload_res["bundle"]
	assert_fn.call(str(StartMenuDocument.ensure_startmenu(rb).get("title_text", "")) == "Das Geheimnis der Insel", "startmenu.json Titel nach Neuladen erhalten")
	assert_fn.call((StartMenuDocument.ensure_startmenu(rb).get("chapters", []) as Array).size() == 2, "2 Kapitel im Startmenü nach Neuladen erhalten")
	assert_fn.call((StorySequenceDocument.get_chapter_prolog(rb, "chap_01").get("steps", []) as Array).size() == 1, "Prolog-Schritt nach Neuladen erhalten")
	assert_fn.call(str(StorySequenceDocument.get_chapter_prolog(rb, "chap_01")["steps"][0]["outline_color"]) == "#111111", "Prolog-Umrandungsfarbe pro Zeile erhalten")
	assert_fn.call(not StorySequenceDocument.find_named_cutscene(rb, cut_id).is_empty(), "Benannte Zwischensequenz nach Neuladen vorhanden")
	assert_fn.call(PuzzleProfileDocument.ensure_profiles(rb).has(seq_pid), "Reihenfolge-Rätselprofil nach Neuladen vorhanden")
	assert_fn.call(PuzzleProfileDocument.ensure_profiles(rb).has(slot_pid), "Kristall-Rätselprofil nach Neuladen vorhanden")

	# 6. Laufzeit-Test: Rätsel-Profil Typ "Reihenfolge" (15 Schritte: L,L,L,R,R,L,R,R,R,R,L,L,L,R,R + Fehlversuch-Sperre + Notiz-Entsperrung)
	var test_save := StateSchema.create_empty_save("test_manual", "chap_01", "room_start")
	var rp_seq: Dictionary = PuzzleProfileDocument.ensure_profiles(rb)[seq_pid]
	assert_fn.call((rp_seq["steps"] as Array).size() == 15, "2-Säulen-Vorlage hat exakt 15 Schritte")
	var try1 := PuzzleProfileDocument.evaluate_sequence_input(rp_seq, test_save, "L")
	assert_fn.call(not bool(try1["ok"]) and not bool(try1.get("locked", false)), "1. Fehlversuch ohne Notizen sperrt noch nicht")
	var try2 := PuzzleProfileDocument.evaluate_sequence_input(rp_seq, test_save, "L")
	assert_fn.call(bool(try2.get("locked", false)), "2. Fehlversuch ohne Notizen aktiviert Sperrtext")
	# Jetzt alle benötigten Notizen lesen -> nächster Klick entsperrt mit Entsperrtext!
	test_save["global_state"]["flags"]["notiz_1"] = true
	test_save["global_state"]["flags"]["notiz_2"] = true
	var unlk := PuzzleProfileDocument.evaluate_sequence_input(rp_seq, test_save, "L")
	assert_fn.call(bool(unlk.get("unlocked", false)), "Nach Lesen aller Notizen wird Rätsel sauber entsperrt")
	var last_seq_res: Dictionary = {}
	for sym in PuzzleProfileDocument.DEFAULT_15_STEP_PILLARS:
		last_seq_res = PuzzleProfileDocument.evaluate_sequence_input(rp_seq, test_save, str(sym))
	assert_fn.call(bool(last_seq_res.get("solved", false)), "Alle 15 Schritte in exakter Folge lösen das Reihenfolge-Rätsel")
	assert_fn.call(bool(test_save["global_state"]["flags"].get("raetsel_saeulen_geloest", false)), "Rätsel-Flag nach Lösung gesetzt")

	# 7. Laufzeit-Test: Rätsel-Profil Typ "Slot-Einsetzen" (7 Kristalle: 2x Groß, 5x Klein)
	var rp_slot: Dictionary = PuzzleProfileDocument.ensure_profiles(rb)[slot_pid]
	var wrong_sz := PuzzleProfileDocument.evaluate_slot_insert(rp_slot, test_save, "slot_gross_1", "kristall_klein_1", "small")
	assert_fn.call(bool(wrong_sz.get("wrong_size", false)), "Kleiner Kristall in großem Sockel wird wegen falscher Größe abgewiesen")
	var wrong_sl := PuzzleProfileDocument.evaluate_slot_insert(rp_slot, test_save, "slot_gross_1", "kristall_gross_2", "large")
	assert_fn.call(bool(wrong_sl.get("wrong_slot", false)) and not bool(wrong_sl.get("locked", true)), "Falscher Sockel gleicher Größe rastet nicht ein")
	var slot_res: Dictionary = {}
	for sl in rp_slot["slots"]:
		slot_res = PuzzleProfileDocument.evaluate_slot_insert(rp_slot, test_save, str(sl["slot_id"]), str(sl["expected_item_id"]), str(sl["size"]))
	assert_fn.call(bool(slot_res.get("solved", false)), "Alle 7 Kristalle korrekt eingesetzt lösen das Slot-Rätsel")
	assert_fn.call(bool(test_save["global_state"]["flags"].get("raetsel_kristalle_geloest", false)), "Kristall-Rätsel-Flag gesetzt")

	# 8. Laufzeit-Test: Genau 8 feste Aktions-Buttons + automatische 7-Button-Sperre bei Dialog & Zwischensequenz + Nur-Epilog-Test!
	var pm: Node = tree_root.get_node_or_null("ProjectManager")
	if pm != null:
		pm.current_bundle = rb
		pm.is_project_open = true
	var test_scene: PackedScene = load("res://src/editors/testing/test_mode_panel.tscn")
	var tp: Control = test_scene.instantiate()
	tree_root.add_child(tp)
	tp.refresh_from_project()

	# Einzelne Zwischensequenz direkt abspielen -> alle 7 Aktionen MÜSSEN disabled sein, NUR Weiter aktiv!
	var cut_start: Dictionary = tp.launch_single_cutscene(StorySequenceDocument.find_named_cutscene(rb, cut_id), "chap_01", "room_start")
	assert_fn.call(bool(cut_start["ok"]), "Einzelne Zwischensequenz direkt abspielbar")
	assert_fn.call(tp.session.is_action_bar_locked(), "Aktionssperre während Zwischensequenz aktiv")
	var seven_btns: Array[Button] = [tp.verb_walk_btn, tp.verb_take_btn, tp.verb_use_btn, tp.verb_open_btn, tp.verb_talk_btn, tp.verb_look_btn, tp.verb_close_btn]
	var all_seven_locked := true
	var all_seven_visible := true
	for sb in seven_btns:
		if not sb.disabled:
			all_seven_locked = false
		if not sb.visible:
			all_seven_visible = false
	assert_fn.call(all_seven_visible, "Alle 7 Aktions-Buttons + Weiter sind fest sichtbar (8 Aktionen)")
	assert_fn.call(all_seven_locked, "Alle 7 Aktions-Buttons sind während Zwischensequenz automatisch gesperrt")
	assert_fn.call(not tp.next_dialog_btn.disabled, "NUR der Button „Weiter“ bleibt während Zwischensequenz anklickbar")

	# Klick auf "Weiter" beendet die 1-Schritt-Sequenz -> alle 7 Aktionen werden wieder freigegeben!
	tp.session.advance_active_dialog_or_sequence()
	tp._refresh_live_ui()
	assert_fn.call(not tp.session.is_action_bar_locked(), "Nach Ende der Zwischensequenz ist Aktionssperre wieder frei")
	var all_seven_unlocked := true
	for sb in seven_btns:
		if sb.disabled:
			all_seven_unlocked = false
	assert_fn.call(all_seven_unlocked, "Alle 7 Aktions-Buttons nach Sequenzende wieder freigegeben")

	# Test-Modus "Nur Epilog testen" spielt Epilog ab & feuert epilog_test_closed sauber beim Beenden!
	var epilog_closed_flag := [false]
	tp.epilog_test_closed.connect(func() -> void: epilog_closed_flag[0] = true)
	tp.launch_quick_test_mode("chap_01", "room_start", "epilog_only")
	assert_fn.call(tp.session.phase == "epilog", "Nur-Epilog-Test startet direkt in Phase epilog")
	assert_fn.call(tp.session.is_story_sequence_active(), "Epilog-Schrittsequenz aktiv")
	tp.session.advance_active_dialog_or_sequence()
	assert_fn.call(epilog_closed_flag[0], "Nur-Epilog-Test signalisiert saubere Rückkehr in den Editor")

	tp.session.stop_session()
	tree_root.remove_child(tp)
	tp.free()

	# 9. Eigenständiger Player lädt Projektordner, zeigt Startmenü aus startmenu.json & übernimmt Laufgeschwindigkeit!
	var player_scene: PackedScene = load("res://src/runtime/standalone_player.tscn")
	var sp: Control = player_scene.instantiate()
	tree_root.add_child(sp)
	var boot: Dictionary = sp.boot_from_game_dir(tmp_dir, tmp_dir.path_join("player_saves"))
	assert_fn.call(bool(boot["ok"]), "Eigenständiger Player lädt beliebigen Projektordner")
	assert_fn.call(sp.title_overlay.visible, "Player zeigt beim Start das konfigurierte Startmenü aus startmenu.json")
	assert_fn.call(sp.game_title_label.text == "Das Geheimnis der Insel", "Player zeigt Titel aus startmenu.json")
	assert_fn.call(sp.new_game_btn.text == "Abenteuer starten", "Player zeigt Button-Text aus startmenu.json")
	assert_fn.call(sp.chapter_buttons_vbox.get_child_count() == 2, "Player zeigt dynamisch alle 2 Kapitel aus startmenu.json")
	assert_fn.call(sp.walk_speed_row.visible, "Player zeigt Laufgeschwindigkeits-Auswahl aus startmenu.json")
	assert_fn.call(int(roundf(sp.session.mover.walk_speed)) == 340, "Laufgeschwindigkeit 'Schnell' (340 px/s) aus startmenu.json übernommen")

	sp.session.stop_session()
	tree_root.remove_child(sp)
	sp.free()

	# 10. SingleWindowShell instanziieren: 2-reihige Kopfzeile (<=76 px), Werkzeuge-Menü (13 Punkte), 3-Spalten-Layout (200 px / Mitte >=65% / 250 px)!
	var shell_scene: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var shell: Control = shell_scene.instantiate()
	shell.theme = AppTheme.build_theme(13)
	shell.size = Vector2(1920, 1080)
	tree_root.add_child(shell)
	assert_fn.call(shell.test_with_prolog_btn != null and shell.test_without_prolog_btn != null and shell.test_epilog_only_btn != null, "Alle 3 Direkt-Testbuttons in der Kopfzeile vorhanden")
	assert_fn.call(shell.tools_menu_btn.get_popup().item_count >= 14, "Kompaktes Werkzeuge-Menü enthält alle 14 Popup-Werkzeuge (inkl. ObjektNPC)")
	assert_fn.call(int(shell.left_tools_scroll.custom_minimum_size.x) == 200, "Linke Werkzeugleiste hat exakt 200 px Breite")
	assert_fn.call(int(shell.inspector_scroll.custom_minimum_size.x) == 250, "Rechte Eigenschaften-Leiste hat exakt 250 px Breite")
	var hdr_min_h: float = shell.header_panel.get_combined_minimum_size().y
	assert_fn.call(hdr_min_h <= 76.0, "2-reihige Kopfzeile bleibt schlank (%.0f px <= 76 px)" % hdr_min_h)
	var stage_w := 1920.0 - 200.0 - 250.0 - 12.0
	var stage_h := 1080.0 - hdr_min_h - 32.0
	var stage_share := (stage_w * stage_h) / (1920.0 * 1080.0)
	assert_fn.call(stage_share >= 0.65, "1024×768-Kulissenfeld nutzt mindestens 65%% der Fensterfläche (%.1f%%)" % (stage_share * 100.0))
	for ppath in [
		"res://src/editors/story/story_sequence_editor_panel.tscn",
		"res://src/editors/startmenu/start_menu_editor_panel.tscn",
		"res://src/editors/puzzle/puzzle_profile_panel.tscn",
		"res://src/editors/audio/audio_browser_panel.tscn",
	]:
		var ps: PackedScene = load(ppath)
		assert_fn.call(ps != null, "Teil-2-Popup-Szene ladbar: %s" % ppath)
		if ps != null:
			var inst: Node = ps.instantiate()
			tree_root.add_child(inst)
			if inst.has_method("refresh_from_project"):
				inst.refresh_from_project()
			tree_root.remove_child(inst)
			inst.free()
	tree_root.remove_child(shell)
	shell.free()

	if lock_mgr != null and lock_mgr.is_locked():
		lock_mgr.force_unlock_all("test_cleanup")
