class_name TestStage2GraphicsAndRooms
extends RefCounted

## Automatisierte Tests für Ausbaustufe 2 (BMP/PNG/CUR-Import, Zeicheneditor, Raumeditor).


static func run(assert_cb: Callable, tmp_base: String) -> void:
	_test_bmp_1024x768_and_png_and_cur_import(assert_cb, tmp_base)
	_test_paint_document_tools_layers_and_undo(assert_cb, tmp_base)
	_test_room_document_objects_z_transparency_and_roundtrip(assert_cb, tmp_base)


static func _test_bmp_1024x768_and_png_and_cur_import(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[9] Bild- & Cursor-Import (BMP 1024×768, PNG mit Transparenz, Windows .cur)")
	var proj_dir := tmp_base.path_join("stage2_import_proj")
	var proj_res := ProjectRepository.create_new_project(proj_dir, "Grafik-Test")
	assert_cb.call(proj_res["ok"], "Testprojekt für Stufe 2 angelegt")

	# 1. Echtes 24-Bit BMP (1024x768) erzeugen & importieren
	var bmp_path := tmp_base.path_join("raum_klassik_1024x768.bmp")
	_write_test_bmp_24(bmp_path, 1024, 768, Color8(40, 120, 200))
	var bmp_imp := ImageAssetLoader.import_into_project(bmp_path, proj_dir, "assets/backgrounds")
	assert_cb.call(bmp_imp["ok"], "1024×768 BMP erfolgreich ins Projekt importiert")
	assert_cb.call(int(bmp_imp["width"]) == 1024 and int(bmp_imp["height"]) == 768, "Importiertes BMP behält exakt 1024×768 Pixel")
	var bmp_loaded := ImageAssetLoader.load_image_any(bmp_imp["absolute_path"])
	assert_cb.call(bmp_loaded["ok"] and bmp_loaded["image"].get_pixel(500, 300).r8 == 40 and bmp_loaded["image"].get_pixel(500, 300).b8 == 200, "BMP-Farbwerte korrekt ausgelesen")

	# 2. PNG mit Transparenz erzeugen & importieren
	var png_src := tmp_base.path_join("muellhaufen_alpha.png")
	var alpha_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	alpha_img.fill(Color(0, 0, 0, 0))
	alpha_img.set_pixel(10, 10, Color(0.6, 0.4, 0.2, 0.5))
	alpha_img.save_png(png_src)
	var png_imp := ImageAssetLoader.import_into_project(png_src, proj_dir, "assets/objects")
	assert_cb.call(png_imp["ok"], "Transparentes PNG erfolgreich importiert")
	var png_loaded := ImageAssetLoader.load_image_any(png_imp["absolute_path"])
	assert_cb.call(
		png_loaded["ok"]
		and png_loaded["image"].get_pixel(0, 0).a < 0.01
		and absf(png_loaded["image"].get_pixel(10, 10).a - 0.5) < 0.02,
		"PNG-Transparenz (Alpha=0 und Alpha=0.5) bleibt erhalten"
	)

	# 3. Klassische Windows .cur Datei (wie Schaue.cur) mit Hotspot (7, 11) testen
	var cur_src := tmp_base.path_join("Schaue.cur")
	_write_test_cur_32(cur_src, 16, 16, 7, 11, Color8(255, 220, 40, 255))
	var cur_imp := ImageAssetLoader.import_into_project(cur_src, proj_dir, "assets/cursors")
	assert_cb.call(cur_imp["ok"], "Windows .cur Cursor-Datei (Schaue.cur) erfolgreich importiert")
	assert_cb.call(cur_imp["hotspot"] == Vector2i(7, 11), "Cursor-Hotspot (7, 11) exakt aus .cur ausgelesen")
	assert_cb.call(FileAccess.file_exists(str(cur_imp["absolute_path"]) + ".cursor.json"), "Cursor-Metadaten (.cursor.json) gespeichert")
	var cur_loaded := ImageAssetLoader.load_image_any(cur_imp["absolute_path"])
	assert_cb.call(cur_loaded["ok"] and cur_loaded["image"].get_pixel(0, 0).a < 0.01 and cur_loaded["image"].get_pixel(8, 8).r8 == 255, "Cursor-Transparenz und Farbe korrekt dekodiert")


static func _test_paint_document_tools_layers_and_undo(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[10] Grafik- & Zeicheneditor (Ebenen, Transparenz, Werkzeuge, Undo/Redo)")
	var doc := PaintDocument.new(128, 128, true)
	assert_cb.call(doc.layers.size() == 5, "5 Standard-Adventure-Ebenen (Hintergrund..Vordergrund) vorhanden")

	# Stift + Undo/Redo testen
	doc.active_layer_index = 0
	doc.push_undo_snapshot()
	doc.draw_pencil_stroke(Vector2i(10, 10), Vector2i(20, 10), Color(1, 0, 0, 1), 2)
	assert_cb.call(doc.get_active_image().get_pixel(15, 10).r > 0.9, "Stift-Werkzeug zeichnet Pixel")
	assert_cb.call(doc.undo(), "Rückgängig (Undo) erfolgreich")
	assert_cb.call(doc.get_active_image().get_pixel(15, 10).a < 0.01, "Undo stellt leere Ebene wieder her")
	assert_cb.call(doc.redo(), "Wiederholen (Redo) erfolgreich")
	assert_cb.call(doc.get_active_image().get_pixel(15, 10).r > 0.9, "Redo stellt Strich wieder her")

	# Pinsel & Radierer
	doc.draw_brush_stroke(Vector2i(30, 30), Vector2i(40, 30), Color(0, 1, 0, 1), 8)
	assert_cb.call(doc.get_active_image().get_pixel(35, 30).g > 0.8, "Pinsel-Werkzeug zeichnet weichen Strich")
	doc.erase_stroke(Vector2i(35, 30), Vector2i(35, 30), 10)
	assert_cb.call(doc.get_active_image().get_pixel(35, 30).a < 0.01, "Radierer löscht wieder transparent")

	# Rechteck, Ellipse, Füllwerkzeug, Text (mit Umlaut), Auswahl & Pipette
	doc.draw_rect_shape(Vector2i(50, 50), Vector2i(70, 70), Color(0, 0, 1, 1), 2, false)
	var filled_px := doc.flood_fill(Vector2i(60, 60), Color(0.2, 0.6, 1.0, 1.0))
	assert_cb.call(filled_px > 100, "Füllwerkzeug (Flood-Fill) füllt geschlossenes Rechteck (%d px)" % filled_px)

	doc.draw_ellipse_shape(Vector2i(80, 10), Vector2i(110, 40), Color(1, 0.8, 0, 1), 2, true)
	assert_cb.call(doc.get_active_image().get_pixel(95, 25).r > 0.9, "Gefüllte Ellipse gezeichnet")

	doc.stamp_text(Vector2i(4, 90), "MÜLL", Color(1, 1, 1, 1), 2)
	var picked := doc.pick_color(Vector2i(95, 25))
	assert_cb.call(picked.r > 0.9 and picked.g > 0.7, "Pipette liest zusammengesetzte Farbe korrekt aus")

	# Auswahl kopieren, löschen & verschieben
	doc.set_selection(Vector2i(80, 10), Vector2i(110, 40))
	assert_cb.call(doc.copy_selection(), "Auswahl kopieren funktioniert")
	assert_cb.call(doc.delete_selection(), "Auswahl löschen funktioniert")
	assert_cb.call(doc.get_active_image().get_pixel(95, 25).a < 0.01, "Gelöschter Auswahlbereich ist transparent")
	assert_cb.call(doc.paste_clipboard(Vector2i(80, 10)), "Auswahl wieder einfügen funktioniert")

	# Transparente Ebene über darunterliegendem Objekt (Müllhaufen über Münze!)
	var coin_doc := PaintDocument.new(64, 64, false)
	coin_doc.draw_rect_shape(Vector2i(10, 10), Vector2i(40, 40), Color(1.0, 0.85, 0.0, 1.0), 1, true)
	var trash_idx := coin_doc.add_layer("Müllhaufen", Color(0, 0, 0, 0), true)
	coin_doc.draw_rect_shape(Vector2i(10, 10), Vector2i(40, 40), Color(0.2, 0.1, 0.05, 1.0), 1, true)
	coin_doc.set_layer_opacity(trash_idx, 0.5)
	var comp := coin_doc.composite_image()
	var blended := comp.get_pixel(25, 25)
	assert_cb.call(blended.r > 0.5 and blended.r < 0.7 and blended.g > 0.4, "Halbtransparente Ebene (50%%) lässt darunterliegende Münze durchscheinen")

	# PNG-Export & Mehrschicht-Speichern/Laden
	var out_png := tmp_base.path_join("export_muell.png")
	var out_layered := tmp_base.path_join("export_muell.pncpaint.json")
	assert_cb.call(coin_doc.export_png(out_png) == OK and FileAccess.file_exists(out_png), "PNG-Export erfolgreich")
	var save_l := coin_doc.save_layered_file(out_layered)
	assert_cb.call(save_l["ok"], "Mehrschicht-Datei (.pncpaint.json) gespeichert")
	var reloaded := PaintDocument.new(16, 16, false)
	var load_l := reloaded.load_layered_file(out_layered)
	assert_cb.call(load_l["ok"] and reloaded.layers.size() == 2 and absf(float(reloaded.layers[1]["opacity"]) - 0.5) < 0.01, "Mehrschicht-Datei mit allen Ebenen und Deckkraft neu geladen")


static func _test_room_document_objects_z_transparency_and_roundtrip(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[11] Szenen- & Raumeditor (4:3-Schutz, Z-Sortierung, Transparenz, Speichern/Laden)")
	var proj_dir := tmp_base.path_join("stage2_room_proj")
	var create_res := ProjectRepository.create_new_project(proj_dir, "Raumeditor-Test")
	assert_cb.call(create_res["ok"], "Projekt für Raumeditor-Test angelegt")
	var bundle: Dictionary = create_res["bundle"]

	# 4:3 Hintergrund (1024x768) in 1920x1080 verzerrungsfrei einpassen
	var fitted := RoomDocument.compute_fitted_background_rect(Vector2(1920, 1080), Vector2(1024, 768), "keep_with_bars")
	assert_cb.call(
		absf(fitted.size.x - 1440.0) < 0.5 and absf(fitted.size.y - 1080.0) < 0.5 and absf(fitted.position.x - 240.0) < 0.5,
		"1024×768 (4:3) wird in 1920×1080 verzerrungsfrei auf 1440×1080 mit seitlichen Rändern eingepasst"
	)

	var new_room := RoomDocument.create_room_in_bundle(bundle, "Strand mit Müllhaufen")
	var rid := str(new_room["id"])
	RoomDocument.set_background(new_room, "assets/backgrounds/strand.bmp")

	var coin := RoomDocument.add_object(new_room, "Goldmünze", "assets/objects/muenze.png", Vector2(400, 520), "item", 10, 1.0)
	var trash := RoomDocument.add_object(new_room, "Müllhaufen", "assets/objects/muellhaufen.png", Vector2(380, 500), "foreground", 25, 0.72)

	RoomDocument.move_object(new_room, trash["id"], Vector2(390, 505))
	RoomDocument.scale_object(new_room, trash["id"], Vector2(1.25, 1.15))
	RoomDocument.set_object_hotspot_rect(new_room, trash["id"], Rect2(385, 495, 160, 110))

	var sorted := RoomDocument.get_objects_sorted(new_room)
	assert_cb.call(sorted.size() == 2 and sorted[0]["id"] == coin["id"] and sorted[1]["id"] == trash["id"], "Z-Sortierung platziert Müllhaufen (Z=25) vor Münze (Z=10)")

	var save_res := ProjectRepository.save_project(bundle)
	assert_cb.call(save_res["ok"], "Raumänderungen erfolgreich gespeichert")

	var reloaded := ProjectRepository.load_project(proj_dir)
	assert_cb.call(reloaded["ok"] and reloaded["bundle"]["rooms"].has(rid), "Neuer Raum wurde vollständig neu geladen")
	var loaded_room: Dictionary = reloaded["bundle"]["rooms"][rid]
	var loaded_trash := RoomDocument.find_object(loaded_room, trash["id"])
	assert_cb.call(
		not loaded_trash.is_empty()
		and absf(float(loaded_trash["opacity"]) - 0.72) < 0.01
		and int(loaded_trash["z_index"]) == 25
		and loaded_trash["hotspot_rect"].size() == 4,
		"Objekt-Transparenz (72%%), Z-Tiefe und Interaktionsfläche bleiben nach Speichern & Laden erhalten"
	)


static func _write_test_bmp_24(file_path: String, w: int, h: int, fill_col: Color) -> void:
	var row_stride := int(((w * 3 + 3) / 4)) * 4
	var pixel_size := row_stride * h
	var file_size := 54 + pixel_size
	var buf := PackedByteArray()
	buf.resize(file_size)
	# BITMAPFILEHEADER (14 Bytes)
	buf[0] = 0x42 # 'B'
	buf[1] = 0x4D # 'M'
	_put_u32(buf, 2, file_size)
	_put_u32(buf, 10, 54)
	# BITMAPINFOHEADER (40 Bytes)
	_put_u32(buf, 14, 40)
	_put_u32(buf, 18, w)
	_put_u32(buf, 22, h)
	_put_u16(buf, 26, 1) # planes
	_put_u16(buf, 28, 24) # bpp
	_put_u32(buf, 34, pixel_size)
	var b := fill_col.b8
	var g := fill_col.g8
	var r := fill_col.r8
	for y in range(h):
		var row_off := 54 + y * row_stride
		for x in range(w):
			var p := row_off + x * 3
			buf[p] = b
			buf[p + 1] = g
			buf[p + 2] = r
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	f.store_buffer(buf)
	f.close()


static func _write_test_cur_32(file_path: String, w: int, h: int, hot_x: int, hot_y: int, col: Color) -> void:
	var xor_size := w * h * 4
	var and_stride := int(((w + 31) / 32)) * 4
	var and_size := and_stride * h
	var dib_size := 40 + xor_size + and_size
	var buf := PackedByteArray()
	buf.resize(22 + dib_size)
	# ICONDIR (6 Bytes)
	_put_u16(buf, 0, 0)
	_put_u16(buf, 2, 2) # Type 2 = CUR
	_put_u16(buf, 4, 1) # Count = 1
	# ICONDIRENTRY (16 Bytes)
	buf[6] = w
	buf[7] = h
	_put_u16(buf, 10, hot_x)
	_put_u16(buf, 12, hot_y)
	_put_u32(buf, 14, dib_size)
	_put_u32(buf, 18, 22)
	# BITMAPINFOHEADER (40 Bytes)
	_put_u32(buf, 22, 40)
	_put_u32(buf, 26, w)
	_put_u32(buf, 30, h * 2) # DIB height = 2x for XOR+AND
	_put_u16(buf, 34, 1)
	_put_u16(buf, 36, 32)
	# XOR-Pixel: Mitte farbig, Rand transparent
	var xor_off := 22 + 40
	for y in range(h):
		for x in range(w):
			var p := xor_off + (y * w + x) * 4
			if x >= 4 and x < w - 4 and y >= 4 and y < h - 4:
				buf[p] = col.b8
				buf[p + 1] = col.g8
				buf[p + 2] = col.r8
				buf[p + 3] = col.a8
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	f.store_buffer(buf)
	f.close()


static func _put_u16(buf: PackedByteArray, off: int, val: int) -> void:
	buf[off] = val & 0xFF
	buf[off + 1] = (val >> 8) & 0xFF


static func _put_u32(buf: PackedByteArray, off: int, val: int) -> void:
	buf[off] = val & 0xFF
	buf[off + 1] = (val >> 8) & 0xFF
	buf[off + 2] = (val >> 16) & 0xFF
	buf[off + 3] = (val >> 24) & 0xFF
