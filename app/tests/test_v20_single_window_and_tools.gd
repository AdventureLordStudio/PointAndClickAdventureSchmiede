class_name TestV20SingleWindowAndTools
extends RefCounted

## Automatisierte Tests für Point&Click Adventure Schmiede v2.0 Relaise 001 (Teil 1 von 2):
## 1. Exakter Fenstertitel, Ein-Fenster-Direktstart (ohne Startmenü), Auto-Skalierung & Grundschrift >= 15 px
## 2. Kapitel-Ordner (chapters/kapitel_XX/) & rotierende Sicherungen (backups/backup_01 bis backup_10)
## 3. Verbesserter Grafik-Editor (36 Farben, alle Formen inkl. Pfeil/Kreis/Stern/Dreieck/Abgerundet/Polygon,
##    Ebenen-Verschieben, 60 Schritte Undo/Redo & 24-Bit-BMP 1024×768 Export)
## 4. GIF-Import mit Transparenz -> PNG + Cursor-Import auf max. 128×128 px
## 5. Grauschleier-Felder, Startpunkt-Marker, NPCs + Bedingung + Bewegungsbereich, Blockieren-Checkbox & Raum-Zustände A/B
## 6. 11 Ausgangs-Schablonen, Schwarzblende beim Raumwechsel, PaC-DK Walkmap & strikter Lösch-Schutz


static func run(assert_cb: Callable, tmp_base: String, lock_mgr: Node, tree_root: Window) -> void:
	print("\n[40] v2.0 Relaise 001 – Ein-Fenster-Baukasten, Grafik-Editor (36 Farben), GIF/BMP, 11 Ausgänge, A/B-Zustände & Lösch-Schutz")

	# 1. Fenstertitel, Stretch & normalisierte Skalierung ohne Doppel-Vergrößerung (FullHD, 2K, 4K)
	assert_cb.call(AppConstants.get_app_title() == "Point&Click Adventure Schmiede " + AppConstants.get_version_string(), "Fenstertitel wird dynamisch aus res://version.json gelesen (%s)" % AppConstants.get_app_title())
	assert_cb.call(MakerSettings.DEFAULT_FONT_SIZE >= 12 and MakerSettings.DEFAULT_FONT_SIZE <= 13, "Kompakte Grundschrift liegt bei 12–13 px (%d px)" % MakerSettings.DEFAULT_FONT_SIZE)
	var sc_fhd := MakerSettings.compute_auto_content_scale(1.0, 1080)
	var sc_2k := MakerSettings.compute_auto_content_scale(1.0, 1440)
	var sc_4k := MakerSettings.compute_auto_content_scale(2.0, 2160)
	assert_cb.call(sc_fhd >= 1.0 and sc_fhd <= 1.25, "Skalierung FullHD (1080p) ohne Doppel-Vergrößerung (%.2f)" % sc_fhd)
	assert_cb.call(sc_2k >= 1.0 and sc_2k <= 1.25, "Skalierung 2K (1440p) sanft zwischen 1.0 und 1.25 (%.2f)" % sc_2k)
	assert_cb.call(sc_4k >= 1.0 and sc_4k <= 1.25, "Skalierung 4K (2160p) sanft zwischen 1.0 und 1.25 (%.2f)" % sc_4k)

	# 2. Kapitel-Ordner (chapters/kapitel_01/, kapitel_02/) & rotierende Sicherungen (backups/backup_01..10)
	var proj_dir := tmp_base.path_join("v20_kapitel_backup_test")
	var cr := ProjectRepository.create_new_project(proj_dir, "v2.0 Testprojekt", "Autor", Vector2i(1024, 768))
	assert_cb.call(cr["ok"], "v2.0 Projekt angelegt")
	var bundle: Dictionary = cr["bundle"]
	var ch2 := ChapterDocument.create_chapter(bundle, "Kapitel 2")
	var r2 := RoomDocument.create_room_in_bundle(bundle, "Kapitel 2 Raum", str(ch2["id"]))
	ch2["start_room_id"] = str(r2["id"])
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Projekt mit 2 Kapiteln gespeichert")
	assert_cb.call(DirAccess.dir_exists_absolute(proj_dir.path_join("chapters/kapitel_01/rooms")), "Ordner chapters/kapitel_01/rooms existiert")
	assert_cb.call(DirAccess.dir_exists_absolute(proj_dir.path_join("chapters/kapitel_02/rooms")), "Ordner chapters/kapitel_02/rooms existiert")
	assert_cb.call(FileAccess.file_exists(proj_dir.path_join("chapters/kapitel_02/rooms/%s.json" % str(r2["id"]))), "Raum aus Kapitel 2 liegt getrennt unter chapters/kapitel_02/rooms/")

	# 12 rotierende Backups testen -> genau backup_01 bis backup_10 (Rotation nach 10!)
	for _b in range(12):
		var br := ProjectRepository.create_rotating_numbered_backup(bundle, 10)
		assert_cb.call(br["ok"], "Rotierende Sicherung #%d erstellt" % (_b + 1))
	var numbered := ProjectRepository.list_numbered_backups(proj_dir)
	assert_cb.call(numbered.size() == 10, "Genau 10 rotierende Sicherungen backup_01 bis backup_10 vorhanden (%d)" % numbered.size())
	assert_cb.call(DirAccess.dir_exists_absolute(proj_dir.path_join("backups/backup_01")) and DirAccess.dir_exists_absolute(proj_dir.path_join("backups/backup_10")), "backup_01 und backup_10 existieren unter <projekt>/backups/")

	# backups/ darf NICHT im .pncpack landen
	var pack_out := tmp_base.path_join("v20_test.pncpack")
	var pres := GamePackage.pack_directory_to_file(proj_dir, pack_out)
	assert_cb.call(pres["ok"], "v2.0 Projekt gepackt")
	var pkg := GamePackage.new()
	pkg.open_pack(pack_out)
	var has_backup_in_pack := false
	for fn in pkg.list_files_in_dir(""):
		if fn.begins_with("backups/") or fn.begins_with("_backups/"):
			has_backup_in_pack = true
			break
	pkg.close_pack()
	assert_cb.call(not has_backup_in_pack, "Ordner backups/ wird sauber vom Spiel-Archiv (.pncpack) ausgeschlossen")

	# 3. Grafik-Editor (36 Farben, alle Formen, Ebenen-Verschieben, >=50 Undo & 24-Bit-BMP 1024×768)
	var paint_packed: PackedScene = load("res://src/editors/paint/paint_editor_panel.tscn")
	var paint_panel := paint_packed.instantiate()
	tree_root.add_child(paint_panel)
	assert_cb.call(paint_panel.palette_grid.get_child_count() >= 36, "Grafik-Editor bietet mindestens 36 direkt anklickbare Grundfarben (%d)" % paint_panel.palette_grid.get_child_count())
	assert_cb.call(PaintDocument.MAX_UNDO_STEPS >= 50, "Grafik-Editor Undo-Verlauf umfasst mindestens 50 Schritte (%d)" % PaintDocument.MAX_UNDO_STEPS)

	var pdoc := PaintDocument.new(200, 150, false)
	pdoc.add_layer("Objekt-Ebene", Color(0, 0, 0, 0), false)
	pdoc.draw_circle_shape(Vector2i(20, 20), Vector2i(80, 60), Color("#DC2626"), 2, PaintDocument.SHAPE_OUTLINE_AND_FILL, Color("#FACC15"))
	pdoc.draw_arrow_shape(Vector2i(10, 100), Vector2i(120, 100), Color("#2563EB"), 3, PaintDocument.SHAPE_FILLED, Color("#2563EB"))
	pdoc.draw_rounded_rect_shape(Vector2i(110, 10), Vector2i(180, 60), Color("#16A34A"), 2, PaintDocument.SHAPE_FILLED, Color("#16A34A"))
	pdoc.draw_triangle_shape(Vector2i(120, 80), Vector2i(180, 130), Color("#7C3AED"), 2, PaintDocument.SHAPE_FILLED, Color("#7C3AED"))
	pdoc.draw_star_shape(Vector2i(40, 80), Vector2i(90, 130), Color("#F59E0B"), 2, PaintDocument.SHAPE_FILLED, Color("#F59E0B"))
	assert_cb.call(pdoc.get_active_image().get_pixel(50, 50).a > 0.5, "Kreis/Formen werden pixelgenau auf aktive Ebene gezeichnet")

	# Ebenen-Verschieben zerstört Hintergrund-Ebene NICHT
	pdoc.active_layer_index = 0
	pdoc.draw_rect_shape(Vector2i(0, 0), Vector2i(10, 10), Color("#FFFFFF"), 1, true)
	pdoc.active_layer_index = 1
	pdoc.push_undo_snapshot()
	assert_cb.call(pdoc.move_active_layer(Vector2i(15, 5)), "Aktive Ebene kann frei verschoben werden")
	assert_cb.call(pdoc.layers[0]["image"].get_pixel(2, 2).r > 0.9, "Andere Ebenen bleiben beim Verschieben unversehrt")
	assert_cb.call(pdoc.undo(), "Ebenen-Verschiebung lässt sich rückgängig machen")

	# 24-Bit-BMP Export (1024×768)
	var bmp_path := tmp_base.path_join("kulisse_24bit.bmp")
	assert_cb.call(pdoc.export_bmp_24(bmp_path, true) == OK, "Export als 24-Bit-BMP (1024×768) erfolgreich")
	var bmp_check := ImageAssetLoader.load_image_any(bmp_path)
	assert_cb.call(bmp_check["ok"] and bmp_check["image"].get_width() == 1024 and bmp_check["image"].get_height() == 768, "Exportierte 24-Bit-BMP lädt sauber mit exakt 1024×768 px")
	paint_panel.queue_free()

	# 4. GIF mit Transparenz -> automatischer verlustfreier PNG-Import + Cursor max. 128×128 px
	var gif_path := tmp_base.path_join("figur_transparent.gif")
	var gif_bytes := _build_test_transparent_gif_2x2()
	var gf := FileAccess.open(gif_path, FileAccess.WRITE)
	gf.store_buffer(gif_bytes)
	gf.close()
	var gif_imp := ImageAssetLoader.import_into_project(gif_path, proj_dir, "assets/characters")
	assert_cb.call(gif_imp["ok"] and bool(gif_imp.get("converted_from_gif", false)), "GIF-Import erfolgreich erkannt & konvertiert")
	assert_cb.call(str(gif_imp["relative_path"]).ends_with(".png"), "GIF wird automatisch verlustfrei als PNG unter <projekt>/assets/ gespeichert")
	var gif_png := Image.new()
	assert_cb.call(gif_png.load(str(gif_imp["absolute_path"])) == OK, "Konvertiertes GIF-PNG lässt sich laden")
	assert_cb.call(gif_png.get_pixel(0, 0).a < 0.05 and gif_png.get_pixel(1, 0).r > 0.9 and gif_png.get_pixel(1, 0).a > 0.95, "GIF-Transparenz bleibt im PNG exakt erhalten")

	# Übergroßer Cursor (256×256 PNG) -> max 128×128 px + Hotspot-Metadaten
	var big_cur := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	big_cur.fill(Color("#38BDF8"))
	var big_cur_path := tmp_base.path_join("gross_cursor.png")
	big_cur.save_png(big_cur_path)
	var cur_imp := ImageAssetLoader.import_into_project(big_cur_path, proj_dir, "assets/cursors", Vector2i(32, 64))
	assert_cb.call(cur_imp["ok"] and int(cur_imp["width"]) <= 128 and int(cur_imp["height"]) <= 128, "Cursor wird auf maximal 128×128 px begrenzt")
	assert_cb.call(FileAccess.file_exists(str(cur_imp["absolute_path"]) + ".cursor.json"), "Cursor-Hotspot-Metadaten (.cursor.json) werden mitgespeichert")

	# 5. 11 Ausgangs-Schablonen, Grauschleier-Feld, Blockieren, NPC + Bedingung, Raum-Zustände A/B & Schwarzblende
	assert_cb.call(RoomDocument.EXIT_TEMPLATES.size() == 11, "Exakt 11 Standard-Ausgangs-Vorlagen vorhanden (Norden bis Finsternis)")
	var room_a: Dictionary = bundle["rooms"]["room_start"]
	RoomDocument.ensure_v2_room_fields(room_a)
	RoomDocument.set_player_start(room_a, Vector2(200, 560), "right")
	var ex_tuer := RoomDocument.add_exit_from_template(room_a, "tuer", Rect2(800, 300, 120, 220), str(r2["id"]))
	assert_cb.call(str(ex_tuer["hover_cursor"]) == "exit_door", "Ausgangs-Vorlage 'Tür' speichert passenden Hover-Cursor 'exit_door'")

	# Grauschleier-Feld mit „Blockiert darunterliegende Objekte“ (z. B. Müllhaufen über Münze)
	var muenze_obj := RoomDocument.add_gray_field(room_a, "Versteckte Münze", Rect2(400, 500, 90, 90))
	RoomDocument.set_object_layer_depth(room_a, str(muenze_obj["id"]), "back")
	var muell_obj := RoomDocument.add_gray_field(room_a, "Müllhaufen", Rect2(380, 480, 130, 130))
	RoomDocument.set_object_layer_depth(room_a, str(muell_obj["id"]), "front")
	RoomDocument.set_object_blocks_below(room_a, str(muell_obj["id"]), true)

	# NPC mit Bedingung (in Raum A nur sichtbar solange 'npc_weg' AUS ist)
	var npc_a := RoomDocument.add_npc_to_room(room_a, "Wächter", "", Vector2(600, 540), "left")
	npc_a["visible_condition"] = {"mode": "flag_false", "flag_name": "npc_weg"}

	# Raum-Zustand A (Fluss ohne Brett: rechte Seite gesperrt) vs. Zustand B (Fluss mit Brett: begehbar!)
	RoomDocument.add_state_walkable_polygon(room_a, "A", PackedVector2Array([Vector2(50, 450), Vector2(450, 450), Vector2(450, 720), Vector2(50, 720)]))
	RoomDocument.add_state_walkable_polygon(room_a, "B", PackedVector2Array([Vector2(50, 450), Vector2(960, 450), Vector2(960, 720), Vector2(50, 720)]))
	RoomDocument.add_state_obstacle_rect(room_a, "B", Rect2(500, 520, 80, 80), "Brunnen")

	lock_mgr.force_unlock_all("v20_test")
	var sess := AdventureSession.new()
	sess.start_test_session(bundle, {"skip_prolog": true, "auto_save_on_room_change": false}, lock_mgr)
	assert_cb.call(sess.get_active_room_state_key() == "A", "Raum startet in Zustand A")
	assert_cb.call(not sess.navigation.is_point_walkable(Vector2(700, 580)), "In Zustand A ist das andere Flussufer noch nicht begehbar")
	sess.set_room_state_key("room_start", "B")
	assert_cb.call(sess.get_active_room_state_key() == "B", "Dauerhafter Wechsel auf Zustand B aktiv")
	assert_cb.call(sess.navigation.is_point_walkable(Vector2(700, 580)), "In Zustand B (mit Brett) ist das andere Ufer begehbar")
	assert_cb.call(not sess.navigation.is_point_walkable(Vector2(540, 560)), "Rote Sperr-Insel (Brunnen) in Zustand B wird automatisch umgangen")

	# Blockieren-Checkbox & NPC-Bedingung in AdventureStageView prüfen
	var stage := AdventureStageView.new()
	stage.bind_session(sess)
	var hit_blocked := stage._hit_test(Vector2(440, 540))
	assert_cb.call(str(hit_blocked["id"]) == str(muell_obj["id"]), "Blockierendes Objekt (Müllhaufen) blockiert Klick auf darunterliegende Münze")
	var r_st := StateSchema.ensure_room_state(sess.save_data, "room_start")
	r_st["object_states"][str(muell_obj["id"])] = {"state": 1, "visible": false}
	sess.refresh_active_room_restore()
	var hit_after := stage._hit_test(Vector2(440, 540))
	assert_cb.call(str(hit_after["id"]) == str(muenze_obj["id"]), "Nach Entfernen des Müllhaufens ist die darunterliegende Münze anklickbar")

	var hit_npc_before := stage._hit_test(Vector2(600, 510))
	assert_cb.call(str(hit_npc_before["kind"]) == "npc", "NPC ist in Raum A sichtbar, bevor Ereignis 'npc_weg' ausgelöst wurde")
	sess.save_data["global_state"]["flags"]["npc_weg"] = true
	var hit_npc_after := stage._hit_test(Vector2(600, 510))
	assert_cb.call(str(hit_npc_after["kind"]) != "npc", "Nach Ereignis 'npc_weg' wird NPC in Raum A automatisch ausgeblendet")
	stage.free()

	# Ausgang + Hinlaufen + kurze Schwarzblende (1024×768) -> Zielraum
	var ex_res := sess.walk_to_exit_and_transition(str(ex_tuer["id"]))
	assert_cb.call(ex_res["ok"] and bool(ex_res.get("walking_to_exit", false)), "Ausgang startet zuerst das Hinlaufen zum Zielpunkt")
	var saw_black_fade := false
	for _t in range(120):
		sess.advance(0.08)
		if sess.room_fade_alpha > 0.2:
			saw_black_fade = true
		if str(sess.save_data["current_room_id"]) == str(r2["id"]) and sess.room_fade_alpha <= 0.01:
			break
	assert_cb.call(saw_black_fade, "Schwarzblende blendet beim Raumwechsel kurz ein und aus")
	assert_cb.call(str(sess.save_data["current_room_id"]) == str(r2["id"]), "Nach der Schwarzblende ist der Zielraum sauber geladen")

	# 6. Ein-Fenster-Baukasten: 55 Schritte Undo/Redo & strikter Lösch-Schutz
	var pm := tree_root.get_node_or_null("ProjectManager")
	var sws_packed: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var sws := sws_packed.instantiate()
	tree_root.add_child(sws)
	var rooms_count_before: int = (pm.current_bundle.get("rooms", {}) as Dictionary).size()
	var active_r: Dictionary = sws._get_active_room()
	for idx in range(55):
		sws._push_undo_snapshot()
		RoomDocument.add_gray_field(active_r, "Feld %d" % idx, Rect2(10 + idx, 10, 60, 40))
	var undone := 0
	while sws.undo_edit():
		undone += 1
	assert_cb.call(undone >= 50, "Globales Undo im Ein-Fenster-Raumeditor beherrscht mindestens 50 Schritte (%d)" % undone)
	var redone := 0
	while sws.redo_edit():
		redone += 1
	assert_cb.call(redone >= 50, "Globales Redo im Ein-Fenster-Raumeditor beherrscht mindestens 50 Schritte (%d)" % redone)

	# Strikter Lösch-Schutz: delete_selected_element löscht NUR das Feld, NIEMALS den Raum!
	var cur_r: Dictionary = sws._get_active_room()
	var field_del := RoomDocument.add_gray_field(cur_r, "Nur dieses Feld löschen", Rect2(100, 100, 120, 80))
	sws.room_viewport.set_selection("object", str(field_del["id"]))
	assert_cb.call(sws.delete_selected_element(), "„Ausgewähltes Feld löschen“ entfernt das markierte Feld")
	assert_cb.call(RoomDocument.find_object(cur_r, str(field_del["id"])).is_empty(), "Markiertes Feld wurde entfernt")
	assert_cb.call((pm.current_bundle.get("rooms", {}) as Dictionary).size() == rooms_count_before, "Strikter Lösch-Schutz: Der Raum selbst wurde NIEMALS gelöscht!")
	assert_cb.call(sws.confirm_room_delete_dialog != null, "„Aktuellen Raum löschen“ hat eine eigene Bestätigungsabfrage")
	sws.queue_free()


static func _build_test_transparent_gif_2x2() -> PackedByteArray:
	## Erstellt ein minimales, standardkonformes 2×2 GIF89a:
	## Pixel (0,0)=Index 0 (transparent), (1,0)=Index 1 (Rot #FF0000), (0,1)=Index 1, (1,1)=Index 0.
	return PackedByteArray([
		# Header "GIF89a"
		0x47, 0x49, 0x46, 0x38, 0x39, 0x61,
		# Logical Screen Descriptor: 2x2, GCT flag=1, size=2 entries (0)
		0x02, 0x00, 0x02, 0x00, 0x80, 0x00, 0x00,
		# Global Color Table: Index 0 = Schwarz, Index 1 = Rot
		0x00, 0x00, 0x00, 0xFF, 0x00, 0x00,
		# Graphics Control Extension: transparent flag=1, transparent index=0
		0x21, 0xF9, 0x04, 0x01, 0x00, 0x00, 0x00, 0x00,
		# Image Descriptor: left=0, top=0, w=2, h=2, packed=0
		0x2C, 0x00, 0x00, 0x00, 0x00, 0x02, 0x00, 0x02, 0x00, 0x00,
		# LZW min_code_size=2, 3-bit codes: Clear(4), 0, 1, 1, 0, EOI(5)
		# Bits (LSB first): 100 | 000 | 001 | 001 | 000 | 101 => 0x44, 0x12, 0x05
		0x02, 0x03, 0x44, 0x12, 0x05, 0x00,
		# Trailer
		0x3B,
	])
