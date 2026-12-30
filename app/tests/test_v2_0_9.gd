extends SceneTree

## Umfassendes Headless-Testscript für Point&Click Adventure Schmiede v2.0.9:
## Prüft gezielt ALLE gemeldeten v2.0.8-Fehler & Korrekturen:
##   1. Versionierung: res://version.json == 2.0.9 & Fenstertitel „Point&Click Adventure Schmiede v2.0.9“
##   2. Fokus-Wechsel in Prolog & Epilog: + Neuer ObjektNPC -> Fokus ObjektNPC; Figur/NPC setzen oder anklicken -> Fokus wechselt auf Figur/NPC; Klick auf leere Fläche -> Fokus komplett aufgehoben
##   3. Spielfigur/NPC im Prolog: eigene Strich-Linie, eigener Zielpunkt & Kurven-Wegpunkte (auch bei markiertem Hauptschritt)
##   4. Startpunkt-Aktualisierung: verschobener ObjektNPC (auch mit veraltetem state_transforms) & verschobene Spielfigur starten im Live-Test exakt an ihrer AKTUELLEN Startposition
##   5. Epilog mit 2 Figuren (Herbert + Weiße Hexe): eigener Fokus pro Figur, 100 % getrennte Strich-Linien, Zielpunkte, Wegpunkte & gleichzeitige unabhängige Laufzeit inkl. Am-Ziel-Ausblenden
##   6. Test-Adventure „Horror im Alten Geisterhaus“: alle 4 ObjektNPCs sind in der Projektdatei eingebunden und erscheinen sofort unter Werkzeuge -> ObjektNPC

var _passed := 0
var _failed := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [OK] " + msg)
	else:
		_failed += 1
		_failures.append(msg)
		printerr("  [FEHLER] " + msg)


func _run() -> void:
	print("=== Point&Click Adventure Schmiede v2.0.9 – Ausführliche Headless-Prüfung (res://tests/test_v2_0_9.gd) ===")

	# 1. Version & Fenstertitel
	var ver := AppConstants.load_version_info()
	_assert(int(ver.get("major", 0)) == 2 and (int(ver.get("minor", 0)) > 0 or int(ver.get("patch", 0)) >= 9), "1. res://version.json enthält gültige v2.0.9+-Version (%s)" % AppConstants.get_app_title())
	_assert(AppConstants.get_app_title() == "Point&Click Adventure Schmiede v%d.%d.%d" % [int(ver["major"]), int(ver["minor"]), int(ver["patch"])], "1. Fenstertitel ergibt exakt „%s“" % AppConstants.get_app_title())

	# Test-Projekt mit 2 Figuren (Herbert + Weiße Hexe) anlegen
	var tmp_dir := OS.get_user_data_dir().path_join("pnc_test_v209_%d" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var proj_dir := tmp_dir.path_join("v209_proj")
	var pm := root.get_node("ProjectManager")
	var cres: Dictionary = pm.create_project(proj_dir, "v2.0.9 Fokus- & Pfad-Test", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	_assert(bool(cres.get("ok", false)), "Test-Projekt für v2.0.9 angelegt")
	var bundle: Dictionary = pm.current_bundle

	var hero := CharacterDocument.find_main_hero(bundle)
	hero["name"] = "Herbert"
	var herbert_id := str(hero["id"])
	var hexe := CharacterDocument.create_character_in_bundle(bundle, "Weiße Hexe", false)
	var hexe_id := str(hexe["id"])

	var shell_packed: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var shell := shell_packed.instantiate()
	root.add_child(shell)

	# 2. PROLOG: Fokus-Wechsel (ObjektNPC -> Figur -> ObjektNPC -> Leere Fläche)
	var prolog_win: Window = shell.open_popup("story_prolog", "Prolog bearbeiten", "res://src/editors/story/story_sequence_editor_panel.tscn", Vector2i(1180, 740))
	var story_panel: Node = prolog_win.get_child(0)
	story_panel.setup_mode("prolog", "chap_01")
	story_panel._on_add_main_step()
	story_panel.refresh_from_project()

	# 2a. + Neuer ObjektNPC -> Fokus automatisch auf ObjektNPC
	story_panel._on_story_add_object_npc()
	var refs: Array = story_panel._collect_visible_story_onpc_refs()
	_assert(refs.size() == 1, "2a. Neuer ObjektNPC im Prolog angelegt")
	var onpc_id := str(refs[0]["entry"]["id"])
	_assert(story_panel._focus_kind == "onpc" and story_panel.stage_preview.selected_object_npc_id == onpc_id and story_panel.stage_preview.selected_character_id.is_empty(), "2a. + Neuer ObjektNPC setzt Fokus automatisch auf den neuen ObjektNPC")

	# 2b. Spielfigur Herbert hinzufügen -> Fokus MUSS sofort auf Herbert wechseln (NICHT am ObjektNPC kleben!)
	story_panel._select_option_by_meta(story_panel.scene_char_picker, herbert_id)
	story_panel._on_add_scene_character()
	_assert(
		story_panel._focus_kind == "char" and story_panel.stage_preview.selected_character_id == herbert_id and story_panel.stage_preview.selected_object_npc_id.is_empty(),
		"2b. Spielfigur „Herbert“ setzen überträgt Fokus sofort auf Herbert (ObjektNPC-Fokus sauber aufgehoben)"
	)
	_assert(story_panel._onpc_list.get_selected_items().is_empty(), "2b. ObjektNPC-Liste bleibt nach Figuren-Fokus abgewählt")
	_assert(story_panel._sel_char_box.visible, "2b. Direkt-Eigenschaftenfeld für die ausgewählte Figur „Herbert“ ist sichtbar")

	# 2c. Klick in leere Fläche -> KEIN Element hat mehr Fokus!
	story_panel._on_preview_empty_stage_clicked()
	_assert(
		story_panel._focus_kind.is_empty() and story_panel.stage_preview.selected_character_id.is_empty() and story_panel.stage_preview.selected_object_npc_id.is_empty(),
		"2c. Klick in leere Fläche hebt jeden Fokus komplett auf (weder Figur noch ObjektNPC markiert)"
	)
	_assert(story_panel.scene_char_list.get_selected_items().is_empty() and story_panel._onpc_list.get_selected_items().is_empty(), "2c. Beide Listen sind nach Klick in leere Fläche abgewählt")

	# 3. Spielfigur „Herbert“ im Prolog: Eigene Strich-Linie, Zielpunkt & Wegpunkt (sogar wenn Hauptschritt 1. markiert ist!)
	story_panel._selected_sub_idx = -1
	story_panel._on_preview_character_selected(herbert_id)
	story_panel._on_preview_actor_target_moved(herbert_id, Vector2(820.0, 540.0))
	story_panel._on_preview_actor_waypoint_added_for(herbert_id, Vector2(610.0, 460.0))
	var herbert_path: Array[Vector2] = story_panel.stage_preview._get_actor_walk_full_path_for(herbert_id)
	_assert(herbert_path.size() == 3 and herbert_path[2] == Vector2(820.0, 540.0), "3. Spielfigur „Herbert“ hat im Prolog ihre eigene Strich-Linie, Zielpunkt (820,540) und Zwischen-Wegpunkt (auch auf Hauptschritt-Ebene)")

	# 4. Startpunkt-Aktualisierung bei verschobenem ObjektNPC UND verschobener Spielfigur (Live-Laufzeit!)
	# Zurück auf Unterschritt 1.1 wechseln, wo der ObjektNPC angelegt wurde, und ihn dort absichtlich verschieben!
	story_panel._selected_sub_idx = 0
	story_panel._refresh_detail_and_preview()
	story_panel._on_preview_object_npc_start_moved(onpc_id, Vector2(710.0, 130.0))
	story_panel._on_preview_object_npc_target_moved(onpc_id, Vector2(150.0, 290.0))
	var onpc_entry: Dictionary = story_panel._find_visible_story_onpc_ref(onpc_id)["entry"]
	onpc_entry["behavior"] = "move_to_target"
	# Zusätzlicher Härtetest: selbst wenn ein altes Projekt veraltete state_transforms["A"] enthält, MUSS start_pos/target_pos gewinnen!
	onpc_entry["state_transforms"] = {"A": {"position": [40.0, 40.0], "target_pos": [90.0, 90.0]}}

	# Herbert ebenfalls von seiner ursprünglichen Position auf einen neuen Startpunkt (210, 630) verschieben!
	story_panel._on_preview_scene_char_dragged(herbert_id, Vector2(210.0, 630.0))

	var prolog_seq := StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
	var session := AdventureSession.new()
	session.start_test_session(bundle, {"skip_prolog": true}, root.get_node_or_null("ActionLockManager"), "")
	session.start_story_sequence(prolog_seq, "prolog")
	_assert(session.story_object_npcs.size() == 1, "4. Prolog-Laufzeit lädt den verschobenen ObjektNPC")
	_assert((session.story_object_npcs[0]["pos"] as Vector2) == Vector2(710.0, 130.0), "4. Verschobener ObjektNPC startet in der Laufzeit exakt an neuer Startposition (710, 130) statt alter Position!")
	_assert((session.story_object_npcs[0]["target_pos"] as Vector2) == Vector2(150.0, 290.0), "4. Verschobener ObjektNPC fliegt exakt zum neuen Zielpunkt (150, 290)!")
	_assert(session.story_characters.has(herbert_id) and (session.story_characters[herbert_id]["pos"] as Vector2) == Vector2(210.0, 630.0), "4. Verschobene Spielfigur startet in der Laufzeit exakt an neuer Startposition (210, 630)!")
	session.stop_session()

	# 5. EPILOG mit 2 Figuren (Herbert + Weiße Hexe): eigener Fokus + 100 % getrennte Strich-Linien & Zielpunkte!
	story_panel.setup_mode("epilog", "chap_01")
	story_panel._on_add_main_step()
	story_panel.refresh_from_project()

	# Erst ObjektNPC setzen, dann Herbert + Weiße Hexe setzen
	story_panel._on_story_add_object_npc()
	story_panel._select_option_by_meta(story_panel.scene_char_picker, herbert_id)
	story_panel._on_add_scene_character()
	_assert(story_panel.stage_preview.selected_character_id == herbert_id and story_panel.stage_preview.selected_object_npc_id.is_empty(), "5a. Epilog: Fokus liegt sauber auf Herbert")

	story_panel._select_option_by_meta(story_panel.scene_char_picker, hexe_id)
	story_panel._on_add_scene_character()
	_assert(story_panel.stage_preview.selected_character_id == hexe_id and story_panel.stage_preview.selected_object_npc_id.is_empty(), "5b. Epilog: Fokus wechselt sauber auf Weiße Hexe")

	# Herbert & Weiße Hexe an eigene Startpunkte & mit KOMPLETT EIGENEN Zielpunkten + Wegpunkten setzen!
	story_panel._on_preview_scene_char_dragged(herbert_id, Vector2(460.0, 600.0))
	story_panel._on_preview_actor_target_moved(herbert_id, Vector2(880.0, 600.0))
	story_panel._select_option_by_meta(story_panel._sel_char_after_opt, "hide_at_target")
	story_panel._apply_selected_char_panel_changes()

	story_panel._on_preview_scene_char_dragged(hexe_id, Vector2(400.0, 520.0))
	story_panel._on_preview_actor_target_moved(hexe_id, Vector2(140.0, 520.0))
	story_panel._on_preview_actor_waypoint_added_for(hexe_id, Vector2(270.0, 440.0))
	story_panel._select_option_by_meta(story_panel._sel_char_after_opt, "stay")
	story_panel._apply_selected_char_panel_changes()

	# Prüfen, dass beide Figuren ihre EIGENEN getrennten Strich-Linien behalten haben!
	var p_herbert: Array[Vector2] = story_panel.stage_preview._get_actor_walk_full_path_for(herbert_id)
	var p_hexe: Array[Vector2] = story_panel.stage_preview._get_actor_walk_full_path_for(hexe_id)
	_assert(p_herbert.size() == 2 and p_herbert[0] == Vector2(460.0, 600.0) and p_herbert[1] == Vector2(880.0, 600.0), "5c. Epilog: Herbert behält seine eigene Strich-Linie (460,600 -> 880,600) unverändert")
	_assert(p_hexe.size() == 3 and p_hexe[0] == Vector2(400.0, 520.0) and p_hexe[2] == Vector2(140.0, 520.0), "5d. Epilog: Weiße Hexe hat ihre komplett eigene Strich-Linie mit Wegpunkt (400,520 -> 270,440 -> 140,520)")

	# Fokus zwischen beiden Figuren im Epilog hin- und herschalten
	story_panel._on_preview_character_selected(herbert_id)
	_assert(story_panel.stage_preview.selected_character_id == herbert_id and int(story_panel._sel_char_tx_spin.value) == 880, "5e. Epilog: Klick auf Herbert zeigt exklusiv Herberts Zielpunkt (880)")
	story_panel._on_preview_character_selected(hexe_id)
	_assert(story_panel.stage_preview.selected_character_id == hexe_id and int(story_panel._sel_char_tx_spin.value) == 140, "5f. Epilog: Klick auf Weiße Hexe zeigt exklusiv Hexen-Zielpunkt (140)")

	# Live-Laufzeit des 2-Figuren-Epilogs: beide laufen gleichzeitig auf ihren EIGENEN Pfaden!
	var epilog_seq := StorySequenceDocument.get_chapter_epilog(bundle, "chap_01")
	session.start_test_session(bundle, {"skip_prolog": true}, root.get_node_or_null("ActionLockManager"), "")
	session.start_story_sequence(epilog_seq, "epilog_only")
	_assert(bool(session.story_characters[herbert_id]["is_walking"]) and bool(session.story_characters[hexe_id]["is_walking"]), "5g. Epilog-Laufzeit: Herbert UND Weiße Hexe laufen gleichzeitig auf ihren eigenen Bahnen")
	for _k in range(60):
		session.advance(0.05)
	_assert((session.story_characters[herbert_id]["pos"] as Vector2).distance_to(Vector2(880.0, 600.0)) < 4.0 and not bool(session.story_characters[herbert_id]["visible"]), "5h. Epilog-Laufzeit: Herbert erreicht sein Ziel (880,600) und blendet per „Am Ziel ausblenden“ aus")
	_assert((session.story_characters[hexe_id]["pos"] as Vector2).distance_to(Vector2(140.0, 520.0)) < 4.0 and bool(session.story_characters[hexe_id]["visible"]), "5i. Epilog-Laufzeit: Weiße Hexe erreicht ihr eigenes Ziel (140,520) und bleibt sichtbar stehen")
	session.stop_session()

	# 6. Test-Adventure „Horror im Alten Geisterhaus“: Alle ObjektNPCs in Werkzeuge -> ObjektNPC sichtbar!
	var repo_root := ProjectSettings.globalize_path("res://..").simplify_path()
	var geister_dir := repo_root.path_join("test_adventure_geisterhaus_v2_0_6")
	var g_open: Dictionary = pm.open_project(geister_dir)
	_assert(bool(g_open.get("ok", false)), "6a. Test-Adventure „Horror im Alten Geisterhaus“ erfolgreich geöffnet")
	var g_lib := ObjectNpcDocument.get_library(pm.current_bundle)
	var g_names: Array[String] = []
	for ge in g_lib:
		if typeof(ge) == TYPE_DICTIONARY:
			g_names.append(str(ge.get("name", "")))
	_assert(
		g_lib.size() >= 4 and ("Krähe 1" in g_names) and ("Krähe 2" in g_names) and ("Krähe 3" in g_names) and ("Furchterregende Krähe" in g_names),
		"6b. Alle 4 ObjektNPCs des Test-Adventures sind in der Projekt-Bibliothek eingebunden (%s)" % ", ".join(g_names)
	)
	var onpc_win: Window = shell.open_popup("object_npcs", "ObjektNPCs & Animationen", "res://src/editors/object_npc/object_npc_editor_panel.tscn", Vector2i(1120, 740))
	var onpc_panel: Node = onpc_win.get_child(0)
	onpc_panel.refresh_from_project()
	_assert(onpc_panel._list.item_count >= 4, "6c. Werkzeug „Werkzeuge → ObjektNPC“ zeigt sofort alle %d ObjektNPCs des Test-Adventures an" % onpc_panel._list.item_count)

	shell.queue_free()
	_cleanup_dir(tmp_dir)

	print("\n=== v2.0.9 Testergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FEHLER: " + f)
		quit(1)
	else:
		print("ALLE v2.0.9 PRÜFUNGEN ERFOLGREICH BESTANDEN!")
		quit(0)


func _cleanup_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while not fn.is_empty():
		if fn != "." and fn != "..":
			var full := path.path_join(fn)
			if d.current_is_dir():
				_cleanup_dir(full)
			else:
				DirAccess.remove_absolute(full)
		fn = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)
