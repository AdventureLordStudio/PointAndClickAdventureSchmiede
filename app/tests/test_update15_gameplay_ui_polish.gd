class_name TestUpdate15GameplayUiPolish
extends RefCounted

## Automatisierte Tests für Update 1.5:
## 1. Release-Version im Fenstertitel & AppConstants ("Release V1.5")
## 2. Unsichtbare Hotspots im Spiel & Testmodus (Debug standardmäßig AUS) + pixelgenaue Cave-Escape-Hotspots
## 3. Echtes Hinlaufen vor jeder Aktion ("Gehen" auf Durchgang/Tunnel, "Benützen" auf Kiste/Fackel/Durchgang)
## 4. Optionale Öffnen-/Schließen-Schaltflächen & konfigurierbare Dialog-Position (unten/oben/über Figur)
## 5. Live-Spiel-Design & Inventar-Schablone im Testmodus
## 6. Raumeditor: Einzelne Wegpunkte verschieben/löschen/einfügen, Sicherheitsabfrage vor Löschen & Undo/Redo


static func run(assert_cb: Callable, tmp_base: String, lock_mgr: Node, tree_root: Window) -> void:
	print("\n[39] Update 1.5: Release-Titel, Unsichtbare Hotspots, Gehen+Aktion, Live-Inventar, Öffnen/Schließen, Wegpunkte & Undo")

	# 1. Release-Version in AppConstants
	assert_cb.call(not AppConstants.APP_RELEASE.is_empty(), "AppConstants.APP_RELEASE ist gesetzt (%s)" % AppConstants.APP_RELEASE)
	assert_cb.call(AppConstants.APP_TITLE.contains("Point&Click Adventure Schmiede"), "AppConstants.APP_TITLE zeigt den Produktnamen inkl. Release im Fenstertitel")

	# 2. Beispiel-Projekt „Flucht aus der Höhle“ erstellen & Hotspots prüfen
	var proj_dir := tmp_base.path_join("u15_cave_test")
	var create_res := ProjectRepository.create_new_project(
		proj_dir, "Flucht aus der Höhle V1.5", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true
	)
	assert_cb.call(create_res["ok"], "Update-1.5-Höhlenbeispiel angelegt")
	var bundle: Dictionary = create_res["bundle"]

	var room1: Dictionary = bundle["rooms"]["room_hoehlenkammer"]
	var found_seiten := false
	var found_tunnel := false
	for obj in room1.get("objects", []):
		var oid := str(obj.get("id", ""))
		if oid == "obj_durchgang_seitenkammer":
			found_seiten = true
			assert_cb.call(str(obj.get("category", "")) == "hotspot", "Seitenkammer-Durchgang hat category='hotspot' (kein sichtbarer Platzhalter)")
			var hr: Array = obj.get("hotspot_rect", [])
			assert_cb.call(hr.size() == 4 and int(hr[1]) < 460, "Seitenkammer-Durchgang liegt passend auf der oberen Wand-/Bodenlinie (y=%s)" % str(hr))
		elif oid == "obj_durchgang_tunnel":
			found_tunnel = true
			assert_cb.call(str(obj.get("category", "")) == "hotspot", "Stockdunkler Tunnel hat category='hotspot'")
			assert_cb.call(obj.get("hotspot_rect", []).size() == 4, "Stockdunkler Tunnel besitzt exaktes hotspot_rect")
	assert_cb.call(found_seiten and found_tunnel, "Beide Durchgangs-Hotspots in Raum 1 gefunden")

	# 3. StageView: Hotspots im Normalbetrieb & Testmodus standardmäßig UNSICHTBAR
	var stage := AdventureStageView.new()
	assert_cb.call(stage.show_debug_hotspots == false, "AdventureStageView.show_debug_hotspots ist standardmäßig AUS (Hotspots unsichtbar)")
	stage.free()

	# 4. Echtes Hinlaufen vor jeder Aktion („Gehen“ auf Durchgang & „Gehen“ auf Tunnel)
	lock_mgr.force_unlock_all("u15_test")
	var session := AdventureSession.new()
	var start_res := session.start_test_session(bundle, {"skip_prolog": true, "auto_save_on_room_change": false}, lock_mgr)
	assert_cb.call(start_res["ok"], "Test-Session gestartet")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Startet in room_hoehlenkammer")
	assert_cb.call(session.has_rule_for_target("walk", "obj_durchgang_seitenkammer"), "Seitenkammer-Durchgang reagiert auf Verb 'Gehen'")
	assert_cb.call(session.has_rule_for_target("walk", "obj_durchgang_tunnel"), "Stockdunkler Tunnel reagiert auf Verb 'Gehen'")

	# Lukas steht bei (340, 610) -> Klick mit "Gehen" auf Seitenkammer-Durchgang (rechts bei ~870)
	var walk_pos := session.get_target_walk_position("obj_durchgang_seitenkammer", "object", Vector2(880, 500))
	var act_res := session.walk_and_perform_verb("walk", "obj_durchgang_seitenkammer", walk_pos)
	assert_cb.call(act_res["ok"] and bool(act_res.get("walking_to_target", false)), "Klick auf Durchgang startet erst die Gehbewegung (kein Sofort-Teleport!)")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Während des Gehens bleibt Lukas noch im aktuellen Raum")

	# Mehrere Lauf-Ticks simulieren bis Lukas ankommt
	for _i in range(80):
		session.advance(0.1)
		if str(session.save_data["current_room_id"]) == "room_seitenkammer":
			break
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_seitenkammer", "Erst NACH dem Hinlaufen wechselt Lukas automatisch in die Seitenkammer")

	# Zurück zur Höhlenkammer mit „Gehen“
	var back_pos := session.get_target_walk_position("obj_zurueck_kammer", "object", Vector2(120, 520))
	session.walk_and_perform_verb("walk", "obj_zurueck_kammer", back_pos)
	for _i in range(80):
		session.advance(0.1)
		if str(session.save_data["current_room_id"]) == "room_hoehlenkammer":
			break
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Rückweg mit 'Gehen' führt sauber zurück in die Höhlenkammer")

	# Mit „Gehen“ auf den stockdunklen Tunnel -> Lukas läuft hin, DANN startet der Feuerzeug-Dialog
	var tun_pos := session.get_target_walk_position("obj_durchgang_tunnel", "object", Vector2(140, 480))
	var tun_res := session.walk_and_perform_verb("walk", "obj_durchgang_tunnel", tun_pos)
	assert_cb.call(tun_res["ok"] and bool(tun_res.get("walking_to_target", false)), "Klick mit 'Gehen' auf stockdunklen Tunnel lässt Lukas erst hinlaufen")
	assert_cb.call(not session.dialog_runner.is_active, "Dialog startet NICHT schon von der anderen Raumseite")
	for _i in range(80):
		session.advance(0.1)
		if session.dialog_runner.is_active:
			break
	assert_cb.call(session.dialog_runner.is_active, "Nach Ankunft am Tunnel startet automatisch der Dunkelheits-Dialog")
	var cur_line: Dictionary = session.dialog_runner.current_line_info
	assert_cb.call(str(cur_line.get("text", "")).contains("Stockfinster"), "Korrekter Tunnel-Dialogtext wird angezeigt")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	lock_mgr.force_unlock_all("u15_after_dialog")

	# 5. UiStyleDocument: Öffnen/Schließen-Option & Dialog-Position (unten/oben/über Figur) + Speichern/Laden
	var style := UiStyleDocument.get_active_style(bundle)
	assert_cb.call(bool(style.get("enable_open_close_verbs", false)) == true, "Öffnen/Schließen standardmäßig aktivierbar")
	assert_cb.call(str(style.get("dialog_position_mode", "")) == "bottom", "Standard-Dialogposition ist 'bottom' (unten oberhalb des Inventars)")
	style["enable_open_close_verbs"] = false
	style["dialog_position_mode"] = "above_speaker"
	style["inventory_slot_count"] = 12
	ProjectRepository.save_project(bundle)
	var reload_res := ProjectRepository.load_project(proj_dir)
	assert_cb.call(reload_res["ok"], "Projekt nach Schablonen-Änderung sauber neu geladen")
	var reloaded_style := UiStyleDocument.get_active_style(reload_res["bundle"])
	assert_cb.call(bool(reloaded_style.get("enable_open_close_verbs", true)) == false, "Öffnen/Schließen lässt sich pro Schablone deaktivieren & speichern")
	assert_cb.call(str(reloaded_style.get("dialog_position_mode", "")) == "above_speaker", "Dialog-Position wird sauber gespeichert & geladen")

	# 6. TestModePanel & StandalonePlayer übernehmen Schablone live (Slot-Anzahl & Öffnen/Schließen)
	var test_packed: PackedScene = load("res://src/editors/testing/test_mode_panel.tscn")
	var test_panel := test_packed.instantiate()
	tree_root.add_child(test_panel)
	test_panel.apply_active_ui_style_for_bundle(bundle)
	assert_cb.call(test_panel.show_hotspots_debug_check.button_pressed == false, "TestModePanel Debug-Hotspot-Haken ist standardmäßig AUS")
	assert_cb.call(test_panel.verb_open_btn.visible == true and test_panel.verb_close_btn.visible == true, "TestModePanel hält alle 8 festen v2.0-Aktionsbuttons inkl. Öffne/Schließe sichtbar")
	assert_cb.call(test_panel.inv_slots_hbox.get_child_count() == 12, "TestModePanel zeigt live exakt 12 gestaltete Inventarfächer der aktiven Schablone")

	style["enable_open_close_verbs"] = true
	style["inventory_slot_count"] = 8
	test_panel.apply_active_ui_style_for_bundle(bundle)
	assert_cb.call(test_panel.verb_open_btn.visible == true and test_panel.verb_close_btn.visible == true, "TestModePanel blendet Öffne/Schließe ein, wenn aktiviert")
	assert_cb.call(test_panel.inv_slots_hbox.get_child_count() == 8, "TestModePanel aktualisiert live auf 8 Inventarfächer")
	test_panel.queue_free()

	# 7. Raumeditor: Einzelne Wegpunkte verschieben, löschen & einfügen + Sicherheitsabfrage + Undo/Redo
	var test_room := RoomDocument.create_room_in_bundle(bundle, "Wegpunkt-Testraum")
	RoomDocument.add_walkable_polygon(test_room, PackedVector2Array([
		Vector2(100, 500), Vector2(500, 500), Vector2(600, 700), Vector2(100, 700), Vector2(50, 600)
	]))
	assert_cb.call(RoomDocument.move_polygon_vertex(test_room, "walkable_polygons", 0, 1, Vector2(520, 480)), "Einzelner Wegpunkt kann verschoben werden")
	var moved_pt: Array = test_room["walkable_polygons"][0]["points"][1]
	assert_cb.call(int(moved_pt[0]) == 520 and int(moved_pt[1]) == 480, "Verschobener Wegpunkt hat exakte neue Koordinaten")
	assert_cb.call(RoomDocument.remove_polygon_vertex(test_room, "walkable_polygons", 0, 4), "Einzelner Wegpunkt kann entfernt werden (5 -> 4 Punkte)")
	assert_cb.call((test_room["walkable_polygons"][0]["points"] as Array).size() == 4, "Laufbereich hat nach Einzelpunkt-Entfernung noch 4 gültige Punkte")
	assert_cb.call(RoomDocument.insert_polygon_vertex(test_room, "walkable_polygons", 0, 2, Vector2(560, 600)), "Neuer Wegpunkt kann auf einer Kante eingefügt werden")
	assert_cb.call((test_room["walkable_polygons"][0]["points"] as Array).size() == 5, "Laufbereich hat nach Einfügen wieder 5 Punkte")

	# Undo / Redo & Sicherheitsabfrage im RoomEditorPanel prüfen
	var pm := tree_root.get_node_or_null("ProjectManager")
	if pm != null:
		pm.current_bundle = bundle
		pm.is_project_open = true
		var room_packed: PackedScene = load("res://src/editors/room/room_editor_panel.tscn")
		var room_panel := room_packed.instantiate()
		tree_root.add_child(room_panel)
		room_panel.refresh_from_project()
		assert_cb.call(room_panel.confirm_delete_dialog != null, "RoomEditorPanel besitzt eine Sicherheitsabfrage vor dem Löschen")
		var active_r: Dictionary = bundle["rooms"][room_panel._active_room_id]
		var orig_obj_count: int = (active_r.get("objects", []) as Array).size()
		room_panel._push_undo_snapshot()
		RoomDocument.add_object(active_r, "Test-Tisch", "", Vector2(300, 300), "furniture")
		assert_cb.call((bundle["rooms"][room_panel._active_room_id]["objects"] as Array).size() == orig_obj_count + 1, "Objekt im Raum hinzugefügt")
		assert_cb.call(room_panel.undo_room_edit(), "Rückgängig (Undo) im Raumeditor erfolgreich")
		assert_cb.call((bundle["rooms"][room_panel._active_room_id]["objects"] as Array).size() == orig_obj_count, "Undo stellt vorherigen Raumzustand wieder her")
		assert_cb.call(room_panel.redo_room_edit(), "Wiederholen (Redo) im Raumeditor erfolgreich")
		assert_cb.call((bundle["rooms"][room_panel._active_room_id]["objects"] as Array).size() == orig_obj_count + 1, "Redo stellt Änderung wieder her")
		room_panel.queue_free()
		pm.is_project_open = false
		pm.current_bundle = {}
