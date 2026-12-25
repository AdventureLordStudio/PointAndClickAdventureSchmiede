class_name TestUpdate11ComfortFeatures
extends RefCounted

## Automatisierte Tests für Update 1.1:
## - Raum-Hintergrund-Varianten & verzögerte Bildfolge (4.bmp → 4b.bmp → 4c.bmp ohne VB6-Timer)
## - Fixe Kulissen-Hotspots mit Schwebetext (Tooltip) & Varianten-Bindung (5.bmp vs. 5b.bmp)
## - Frei platzierte animierte Objekte mit state_images & konfigurierbarer Zustands-Persistenz
## - Mehrere definierbare Inventar- & Aktionsleisten-Schablonen + eigene .cur-Mauszeiger
## - Titelmusik VOR Prolog, Prolog-Musik WÄHREND Prolog & 3 Lautstärkeregler (Musik/Dialog/Geräusche)


static func run(assert_cb: Callable, tmp_base: String, lock_manager: Node, tree_root: Node) -> void:
	_test_room_background_sequences_and_tooltips(assert_cb, tmp_base, lock_manager, tree_root)
	_test_placed_object_animation_and_persistence(assert_cb, tmp_base, lock_manager)
	_test_ui_styles_cursors_and_music_volumes(assert_cb, tmp_base, tree_root)
	_test_update13_cave_escape_and_wizard_fix(assert_cb, tmp_base, lock_manager, tree_root)


static func _test_room_background_sequences_and_tooltips(
	assert_cb: Callable,
	tmp_base: String,
	lock_manager: Node,
	tree_root: Node
) -> void:
	print("\n[32] Raum 4 (4→4b→4c Verzögerung) & Raum 5 (5/5b Kulissen-Tooltips & Persistenz)")
	var proj_dir := tmp_base.path_join("update11_rooms")
	var bundle: Dictionary = ProjectRepository.create_new_project(
		proj_dir, "Retro Raum-Varianten", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true
	)["bundle"]

	# Raum 4: 4.bmp (zu) → 4b.bmp (leicht offen) → 4c.bmp (komplett offen)
	var r4 := RoomDocument.create_room_in_bundle(bundle, "Raum 4 Schrank")
	var r4_id := str(r4["id"])
	RoomDocument.set_background(r4, "assets/backgrounds/Raum_4.bmp")
	RoomDocument.add_background_variant(r4, "4b", "Schrank leicht offen", "assets/backgrounds/Raum_4b.bmp")
	RoomDocument.add_background_variant(r4, "4c", "Schrank komplett offen", "assets/backgrounds/Raum_4c.bmp")
	RoomDocument.set_persist_background_state(r4, true)
	var schrank_hs := RoomDocument.add_object(r4, "Schrank", "", Vector2(300, 220), "hotspot", 20, 1.0, Vector2(180, 260))
	RoomDocument.set_object_tooltip(r4, str(schrank_hs["id"]), "Alter Holzschrank")

	var open_rule := EventDocument.create_rule_in_bundle(bundle, "Schrank 4b->4c öffnen", "use", str(schrank_hs["id"]), r4_id)
	open_rule["actions"].append({
		"type": "play_background_sequence",
		"room_id": r4_id,
		"steps": [
			{"variant_id": "4b", "delay_sec": 0.3},
			{"variant_id": "4c", "delay_sec": 0.3},
		],
	})

	# Raum 5: 5.bmp (Bild an Wand + Podest) vs. 5b.bmp (Bild am Boden, Nische dahinter sichtbar)
	var r5 := RoomDocument.create_room_in_bundle(bundle, "Raum 5 Gemälde")
	var r5_id := str(r5["id"])
	RoomDocument.set_background(r5, "assets/backgrounds/Raum_5.bmp")
	RoomDocument.add_background_variant(r5, "5b", "Bild lehnt am Boden", "assets/backgrounds/Raum_5b.bmp")

	var wall_pic := RoomDocument.add_object(r5, "Bild Wand", "", Vector2(400, 150), "hotspot", 20, 1.0, Vector2(160, 120))
	RoomDocument.set_object_tooltip(r5, str(wall_pic["id"]), "Gemälde an der Wand")
	RoomDocument.set_object_only_in_variants(r5, str(wall_pic["id"]), ["default"])

	var niche := RoomDocument.add_object(r5, "Nische", "", Vector2(410, 160), "hotspot", 20, 1.0, Vector2(140, 100))
	RoomDocument.set_object_tooltip(r5, str(niche["id"]), "Versteckte Nische")
	RoomDocument.set_object_only_in_variants(r5, str(niche["id"]), ["5b"])

	var floor_pic := RoomDocument.add_object(r5, "Bild Boden", "", Vector2(400, 500), "hotspot", 20, 1.0, Vector2(160, 120))
	RoomDocument.set_object_tooltip(r5, str(floor_pic["id"]), "Gemälde (lehnt am Boden)")
	RoomDocument.set_object_only_in_variants(r5, str(floor_pic["id"]), ["5b"])

	# Raum mit persist_background_state = false (setzt beim Wiederbetreten zurück!)
	var r_reset := RoomDocument.create_room_in_bundle(bundle, "Reset-Raum")
	var r_reset_id := str(r_reset["id"])
	RoomDocument.set_background(r_reset, "assets/backgrounds/reset_a.bmp")
	RoomDocument.add_background_variant(r_reset, "alt", "Temp", "assets/backgrounds/reset_b.bmp")
	RoomDocument.set_persist_background_state(r_reset, false)

	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Projekt mit Raum-Varianten (4b/4c, 5b) & Tooltips gespeichert")
	var reloaded: Dictionary = ProjectRepository.load_project(proj_dir)["bundle"]

	lock_manager.force_unlock_all("u11_init")
	var session := AdventureSession.new()
	session.start_normal_game(reloaded, lock_manager, proj_dir)
	session.enter_room(r4_id)

	assert_cb.call(RoomDocument.resolve_background_image(session.get_current_room(), session.get_active_background_variant_id()) == "assets/backgrounds/Raum_4.bmp", "Raum 4 startet mit Standardbild Raum_4.bmp")
	session.perform_verb("use", str(schrank_hs["id"]))
	assert_cb.call(lock_manager.is_locked(), "Während verzögerter Schrank-Bildfolge (4b → 4c) bleibt Aktionsleiste sicher gesperrt")

	session.advance(0.35)
	assert_cb.call(session.get_active_background_variant_id() == "4b", "Nach 0,35 Sek. wechselt Hintergrund automatisch auf Variante 4b (leicht geöffnet)")
	assert_cb.call(RoomDocument.resolve_background_image(session.get_current_room(), session.get_active_background_variant_id()) == "assets/backgrounds/Raum_4b.bmp", "Raum 4 zeigt jetzt Raum_4b.bmp")

	session.advance(0.35)
	assert_cb.call(session.get_active_background_variant_id() == "4c", "Nach weiteren 0,35 Sek. wechselt Hintergrund automatisch auf Variante 4c (komplett geöffnet)")
	assert_cb.call(not lock_manager.is_locked(), "Nach Abschluss der Bildfolge wird Aktionsleiste sauber freigegeben")

	# Raum verlassen, speichern, laden & Raum 4 erneut betreten -> bleibt dauerhaft auf 4c!
	session.enter_room(r5_id)
	assert_cb.call(session.save_to_player_slot(1, "Nach Schrank 4c")["ok"], "Spielstand mit offenem Schrank (4c) gespeichert")
	session.load_from_player_slot(1)
	session.enter_room(r4_id)
	assert_cb.call(session.get_active_background_variant_id() == "4c", "Nach Speichern, Laden & Wiederbetreten bleibt Raum 4 dauerhaft auf 4c.bmp")

	# Raum 5 Hover-Tooltips prüfen (5.bmp vs. 5b.bmp)
	session.enter_room(r5_id)
	var stage := AdventureStageView.new()
	tree_root.add_child(stage)
	stage.bind_session(session)
	assert_cb.call(stage.get_tooltip_at_logical_pos(Vector2(450, 200)) == "Gemälde an der Wand", "In Raum 5.bmp zeigt Maus über der Wand Tooltip „Gemälde an der Wand“")
	assert_cb.call(stage.get_tooltip_at_logical_pos(Vector2(450, 540)) == "", "In Raum 5.bmp ist das am Boden lehnende Gemälde noch nicht aktiv")

	session.interaction_engine.execute_actions(reloaded, session.save_data, r5_id, [{"type": "set_room_background", "target": "5b"}], lock_manager)
	session.refresh_active_room_restore()
	assert_cb.call(stage.get_tooltip_at_logical_pos(Vector2(450, 200)) == "Versteckte Nische", "In Raum 5b.bmp erscheint an der Wand der Tooltip „Versteckte Nische“")
	assert_cb.call(stage.get_tooltip_at_logical_pos(Vector2(450, 540)) == "Gemälde (lehnt am Boden)", "In Raum 5b.bmp erscheint unten der Tooltip „Gemälde (lehnt am Boden)“")
	stage.queue_free()

	# Nicht-persistenter Raum setzt sich beim Wiederbetreten gezielt zurück
	session.enter_room(r_reset_id)
	session.interaction_engine.execute_actions(reloaded, session.save_data, r_reset_id, [{"type": "set_room_background", "target": "alt"}], lock_manager)
	assert_cb.call(session.get_active_background_variant_id() == "alt", "Temporäre Variante im Reset-Raum aktiv")
	session.enter_room(r4_id)
	session.enter_room(r_reset_id)
	assert_cb.call(session.get_active_background_variant_id() == "default", "Raum mit persist_background_state=false setzt sich beim Wiederbetreten sauber auf Standard zurück")


static func _test_placed_object_animation_and_persistence(
	assert_cb: Callable,
	tmp_base: String,
	lock_manager: Node
) -> void:
	print("\n[33] Frei platziertes animiertes Objekt (Schrank 0→1→2) & wählbare Zustands-Persistenz")
	var proj_dir := tmp_base.path_join("update11_obj_anim")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Objekt-Anim-Test", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true)["bundle"]
	var r1: Dictionary = bundle["rooms"]["room_hoehlenkammer"]

	var cab := RoomDocument.add_object(r1, "Freier Schrank", "assets/objects/schrank_zu.png", Vector2(200, 300))
	var cab_id := str(cab["id"])
	RoomDocument.set_object_state_images(r1, cab_id, ["assets/objects/schrank_zu.png", "assets/objects/schrank_halb.png", "assets/objects/schrank_offen.png"])
	RoomDocument.set_object_persist_state(r1, cab_id, true)

	var temp_obj := RoomDocument.add_object(r1, "Wackel-Deckel", "assets/objects/deckel_0.png", Vector2(600, 300))
	var temp_id := str(temp_obj["id"])
	RoomDocument.set_object_persist_state(r1, temp_id, false)

	var anim_rule := EventDocument.create_rule_in_bundle(bundle, "Freien Schrank animiert öffnen", "use", cab_id, "room_hoehlenkammer")
	anim_rule["actions"].append({
		"type": "animate_object_states",
		"target": cab_id,
		"states": [1, 2],
		"delay_sec": 0.25,
	})

	lock_manager.force_unlock_all("u11_obj_init")
	var session := AdventureSession.new()
	session.start_normal_game(bundle, lock_manager, proj_dir)
	session.perform_verb("use", cab_id)

	var st_mid := int(session.active_room_restore["room_state"]["object_states"][cab_id]["state"])
	assert_cb.call(st_mid == 1 and RoomDocument.resolve_object_image(cab, st_mid) == "assets/objects/schrank_halb.png", "Freier Schrank zeigt sofort Zwischenbild 1 (schrank_halb.png)")
	session.advance(0.3)
	var st_end := int(session.active_room_restore["room_state"]["object_states"][cab_id]["state"])
	assert_cb.call(st_end == 2 and RoomDocument.resolve_object_image(cab, st_end) == "assets/objects/schrank_offen.png", "Nach Verzögerung erreicht freier Schrank Endbild 2 (schrank_offen.png)")

	# Temp-Objekt ändern & Raum verlassen/wiederbetreten
	session.save_data["room_states"]["room_hoehlenkammer"]["object_states"][temp_id] = {"state": 1}
	session.enter_room("room_seitenkammer")
	session.enter_room("room_hoehlenkammer")
	assert_cb.call(int(session.active_room_restore["room_state"]["object_states"][cab_id]["state"]) == 2, "Persistenter Schrank behält Endzustand 2 beim Wiederbetreten")
	assert_cb.call(int(session.active_room_restore["room_state"]["object_states"][temp_id]["state"]) == 0, "Objekt mit persist_state=false setzt Zustand beim Wiederbetreten zurück")


static func _test_ui_styles_cursors_and_music_volumes(
	assert_cb: Callable,
	tmp_base: String,
	tree_root: Node
) -> void:
	print("\n[34] Mehrere Inventar-Schablonen, .cur-Mauszeiger, Titel-/Prolog-Musik & 3 Lautstärkeregler")
	var proj_dir := tmp_base.path_join("update11_styles_audio")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Retro Design & Audio", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, true)["bundle"]

	# 1. Mehrere Inventar-Schablonen prüfen + eigene 14-Fächer-Schablone anlegen
	assert_cb.call(UiStyleDocument.get_styles(bundle).size() >= 3, "Mindestens 3 Standard-Inventar-Schablonen vorhanden (inkl. Klassisch Warm / Retro-Stil)")
	var custom := UiStyleDocument.create_style(bundle, "Großes Retro-Inventar", "style_classic_warm")
	custom["inventory_slot_count"] = 14
	custom["outer_frame_color"] = "#FFD700"
	UiStyleDocument.set_active_style(bundle, str(custom["id"]))

	# Echte .cur-Datei importieren und der Aktion 'look' (Schaue) zuordnen
	var cur_src := tmp_base.path_join("Schaue.cur")
	_write_minimal_cur(cur_src, 16, 16, 5, 9)
	var cur_imp := ImageAssetLoader.import_into_project(cur_src, proj_dir, "assets/cursors")
	assert_cb.call(cur_imp["ok"], "Schaue.cur ins Projekt importiert")
	UiStyleDocument.set_cursor_for_action(bundle, str(custom["id"]), "look", str(cur_imp["relative_path"]))

	# 2. Titelmusik VOR Prolog + Prolog-Musik WÄHREND Prolog + 3 Lautstärkeregler
	var t_wav := tmp_base.path_join("titelmusik.wav")
	var p_wav := tmp_base.path_join("prologmusik.wav")
	AudioAssetManager.generate_wav_tone_file(t_wav, 261.6, 0.6)
	AudioAssetManager.generate_wav_tone_file(p_wav, 329.6, 0.6)
	var t_imp := AudioAssetManager.import_audio_file(bundle, t_wav, "musik_titel_prolog", "Titelmusik")
	var p_imp := AudioAssetManager.import_audio_file(bundle, p_wav, "musik_titel_prolog", "Prologmusik")
	var title_mid := str(t_imp["entry"]["id"])
	var prolog_mid := str(p_imp["entry"]["id"])

	bundle["config"]["audio_settings"]["title_music_id"] = title_mid
	bundle["config"]["audio_settings"]["prolog_music_id"] = prolog_mid
	AudioAssetManager.set_audio_volumes(bundle, 0.55, 0.95, 0.70)
	ChapterDocument.apply_two_chapter_template(bundle)

	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Projekt mit eigener UI-Schablone, Cursor, Titel-/Prolog-Musik & Lautstärken gespeichert")
	var reloaded: Dictionary = ProjectRepository.load_project(proj_dir)["bundle"]

	var active_st := UiStyleDocument.get_active_style(reloaded)
	assert_cb.call(str(active_st["name"]) == "Großes Retro-Inventar" and int(active_st["inventory_slot_count"]) == 14, "Aktive 14-Fächer-Inventar-Schablone nach Neuladen erhalten")
	var loaded_cur := UiStyleDocument.load_cursor_texture_and_hotspot(proj_dir, str(active_st["cursors"]["look"]))
	assert_cb.call(loaded_cur["ok"] and loaded_cur["hotspot"] == Vector2(5, 9), "Eigener Schaue.cur-Mauszeiger inkl. Hotspot (5, 9) aus Schablone geladen")

	var vols := AudioAssetManager.get_audio_volumes(reloaded)
	assert_cb.call(absf(float(vols["music_volume"]) - 0.55) < 0.01 and absf(float(vols["voice_volume"]) - 0.95) < 0.01 and absf(float(vols["sfx_volume"]) - 0.70) < 0.01, "Alle 3 Lautstärkeregler (Musik 55%, Dialog 95%, Geräusche 70%) nach Neuladen exakt erhalten")

	assert_cb.call(AudioAssetManager.resolve_music_id_for_phase(reloaded, "title") == title_mid, "Vor dem Prolog wird die Titelmusik gewählt")
	var chap1_id := str(ChapterDocument.get_chapters(reloaded)[0]["id"])
	assert_cb.call(AudioAssetManager.resolve_music_id_for_phase(reloaded, "prolog", chap1_id) == prolog_mid, "Während des Prologs wird die Prolog-Musik gewählt")

	# StandalonePlayer gegen das Projekt booten: Titelmusik läuft vor Prolog, 14 Fächer gerendert, Prolog-Musik startet bei Spielstart!
	var player_scene: PackedScene = load("res://src/runtime/standalone_player.tscn")
	var player_node := player_scene.instantiate()
	tree_root.add_child(player_node)
	player_node.boot_from_game_dir(proj_dir, tmp_base.path_join("u11_player_saves"))
	assert_cb.call(str(player_node.current_music_id) == title_mid, "StandalonePlayer startet beim Öffnen automatisch mit Titelmusik VOR dem Prolog")
	assert_cb.call(player_node.get_node("%PInvSlotsHBox").get_child_count() == 14, "StandalonePlayer rendert exakt die 14 konfigurierten Inventar-Fächer der Schablone")
	player_node._on_new_game()
	assert_cb.call(player_node.session.phase == "prolog" and str(player_node.current_music_id) == prolog_mid, "Beim Starten des Prologs schaltet der Player sauber auf die Prolog-Musik um")
	player_node.queue_free()


static func _test_update13_cave_escape_and_wizard_fix(
	assert_cb: Callable,
	tmp_base: String,
	lock_manager: Node,
	tree_root: Node
) -> void:
	print("\n[35] Update 1.3: NewProjectDialog-Schaltflächen & kompletter Durchlauf „Flucht aus der finsteren Höhle“")

	var dlg_scene: PackedScene = load("res://src/ui/new_project_dialog.tscn")
	assert_cb.call(dlg_scene != null, "NewProjectDialog-Szene erfolgreich geladen")
	if dlg_scene != null:
		var dlg := dlg_scene.instantiate()
		tree_root.add_child(dlg)
		assert_cb.call(dlg.get_node("%CreateButton") != null and dlg.get_node("%CancelButton") != null, "Fest verankerte Schaltflächen „Adventure anlegen“ & „Abbrechen“ vorhanden")
		assert_cb.call(dlg.get_node("%ExtraOptionsCard") != null, "Bereich „Zusätzliche Optionen“ im Projekt-Assistenten vorhanden")
		dlg._reset_defaults(true)
		var sample_title := str((dlg.get_node("%TitleInput") as LineEdit).text)
		assert_cb.call(sample_title == "Flucht aus der finsteren Höhle" and not sample_title.to_lower().contains("lukas"), "Beispiel-Titel ist rechtefrei („Flucht aus der finsteren Höhle“)")
		dlg.queue_free()

	var proj_dir := tmp_base.path_join("update13_cave_escape")
	var create_res := ProjectRepository.create_new_project(
		proj_dir, "Flucht aus der finsteren Höhle", "AdventureLordStudio", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, true
	)
	assert_cb.call(create_res["ok"], "Höhlen-Escape-Beispielprojekt erfolgreich angelegt")
	var bundle: Dictionary = create_res["bundle"]

	assert_cb.call(FileAccess.file_exists(proj_dir.path_join("assets/backgrounds/hoehlenkammer_dunkel.png")), "Raum-1-Hintergrund (dunkel) erzeugt")
	assert_cb.call(FileAccess.file_exists(proj_dir.path_join("assets/backgrounds/hoehlenkammer_hell.png")), "Raum-1-Hintergrund (Wandfackel brennt) erzeugt")
	assert_cb.call(FileAccess.file_exists(proj_dir.path_join("assets/backgrounds/hoehlenausgang_offen.png")), "Raum-3-Hintergrund (Tageslicht-Ausgang) erzeugt")
	assert_cb.call(FileAccess.file_exists(proj_dir.path_join("assets/characters/lukas_front.png")), "Spielfigur-Sprite (Lukas) erzeugt")

	lock_manager.force_unlock_all("u13_cave_escape")
	var session := AdventureSession.new()
	var sres := session.start_normal_game(bundle, lock_manager, proj_dir)
	assert_cb.call(sres["ok"] and str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Escape-Adventure startet in der finsteren Höhlenkammer")
	assert_cb.call(InventoryService.has_item_in_inventory(session.save_data, "item_feuerzeug"), "Lukas startet mit dem alten Feuerzeug im Inventar")

	# Feuerzeug allein auf trockene Fackel -> fällt aus
	session.perform_verb("use_item_on_object", "obj_wandfackel", "item_feuerzeug")
	assert_cb.call(not bool(session.save_data["global_state"]["flags"].get("flag_fackel_brennt", false)), "Feuerzeug allein entzündet trockene Wandfackel NICHT")
	while session.dialog_runner.is_active:
		session.advance_dialog()

	# Unbeleuchtete Fackel nehmen -> blockiert
	session.perform_verb("take", "obj_wandfackel")
	assert_cb.call(not InventoryService.has_item_in_inventory(session.save_data, "item_brennende_fackel"), "Unbeleuchtete Fackel kann noch NICHT mitgenommen werden")
	while session.dialog_runner.is_active:
		session.advance_dialog()

	# Nordtunnel ohne brennende Fackel -> blockiert
	session.perform_verb("use", "obj_durchgang_tunnel")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Stockdunkler Tunnel bleibt ohne brennende Fackel versperrt")
	while session.dialog_runner.is_active:
		session.advance_dialog()

	# Seitenkammer -> Geröll untersuchen -> Höhlenöl nehmen
	session.perform_verb("use", "obj_durchgang_seitenkammer")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_seitenkammer", "Wechsel in die verborgene Seitenkammer funktioniert")
	session.perform_verb("look", "obj_geroell")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	session.perform_verb("take", "obj_geroell")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	assert_cb.call(InventoryService.has_item_in_inventory(session.save_data, "item_hoehlenoel"), "Spezielles Höhlenöl im Geröll gefunden & ins Inventar aufgenommen")

	# Zurück in Höhlenkammer -> Öl anwenden -> mit Feuerzeug entzünden
	session.perform_verb("use", "obj_zurueck_kammer")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_hoehlenkammer", "Rückweg in die Höhlenkammer funktioniert")
	session.perform_verb("use_item_on_object", "obj_wandfackel", "item_hoehlenoel")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	assert_cb.call(
		bool(session.save_data["global_state"]["flags"].get("flag_fackel_getraenkt", false)) and not InventoryService.has_item_in_inventory(session.save_data, "item_hoehlenoel"),
		"Höhlenöl tränkt die Wandfackel und wird sauber verbraucht"
	)

	session.perform_verb("use_item_on_object", "obj_wandfackel", "item_feuerzeug")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	assert_cb.call(
		bool(session.save_data["global_state"]["flags"].get("flag_fackel_brennt", false)) and str(session.save_data["room_states"]["room_hoehlenkammer"].get("active_background_variant_id", "")) == "fackel_brennt",
		"Feuerzeug entzündet getränkte Wandfackel -> Höhlenkammer leuchtet warm auf (fackel_brennt)"
	)

	# Brennende Fackel nehmen (Lichtstärke 3)
	session.perform_verb("take", "obj_wandfackel")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	assert_cb.call(
		InventoryService.has_item_in_inventory(session.save_data, "item_brennende_fackel") and InventoryService.get_active_light_level(bundle, session.save_data) >= 3,
		"Brennende Fackel aufgenommen & liefert Lichtstärke 3 für den stockdunklen Tunnel"
	)

	# Nordtunnel betreten -> Felshebel öffnet Tor -> Flucht geglückt!
	session.perform_verb("use", "obj_durchgang_tunnel")
	assert_cb.call(str(session.save_data["current_room_id"]) == "room_hoehlenausgang", "Mit brennender Fackel betritt Lukas den stockdunklen Tunnel")
	session.perform_verb("use", "obj_felshebel")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	assert_cb.call(
		bool(session.save_data["global_state"]["flags"].get("flag_ausgang_offen", false)) and str(session.save_data["room_states"]["room_hoehlenausgang"].get("active_background_variant_id", "")) == "tor_offen",
		"Felshebel öffnet das Steintor -> Tageslicht strömt in die Höhle (tor_offen)"
	)
	session.perform_verb("use", "obj_ausgangstor")
	while session.dialog_runner.is_active:
		session.advance_dialog()
	assert_cb.call(bool(session.save_data["global_state"]["flags"].get("flag_entkommen", false)), "Flucht aus der finsteren Höhle komplett durchspielbar & geglückt!")


static func _write_minimal_cur(abs_path: String, w: int, h: int, hot_x: int, hot_y: int) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.95, 0.85, 0.2, 1.0))
	var png_bytes := img.save_png_to_buffer()
	var buf := PackedByteArray()
	buf.resize(22 + png_bytes.size())
	buf.encode_u16(0, 0) # reserved
	buf.encode_u16(2, 2) # type = CUR
	buf.encode_u16(4, 1) # count = 1
	buf[6] = w & 0xFF
	buf[7] = h & 0xFF
	buf[8] = 0
	buf[9] = 0
	buf.encode_u16(10, hot_x)
	buf.encode_u16(12, hot_y)
	buf.encode_u32(14, png_bytes.size())
	buf.encode_u32(18, 22)
	for i in range(png_bytes.size()):
		buf[22 + i] = png_bytes[i]
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	f.store_buffer(buf)
	f.close()

