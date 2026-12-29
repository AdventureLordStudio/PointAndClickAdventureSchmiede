extends SceneTree

## Automatisierter Test-Runner für Stufe 1 (Point&Click Adventure Schmiede 1.0).
## Ausführung: godot --headless --path app --script res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Point&Click Adventure Schmiede 1.0 – Automatisierte Tests (Stufe 1 bis 9 – Komplett) ===")
	var tmp_base := "/tmp/pnc_schmiede_test_%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(tmp_base)

	_test_schema_validation()
	_test_project_create_save_load_roundtrip(tmp_base)
	_test_sample_project_creation(tmp_base)
	_test_recent_projects(tmp_base)
	_test_room_and_global_state_isolation()
	_test_action_lock_manager()
	_test_extensible_audio_and_voice_profiles(tmp_base)
	await _test_main_shell_ui_instantiation(tmp_base)
	TestStage2GraphicsAndRooms.run(Callable(self, "_assert"), tmp_base)
	TestStage3CharactersAndNavigation.run(Callable(self, "_assert"), tmp_base)
	TestStage4ItemsAndInventory.run(Callable(self, "_assert"), tmp_base)
	TestStage5DialogsAndEvents.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"))
	TestStage6Puzzles.run(Callable(self, "_assert"), tmp_base)
	TestStage7Cutscenes.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"))
	TestStage8ChaptersSavesAndTestmode.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"))
	TestStage9AudioAndExport.run(Callable(self, "_assert"), tmp_base, root)
	TestUpdate11ComfortFeatures.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"), root)
	TestUpdate14FontsPlayerPortable.run(Callable(self, "_assert"), tmp_base, root)
	TestUpdate15GameplayUiPolish.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"), root)
	TestV20SingleWindowAndTools.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"), root)
	TestV20Part2PopupsAndPlayer.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"), root)
	TestV203WorkflowPolish.run(Callable(self, "_assert"), tmp_base, root)
	TestV204FixesAndFeatures.run(Callable(self, "_assert"), tmp_base, root)
	TestV205StoryEditorAndVersioning.run(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"), root)
	var v206_script: GDScript = load("res://tests/test_v2_0_6.gd")
	v206_script.run_checks(Callable(self, "_assert"), tmp_base, root.get_node("ActionLockManager"), root)

	_cleanup_dir(tmp_base)

	print("\n=== Testergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FEHLER: " + f)
		quit(1)
	else:
		print("ALLE TESTS (v2.0 RELAISE 001 + ALLE STUFEN) ERFOLGREICH BESTANDEN!")
		quit(0)


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("  [OK] " + label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("  [FEHLER] " + label)


func _test_schema_validation() -> void:
	print("\n[1] Projekt-Schema & Validierung")
	var valid := ProjectSchema.create_default_project("Mein Test-Adventure", "Tester")
	_assert(ProjectSchema.validate_project_config(valid).is_empty(), "Standard-Projekt ist schema-gültig")

	var invalid_empty := valid.duplicate(true)
	invalid_empty["title"] = "   "
	_assert(not ProjectSchema.validate_project_config(invalid_empty).is_empty(), "Leerer Projektname wird abgelehnt")

	var invalid_future := valid.duplicate(true)
	invalid_future["schema_version"] = 999
	_assert(not ProjectSchema.validate_project_config(invalid_future).is_empty(), "Zu neue Schema-Version wird abgelehnt")


func _test_project_create_save_load_roundtrip(tmp_base: String) -> void:
	print("\n[2] Projekt anlegen, ändern, speichern & neu laden")
	var proj_dir := tmp_base.path_join("mein_adventure")
	var create_res := ProjectRepository.create_new_project(
		proj_dir, "Lukas Reise", "Erich", Vector2i(2560, 1440), "keep_with_bars", "cartoon", false, false
	)
	_assert(create_res["ok"], "Neues Projekt erfolgreich angelegt")
	_assert(FileAccess.file_exists(proj_dir.path_join("project.pnc.json")), "project.pnc.json existiert")
	_assert(DirAccess.dir_exists_absolute(proj_dir.path_join("saves/test_snapshots")), "Ordner saves/test_snapshots existiert")
	_assert(DirAccess.dir_exists_absolute(proj_dir.path_join("audio/voice")), "Ordner audio/voice existiert")

	# Doppeltes Anlegen im selben Ordner muss verhindert werden
	var dup_res := ProjectRepository.create_new_project(proj_dir, "Kollision")
	_assert(not dup_res["ok"], "Überschreiben eines bestehenden Projektordners wird verhindert")

	# Ändern & Speichern (inkl. Backup)
	var bundle: Dictionary = create_res["bundle"]
	bundle["config"]["description"] = "Klassisches Point-and-Click-Adventure."
	bundle["config"]["display"]["fullscreen"] = true
	bundle["config"]["audio_settings"]["voice_enabled"] = true
	var save_res := ProjectRepository.save_project(bundle)
	_assert(save_res["ok"], "Geändertes Projekt erfolgreich gespeichert")
	_assert(FileAccess.file_exists(proj_dir.path_join("project.pnc.json.bak")), "Backup-Datei (.bak) wurde beim Speichern erstellt")

	# Neu laden & prüfen
	var load_res := ProjectRepository.load_project(proj_dir)
	_assert(load_res["ok"], "Projekt erfolgreich von Festplatte geladen")
	var loaded_cfg: Dictionary = load_res["bundle"]["config"]
	_assert(loaded_cfg["title"] == "Lukas Reise", "Titel nach Laden identisch")
	_assert(loaded_cfg["description"] == "Klassisches Point-and-Click-Adventure.", "Beschreibung nach Laden identisch")
	_assert(bool(loaded_cfg["display"]["fullscreen"]) == true, "Vollbild-Einstellung nach Laden identisch")
	_assert(int(loaded_cfg["display"]["resolution"][0]) == 2560, "Auflösung 2560x1440 nach Laden identisch")
	_assert(bool(loaded_cfg["audio_settings"]["voice_enabled"]) == true, "Sprachausgabe-Flag nach Laden identisch")
	_assert(load_res["bundle"]["rooms"].has("room_start"), "Standard-Startraum wurde mitgeladen")


func _test_sample_project_creation(tmp_base: String) -> void:
	print("\n[3] Beispiel-Adventure anlegen")
	var sample_dir := tmp_base.path_join("beispiel_adventure")
	var res := ProjectRepository.create_new_project(
		sample_dir, "Beispiel-Abenteuer", "", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, true
	)
	_assert(res["ok"], "Beispiel-Projekt erfolgreich angelegt")
	var rooms: Dictionary = res["bundle"]["rooms"]
	_assert(rooms.has("room_hoehlenkammer") and rooms.has("room_seitenkammer") and rooms.has("room_hoehlenausgang"), "Alle 3 Höhlen-Escape-Beispielräume vorhanden")


func _test_recent_projects(tmp_base: String) -> void:
	print("\n[4] Zuletzt geöffnete Projekte")
	var store := tmp_base.path_join("recent.json")
	RecentProjects.add_project("/pfad/eins", "Projekt Eins", store)
	RecentProjects.add_project("/pfad/zwei", "Projekt Zwei", store)
	RecentProjects.add_project("/pfad/eins", "Projekt Eins Neu", store)
	var entries := RecentProjects.load_entries(store)
	_assert(entries.size() == 2, "Duplikate werden sauber zusammengeführt")
	_assert(entries[0]["path"] == "/pfad/eins" and entries[0]["title"] == "Projekt Eins Neu", "Zuletzt geöffnetes Projekt steht oben")
	RecentProjects.remove_project("/pfad/zwei", store)
	_assert(RecentProjects.load_entries(store).size() == 1, "Entfernen aus Verlaufsliste funktioniert")


func _test_room_and_global_state_isolation() -> void:
	print("\n[5] Spielstand & strikte Trennung Global vs. Raumzustand")
	var save := StateSchema.create_empty_save("player_slot", "chap_02", "room_kristallhalle", "Vor dem Tor", 1)
	_assert(StateSchema.validate_save(save).is_empty(), "Regulärer Spielstand (Slot 1) ist gültig")

	var crystal_room := StateSchema.ensure_room_state(save, "room_kristallhalle")
	crystal_room["object_states"]["obj_tor"] = {"state": "open", "visible": true}
	crystal_room["puzzle_states"]["puzzle_kristalle"] = {"solved": true, "sockets": {"sock_1": {"item_id": "item_k1", "locked": true}}}
	save["global_state"]["flags"]["met_trollwaechter_1"] = true

	var other_room_restore := StateSchema.get_isolated_room_restore_payload(save, "room_hoehlenkammer")
	_assert(other_room_restore["room_state"]["object_states"].is_empty(), "Kein Objekt aus der Kristallhalle taucht im Höhlenkammer auf")
	_assert(other_room_restore["room_state"]["puzzle_states"].is_empty(), "Kein Kristallsockel taucht im Höhlenkammer auf")
	_assert(bool(other_room_restore["global_state"]["flags"]["met_trollwaechter_1"]) == true, "Globales Flag bleibt raumübergreifend erhalten")

	var crystal_restore := StateSchema.get_isolated_room_restore_payload(save, "room_kristallhalle")
	_assert(crystal_restore["room_state"]["object_states"]["obj_tor"]["state"] == "open", "Geöffnetes Tor in der Kristallhalle bleibt erhalten")

	var auto_snap := StateSchema.create_empty_save("test_auto", "chap_02", "room_hoehlenkammer", "Auto-Save Raumwechsel", 0)
	_assert(StateSchema.validate_save(auto_snap).is_empty(), "Testmodus Auto-Save-Snapshot ist gültig")


func _test_action_lock_manager() -> void:
	print("\n[6] Zentrale Aktionssperre (ActionLockManager)")
	var lock_mgr := root.get_node_or_null("ActionLockManager")
	_assert(lock_mgr != null, "ActionLockManager Autoload ist verfügbar")
	if lock_mgr == null:
		return
	lock_mgr.force_unlock_all("test_init")
	_assert(lock_mgr.can_start_player_action(), "Initial sind Spieleraktionen erlaubt")
	var tok1: int = lock_mgr.try_start_exclusive_action("dialog")
	_assert(tok1 > 0 and lock_mgr.is_locked(), "Dialog sperrt die Aktionsleiste")
	var tok2: int = lock_mgr.try_start_exclusive_action("take_item")
	_assert(tok2 == -1, "Zweite gleichzeitige Aktion wird während Dialog blockiert")
	lock_mgr.release_lock(tok1)
	_assert(lock_mgr.can_start_player_action(), "Nach Abschluss wird Aktionsleiste sauber freigegeben")
	var tok3: int = lock_mgr.acquire_lock("cutscene")
	_assert(tok3 > 0 and lock_mgr.is_locked(), "Zwischensequenz sperrt Aktionsleiste")
	lock_mgr.force_unlock_all("error_test")
	_assert(lock_mgr.can_start_player_action(), "Notfall-Freigabe entsperrt dauerhaft blockierte Aktionen")


func _test_extensible_audio_and_voice_profiles(tmp_base: String) -> void:
	print("\n[7] Erweiterbare Stimmenprofile & Audio-Kategorien")
	var default_voices := AudioCatalogSchema.load_default_voice_profiles()
	var default_cats := AudioCatalogSchema.load_default_audio_categories()
	_assert(default_voices.size() >= 9, "Mindestens 9 Standard-Stimmenprofile geladen (%d)" % default_voices.size())
	_assert(default_cats.size() >= 11, "Mindestens 11 Audio-Kategorien geladen (%d)" % default_cats.size())

	var proj_dir := tmp_base.path_join("mein_adventure")
	var custom_path := proj_dir.path_join("audio/voice_profiles.json")
	var custom_data := {
		"schema_version": 1,
		"custom_profiles": [
			{
				"id": "voice_custom_drache",
				"name": "Feuerdrache (Eigenes Profil)",
				"category": "fantasy",
				"description": "Ohne Neukompilieren ergänzt.",
				"pitch_semitones": -8.0,
				"speed": 0.85,
				"effects": ["reverb_cave"],
			}
		],
	}
	var f := FileAccess.open(custom_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(custom_data, "\t"))
	f.close()

	var merged := AudioCatalogSchema.load_merged_voice_profiles(proj_dir)
	var found_custom := false
	for p in merged:
		if str(p.get("id", "")) == "voice_custom_drache":
			found_custom = true
			break
	_assert(found_custom, "Benutzerdefiniertes Stimmenprofil wird ohne Neukompilieren geladen")


func _test_main_shell_ui_instantiation(tmp_base: String) -> void:
	print("\n[8] UI-Szenen-Instanziierung & Workflow-Prüfung (Godot 4.8)")
	var pm := root.get_node_or_null("ProjectManager")
	_assert(pm != null, "ProjectManager Autoload ist verfügbar")
	if pm == null:
		return
	pm.recent_store_path = tmp_base.path_join("ui_recent.json")

	var main_packed: PackedScene = load("res://src/ui/main_shell.tscn")
	_assert(main_packed != null, "main_shell.tscn erfolgreich geladen")
	if main_packed == null:
		return

	var main_node := main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	var single_shell := main_node.get_node("%SingleWindowShell")
	var start_screen := main_node.get_node("%StartScreen")
	var workspace_shell := main_node.get_node("%WorkspaceShell")
	_assert(single_shell.visible and not start_screen.visible, "Maker startet direkt in die leere Ein-Fenster-Raumansicht (KEIN Startmenü!)")

	var ui_proj_dir := tmp_base.path_join("ui_workflow_projekt")
	var res: Dictionary = pm.create_project(ui_proj_dir, "UI-Test-Adventure", "Autor")
	await process_frame
	_assert(res["ok"], "Projektanlage über ProjectManager erfolgreich")
	_assert(single_shell.visible and not start_screen.visible, "Nach Projektanlage bleibt der Ein-Fenster-Baukasten aktiv")

	workspace_shell.select_section("rooms")
	await process_frame
	_assert(workspace_shell.get_node("%RoomEditorPanel").visible, "Umschalten auf 'Szenen- & Raumeditor' zeigt RoomEditorPanel")

	workspace_shell.select_section("paint")
	await process_frame
	_assert(workspace_shell.get_node("%PaintEditorPanel").visible, "Umschalten auf 'Grafik- & Zeicheneditor' zeigt PaintEditorPanel")

	workspace_shell.select_section("characters")
	await process_frame
	_assert(workspace_shell.get_node("%CharacterEditorPanel").visible, "Umschalten auf 'Figuren & Animationen' zeigt CharacterEditorPanel")

	workspace_shell.select_section("items")
	await process_frame
	_assert(workspace_shell.get_node("%ItemEditorPanel").visible, "Umschalten auf 'Gegenstände & Inventar' zeigt ItemEditorPanel")

	workspace_shell.select_section("dialogs")
	await process_frame
	_assert(workspace_shell.get_node("%DialogEditorPanel").visible, "Umschalten auf 'Dialogeditor' zeigt DialogEditorPanel")

	workspace_shell.select_section("events")
	await process_frame
	_assert(workspace_shell.get_node("%EventEditorPanel").visible, "Umschalten auf 'Ereignisse & Bedingungen' zeigt EventEditorPanel")

	workspace_shell.select_section("puzzles")
	await process_frame
	_assert(workspace_shell.get_node("%PuzzleEditorPanel").visible, "Umschalten auf 'Rätselleditor' zeigt PuzzleEditorPanel")

	workspace_shell.select_section("cutscenes")
	await process_frame
	_assert(workspace_shell.get_node("%CutsceneEditorPanel").visible, "Umschalten auf 'Zwischensequenzen' zeigt CutsceneEditorPanel")

	workspace_shell.select_section("chapters")
	await process_frame
	_assert(workspace_shell.get_node("%ChapterEditorPanel").visible, "Umschalten auf 'Kapitelverwaltung' zeigt ChapterEditorPanel")

	workspace_shell.select_section("testing")
	await process_frame
	_assert(workspace_shell.get_node("%TestModePanel").visible, "Umschalten auf 'Testmodus & Spielstände' zeigt TestModePanel")

	workspace_shell.select_section("ui_style")
	await process_frame
	_assert(workspace_shell.get_node("%UiStyleEditorPanel").visible, "Umschalten auf 'Spiel-Design & Inventar' zeigt UiStyleEditorPanel")

	workspace_shell.select_section("audio")
	await process_frame
	_assert(workspace_shell.get_node("%AudioEditorPanel").visible, "Umschalten auf 'Audio & Stimmen' zeigt AudioEditorPanel")

	workspace_shell.select_section("export")
	await process_frame
	_assert(workspace_shell.get_node("%ExportPanel").visible, "Umschalten auf 'Einstellungen & Export' zeigt ExportPanel")

	workspace_shell.select_section("project")
	await process_frame
	_assert(workspace_shell.get_node("%ProjectOverviewPanel").visible, "Zurückschalten auf 'Projektverwaltung' funktioniert")

	pm.close_current_project()
	await process_frame
	_assert(single_shell.visible and not start_screen.visible, "Schließen bleibt sauber in der Ein-Fenster-Raumansicht")

	main_node.queue_free()
	await process_frame


func _cleanup_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var item := dir.get_next()
	while not item.is_empty():
		if item != "." and item != "..":
			var full := path.path_join(item)
			if dir.current_is_dir():
				_cleanup_dir(full)
			else:
				DirAccess.remove_absolute(full)
		item = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)
