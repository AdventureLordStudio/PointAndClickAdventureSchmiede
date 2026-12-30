extends SceneTree

## Eigenständiges automatisiertes Headless-Testscript für Point&Click Adventure Schmiede v2.0.6.
## Ausführung: godot --headless --path app -s res://tests/test_v2_0_6.gd

const _SELF_CLASS := "TestV206"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_standalone")


func _run_standalone() -> void:
	print("=== Point&Click Adventure Schmiede v2.0.6 – Headless-Prüfung (res://tests/test_v2_0_6.gd) ===")
	var tmp_base := "/tmp/pnc_v206_test_%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(tmp_base)

	var lock_mgr := root.get_node_or_null("ActionLockManager")
	run_checks(Callable(self, "_assert"), tmp_base, lock_mgr, root)

	_cleanup_dir(tmp_base)
	print("\n=== v2.0.6 Testergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FEHLER: " + f)
		quit(1)
	else:
		print("ALLE v2.0.6 PRÜFUNGEN ERFOLGREICH BESTANDEN!")
		quit(0)


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("  [OK] " + label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("  [FEHLER] " + label)


static func run_checks(assert_fn: Callable, tmp_base: String, lock_manager: Node, root_node: Node) -> void:
	print("\n[45] v2.0.6 – Startraum-Fix, Zustände A–H, globale Ausgänge, ObjektNPC, NPC-Gestalten, Weg-Blockade & Einzel-Abschnitt-Test")

	# ------------------------------------------------------------------
	# 1. Fenstertitel & res://version.json -> exakt "Point&Click Adventure Schmiede v2.0.X" (ab v2.0.6)
	# ------------------------------------------------------------------
	var ver_info := AppConstants.load_version_info()
	var expected_title := "Point&Click Adventure Schmiede v%d.%d.%d" % [
		int(ver_info["major"]), int(ver_info["minor"]), int(ver_info["patch"])
	]
	assert_fn.call(
		int(ver_info["major"]) == 2 and (int(ver_info["minor"]) > 0 or int(ver_info["patch"]) >= 6),
		"1. res://version.json enthält gültige v2.0.6+-Version (%s)" % expected_title
	)
	assert_fn.call(
		AppConstants.get_app_title() == expected_title,
		"1. Fenstertitel ergibt exakt „%s“" % expected_title
	)

	# Projekt mit 3 Räumen (Raum 1, Raum 2, Raum 3) anlegen
	var pm := root_node.get_node("ProjectManager")
	var proj_dir := tmp_base.path_join("v206_proj")
	var create_res: Dictionary = pm.create_project(proj_dir, "v206 Test-Adventure", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	assert_fn.call(bool(create_res.get("ok", false)), "Test-Projekt für v2.0.6 angelegt")
	var bundle: Dictionary = pm.current_bundle

	var r1_id := "room_start"
	var r1: Dictionary = bundle["rooms"][r1_id]
	r1["name"] = "Raum 1"
	RoomDocument.set_player_start(r1, Vector2(180.0, 610.0), "right")
	RoomDocument.add_state_walkable_polygon(r1, "A", PackedVector2Array([
		Vector2(60, 480), Vector2(960, 480), Vector2(960, 740), Vector2(60, 740)
	]), "Boden A")
	RoomDocument.add_state_obstacle_rect(r1, "A", Rect2(440, 560, 80, 60), "Stein A")

	var r2 := RoomDocument.create_room_in_bundle(bundle, "Raum 2", "chap_01")
	var r3 := RoomDocument.create_room_in_bundle(bundle, "Raum 3", "chap_01")
	var r3_id := str(r3["id"])
	RoomDocument.set_player_start(r3, Vector2(777.0, 555.0), "left")

	# Startraum der Hauptfigur explizit auf Raum 1 setzen
	CharacterDocument.set_hero_start_room_id(bundle, r1_id)
	assert_fn.call(CharacterDocument.get_hero_start_room_id(bundle) == r1_id, "2. Startraum der Hauptfigur ist Raum 1")

	# ------------------------------------------------------------------
	# 2. Startraum-Bugfix: Editor steht auf Raum 3, Startraum der Hauptfigur ist Raum 1
	#    -> "Ohne Prolog testen" startet in Raum 1 am Startpunkt der Hauptfigur!
	# ------------------------------------------------------------------
	var shell_packed: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var shell: Control = shell_packed.instantiate()
	root_node.add_child(shell)
	shell._active_room_id = r3_id
	shell._load_active_room()
	assert_fn.call(shell._active_room_id == r3_id, "2. Editor zeigt aktuell Raum 3 an")

	shell._run_test_mode("without_prolog")
	var test_win: Window = shell._popup_windows.get("testing", null)
	assert_fn.call(test_win != null and test_win.get_child_count() > 0, "2. Test-Fenster erfolgreich geöffnet")
	var test_panel := test_win.get_child(0)
	var sess: AdventureSession = test_panel.session
	assert_fn.call(
		str(sess.save_data.get("current_room_id", "")) == r1_id,
		"2. „Ohne Prolog testen“ startet in Raum 1 (Startraum der Hauptfigur), NICHT in Raum 3"
	)
	assert_fn.call(
		sess.mover.position.distance_to(Vector2(180.0, 610.0)) < 2.0,
		"2. Hauptfigur steht beim Start exakt am Startpunkt von Raum 1 (180, 610)"
	)
	test_panel.stop_for_shutdown()
	if is_instance_valid(test_win):
		test_win.hide()

	# ------------------------------------------------------------------
	# 3. Zustände A–H trennen Ausgänge, Objekte, Gegenstände, NPCs & ObjektNPCs sauber nach aktivem Flag
	# ------------------------------------------------------------------
	RoomDocument.ensure_v2_room_fields(r1)
	assert_fn.call(RoomDocument.ROOM_STATE_KEYS.size() == 8 and RoomDocument.ROOM_STATE_KEYS.has("H"), "3. Alle 8 Kulissen-Zustände A bis H vorhanden")
	RoomDocument.set_state_condition(r1, "C", "bruecke_gebaut", true, 30)
	RoomDocument.set_state_condition(r1, "G", "geheimtuer_offen", true, 70)

	var obj_a := RoomDocument.add_gray_field(r1, "Altes Brett A", Rect2(100, 300, 120, 80), "A")
	var obj_g := RoomDocument.add_gray_field(r1, "Geheimhebel G", Rect2(600, 300, 120, 80), "G")
	var item_def := ItemDocument.create_item_in_bundle(bundle, "Goldener Ring", "Glänzt im Zustand G")
	var item_field_g := RoomDocument.add_item_field(r1, item_def, Rect2(720, 500, 60, 60), "G")
	var ex_a := RoomDocument.add_exit_from_template(r1, "tuer", Rect2(860, 420, 90, 160), str(r2["id"]), "A")
	var ex_g := RoomDocument.add_exit_from_template(r1, "tunnel", Rect2(420, 360, 100, 140), r3_id, "G")

	var guard_char := CharacterDocument.create_character_in_bundle(bundle, "Torwächter", false, "#38BDF8")
	CharacterDocument.set_visual_state(guard_char, "normal", "Normal", "assets/characters/wache_normal.png")
	CharacterDocument.set_visual_state(guard_char, "duester", "Düster", "assets/characters/wache_duester.png")
	CharacterDocument.add_visual_state_rule(guard_char, "wache_misstrauisch", true, "duester")

	var npc_a := RoomDocument.add_npc_to_room(r1, "Torwächter", str(guard_char["id"]), Vector2(820, 610), "left", "A")
	var npc_g := RoomDocument.add_npc_to_room(r1, "Geist G", str(guard_char["id"]), Vector2(220, 560), "right", "G")
	var onpc_a := ObjectNpcDocument.create_object_npc("Krähe A", Vector2(200, 140), "A")
	RoomDocument.add_object_npc(r1, onpc_a)
	var onpc_g := ObjectNpcDocument.create_object_npc("Fledermaus G", Vector2(740, 110), "G")
	RoomDocument.add_object_npc(r1, onpc_g)

	# Prüfen: Ohne Flags -> Zustand A; mit Flag bruecke_gebaut -> C; mit Flag geheimtuer_offen -> G (Priorität H..B)
	assert_fn.call(RoomDocument.evaluate_active_room_state(r1, {}) == "A", "3. Ohne gesetzte Flags ist Hauptzustand A aktiv")
	assert_fn.call(RoomDocument.evaluate_active_room_state(r1, {"bruecke_gebaut": true}) == "C", "3. Flag bruecke_gebaut schaltet Raum auf Zustand C")
	assert_fn.call(RoomDocument.evaluate_active_room_state(r1, {"bruecke_gebaut": true, "geheimtuer_offen": true}) == "G", "3. Höherer Zustand G (Priorität H→B) gewinnt vor C")

	assert_fn.call(
		RoomDocument.is_active_in_room_state(obj_a, "A") and not RoomDocument.is_active_in_room_state(obj_a, "G"),
		"3. Objekt-Feld A ist nur in Zustand A aktiv"
	)
	assert_fn.call(
		RoomDocument.is_active_in_room_state(obj_g, "G") and not RoomDocument.is_active_in_room_state(obj_g, "A"),
		"3. Objekt-Feld G ist nur in Zustand G aktiv"
	)
	assert_fn.call(
		RoomDocument.is_active_in_room_state(item_field_g, "G") and not RoomDocument.is_active_in_room_state(item_field_g, "A"),
		"3. Gegenstands-Feld G ist nur in Zustand G aktiv"
	)
	assert_fn.call(
		RoomDocument.is_active_in_room_state(ex_a, "A") and not RoomDocument.is_active_in_room_state(ex_a, "G") and RoomDocument.is_active_in_room_state(ex_g, "G") and not RoomDocument.is_active_in_room_state(ex_g, "A"),
		"3. Ausgänge trennen sich sauber zwischen Zustand A und G"
	)
	assert_fn.call(
		RoomDocument.is_active_in_room_state(npc_a, "A") and not RoomDocument.is_active_in_room_state(npc_g, "A") and RoomDocument.is_active_in_room_state(npc_g, "G"),
		"3. NPCs trennen sich sauber zwischen Zustand A und G"
	)

	# Laufzeit-Prüfung: Betreten mit Flag geheimtuer_offen lädt NUR Zustand G & nur ObjektNPC G!
	var s_state := AdventureSession.new()
	s_state.start_test_session(bundle, {
		"room_id": r1_id,
		"skip_prolog": true,
		"initial_flags": {"geheimtuer_offen": true},
	}, lock_manager)
	assert_fn.call(s_state.get_active_room_state_key() == "G", "3. Player aktiviert beim Betreten automatisch Zustand G über Ereignis-Flag")
	assert_fn.call(
		s_state.room_object_npcs.size() == 1 and str(s_state.room_object_npcs[0]["name"]) == "Fledermaus G",
		"3. Player lädt in Zustand G ausschließlich ObjektNPCs aus Zustand G (nicht A)"
	)
	s_state.stop_session()

	# ------------------------------------------------------------------
	# 4. NPC-Gestaltswechsel & allgemeine Weg-Blockade (Text, Flag, Rückkehr zum Startpunkt)
	# ------------------------------------------------------------------
	assert_fn.call(
		CharacterDocument.resolve_visual_state_id(guard_char, {}) == "normal",
		"4. NPC zeigt ohne Flag die Gestalt „normal“"
	)
	assert_fn.call(
		CharacterDocument.resolve_visual_state_id(guard_char, {"wache_misstrauisch": true}) == "duester"
		and CharacterDocument.get_frame_path_for_visual_state(guard_char, "idle_front", 0.0, {"wache_misstrauisch": true}) == "assets/characters/wache_duester.png",
		"4. NPC wechselt per Flag automatisch auf Gestalt „duester“ inkl. zugehörigem Bild"
	)

	RoomDocument.set_entry_blockade(
		npc_a,
		true,
		str(ex_a["id"]),
		"Halt! Hier darf niemand durch.\nKomm erst mit dem Passierschein wieder!",
		"exit_door_tried",
		true,
		true,
		"passierschein_gezeigt",
		true
	)

	var s_block := AdventureSession.new()
	s_block.start_test_session(bundle, {"room_id": r1_id, "skip_prolog": true}, lock_manager)
	# Figur erst weg vom Startpunkt (180, 610) bewegen
	s_block.mover.set_start_position(Vector2(760.0, 610.0), "right")
	var block_res := s_block.walk_to_exit_and_transition(str(ex_a["id"]))
	assert_fn.call(
		bool(block_res.get("blocked", false)) and str(s_block.save_data.get("current_room_id", "")) == r1_id,
		"4. NPC-Wegblockade verhindert Raumwechsel bei Aktion „Gehe“"
	)
	assert_fn.call(
		bool(s_block.save_data["global_state"]["flags"].get("exit_door_tried", false)) == true,
		"4. Wegblockade setzt optionales Ereignis-Flag (exit_door_tried = true)"
	)
	assert_fn.call(
		s_block.dialog_runner.is_active and str(s_block.dialog_runner.current_line_info.get("text", "")).contains("Halt!"),
		"4. Hauptfigur spricht erste Zeile des mehrzeiligen Weigerungstexts"
	)
	s_block.advance_dialog()
	assert_fn.call(
		s_block.dialog_runner.is_active and str(s_block.dialog_runner.current_line_info.get("text", "")).contains("Passierschein"),
		"4. Hauptfigur spricht zweite Zeile des mehrzeiligen Weigerungstexts"
	)
	s_block.advance_dialog()
	assert_fn.call(
		not s_block.dialog_runner.is_active and s_block.mover.is_moving,
		"4. Nach Ende des Weigerungstexts läuft Hauptfigur automatisch zum Startpunkt zurück"
	)
	for _step_i in range(40):
		s_block.advance(0.15)
	assert_fn.call(
		s_block.mover.position.distance_to(Vector2(180.0, 610.0)) < 24.0,
		"4. Hauptfigur erreicht den Startpunkt (180, 610) der Kulisse sauber"
	)
	s_block.stop_session()

	# ------------------------------------------------------------------
	# 5. ObjektNPC: Animiert mehrere Bilder & bewegt sich frei (auch in der Luft) in Kulisse, Prolog, Epilog & Zwischensequenz
	# ------------------------------------------------------------------
	var f1_abs := tmp_base.path_join("kraehe_1.png")
	var f2_abs := tmp_base.path_join("kraehe_2.png")
	var img1 := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img1.fill(Color(0.1, 0.1, 0.15, 1.0))
	img1.save_png(f1_abs)
	var img2 := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img2.fill(Color(0.25, 0.25, 0.35, 1.0))
	img2.save_png(f2_abs)

	var imp1 := ObjectNpcDocument.import_media_as_frames(f1_abs, proj_dir)
	var imp2 := ObjectNpcDocument.import_media_as_frames(f2_abs, proj_dir)
	var crow_frames: Array = []
	crow_frames.append_array(imp1.get("paths", []))
	crow_frames.append_array(imp2.get("paths", []))
	assert_fn.call(crow_frames.size() == 2, "5. ObjektNPC importiert mehrere Einzelbilder erfolgreich")

	# In normaler Kulisse (Start hoch in der Luft Y=90 -> Ziel Y=40, komplett außerhalb der Walkmap!)
	onpc_a["frames"] = crow_frames.duplicate()
	onpc_a["frame_interval_sec"] = 0.2
	onpc_a["behavior"] = "move_to_target"
	onpc_a["start_pos"] = [120.0, 90.0]
	onpc_a["target_pos"] = [620.0, 40.0]
	onpc_a["state_transforms"] = {"A": {"position": [120.0, 90.0], "target_pos": [620.0, 40.0]}}
	onpc_a["move_speed"] = 250.0
	onpc_a["after_reach"] = "stay"
	onpc_a["trigger"] = "on_enter"
	onpc_a["set_flag_name"] = "kraehe_geflogen"

	var s_onpc := AdventureSession.new()
	s_onpc.start_test_session(bundle, {"room_id": r1_id, "skip_prolog": true}, lock_manager)
	var crow_rt: Dictionary = s_onpc.room_object_npcs[0]
	var frame_0 := ObjectNpcDocument.get_current_frame_path(crow_rt)
	s_onpc.advance(0.25)
	var frame_1 := ObjectNpcDocument.get_current_frame_path(crow_rt)
	assert_fn.call(frame_0 != frame_1, "5. ObjektNPC wechselt Bilder automatisch nach eingestelltem Tempo")
	s_onpc.advance(2.2)
	assert_fn.call(
		(crow_rt["pos"] as Vector2).distance_to(Vector2(620.0, 40.0)) < 2.0 and bool(crow_rt["visible"]) and bool(s_onpc.save_data["global_state"]["flags"].get("kraehe_geflogen", false)),
		"5. ObjektNPC fliegt in normaler Kulisse frei durch die Luft (ohne Walkmap) bis Zielpunkt & setzt optionales Flag"
	)

	# ObjektNPC in Prolog, Epilog und Zwischensequenz testen
	var crow_story := ObjectNpcDocument.create_object_npc("Flug-Krähe Story", Vector2(100.0, 80.0))
	crow_story["frames"] = crow_frames.duplicate()
	crow_story["frame_interval_sec"] = 0.2
	crow_story["behavior"] = "move_to_target"
	crow_story["target_pos"] = [500.0, 60.0]
	crow_story["move_speed"] = 200.0
	crow_story["after_reach"] = "hide"

	for skind in ["prolog", "epilog", "cutscene"]:
		var seq: Dictionary
		if skind == "prolog":
			seq = StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
		elif skind == "epilog":
			seq = StorySequenceDocument.get_chapter_epilog(bundle, "chap_01")
		else:
			seq = StorySequenceDocument.create_named_cutscene(bundle, "Vogel-Sequenz")
		var ms := StorySequenceDocument.add_main_step(seq, "Himmel", "")
		StorySequenceDocument.add_object_npc_to_substep(ms["substeps"][0], crow_story.duplicate(true))
		s_onpc.start_story_sequence(seq, "cutscene", (seq["main_steps"] as Array).size() - 1, 0)
		assert_fn.call(not s_onpc.story_object_npcs.is_empty(), "5. ObjektNPC startet automatisch in %s" % skind)
		var srt: Dictionary = s_onpc.story_object_npcs[0]
		s_onpc.advance(0.25)
		var mid_pos: Vector2 = srt["pos"]
		s_onpc.advance(2.5)
		assert_fn.call(
			mid_pos.x > 120.0 and not bool(srt["visible"]),
			"5. ObjektNPC bewegt sich in %s frei in der Luft bis zum Ziel und blendet danach aus" % skind
		)
		s_onpc.advance_story_sequence()
	s_onpc.stop_session()

	# ------------------------------------------------------------------
	# 6. Globale Ausgangs-Vorlagen (user://global_exit_templates.json),
	#    Kopieren A->E ohne Änderung an A, Einzel-Abschnitt-Test stoppt exakt nach Abschnitt
	# ------------------------------------------------------------------
	var prev_custom := GlobalExitTemplates.load_custom_templates()
	var added_res := GlobalExitTemplates.add_custom_template("Geheimgang-Test", "exit_secret", "Zum Geheimgang")
	var added_id := str((added_res.get("template", {}) as Dictionary).get("id", ""))
	assert_fn.call(bool(added_res.get("ok", false)) and FileAccess.file_exists(GlobalExitTemplates.DEFAULT_STORE_PATH), "6. Globale Ausgangs-Vorlagen werden in user://global_exit_templates.json gespeichert")
	var reloaded_all := GlobalExitTemplates.get_all_templates()
	var found_custom := false
	for t in reloaded_all:
		if str(t.get("id", "")) == added_id:
			found_custom = true
			break
	assert_fn.call(found_custom, "6. Eigene Ausgangs-Vorlage steht projektübergreifend in get_all_templates() bereit")
	# Cleanup der Test-Vorlage, damit user:// sauber bleibt
	GlobalExitTemplates.save_custom_templates(prev_custom)

	# Kopieren von Laufbereich & Sperr-Inseln von Zustand A nach Zustand E lässt A unverändert!
	assert_fn.call(RoomDocument.copy_or_link_walkable(r1, "E", "A", false), "6. Laufbereich von Zustand A nach Zustand E kopiert")
	assert_fn.call(RoomDocument.copy_or_link_obstacles(r1, "E", "A", false), "6. Sperr-Inseln von Zustand A nach Zustand E kopiert")
	var cont_a := RoomDocument.get_state_polygon_container(r1, "A")
	var cont_e := RoomDocument.get_state_polygon_container(r1, "E")
	var a_walk_before := (cont_a["walkable_polygons"] as Array).size()
	var a_obst_before := (cont_a["obstacle_polygons"] as Array).size()
	assert_fn.call((cont_e["walkable_polygons"] as Array).size() == a_walk_before and (cont_e["obstacle_polygons"] as Array).size() == a_obst_before, "6. Zustand E enthält die kopierten Walkmap- & Sperr-Polygone aus A")
	# Zustand E gezielt verändern -> Zustand A darf NICHT verändert werden!
	(cont_e["walkable_polygons"] as Array).clear()
	(cont_e["obstacle_polygons"] as Array).clear()
	assert_fn.call(
		(cont_a["walkable_polygons"] as Array).size() == a_walk_before and (cont_a["obstacle_polygons"] as Array).size() == a_obst_before,
		"6. Ändern der Kopie in Zustand E lässt Zustand A komplett unverändert"
	)

	# Einzel-Abschnitt-Test in Prolog, Epilog & Zwischensequenz: stoppt nach exakt dem gewählten Abschnitt!
	var sec_seq := StorySequenceDocument.create_empty_sequence("prolog", "Abschnitt-Test")
	var sm1 := StorySequenceDocument.add_main_step(sec_seq, "Szene 1", "")
	sm1["substeps"][0]["text"] = "Abschnitt 1.1"
	StorySequenceDocument.add_substep(sec_seq, 0, "Abschnitt 1.2")
	var sm2 := StorySequenceDocument.add_main_step(sec_seq, "Szene 2", "")
	sm2["substeps"][0]["text"] = "Abschnitt 2.1"

	var s_sec := AdventureSession.new()
	s_sec.start_test_session(bundle, {"room_id": r1_id, "skip_prolog": true}, lock_manager)
	var single_closed := {"fired": false}
	s_sec.single_section_test_finished.connect(func() -> void: single_closed["fired"] = true)
	# Nur Unterschritt 0.1 („Abschnitt 1.2“) testen -> darf NICHT zu Szene 2 weiterlaufen!
	s_sec.start_story_sequence(sec_seq, "single_section", 0, 1, true, false)
	assert_fn.call(
		s_sec.is_story_sequence_active() and str(s_sec.get_current_story_step().get("text", "")) == "Abschnitt 1.2",
		"6. Einzel-Abschnitt-Test startet exakt beim markierten Unterschritt (Abschnitt 1.2)"
	)
	var has_more := s_sec.advance_story_sequence()
	assert_fn.call(
		not has_more and not s_sec.is_story_sequence_active() and bool(single_closed["fired"]),
		"6. Einzel-Abschnitt-Test stoppt sofort nach dem gewählten Abschnitt und kehrt sauber in den Editor zurück"
	)
	s_sec.stop_session()

	# Button-Beschriftungen in allen 3 Editoren prüfen
	var ed_packed: PackedScene = load("res://src/editors/story/story_sequence_editor_panel.tscn")
	var ed: Control = ed_packed.instantiate()
	root_node.add_child(ed)
	ed.setup_mode("prolog", "chap_01")
	assert_fn.call(
		ed.get_node("%TestThisSeqBtn").text.contains("Ganzen Prolog testen") and ed.get_node("%TestFromSelectedBtn").text.contains("Nur gewählten Abschnitt testen"),
		"6. Prolog-Editor zeigt „Ganzen Prolog testen“ und „Nur gewählten Abschnitt testen“"
	)
	ed.setup_mode("epilog", "chap_01")
	assert_fn.call(
		ed.get_node("%TestThisSeqBtn").text.contains("Ganzen Epilog testen") and ed.get_node("%TestFromSelectedBtn").text.contains("Nur gewählten Abschnitt testen"),
		"6. Epilog-Editor zeigt „Ganzen Epilog testen“ und „Nur gewählten Abschnitt testen“"
	)
	ed.setup_mode("cutscene", "chap_01")
	assert_fn.call(
		ed.get_node("%TestThisSeqBtn").text.contains("Ganze Zwischensequenz testen") and ed.get_node("%TestFromSelectedBtn").text.contains("Nur gewählten Abschnitt testen"),
		"6. Zwischensequenzen-Editor zeigt „Ganze Zwischensequenz testen“ und „Nur gewählten Abschnitt testen“"
	)
	ed.queue_free()
	shell.queue_free()


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while not n.is_empty():
		if n != "." and n != "..":
			var full := dir_path.path_join(n)
			if d.current_is_dir():
				_cleanup_dir(full)
			else:
				DirAccess.remove_absolute(full)
		n = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(dir_path)
