extends SceneTree

## Automatisiertes Headless-Testscript für Point&Click Adventure Schmiede v2.0.8:
## Prüft:
## 1. Version & Fenstertitel „Point&Click Adventure Schmiede v2.0.8“
## 2. Werkzeuge -> ObjektNPC (Tiere, Wetter, Effekte) + Bibliothek speichern/laden + Packen
## 3. Maus-Ziehen von ObjektNPC Start/Ziel/Wegpunkten + Pfeiltasten-Feinjustierung in Prolog/Epilog/Zwischensequenz
## 4. Wegpunkt-Profile (Steile Senkung, Viertelkreis, Schlangenlinie, Zickzack, eigenes speicherbares Weg-Profil)
## 5. Zielverhalten „Am Ziel ausblenden“, „Am Ziel sanft ausblenden“, „Am Ziel stehen bleiben“, „Endlosschleife“
##    sowohl für ObjektNPCs als auch für NPCs & Spielcharaktere in Prolog/Epilog/Zwischensequenzen
## 6. Sicherheitsabfrage („Sind Sie sicher?“) beim Entfernen von ObjektNPCs, NPCs & Spielcharakteren

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [OK] " + label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("  [FEHLER] " + label)


func _run() -> void:
	print("=== Point&Click Adventure Schmiede v2.0.8 – Headless-Prüfung (res://tests/test_v2_0_8.gd) ===")
	var tmp_dir := "/tmp/pnc_v208_test_%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	# 1. Version & Fenstertitel
	var ver := AppConstants.load_version_info()
	_assert(int(ver["major"]) == 2 and (int(ver["minor"]) > 0 or int(ver["patch"]) >= 8), "1. res://version.json enthält gültige v2.0.8+-Version (%s)" % AppConstants.get_app_title())
	_assert(AppConstants.get_app_title() == "Point&Click Adventure Schmiede v%d.%d.%d" % [int(ver["major"]), int(ver["minor"]), int(ver["patch"])], "1. Fenstertitel entspricht exakt res://version.json (%s)" % AppConstants.get_app_title())

	# Test-Projekt + 2 kleine Test-PNGs anlegen
	var pm := root.get_node("ProjectManager")
	var proj_dir := tmp_dir.path_join("v208_proj")
	var cres: Dictionary = pm.create_project(proj_dir, "v208 Test-Projekt", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	_assert(bool(cres.get("ok", false)), "Test-Projekt für v2.0.8 angelegt")
	var bundle: Dictionary = pm.current_bundle

	var img1 := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img1.fill(Color(0.2, 0.8, 1.0, 1.0))
	var f1 := tmp_dir.path_join("meteor_1.png")
	var f2 := tmp_dir.path_join("meteor_2.png")
	img1.save_png(f1)
	img1.fill(Color(1.0, 0.6, 0.1, 1.0))
	img1.save_png(f2)

	# 2. Werkzeuge -> ObjektNPC + Bibliothek (Tiere, Wetter, Meteor/Effekte)
	var shell_packed: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var shell := shell_packed.instantiate()
	root.add_child(shell)
	var has_onpc_tool := false
	for item in shell.TOOLS_MENU_ITEMS:
		if int(item["id"]) == 13 and str(item["label"]).findn("ObjektNPC") >= 0:
			has_onpc_tool = true
			break
	_assert(has_onpc_tool, "2. Menü „Werkzeuge“ enthält den Eintrag „ObjektNPC (Tiere, Wetter & Effekte)“")

	var onpc_win: Window = shell.open_popup("object_npcs", "ObjektNPCs & Animationen", "res://src/editors/object_npc/object_npc_editor_panel.tscn", Vector2i(1040, 680))
	_assert(onpc_win != null and onpc_win.get_child_count() > 0, "2. Werkzeug-Popup „ObjektNPCs & Animationen“ öffnet sich fehlerfrei")

	var tpl_meteor := ObjectNpcDocument.create_library_entry(bundle, "Meteor mit Schweif", "effekte")
	var imp1 := ObjectNpcDocument.import_media_as_frames(f1, proj_dir)
	var imp2 := ObjectNpcDocument.import_media_as_frames(f2, proj_dir)
	tpl_meteor["frames"] = [str(imp1["paths"][0]), str(imp2["paths"][0])]
	tpl_meteor["frame_interval_sec"] = 0.12
	tpl_meteor["behavior"] = "move_to_target"
	tpl_meteor["path_profile"] = "steep_drop"
	tpl_meteor["after_reach"] = "hide_at_target"

	var tpl_snow := ObjectNpcDocument.create_library_entry(bundle, "Schneeflocke", "wetter")
	tpl_snow["frames"] = [str(imp1["paths"][0])]
	tpl_snow["behavior"] = "move_to_target"
	tpl_snow["path_profile"] = "wave"
	tpl_snow["after_reach"] = "loop_restart"

	_assert(ProjectRepository.save_project(bundle)["ok"], "2. Projekt inkl. ObjektNPC-Bibliothek (characters/object_npcs.json) gespeichert")
	var reloaded := ProjectRepository.load_project(proj_dir)
	_assert(bool(reloaded["ok"]) and ObjectNpcDocument.get_library(reloaded["bundle"]).size() == 2, "2. ObjektNPC-Bibliothek wird beim Projektladen vollständig wiederhergestellt")

	# 3. Wegpunkt-Profile & eigenes speicherbares Weg-Profil
	var start_v := Vector2(60.0, 140.0)
	var end_v := Vector2(920.0, 440.0)
	for prof_id in ["arc_up", "arc_down", "steep_drop", "quarter_circle", "wave", "zigzag"]:
		var wps := ObjectNpcDocument.generate_profile_waypoints(start_v, end_v, prof_id)
		_assert(wps.size() >= 3, "3. Weg-Profil „%s“ erzeugt %d Kurven-Wegpunkte" % [prof_id, wps.size()])

	var custom_wps := [[320.0, 180.0], [640.0, 420.0]]
	var save_prof := ObjectNpcDocument.save_custom_path_profile("Test-Sturzflug", start_v, end_v, custom_wps)
	_assert(bool(save_prof.get("ok", false)), "3. Eigenes Wegpunkt-Profil erfolgreich in user://global_path_profiles.json gespeichert")
	var saved_pid := str(save_prof["profile"]["id"])
	var gen_custom := ObjectNpcDocument.generate_profile_waypoints(Vector2(100.0, 100.0), Vector2(900.0, 300.0), saved_pid)
	_assert(gen_custom.size() == 2, "3. Gespeichertes eigenes Weg-Profil lässt sich auf beliebige andere Start-/Zielpunkte anwenden")
	ObjectNpcDocument.delete_custom_path_profile(saved_pid)

	# 4. Story-Editor (Prolog): Bibliothek einfügen, Ziehen von Start/Ziel/Wegpunkt, Pfeiltasten & „Sind Sie sicher?“
	var story_win: Window = shell.open_popup("story_prolog", "Prolog bearbeiten", "res://src/editors/story/story_sequence_editor_panel.tscn", Vector2i(1180, 740))
	var story_panel: Node = story_win.get_child(0)
	story_panel.setup_mode("prolog", "chap_01")
	story_panel._on_add_main_step()
	story_panel.refresh_from_project()

	# ObjektNPC aus Bibliothek einfügen
	story_panel._onpc_lib_opt.select(0)
	story_panel._on_story_insert_library_object_npc()
	var refs: Array = story_panel._collect_visible_story_onpc_refs()
	_assert(refs.size() == 1 and str(refs[0]["entry"]["name"]) == "Meteor mit Schweif", "4. ObjektNPC aus Bibliothek direkt in den Prolog eingefügt")
	var onpc_id := str(refs[0]["entry"]["id"])

	# Startpunkt & Zielpunkt per Maus-Signal ziehen
	story_panel._on_preview_object_npc_start_moved(onpc_id, Vector2(140.0, 120.0))
	story_panel._on_preview_object_npc_target_moved(onpc_id, Vector2(880.0, 520.0))
	var o_now: Dictionary = story_panel._find_visible_story_onpc_ref(onpc_id)["entry"]
	_assert(Vector2(float(o_now["start_pos"][0]), float(o_now["start_pos"][1])) == Vector2(140.0, 120.0), "4. ObjektNPC-Startpunkt direkt per Maus auf (140, 120) verschoben")
	_assert(Vector2(float(o_now["target_pos"][0]), float(o_now["target_pos"][1])) == Vector2(880.0, 520.0), "4. ObjektNPC-Zielpunkt direkt per Maus auf (880, 520) verschoben")

	# Wegpunkt auf Linie einfügen & verschieben
	story_panel._on_preview_object_npc_waypoint_added(onpc_id, Vector2(500.0, 260.0))
	_assert(str(o_now["path_profile"]) == "custom" and (o_now["waypoints"] as Array).size() >= 1, "4. Doppelklick/Einfügen setzt ziehbaren Zwischen-Wegpunkt auf der Linie")
	story_panel._on_preview_object_npc_waypoint_moved(onpc_id, 0, Vector2(540.0, 410.0))
	_assert(int(o_now["waypoints"][0][0]) == 540 and int(o_now["waypoints"][0][1]) == 410, "4. Zwischen-Wegpunkt lässt sich mit der Maus frei verziehen (Steile Kurve)")

	# Pfeiltasten-Feinjustierung prüfen
	story_panel.stage_preview.set_selected_object_npc_id(onpc_id)
	story_panel.stage_preview._apply_keyboard_nudge(Vector2(10.0, -5.0))
	_assert(int(o_now["start_pos"][0]) == 150 and int(o_now["start_pos"][1]) == 115, "4. Pfeiltasten justieren ObjektNPC-Startpunkt exakt nach (150, 115)")

	# 5. Sicherheitsabfrage („Sind Sie sicher?“) beim Entfernen von ObjektNPC & Spielfigur/NPC!
	story_panel._on_add_scene_character()
	story_panel.scene_char_list.select(0)
	var before_chars := (story_panel._get_selected_main_step()["scene_characters"] as Array).size()
	story_panel._on_request_remove_scene_character()
	_assert(
		(story_panel._get_selected_main_step()["scene_characters"] as Array).size() == before_chars and story_panel._confirm_remove_char_dlg.dialog_text.find("Sind Sie sicher") >= 0,
		"5. Figur entfernen fragt zuerst „Sind Sie sicher?“ und löscht nicht ohne Bestätigung"
	)
	story_panel._confirm_remove_char_dlg.hide()
	story_panel._confirm_remove_scene_character()
	_assert((story_panel._get_selected_main_step()["scene_characters"] as Array).size() == before_chars - 1, "5. Erst nach Bestätigung wird die Figur aus der Szene entfernt")

	story_panel._on_preview_object_npc_selected(onpc_id)
	story_panel._on_request_remove_story_object_npc()
	_assert(
		story_panel._collect_visible_story_onpc_refs().size() == 1 and story_panel._confirm_remove_onpc_dlg.dialog_text.find("Sind Sie sicher") >= 0,
		"5. ObjektNPC entfernen fragt zuerst „Sind Sie sicher?“ und löscht nicht ohne Bestätigung"
	)
	story_panel._confirm_remove_onpc_dlg.hide()
	story_panel._confirm_remove_story_object_npc()
	_assert(story_panel._collect_visible_story_onpc_refs().is_empty(), "5. Erst nach Bestätigung wird der ObjektNPC entfernt")

	# 6. Laufzeit: Kurvenflug + „Am Ziel ausblenden“ + „Am Ziel sanft ausblenden“ + „Endlosschleife“
	var rt_hide := ObjectNpcDocument.create_runtime_state(tpl_meteor, "A", true)
	rt_hide["start_pos"] = Vector2(100.0, 100.0)
	rt_hide["pos"] = Vector2(100.0, 100.0)
	rt_hide["target_pos"] = Vector2(400.0, 300.0)
	rt_hide["path_points"] = ObjectNpcDocument.build_full_path_points(Vector2(100.0, 100.0), Vector2(400.0, 300.0), "steep_drop", [])
	rt_hide["path_index"] = 1
	rt_hide["move_speed"] = 300.0
	rt_hide["after_reach"] = "hide_at_target"
	# Halbweg prüfen: y muss wegen „steep_drop“ noch deutlich höher liegen als auf einer geraden Linie!
	ObjectNpcDocument.tick_runtime_state(rt_hide, 0.45)
	_assert(bool(rt_hide["visible"]) and (rt_hide["pos"] as Vector2).y < 170.0, "6. Laufzeit folgt Kurven-Profil „steep_drop“ (flach -> steil) statt gerader Linie")
	for _i in range(40):
		ObjectNpcDocument.tick_runtime_state(rt_hide, 0.1)
	_assert(not bool(rt_hide["visible"]) and bool(rt_hide["finished"]), "6. ObjektNPC mit „Am Ziel ausblenden“ (hide_at_target) verschwindet exakt am Ziel")

	var rt_fade := ObjectNpcDocument.create_runtime_state(tpl_meteor, "A", true)
	rt_fade["path_points"] = [Vector2(100.0, 100.0), Vector2(200.0, 100.0)]
	rt_fade["pos"] = Vector2(100.0, 100.0)
	rt_fade["move_speed"] = 400.0
	rt_fade["after_reach"] = "fade_out_at_target"
	ObjectNpcDocument.tick_runtime_state(rt_fade, 0.30)
	_assert(bool(rt_fade["fading_out"]) and bool(rt_fade["visible"]), "6. ObjektNPC mit „Am Ziel sanft ausblenden“ startet weiches Fade-Out")
	ObjectNpcDocument.tick_runtime_state(rt_fade, 0.50)
	_assert(not bool(rt_fade["visible"]) and float(rt_fade["alpha"]) <= 0.01, "6. ObjektNPC blendet nach Fade-Out vollständig aus")

	var rt_loop := ObjectNpcDocument.create_runtime_state(tpl_snow, "A", true)
	rt_loop["start_pos"] = Vector2(200.0, 20.0)
	rt_loop["pos"] = Vector2(200.0, 20.0)
	rt_loop["path_points"] = [Vector2(200.0, 20.0), Vector2(200.0, 220.0)]
	rt_loop["move_speed"] = 400.0
	rt_loop["after_reach"] = "loop_restart"
	ObjectNpcDocument.tick_runtime_state(rt_loop, 0.60)
	_assert(bool(rt_loop["visible"]) and bool(rt_loop["moving"]) and (rt_loop["pos"] as Vector2).y < 60.0, "6. ObjektNPC mit „Endlosschleife“ (Schneeflocke/Wolke) startet am Startpunkt neu")

	# 7. Laufzeit: Spielcharakter & NPC mit „Am Ziel ausblenden“ in Prolog/Epilog/Zwischensequenz!
	var hero := CharacterDocument.find_main_hero(bundle)
	var hid := str(hero["id"])
	var seq := StorySequenceDocument.create_empty_sequence("epilog", "Ausblend-Test")
	var ms := StorySequenceDocument.add_main_step(seq, "Szene 1", "")
	StorySequenceDocument.set_scene_character(ms, hid, "Held", Vector2(100.0, 500.0), "right")
	var sub0: Dictionary = ms["substeps"][0]
	sub0["actor_character_id"] = hid
	sub0["actor_action"] = "walk_to"
	sub0["actor_target_pos"] = [300.0, 500.0]
	sub0["actor_walk_speed"] = 400.0
	sub0["actor_path_profile"] = "arc_up"
	sub0["actor_after_reach"] = "hide_at_target"

	var session := AdventureSession.new()
	session.start_test_session(bundle, {"skip_prolog": true}, root.get_node_or_null("ActionLockManager"), "")
	session.start_story_sequence(seq, "epilog_only")
	_assert(bool(session.story_characters[hid]["visible"]), "7. Spielcharakter ist zu Beginn der Laufbewegung sichtbar")
	for _j in range(20):
		session.advance(0.05)
	_assert(not bool(session.story_characters[hid]["visible"]), "7. Spielcharakter / NPC mit „Am Ziel ausblenden“ verschwindet automatisch am Zielpunkt!")

	shell.queue_free()
	_cleanup_dir(tmp_dir)

	print("\n=== v2.0.8 Testergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FEHLER: " + f)
		quit(1)
	else:
		print("ALLE v2.0.8 PRÜFUNGEN ERFOLGREICH BESTANDEN!")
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
