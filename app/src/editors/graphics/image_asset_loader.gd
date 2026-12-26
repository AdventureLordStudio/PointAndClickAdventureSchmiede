class_name ImageAssetLoader
extends RefCounted

## Lädt und importiert Bilddateien (BMP, PNG inkl. Transparenz, sowie klassische Windows .cur-Cursor)
## zuverlässig zur Laufzeit in den Projekt-Asset-Ordner.

const SUPPORTED_EXTENSIONS := ["png", "bmp", "gif", "jpg", "jpeg", "webp", "cur", "ico"]
const MAX_CURSOR_SIZE := 128


static func load_image_any(file_path: String) -> Dictionary:
	## Lädt eine beliebige unterstützte Grafikdatei (24-Bit-BMP, PNG, GIF mit Transparenz, CUR/ICO).
	## Rückgabe: {"ok": bool, "image": Image, "hotspot": Vector2i, "error": String}
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Datei nicht gefunden: %s" % file_path}

	var ext := file_path.get_extension().to_lower()
	if ext == "cur" or ext == "ico":
		return load_windows_cursor(file_path)
	if ext == "gif":
		return GifAndBmpCodec.load_gif_first_frame(file_path)

	var img := Image.new()
	var err := img.load(file_path)
	if err != OK or img.is_empty():
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Bild konnte nicht geladen werden (Fehler %d): %s" % [err, file_path]}

	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)

	return {"ok": true, "image": img, "hotspot": Vector2i.ZERO, "error": ""}


static func load_texture_any(file_path: String) -> Dictionary:
	var res := load_image_any(file_path)
	if not res["ok"]:
		return {"ok": false, "texture": null, "image": null, "hotspot": Vector2i.ZERO, "error": res["error"]}
	var tex := ImageTexture.create_from_image(res["image"])
	return {"ok": true, "texture": tex, "image": res["image"], "hotspot": res["hotspot"], "error": ""}


static func import_into_project(
	source_path: String,
	project_dir: String,
	target_subfolder: String = "assets/objects",
	custom_hotspot: Variant = null
) -> Dictionary:
	## Importiert eine externe Datei (BMP, PNG, GIF, CUR, ICO) sicher in den Projektordner:
	## - GIF wird automatisch verlustfrei als transparentes PNG gespeichert.
	## - Cursor (.cur, .ico oder Zielordner assets/cursors) werden auf max. 128x128 px als PNG + Hotspot gespeichert.
	if project_dir.strip_edges().is_empty():
		return {"ok": false, "relative_path": "", "absolute_path": "", "hotspot": Vector2i.ZERO, "error": "Kein Projekt geöffnet."}

	var loaded := load_image_any(source_path)
	if not loaded["ok"]:
		return {"ok": false, "relative_path": "", "absolute_path": "", "hotspot": Vector2i.ZERO, "error": loaded["error"]}

	var dest_folder := project_dir.path_join(target_subfolder)
	var mk_err := DirAccess.make_dir_recursive_absolute(dest_folder)
	if mk_err != OK:
		return {"ok": false, "relative_path": "", "absolute_path": "", "hotspot": Vector2i.ZERO, "error": "Zielordner konnte nicht erstellt werden."}

	var ext := source_path.get_extension().to_lower()
	var is_cursor := (ext == "cur" or ext == "ico" or target_subfolder.begins_with("assets/cursors"))
	var base_slug := IdGenerator.slugify(source_path.get_file().get_basename())
	var out_ext := "png" if (is_cursor or ext == "gif") else ext
	if out_ext.is_empty():
		out_ext = "png"

	var filename := "%s.%s" % [base_slug, out_ext]
	var abs_dest := dest_folder.path_join(filename)
	var suffix := 2
	while FileAccess.file_exists(abs_dest):
		filename = "%s_%d.%s" % [base_slug, suffix, out_ext]
		abs_dest = dest_folder.path_join(filename)
		suffix += 1

	var img: Image = (loaded["image"] as Image).duplicate()
	var hotspot: Vector2i = loaded["hotspot"]
	if typeof(custom_hotspot) == TYPE_VECTOR2I:
		hotspot = custom_hotspot

	# Cursor auf maximal 128x128 px begrenzen (Hotspot proportional mitskalieren)
	if is_cursor and (img.get_width() > MAX_CURSOR_SIZE or img.get_height() > MAX_CURSOR_SIZE):
		var factor := minf(float(MAX_CURSOR_SIZE) / float(img.get_width()), float(MAX_CURSOR_SIZE) / float(img.get_height()))
		var nw := maxi(1, int(roundf(float(img.get_width()) * factor)))
		var nh := maxi(1, int(roundf(float(img.get_height()) * factor)))
		img.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
		hotspot = Vector2i(
			clampi(int(roundf(float(hotspot.x) * factor)), 0, nw - 1),
			clampi(int(roundf(float(hotspot.y) * factor)), 0, nh - 1)
		)

	var save_err := OK
	if out_ext == "png":
		save_err = img.save_png(abs_dest)
	else:
		# Originaldatei (z. B. 1024x768 24-Bit-BMP) direkt verlustfrei kopieren
		save_err = DirAccess.copy_absolute(source_path, abs_dest)
		if save_err != OK:
			filename = "%s.png" % base_slug
			abs_dest = dest_folder.path_join(filename)
			save_err = img.save_png(abs_dest)

	if save_err != OK:
		return {"ok": false, "relative_path": "", "absolute_path": "", "hotspot": Vector2i.ZERO, "error": "Importierte Grafik konnte nicht gespeichert werden."}

	if is_cursor:
		var meta_path := abs_dest + ".cursor.json"
		var meta_file := FileAccess.open(meta_path, FileAccess.WRITE)
		if meta_file != null:
			meta_file.store_string(JSON.stringify({
				"source_file": source_path.get_file(),
				"hotspot_x": hotspot.x,
				"hotspot_y": hotspot.y,
				"width": img.get_width(),
				"height": img.get_height(),
			}, "\t"))
			meta_file.close()

	return {
		"ok": true,
		"relative_path": target_subfolder.path_join(filename),
		"absolute_path": abs_dest,
		"width": img.get_width(),
		"height": img.get_height(),
		"hotspot": hotspot,
		"converted_from_gif": (ext == "gif"),
		"error": "",
	}


static func load_windows_cursor(file_path: String) -> Dictionary:
	## Parst klassische Windows .cur / .ico Dateien (PNG-eingebettet oder 32/24/8/4/1-Bit BMP-DIB + AND-Maske).
	var bytes := FileAccess.get_file_as_bytes(file_path)
	if bytes.size() < 22:
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Cursor-Datei ist zu klein oder beschädigt."}

	var reserved := _u16(bytes, 0)
	var res_type := _u16(bytes, 2) # 1 = ICO, 2 = CUR
	var count := _u16(bytes, 4)
	if reserved != 0 or (res_type != 1 and res_type != 2) or count < 1:
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Ungültiger Windows-CUR/ICO-Header."}

	# Wähle den größten verfügbaren Eintrag
	var best_idx := 0
	var best_area := -1
	for i in range(count):
		var off := 6 + i * 16
		if off + 16 > bytes.size():
			break
		var w := int(bytes[off])
		var h := int(bytes[off + 1])
		if w == 0:
			w = 256
		if h == 0:
			h = 256
		if w * h > best_area:
			best_area = w * h
			best_idx = i

	var entry_off := 6 + best_idx * 16
	var width := int(bytes[entry_off])
	var height := int(bytes[entry_off + 1])
	if width == 0:
		width = 256
	if height == 0:
		height = 256
	var hotspot_x := _u16(bytes, entry_off + 4) if res_type == 2 else 0
	var hotspot_y := _u16(bytes, entry_off + 6) if res_type == 2 else 0
	var data_size := _u32(bytes, entry_off + 8)
	var data_offset := _u32(bytes, entry_off + 12)
	if data_offset + data_size > bytes.size() or data_size < 16:
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Ungültige Bilddaten in Cursor-Datei."}

	var payload := bytes.slice(data_offset, data_offset + data_size)

	# Fall 1: Eingebettetes PNG
	if payload.size() >= 8 and payload[0] == 0x89 and payload[1] == 0x50 and payload[2] == 0x4E and payload[3] == 0x47:
		var png_img := Image.new()
		var perr := png_img.load_png_from_buffer(payload)
		if perr != OK:
			return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Eingebettetes Cursor-PNG ungültig."}
		if png_img.get_format() != Image.FORMAT_RGBA8:
			png_img.convert(Image.FORMAT_RGBA8)
		return {"ok": true, "image": png_img, "hotspot": Vector2i(hotspot_x, hotspot_y), "error": ""}

	# Fall 2: Klassisches Windows DIB (BITMAPINFOHEADER + XOR-Maske + AND-Maske)
	var dib_header_size := _u32(payload, 0)
	if dib_header_size < 40 or payload.size() < dib_header_size:
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Unbekannter DIB-Header in Cursor-Datei."}

	var dib_w := _i32(payload, 4)
	var dib_h_double := _i32(payload, 8)
	var bpp := _u16(payload, 14)
	var actual_w: int = absi(dib_w) if dib_w != 0 else width
	var actual_h: int = int(absi(dib_h_double) / 2) if dib_h_double != 0 else height
	var top_down := dib_h_double < 0

	var colors_used := _u32(payload, 32)
	var palette_count := 0
	if bpp <= 8:
		palette_count = colors_used if colors_used > 0 else (1 << bpp)

	var palette: Array[Color] = []
	var pal_off := dib_header_size
	for p in range(palette_count):
		var po := pal_off + p * 4
		if po + 4 > payload.size():
			break
		palette.append(Color8(payload[po + 2], payload[po + 1], payload[po], 255))

	var xor_offset := dib_header_size + palette_count * 4
	var xor_row_stride := int(((actual_w * bpp + 31) / 32)) * 4
	var and_offset := xor_offset + xor_row_stride * actual_h
	var and_row_stride := int(((actual_w + 31) / 32)) * 4

	var out := Image.create(actual_w, actual_h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))

	for row in range(actual_h):
		var dst_y := row if top_down else (actual_h - 1 - row)
		var xor_row := xor_offset + row * xor_row_stride
		var and_row := and_offset + row * and_row_stride
		for x in range(actual_w):
			var c := Color(0, 0, 0, 1)
			var has_alpha := false
			if bpp == 32:
				var px := xor_row + x * 4
				if px + 4 <= payload.size():
					c = Color8(payload[px + 2], payload[px + 1], payload[px], payload[px + 3])
					has_alpha = true
			elif bpp == 24:
				var px := xor_row + x * 3
				if px + 3 <= payload.size():
					c = Color8(payload[px + 2], payload[px + 1], payload[px], 255)
			elif bpp == 8:
				var px := xor_row + x
				if px < payload.size() and int(payload[px]) < palette.size():
					c = palette[int(payload[px])]
			elif bpp == 4:
				var px := xor_row + (x >> 1)
				if px < payload.size():
					var nibble := (payload[px] >> 4) if (x % 2 == 0) else (payload[px] & 0x0F)
					if nibble < palette.size():
						c = palette[nibble]
			elif bpp == 1:
				var px := xor_row + (x >> 3)
				if px < payload.size():
					var bit := (payload[px] >> (7 - (x % 8))) & 1
					if bit < palette.size():
						c = palette[bit]

			# AND-Maske auswerten (Bit = 1 bedeutet transparent, sofern kein 32-Bit-Alpha gesetzt ist)
			var and_byte_idx := and_row + (x >> 3)
			if and_byte_idx < payload.size():
				var is_transparent := ((payload[and_byte_idx] >> (7 - (x % 8))) & 1) == 1
				if is_transparent and (not has_alpha or c.a8 == 0):
					c.a = 0.0
			out.set_pixel(x, dst_y, c)

	return {"ok": true, "image": out, "hotspot": Vector2i(hotspot_x, hotspot_y), "error": ""}


static func _u16(b: PackedByteArray, off: int) -> int:
	return int(b[off]) | (int(b[off + 1]) << 8)


static func _u32(b: PackedByteArray, off: int) -> int:
	return int(b[off]) | (int(b[off + 1]) << 8) | (int(b[off + 2]) << 16) | (int(b[off + 3]) << 24)


static func _i32(b: PackedByteArray, off: int) -> int:
	var v := _u32(b, off)
	if v >= 0x80000000:
		return v - 0x100000000
	return v
