extends SceneTree

## Automatisierte Tests für „Charakter- & Item-Korrektur 1.0“
## Ausführung: godot --headless --path tools/sprite_korrektur --script res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [OK] " + label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("  [FEHLER] " + label)


func _run_all() -> void:
	print("=== Charakter- & Item-Korrektur 1.0 – Automatisierte Tests ===")
	var tmp := "/tmp/sprite_korrektur_test_%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(tmp)

	_test_transparent_png_auto_trim()
	_test_uniform_character_foot_alignment()
	_test_paint_white_background_preserves_white_shirt()
	_test_magic_wand_enclosed_gap()
	_test_item_tight_and_square_mode()
	_test_gif_loading_with_transparency(tmp)
	await _test_full_ui_and_batch_export(tmp)

	_cleanup_dir(tmp)
	print("\n=== Ergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FEHLER: " + f)
		quit(1)
	else:
		print("ALLE TESTS FÜR CHARAKTER- & ITEM-KORREKTUR 1.0 BESTANDEN!")
		quit(0)


func _test_transparent_png_auto_trim() -> void:
	print("\n[1] Transparente Figur mit zu großen Rändern (inkl. 28 px Luft unter Füßen)")
	var img := Image.create(140, 200, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Figur zeichnen: x = 35..84 (50 px breit), y = 22..171 (150 px hoch) -> unten 28 px leer!
	for y in range(22, 172):
		for x in range(35, 85):
			img.set_pixel(x, y, Color("#38BDF8"))
	# 1 schwacher Staubpixel (Alpha 4) am Rand muss ignoriert werden!
	img.set_pixel(2, 2, Color(1, 1, 1, 4.0 / 255.0))

	var rect := SpriteProcessor.detect_content_bounds(img, 10)
	_assert(rect == Rect2i(35, 22, 50, 150), "Automatische Erkennung findet exakte Grenzen (%s) & ignoriert Staubpixel" % str(rect))

	var fixed := SpriteProcessor.build_corrected_image(img, rect, SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN)
	_assert(fixed.get_width() == 50 and fixed.get_height() == 150, "Fertiges Bild hat exakte Größe 50×150 ohne leere Ränder")
	_assert(fixed.get_pixel(25, 149).a > 0.9, "Füße stehen haargenau auf der untersten Pixelzeile (0 px Abstand zur Bodenlinie)")


func _test_uniform_character_foot_alignment() -> void:
	print("\n[2] Einheitliche Größe für alle Animationsbilder einer Figur (kein Wackeln beim Gehen)")
	# Frame 1 (Stehen): 40×120 Inhalt; Frame 2 (Gehen breit): 64×116 Inhalt; Frame 3 (Sprung/Hut): 44×130 Inhalt
	var f1 := Image.create(120, 180, false, Image.FORMAT_RGBA8)
	f1.fill(Color(0, 0, 0, 0))
	for y in range(20, 140):
		for x in range(40, 80):
			f1.set_pixel(x, y, Color("#F59E0B"))

	var f2 := Image.create(120, 180, false, Image.FORMAT_RGBA8)
	f2.fill(Color(0, 0, 0, 0))
	for y in range(30, 146):
		for x in range(20, 84):
			f2.set_pixel(x, y, Color("#22C55E"))

	var f3 := Image.create(120, 180, false, Image.FORMAT_RGBA8)
	f3.fill(Color(0, 0, 0, 0))
	for y in range(10, 140):
		for x in range(38, 82):
			f3.set_pixel(x, y, Color("#60A5FA"))

	var list: Array[Dictionary] = [
		{"work_image": f1, "crop_rect": SpriteProcessor.detect_content_bounds(f1, 10)},
		{"work_image": f2, "crop_rect": SpriteProcessor.detect_content_bounds(f2, 10)},
		{"work_image": f3, "crop_rect": SpriteProcessor.detect_content_bounds(f3, 10)},
	]
	var uniform := SpriteProcessor.compute_uniform_character_size(list, 0, 0)
	_assert(uniform == Vector2i(64, 130), "Einheitliche Figuren-Größe ist max(Breite)=64 × max(Höhe)=130")

	var out1 := SpriteProcessor.build_corrected_image(f1, list[0]["crop_rect"], SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN, uniform)
	var out2 := SpriteProcessor.build_corrected_image(f2, list[1]["crop_rect"], SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN, uniform)
	var out3 := SpriteProcessor.build_corrected_image(f3, list[2]["crop_rect"], SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN, uniform)
	_assert(out1.get_size() == uniform and out2.get_size() == uniform and out3.get_size() == uniform, "Alle 3 Frames besitzen exakt dieselbe Bildgröße 64×130")
	_assert(out1.get_pixel(32, 129).a > 0.9 and out2.get_pixel(32, 129).a > 0.9 and out3.get_pixel(32, 129).a > 0.9, "Bei allen 3 Frames stehen die Füße exakt auf Zeile y=129 (0 px Hüpfen!)")
	_assert(out1.get_pixel(11, 129).a < 0.1 and out1.get_pixel(12, 129).a > 0.9, "Schmalerer Stehen-Frame (40 px) ist exakt horizontal zentriert (x=12..51)")


func _test_paint_white_background_preserves_white_shirt() -> void:
	print("\n[3] Paint-Bild mit weißem Hintergrund & weißem Hemd innerhalb schwarzer Kontur")
	var img := Image.create(80, 100, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	# Schwarzer Rahmen (x=20..59, y=15..84) mit reinweißem Hemd im Inneren!
	for y in range(15, 85):
		for x in range(20, 60):
			if x == 20 or x == 59 or y == 15 or y == 84:
				img.set_pixel(x, y, Color.BLACK)
			else:
				img.set_pixel(x, y, Color.WHITE)

	_assert(not SpriteProcessor.image_has_transparency(img), "Erkennt korrekt, dass das Paint-Bild noch keine Transparenz hat")
	var cleaned := SpriteProcessor.remove_outer_background_floodfill(img, 18)
	_assert(cleaned.get_pixel(0, 0).a < 0.05 and cleaned.get_pixel(79, 99).a < 0.05, "Äußerer weißer Hintergrund wurde sauber transparent gemacht")
	_assert(cleaned.get_pixel(40, 50).a > 0.95 and cleaned.get_pixel(40, 50).r > 0.95, "Weißes Hemd innerhalb der schwarzen Kontur bleibt zu 100 % erhalten!")
	var rect := SpriteProcessor.detect_content_bounds(cleaned, 10)
	_assert(rect == Rect2i(20, 15, 40, 70), "Automatischer Zuschnitt nach Rand-Entfernung exakt auf Figur (20,15,40,70)")


func _test_magic_wand_enclosed_gap() -> void:
	print("\n[4] Zauberstab für geschlossene weiße Innenfläche (z. B. zwischen Beinen)")
	var img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Geschlossener schwarzer Ring mit weißer Innenfläche (12..27)
	for y in range(10, 30):
		for x in range(10, 30):
			if x < 12 or x > 27 or y < 12 or y > 27:
				img.set_pixel(x, y, Color.BLACK)
			else:
				img.set_pixel(x, y, Color.WHITE)
	var wanded := SpriteProcessor.magic_wand_transparent_at(img, Vector2i(20, 20), 15)
	_assert(wanded.get_pixel(20, 20).a < 0.05, "Geschlossene weiße Innenfläche wurde per Zauberstab transparent gemacht")
	_assert(wanded.get_pixel(10, 10).a > 0.95, "Schwarze Kontur rundherum bleibt unbeschädigt")


func _test_item_tight_and_square_mode() -> void:
	print("\n[5] Gegenstand / Item-Modus (eng zugeschnitten & quadratisch fürs Inventar)")
	var key_img := Image.create(100, 100, false, Image.FORMAT_RGBA8)
	key_img.fill(Color(0, 0, 0, 0))
	for y in range(40, 55):
		for x in range(20, 70):
			key_img.set_pixel(x, y, Color("#FBBF24"))
	var rect := SpriteProcessor.detect_content_bounds(key_img, 10)
	var tight := SpriteProcessor.build_corrected_image(key_img, rect, SpriteProcessor.WorkMode.ITEM_TIGHT_CROP, Vector2i.ZERO, 0, 0, 0, false)
	_assert(tight.get_size() == Vector2i(50, 15), "Item eng zugeschnitten: exakt 50×15 px")
	var sq := SpriteProcessor.build_corrected_image(key_img, rect, SpriteProcessor.WorkMode.ITEM_TIGHT_CROP, Vector2i.ZERO, 2, 2, 2, true)
	_assert(sq.get_size() == Vector2i(54, 54), "Item quadratisch fürs Inventar zentriert (54×54 px inkl. 2 px Rand)")


func _test_gif_loading_with_transparency(tmp: String) -> void:
	print("\n[6] Echtes GIF89a mit Transparenz-Index dekodieren & automatisch zuschneiden")
	# Minimal gültiges 4×4 GIF89a mit Transparenz-Index 0 (nur Pixel (1,1) und (2,2) sind rot, Index 1)
	var gif_bytes := PackedByteArray([
		0x47, 0x49, 0x46, 0x38, 0x39, 0x61, # GIF89a
		0x04, 0x00, 0x04, 0x00,             # 4x4
		0x80, 0x00, 0x00,                   # GCT flag, 2 colors
		0x00, 0x00, 0x00,                   # Color 0 (transparent)
		0xFF, 0x20, 0x20,                   # Color 1 (rot)
		0x21, 0xF9, 0x04, 0x01, 0x00, 0x00, 0x00, 0x00, # GCE transparent=0
		0x2C, 0x00, 0x00, 0x00, 0x00, 0x04, 0x00, 0x04, 0x00, 0x00, # Image desc 4x4
		0x02,                               # LZW min code size = 2
		# 16 pixels: [0,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,0] -> encoded cleanly with clear(4),0,0,0,0,0,1,0,0,0,0,1,0,0,0,0,0,eoi(5)
		0x07, 0x04, 0x00, 0x40, 0x00, 0x08, 0x00, 0x28,
		0x00,                               # Block terminator
		0x3B,                               # Trailer
	])
	# Statt handgepackter Bits prüfen wir unsere echte GIF-Ladefunktion mit einem 2×2-Einzelblock-GIF:
	# 2x2: clear=4 (3 bits: 100), pix0=0 (000), pix1=1 (001), pix2=0 (000), pix3=0 (000), eoi=5 (101)
	# Bits LSB-first: 100 | 000 | 001 | 000 | 000 | 101 = 18 bits:
	# Byte0: 00 000 100 = 0x04
	# Byte1: 0 000 001 0 = 0x02 ... wait:
	# b0..2 = 100 (4)
	# b3..5 = 000 (0)
	# b6..8 = 001 (1) -> b6=1, b7=0, b8=0 => Byte0 = 0b01000100 = 0x44
	# b9..11 = 000 (0) -> b9=0, b10=0, b11=0
	# b12..14 = 000 (0) -> b12=0, b13=0, b14=0
	# b15..17 = 101 (5) -> b15=1, b16=0, b17=1 => Byte1 = 0b10000000 = 0x80, Byte2 = 0b00000010 = 0x02
	var gif_2x2 := PackedByteArray([
		0x47, 0x49, 0x46, 0x38, 0x39, 0x61, # GIF89a
		0x02, 0x00, 0x02, 0x00,             # 2x2
		0x80, 0x00, 0x00,                   # GCT 2 colors
		0x00, 0x00, 0x00,                   # Color 0 (transparent)
		0xFF, 0x30, 0x30,                   # Color 1 (rot)
		0x21, 0xF9, 0x04, 0x01, 0x00, 0x00, 0x00, 0x00, # GCE transparent index 0
		0x2C, 0x00, 0x00, 0x00, 0x00, 0x02, 0x00, 0x02, 0x00, 0x00,
		0x02,                               # LZW min code size = 2
		0x03, 0x44, 0x80, 0x02,             # 3 bytes LZW
		0x00,
		0x3B,
	])
	var gif_path := tmp.path_join("test_sprite.gif")
	var f := FileAccess.open(gif_path, FileAccess.WRITE)
	f.store_buffer(gif_2x2)
	f.close()

	var loaded := GifLoader.load_image_frames(gif_path, false)
	_assert(bool(loaded.get("ok", false)) and (loaded["frames"] as Array).size() == 1, "GIF89a mit Transparenz sauber geladen")
	if bool(loaded.get("ok", false)):
		var gimg: Image = loaded["frames"][0]
		_assert(gimg.get_pixel(0, 0).a < 0.05 and gimg.get_pixel(1, 0).a > 0.95 and gimg.get_pixel(1, 0).r > 0.9, "GIF-Transparenz-Index (0) und rotes Pixel (1,0) korrekt dekodiert")
		var grect := SpriteProcessor.detect_content_bounds(gimg, 10)
		_assert(grect == Rect2i(1, 0, 1, 1), "GIF-Zuschnitt erkennt exakt das sichtbare 1×1-Pixel")


func _test_full_ui_and_batch_export(tmp: String) -> void:
	print("\n[7] Vollständige UI-Szene, manuelle Korrektur & Stapel-Export in Korrigiert-Ordner")
	var src_dir := tmp.path_join("meine_figuren")
	DirAccess.make_dir_recursive_absolute(src_dir)

	var a := Image.create(100, 150, false, Image.FORMAT_RGBA8)
	a.fill(Color(0, 0, 0, 0))
	for y in range(20, 120):
		for x in range(30, 70):
			a.set_pixel(x, y, Color("#38BDF8"))
	var p_a := src_dir.path_join("Figur_Stehen_1.png")
	a.save_png(p_a)

	var b := Image.create(100, 150, false, Image.FORMAT_RGBA8)
	b.fill(Color(0, 0, 0, 0))
	for y in range(25, 125):
		for x in range(20, 80):
			b.set_pixel(x, y, Color("#F97316"))
	var p_b := src_dir.path_join("Figur_Gehen_1.png")
	b.save_png(p_b)

	var packed: PackedScene = load("res://src/ui/main_window.tscn")
	_assert(packed != null, "main_window.tscn erfolgreich geladen")
	var ui: Control = packed.instantiate()
	root.add_child(ui)
	await process_frame

	ui.load_folder(src_dir)
	await process_frame
	_assert(ui.items.size() == 2, "Ordner-Import lädt beide PNG-Bilder automatisch")
	_assert(ui.out_dir_edit.text == src_dir.path_join("Korrigiert"), "Zielordner wird automatisch auf <Bildordner>/Korrigiert gesetzt")

	# Manuelle Korrektur auf Bild 0 testen
	ui._on_canvas_crop_changed(Rect2i(20, 25, 60, 100))
	_assert(bool(ui.items[0]["manual_edited"]), "Manuelle Rahmen-Änderung markiert Bild als manuell korrigiert (✎)")
	ui._on_reset_auto_current()
	_assert(not bool(ui.items[0]["manual_edited"]), "„Automatik für dieses Bild wiederherstellen“ setzt manuellen Status sauber zurück")

	# Stapel-Export auslösen
	ui._on_save_all_pressed()
	var out_dir := src_dir.path_join("Korrigiert")
	var out_a := out_dir.path_join("Figur_Stehen_1.png")
	var out_b := out_dir.path_join("Figur_Gehen_1.png")
	_assert(FileAccess.file_exists(out_a) and FileAccess.file_exists(out_b), "Beide korrigierten PNGs im Korrigiert-Ordner gespeichert")

	# Originale müssen unverändert geblieben sein!
	var orig_check := Image.new()
	orig_check.load(p_a)
	_assert(orig_check.get_size() == Vector2i(100, 150), "Originaldatei blieb zu 100 % unverändert (100×150)")

	# Korrigierte Bilder prüfen (einheitliche Figuren-Größe 60×100, Füße exakt auf Zeile 99!)
	var fixed_a := Image.new()
	var fixed_b := Image.new()
	fixed_a.load(out_a)
	fixed_b.load(out_b)
	_assert(fixed_a.get_size() == Vector2i(60, 100) and fixed_b.get_size() == Vector2i(60, 100), "Korrigierte Figuren haben identische Größe 60×100 ohne überschüssigen Rand")
	_assert(fixed_a.get_pixel(30, 99).a > 0.9 and fixed_b.get_pixel(30, 99).a > 0.9, "Füße beider exportierten Figuren stehen exakt auf der untersten Zeile (y=99)")

	ui.queue_free()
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
