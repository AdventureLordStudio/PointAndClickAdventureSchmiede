class_name TestStage8ChaptersSavesAndTestmode
extends RefCounted

## Automatisierte Tests für Stufe 8:
## - Mehrere Kapitel mit eigenem Prolog, eigenen Räumen & eigenem Epilog
##   (Epilog beendet NICHT automatisch das gesamte Spiel -> Übergang zu Kapitel 2!)
## - Testmodus: Direktstart in jedes Kapitel/jeden Raum, Prolog/Epilog überspringen,
##   vorbereitetes Test-Inventar, unveränderter Normalmodus
## - Testmodus: Schnellspeichern an jeder Stelle + Auto-Save bei Raumwechsel/Ereignis + Begrenzung
## - 12 Spieler-Speicherplätze, sichere Speicher-Regel bei Aktionssperre & strikte Raum-Isolation


static func run(assert_cb: Callable, tmp_base: String, lock_manager: Node) -> void:
	_test_multi_chapter_prolog_epilog_flow(assert_cb, tmp_base, lock_manager)
	_test_mode_direct_start_and_autosave_snapshots(assert_cb, tmp_base, lock_manager)
	_test_twelve_player_slots_and_room_isolation(assert_cb, tmp_base, lock_manager)


static func _test_multi_chapter_prolog_epilog_flow(assert_cb: Callable, tmp_base: String, lock_manager: Node) -> void:
	print("\n[27] Mehrere Kapitel: Prolog → Adventure → Epilog → Kapitel 2 (kein vorzeitiges Ende)")
	var proj_dir := tmp_base.path_join("stage8_chapters")
	var create_res := ProjectRepository.create_new_project(proj_dir, "Mehrkapitel-Test", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true)
	var bundle: Dictionary = create_res["bundle"]

	var tpl := ChapterDocument.apply_two_chapter_template(bundle)
	var chap1_id := str(tpl["chapter1"]["id"])
	var chap2_id := str(tpl["chapter2"]["id"])
	bundle["config"]["start_chapter_id"] = chap1_id

	var save_res := ProjectRepository.save_project(bundle)
	assert_cb.call(save_res["ok"], "Projekt mit 2 Kapiteln (je Prolog & Epilog) gespeichert")
	var reloaded: Dictionary = ProjectRepository.load_project(proj_dir)["bundle"]
	assert_cb.call(ChapterDocument.get_chapters(reloaded).size() == 2, "Beide Kapitel nach Neuladen vorhanden")

	lock_manager.force_unlock_all("stage8_init")
	var session := AdventureSession.new()
	var start_res := session.start_normal_game(reloaded, lock_manager)
	assert_cb.call(start_res["ok"] and session.phase == "prolog", "Normaler Spielstart beginnt mit Prolog von Kapitel 1")
	assert_cb.call(str(session.save_data["current_chapter_id"]) == chap1_id, "Aktives Kapitel ist Kapitel 1")

	# Prolog Kapitel 1 abspielen lassen
	for _i in range(25):
		session.advance(0.1)
	assert_cb.call(session.phase == "gameplay", "Nach Prolog Kapitel 1 wechselt das Spiel sauber in den Spielmodus")

	# Epilog Kapitel 1 auslösen -> darf das Gesamtspiel NICHT beenden!
	var ep1_res := session.trigger_chapter_epilog()
	assert_cb.call(ep1_res["ok"] and session.phase == "epilog", "Epilog von Kapitel 1 gestartet")
	for _i in range(25):
		session.advance(0.1)

	assert_cb.call(str(session.save_data["current_chapter_id"]) == chap2_id, "Nach Epilog Kapitel 1 startet automatisch Kapitel 2 (kein vorzeitiges Spielende!)")
	assert_cb.call(session.phase == "prolog", "Kapitel 2 beginnt mit seinem eigenen Prolog")

	for _i in range(25):
		session.advance(0.1)
	assert_cb.call(session.phase == "gameplay", "Nach Prolog Kapitel 2 startet Gameplay von Kapitel 2")

	# Epilog Kapitel 2 (ends_game_after_epilog = true) -> jetzt endet das Spiel
	session.trigger_chapter_epilog()
	for _i in range(25):
		session.advance(0.1)
	assert_cb.call(session.phase == "game_completed", "Nach dem letzten Epilog (Kapitel 2) wird das Spiel sauber abgeschlossen")


static func _test_mode_direct_start_and_autosave_snapshots(assert_cb: Callable, tmp_base: String, lock_manager: Node) -> void:
	print("\n[28] Testmodus: Direktstart, Prolog/Epilog überspringen, Schnellspeichern & Auto-Save")
	var proj_dir := tmp_base.path_join("stage8_testmode")
	var create_res := ProjectRepository.create_new_project(proj_dir, "Testmodus-Adventure", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true)
	var bundle: Dictionary = create_res["bundle"]
	var tpl := ChapterDocument.apply_two_chapter_template(bundle)
	var chap1_id := str(tpl["chapter1"]["id"])
	var chap2_id := str(tpl["chapter2"]["id"])
	bundle["config"]["start_chapter_id"] = chap1_id
	bundle["config"]["test_mode_settings"]["max_auto_snapshots"] = 2

	var key_item := ItemDocument.create_item_in_bundle(bundle, "Testschlüssel")
	var key_id := str(key_item["id"])
	ProjectRepository.save_project(bundle)

	lock_manager.force_unlock_all("stage8_testmode_init")
	var session := AdventureSession.new()
	var t_res := session.start_test_session(bundle, {
		"chapter_id": chap2_id,
		"room_id": "room_seitenkammer",
		"skip_prolog": true,
		"skip_epilog": true,
		"starting_inventory": [key_id],
		"initial_flags": {"test_flag": true},
		"auto_save_on_room_change": true,
	}, lock_manager)

	assert_cb.call(t_res["ok"] and session.phase == "gameplay", "Testmodus startet direkt im Gameplay (Prolog übersprungen)")
	assert_cb.call(str(session.save_data["current_chapter_id"]) == chap2_id, "Testmodus springt direkt in Kapitel 2")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_seitenkammer", "Testmodus öffnet direkt den gewünschten Raum (Seitenkammer)")
	assert_cb.call(session.save_data["player"]["inventory_item_ids"].has(key_id), "Vorbereitetes Test-Inventar enthält den Testschlüssel")
	assert_cb.call(bool(session.save_data["global_state"]["flags"].get("test_flag", false)), "Test-Startflag wurde gesetzt")
	assert_cb.call(str(bundle["config"]["start_chapter_id"]) == chap1_id, "Testmodus verändert den normalen Spielstart (Kapitel 1) NICHT")

	# Auto-Save beim Betreten des Startraums wurde bereits geschrieben
	assert_cb.call(not session.get_last_auto_snapshot_path().is_empty(), "Auto-Save-Snapshot wurde beim Raumwechsel automatisch angelegt")

	# Schnellspeichern an JEDER Stelle (auch wenn ein spezieller Zustand anliegt)
	session.mover.set_start_position(Vector2(333, 555), "right")
	session.save_data["global_state"]["flags"]["vor_korrektur"] = true
	var quick := session.quick_save_test_snapshot("Vor Seitenkammer-Szene")
	assert_cb.call(quick["ok"], "Manuelles Schnellspeichern im Testmodus jederzeit erfolgreich")

	# Weitere Raumwechsel -> Auto-Save-Limit (max_auto_snapshots = 2) räumt nur Auto-Saves auf, nie manuelle Snapshots!
	session.enter_room("room_hoehlenkammer")
	session.enter_room("room_seitenkammer")
	var all_snaps := SaveManager.list_test_snapshots(proj_dir)
	var auto_count := 0
	var manual_found := false
	for s in all_snaps:
		if bool(s["is_auto"]):
			auto_count += 1
		elif str(s["label"]) == "Vor Seitenkammer-Szene":
			manual_found = true
	assert_cb.call(auto_count <= 2, "Auto-Save-Begrenzung hält maximal 2 Auto-Snapshots (%d)" % auto_count)
	assert_cb.call(manual_found, "Manueller Schnellspeicherpunkt bleibt vom Auto-Save-Aufräumen unberührt")

	# Zurückspringen auf manuellen Schnellspeicherpunkt -> exakte Position & Raum wiederhergestellt
	session.save_data["global_state"]["flags"]["vor_korrektur"] = false
	var load_snap := session.load_test_snapshot(str(quick["path"]))
	assert_cb.call(load_snap["ok"], "Test-Schnellspeicherpunkt erfolgreich geladen")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_seitenkammer" and session.mover.position.distance_to(Vector2(333, 555)) < 1.5, "Position (333, 555) & Raum aus Schnellspeicher exakt wiederhergestellt")
	assert_cb.call(bool(session.save_data["global_state"]["flags"].get("vor_korrektur", false)), "Zustand aus Schnellspeicher exakt wiederhergestellt")

	# Epilog überspringen im Testmodus
	var ep_skip := session.trigger_chapter_epilog()
	assert_cb.call(bool(ep_skip.get("skipped_epilog", false)) and session.phase == "game_completed", "Epilog kann im Testmodus übersprungen werden")


static func _test_twelve_player_slots_and_room_isolation(assert_cb: Callable, tmp_base: String, lock_manager: Node) -> void:
	print("\n[29] 12 Spieler-Speicherplätze, Aktionssperr-Schutz & strikte Raum-Isolation")
	var proj_dir := tmp_base.path_join("stage8_slots")
	var create_res := ProjectRepository.create_new_project(proj_dir, "Speicher-Test", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true)
	var bundle: Dictionary = create_res["bundle"]
	var hall := RoomDocument.create_room_in_bundle(bundle, "Kristallhalle")
	var hall_id := str(hall["id"])
	ProjectRepository.save_project(bundle)

	var slots_initial := SaveManager.list_slots(proj_dir, SaveManager.get_slot_count(bundle))
	assert_cb.call(slots_initial.size() == 12, "Standardmäßig stehen exakt 12 Spieler-Speicherplätze bereit")

	lock_manager.force_unlock_all("stage8_slots_init")
	var session := AdventureSession.new()
	session.start_normal_game(bundle, lock_manager)
	session.enter_room(hall_id)

	# Kristallhalle hat geöffnetes Tor & 7 Kristalle im Sockel
	var hstate := StateSchema.ensure_room_state(session.save_data, hall_id)
	hstate["object_states"]["obj_tor"] = {"state": "open", "visible": true}
	hstate["puzzle_states"]["puz_kristalle"] = {"solved": true, "sockets": {"sock_g1": {"item_id": "k_g1", "locked": true}}}
	session.save_data["global_state"]["flags"]["waechter_1_weg"] = true

	# Während einer gesperrten Aktion ist reguläres Speichern blockiert (außer an sicherem Speicherpunkt)
	var tok: int = lock_manager.acquire_lock("cutscene:test_lock")
	var blocked_save := session.save_to_player_slot(1, "Gesperrt", false)
	assert_cb.call(not blocked_save["ok"] and bool(blocked_save.get("blocked_by_action", false)), "Während laufender Sequenz wird ungesichertes Speichern sauber blockiert")
	var safe_save := session.save_to_player_slot(12, "Sicherer Speicherpunkt", true)
	assert_cb.call(safe_save["ok"], "An einem ausdrücklich sicheren Speicherpunkt darf auch Platz 12 gespeichert werden")
	lock_manager.release_lock(tok)

	# Reguläres Speichern in der Höhlenkammer (Platz 1)
	session.enter_room("room_hoehlenkammer")
	var slot1_res := session.save_to_player_slot(1, "In der Höhlenkammer")
	assert_cb.call(slot1_res["ok"], "Reguläres Speichern auf Platz 1 erfolgreich")

	# Test-Snapshots dürfen die 12 regulären Spielerplätze niemals überschreiben
	session.quick_save_test_snapshot("Separater Test-Snapshot")
	var slots_after := SaveManager.list_slots(proj_dir, 12)
	var occupied_count := 0
	for sl in slots_after:
		if bool(sl["occupied"]):
			occupied_count += 1
	assert_cb.call(occupied_count == 2, "Nur Platz 1 & 12 belegt – Test-Snapshots bleiben strikt getrennt")

	# Laden von Platz 1 (Höhlenkammer): KEIN Tor und KEINE Kristallsockel aus der Kristallhalle!
	var load1 := session.load_from_player_slot(1)
	assert_cb.call(load1["ok"] and str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Platz 1 lädt exakt die Höhlenkammer")
	assert_cb.call(session.active_room_restore["room_state"]["object_states"].is_empty() and session.active_room_restore["room_state"]["puzzle_states"].is_empty(), "Strikte Raum-Isolation beim Laden: Höhlenkammer übernimmt KEINE Kristallhallen-Objekte")
	assert_cb.call(bool(session.save_data["global_state"]["flags"].get("waechter_1_weg", false)), "Globaler Zustand bleibt nach dem Laden erhalten")

	# Wechsel zurück in die Kristallhalle stellt Tor & Sockel vollständig wieder her
	session.enter_room(hall_id)
	assert_cb.call(str(session.active_room_restore["room_state"]["object_states"]["obj_tor"]["state"]) == "open", "Beim erneuten Betreten der Kristallhalle bleibt das Tor dauerhaft offen")
	assert_cb.call(bool(session.active_room_restore["room_state"]["puzzle_states"]["puz_kristalle"]["solved"]), "Beim erneuten Betreten der Kristallhalle bleiben alle Sockel gelöst")
