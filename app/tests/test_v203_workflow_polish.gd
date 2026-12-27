class_name TestV203WorkflowPolish
extends RefCounted

## Automatisierte Tests für v2.0.3:
## 1. Batch-Import mehrerer BMP-Kulissen in natürlicher Zahlenreihenfolge (Raum 1, Raum 2, Raum 10)
## 2. Kapitel-Limit (Standard max 3, konfigurierbar) & „− Kapitel“ zum Verringern
## 3. „Neues Projekt“-Bestätigung & vollständiges Zurücksetzen aller Kapitel/Räume/Undo/Zustände
## 4. NPC- & Gegenstand-Schutz (kein endloses NPC-Spawnen ohne angelegten NPC; nach 1 NPC zurück zu Auswählen)
## 5. „Objekt-Feld“-Umbenennung, konfigurierbare Objekt-Ebenen (Standard 5, 3..10), 4-Ecken-Größenänderung
## 6. Verschiebbare Walkmap-Flächen (Grün/Rot), Zwischenpunkte einfügen & neue „Sperr-Insel (Kreis)“
## 7. 4 Kulissen-Zustände (A, B, C, D) in Datenmodell, UI & AdventureSession
## 8. Raum-Nummerierung ab „Raum 1“, manueller Startraum & Info-Leiste (Startraum + Dateiname in Editor & Testmodus)
## 9. Zentriertes Figuren-Fenster ohne Abschneiden + alle 4 Sprech-Animationen (Vorne/Hinten/Links/Rechts)


static func run(assert_fn: Callable, tmp_base: String, root_node: Node) -> void:
	print("\n[42] v2.0.3 – Workflow-Komfort, Batch-Import, 4 Zustände, Ebenen, Kreis-Sperre & Figuren-Fix")
	var proj_dir := tmp_base.path_join("v203_polish_proj")
	var pm := root_node.get_node("ProjectManager")
	var create_res: Dictionary = pm.create_project(proj_dir, "v203 Test-Abenteuer", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	assert_fn.call(bool(create_res.get("ok", false)), "v2.0.3 Test-Projekt angelegt")

	# 8a. Raum 1 als Startraum-Bezeichnung
	var bundle: Dictionary = pm.current_bundle
	assert_fn.call(str(bundle["rooms"]["room_start"].get("name", "")) == "Raum 1", "Erster Raum heißt standardmäßig „Raum 1“")

	# SingleWindowShell instanziieren
	var shell_packed: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var shell: Control = shell_packed.instantiate()
	shell.size = Vector2(1280, 760)
	root_node.add_child(shell)

	# 1. Batch-Import mehrerer BMP-Dateien mit natürlicher Zahlen-Sortierung (1, 2, 10)
	var src_dir := tmp_base.path_join("bmp_batch_src")
	DirAccess.make_dir_recursive_absolute(src_dir)
	var sample_img := Image.create(64, 48, false, Image.FORMAT_RGB8)
	sample_img.fill(Color("#2D4F6C"))
	var p10 := src_dir.path_join("Raum 10.bmp")
	var p2 := src_dir.path_join("Raum 2.bmp")
	var p1 := src_dir.path_join("Raum 1.bmp")
	GifAndBmpCodec.save_bmp_24(sample_img, p10)
	GifAndBmpCodec.save_bmp_24(sample_img, p2)
	GifAndBmpCodec.save_bmp_24(sample_img, p1)
	var batch_res: Dictionary = shell.import_room_backgrounds_batch(PackedStringArray([p10, p2, p1]))
	assert_fn.call(bool(batch_res.get("ok", false)) and int(batch_res.get("imported", 0)) == 3, "Batch-Import lädt alle 3 BMP-Kulissen auf einmal")
	var rids: Array = batch_res.get("room_ids", [])
	assert_fn.call(rids.size() == 3, "Batch-Import liefert 3 Raum-IDs (nutzt leeren Raum 1 wieder)")
	if rids.size() == 3:
		assert_fn.call(str(pm.current_bundle["rooms"][rids[0]]["name"]) == "Raum 1", "Natürliche Sortierung: 1. importierter Raum ist „Raum 1“")
		assert_fn.call(str(pm.current_bundle["rooms"][rids[1]]["name"]) == "Raum 2", "Natürliche Sortierung: 2. importierter Raum ist „Raum 2“")
		assert_fn.call(str(pm.current_bundle["rooms"][rids[2]]["name"]) == "Raum 10", "Natürliche Sortierung: 3. importierter Raum ist „Raum 10“ (nicht vor Raum 2!)")

	# 8b. Manueller Startraum + Info-Leiste mit Startraum & Dateiname
	shell._active_room_id = str(rids[1])
	shell._load_active_room()
	shell._on_set_current_as_start_room()
	var ch1 := ChapterDocument.find_chapter(pm.current_bundle, "chap_01")
	assert_fn.call(str(ch1.get("start_room_id", "")) == str(rids[1]), "Startraum lässt sich manuell auf Raum 2 umstellen")
	var info_lbl: Label = shell.get_node("%ProjectInfoLabel")
	assert_fn.call(info_lbl.text.contains("Startraum: Raum 2") and info_lbl.text.contains(".bmp"), "Editor-Infoleiste zeigt Startraum und Kulissen-Dateiname (%s)" % info_lbl.text)

	# 2. Kapitel-Limit (Standard max 3) & „− Kapitel“
	assert_fn.call(ChapterDocument.get_max_chapters(pm.current_bundle) == 3, "Maximale Kapitelanzahl ist standardmäßig auf 3 begrenzt")
	shell._on_add_chapter()
	shell._on_add_chapter()
	assert_fn.call(ChapterDocument.get_chapters(pm.current_bundle).size() == 3, "+ Kapitel erlaubt bis zu 3 Kapitel")
	shell._on_add_chapter()
	assert_fn.call(ChapterDocument.get_chapters(pm.current_bundle).size() == 3, "4. Kapitel wird beim Standard-Limit 3 sauber geblockt")
	shell._on_confirm_remove_chapter()
	assert_fn.call(ChapterDocument.get_chapters(pm.current_bundle).size() == 2, "− Kapitel verringert die Kapitelanzahl sauber von 3 auf 2")
	ChapterDocument.set_max_chapters(pm.current_bundle, 1)
	assert_fn.call(ChapterDocument.get_max_chapters(pm.current_bundle) == 1, "Maximale Kapitelanzahl lässt sich nachträglich auf 1 ändern")

	# 3. „Neues Projekt“-Bestätigung & vollständiger Reset (keine alten Kapitel!)
	assert_fn.call(shell.should_confirm_new_project(), "Bei geöffnetem Projekt wird vor „Neues Projekt“ eine Bestätigung verlangt")
	var proj_dir2 := tmp_base.path_join("v203_fresh_proj")
	pm.create_project(proj_dir2, "Frisches Projekt", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	assert_fn.call(ChapterDocument.get_chapters(pm.current_bundle).size() == 1, "Nach „Neues Projekt“ existiert wieder genau 1 Kapitel (keine alten Kapitel!)")
	assert_fn.call((pm.current_bundle["rooms"] as Dictionary).size() == 1, "Nach „Neues Projekt“ existiert wieder genau 1 Raum („Raum 1“)")
	assert_fn.call(shell._active_chapter_id == "chap_01" and shell._active_state_key == "A", "Editor-Zustand nach „Neues Projekt“ komplett auf Kapitel 1 & Zustand A zurückgesetzt")

	# 4. NPC- & Gegenstand-Schutz (kein endloses Platzieren)
	var room1: Dictionary = pm.current_bundle["rooms"]["room_start"]
	assert_fn.call(shell.get_available_npcs().is_empty(), "Leeres Projekt startet ohne NPCs")
	shell._on_npc_place_requested(Vector2(400, 500))
	assert_fn.call(RoomDocument.get_npcs(room1).is_empty(), "Ohne angelegten NPC wird kein leerer NPC auf die Kulisse gesetzt")
	assert_fn.call(shell.last_notice_message.to_lower().contains("kein npc vorhanden"), "Klare Meldung „Kein NPC vorhanden“ wird ausgegeben")
	assert_fn.call(not shell.check_items_available_or_notify(), "Ohne Gegenstände wird klarer Hinweis ausgegeben")
	var npc_char := CharacterDocument.create_character_in_bundle(pm.current_bundle, "Wächter", false, "#7DD3FC")
	shell._on_npc_place_requested(Vector2(420, 510))
	assert_fn.call(RoomDocument.get_npcs(room1).size() == 1 and str(RoomDocument.get_npcs(room1)[0]["character_id"]) == str(npc_char["id"]), "Mit vorhandenem NPC wird genau 1 echter NPC platziert")
	assert_fn.call(shell.room_viewport.edit_mode == RoomViewport.EditMode.SELECT_MOVE, "Nach dem Platzieren eines NPCs wird automatisch auf „Auswählen“ zurückgeschaltet")

	# 5. „Objekt-Feld“, konfigurierbare Objekt-Ebenen (Standard 5, 3..10) & Ebenen-Sortierung
	var mode_obj_btn: Button = shell.get_node("%ModeGrayFieldBtn")
	assert_fn.call(mode_obj_btn.text == "Objekt-Feld", "Werkzeug heißt in der Werkzeugleiste „Objekt-Feld“")
	assert_fn.call(RoomDocument.get_max_object_layers(room1) == 5, "Standard-Anzahl Objekt-Ebenen ist 5")
	RoomDocument.set_max_object_layers(room1, 7)
	assert_fn.call(RoomDocument.get_max_object_layers(room1) == 7, "Max. Objekt-Ebenen ist flexibel anpassbar (z. B. 7)")
	var obj_a := RoomDocument.add_gray_field(room1, "Kiste", Rect2(100, 100, 120, 80))
	var obj_b := RoomDocument.add_gray_field(room1, "Säule", Rect2(110, 110, 120, 80))
	RoomDocument.set_object_layer_level(room1, str(obj_a["id"]), 2)
	RoomDocument.set_object_layer_level(room1, str(obj_b["id"]), 6)
	var sorted_objs := RoomDocument.get_objects_sorted(room1)
	assert_fn.call(str(sorted_objs[0]["id"]) == str(obj_a["id"]) and str(sorted_objs[1]["id"]) == str(obj_b["id"]), "Höhere Objekt-Ebene (6) liegt sauber über niedrigerer Ebene (2)")

	# 6. Walkmap verschieben, Zwischenpunkt einfügen & neue „Sperr-Insel (Kreis)“
	var mode_circle_btn: Button = shell.get_node("%ModeObstCircleBtn")
	assert_fn.call(mode_circle_btn.text == "Sperr-Insel (Kreis)", "Werkzeug „Sperr-Insel (Kreis)“ ist vorhanden")
	RoomDocument.add_state_walkable_polygon(room1, "A", PackedVector2Array([Vector2(100, 400), Vector2(400, 400), Vector2(400, 600), Vector2(100, 600)]))
	RoomDocument.add_state_obstacle_circle(room1, "A", Vector2(250, 500), 40.0, 16, "Brunnen")
	var poly_c := RoomDocument.get_state_polygon_container(room1, "A")
	assert_fn.call((poly_c["obstacle_polygons"] as Array).size() == 1 and (poly_c["obstacle_polygons"][0]["points"] as Array).size() == 16, "Sperr-Insel (Kreis) erzeugt sauberes 16-Punkt-Kreishindernis")
	var orig_pt0: Array = (poly_c["walkable_polygons"][0]["points"][0] as Array).duplicate()
	var moved_ok := RoomDocument.translate_polygon(poly_c, "walkable_polygons", 0, Vector2(30, -20), Vector2(1024, 768))
	var new_pt0: Array = poly_c["walkable_polygons"][0]["points"][0]
	assert_fn.call(moved_ok and absf(float(new_pt0[0]) - (float(orig_pt0[0]) + 30.0)) < 0.5 and absf(float(new_pt0[1]) - (float(orig_pt0[1]) - 20.0)) < 0.5, "Ganze Laufbereich-Fläche lässt sich am Stück verschieben")
	var inserted_ok := RoomDocument.insert_polygon_vertex(poly_c, "walkable_polygons", 0, 0, Vector2(280, 380))
	assert_fn.call(inserted_ok and (poly_c["walkable_polygons"][0]["points"] as Array).size() == 5, "Zwischenpunkt lässt sich nachträglich auf jeder Walkmap-Linie einfügen")

	# 7. 4 Kulissen-Zustände A, B, C, D in Datenmodell, Shell & Runtime
	RoomDocument.set_state_background(room1, "A", "assets/backgrounds/raum1_a.bmp")
	RoomDocument.set_state_background(room1, "B", "assets/backgrounds/raum1_b.bmp")
	RoomDocument.set_state_background(room1, "C", "assets/backgrounds/raum1_c.bmp")
	RoomDocument.set_state_background(room1, "D", "assets/backgrounds/raum1_d.bmp")
	assert_fn.call(RoomDocument.get_state_background(room1, "C") == "assets/backgrounds/raum1_c.bmp" and RoomDocument.get_state_background(room1, "D") == "assets/backgrounds/raum1_d.bmp", "Zustand C und Zustand D speichern eigene Alternativbilder")
	shell._set_room_state_key("D")
	assert_fn.call(shell.room_viewport.active_state_key == "D" and info_lbl.text.contains("raum1_d.bmp") and info_lbl.text.contains("Zustand D"), "Umschalten auf Zustand D aktualisiert Bühne & Info-Leiste inkl. Dateiname")
	var session := AdventureSession.new()
	session.start_test_session(pm.current_bundle, {"chapter_id": "chap_01", "room_id": "room_start", "skip_prolog": true}, root_node.get_node("ActionLockManager"))
	session.set_room_state_key("room_start", "C")
	assert_fn.call(session.get_active_room_state_key() == "C", "AdventureSession unterstützt alle 4 Raum-Zustände (A–D)")

	# 9. Figuren-Fenster Layout ohne Abschneiden + alle 4 Sprech-Animationen
	var hero := CharacterDocument.find_character(pm.current_bundle, "char_hauptfigur")
	var anims: Dictionary = hero.get("animations", {})
	assert_fn.call(anims.has("talk_front") and anims.has("talk_back") and anims.has("talk_left") and anims.has("talk_right"), "Figuren besitzen alle 4 Sprech-Animationen (Vorne, Hinten, Links, Rechts)")
	CharacterDocument.add_frame_to_animation(hero, "talk_left", "assets/characters/hero_talk_left_1.png")
	assert_fn.call(CharacterDocument.get_talk_animation_id(hero, "left") == "talk_left", "get_talk_animation_id liefert passende Richtungs-Sprechanimation (talk_left)")
	var char_panel_packed: PackedScene = load("res://src/editors/character/character_editor_panel.tscn")
	var char_panel: Control = char_panel_packed.instantiate()
	root_node.add_child(char_panel)
	var root_vbox: Control = char_panel.get_node("RootVBox")
	var min_sz := root_vbox.get_combined_minimum_size()
	assert_fn.call(min_sz.x <= 940.0, "Figuren-Editor passt ohne horizontales Abschneiden in das Popup-Fenster (min_x=%d px <= 940 px)" % int(min_sz.x))

	char_panel.free()
	shell.free()
	pm.close_current_project()
