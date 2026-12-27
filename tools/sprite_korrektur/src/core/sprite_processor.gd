class_name SpriteProcessor
extends RefCounted

## Kern-Bildverarbeitung für „Charakter- & Item-Korrektur 1.0“:
## 1. Automatische Erkennung der sichtbaren Pixel-Grenzen (mit Alpha-Schwellenwert gegen Staubpixel)
## 2. Sicherer Rand-Zauberstab (Flood-Fill nur von außen!), um z. B. weißen Paint-Hintergrund
##    zu entfernen, OHNE weiße Hemden oder Augen innerhalb der schwarzen Kontur anzutasten!
## 3. Klick-Zauberstab für geschlossene Innenlücken (z. B. weißer Bereich zwischen den Beinen)
## 4. Modus „Figur / NPC“: Füße exakt auf unterster Pixelzeile (0 px Abstand), horizontal zentriert
##    und optional einheitliche Gesamtgröße für alle Bilder einer Figur (kein Wackeln beim Gehen!)
## 5. Modus „Gegenstand / Item“: Eng auf sichtbaren Inhalt zuschneiden (optional quadratisch fürs Inventar)
## 6. Stapel-Export als verlustfreies transparentes PNG in separaten Korrektur-Ordner (Originale bleiben unberührt!)

enum WorkMode {
	CHARACTER_FOOT_ALIGN = 0,
	ITEM_TIGHT_CROP = 1,
}


static func image_has_transparency(img: Image, alpha_threshold: int = 250) -> bool:
	## Prüft, ob das Bild überhaupt transparente Pixel besitzt (hilft Paint-Bilder ohne Alpha zu erkennen).
	if img == null or img.is_empty():
		return false
	var rgba := _ensure_rgba(img)
	var data := rgba.get_data()
	var n := data.size()
	for i in range(3, n, 4):
		if int(data[i]) < alpha_threshold:
			return true
	return false


static func detect_content_bounds(img: Image, alpha_threshold: int = 10) -> Rect2i:
	## Ermittelt das kleinste umschließende Rechteck aller sichtbaren Pixel (Alpha > alpha_threshold).
	if img == null or img.is_empty():
		return Rect2i()
	var rgba := _ensure_rgba(img)
	var w := rgba.get_width()
	var h := rgba.get_height()
	var data := rgba.get_data()

	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1

	for y in range(h):
		var row_off := y * w * 4
		for x in range(w):
			if int(data[row_off + x * 4 + 3]) > alpha_threshold:
				if x < min_x:
					min_x = x
				if x > max_x:
					max_x = x
				if y < min_y:
					min_y = y
				if y > max_y:
					max_y = y

	if max_x < min_x or max_y < min_y:
		return Rect2i(0, 0, w, h)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func remove_outer_background_floodfill(img: Image, tolerance: int = 18) -> Image:
	## Entfernt einfarbigen Hintergrund (z. B. Weiß aus Paint) NUR über Rand-Flood-Fill von den 4 Außenkanten!
	## Innenliegende weiße Flächen (Hemd, Augen, Zähne) innerhalb einer Kontur bleiben 100 % erhalten!
	if img == null or img.is_empty():
		return img
	var out: Image = _ensure_rgba(img).duplicate()
	var w: int = out.get_width()
	var h: int = out.get_height()
	var data: PackedByteArray = out.get_data()

	# Referenzfarbe aus den 4 Ecken bestimmen (nur undurchsichtige Ecken)
	var corner_coords: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(w - 1, 0),
		Vector2i(0, h - 1),
		Vector2i(w - 1, h - 1),
	]
	var ref_r := -1
	var ref_g := -1
	var ref_b := -1
	for c in corner_coords:
		var idx := (c.y * w + c.x) * 4
		if int(data[idx + 3]) > 200:
			ref_r = int(data[idx])
			ref_g = int(data[idx + 1])
			ref_b = int(data[idx + 2])
			break
	if ref_r < 0:
		# Alle Ecken sind bereits transparent -> nichts zu entfernen
		return out

	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue := PackedInt32Array()

	# Alle passenden Randpixel in die Warteschlange legen
	for x in range(w):
		_try_seed_flood(x, 0, w, data, visited, queue, ref_r, ref_g, ref_b, tolerance)
		_try_seed_flood(x, h - 1, w, data, visited, queue, ref_r, ref_g, ref_b, tolerance)
	for y in range(1, h - 1):
		_try_seed_flood(0, y, w, data, visited, queue, ref_r, ref_g, ref_b, tolerance)
		_try_seed_flood(w - 1, y, w, data, visited, queue, ref_r, ref_g, ref_b, tolerance)

	_run_bfs_transparent(data, visited, queue, w, h, ref_r, ref_g, ref_b, tolerance)
	out.set_data(w, h, false, Image.FORMAT_RGBA8, data)
	return out


static func magic_wand_transparent_at(img: Image, start_pos: Vector2i, tolerance: int = 20) -> Image:
	## Macht eine zusammenhängende Farbfläche ab Klickpunkt transparent (ideal für geschlossene
	## Innenlücken, z. B. weißer Bereich zwischen den Beinen oder unter angewinkelten Armen).
	if img == null or img.is_empty():
		return img
	var out: Image = _ensure_rgba(img).duplicate()
	var w: int = out.get_width()
	var h: int = out.get_height()
	if start_pos.x < 0 or start_pos.x >= w or start_pos.y < 0 or start_pos.y >= h:
		return out

	var data: PackedByteArray = out.get_data()
	var sidx := (start_pos.y * w + start_pos.x) * 4
	if int(data[sidx + 3]) <= 10:
		return out

	var ref_r := int(data[sidx])
	var ref_g := int(data[sidx + 1])
	var ref_b := int(data[sidx + 2])

	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue := PackedInt32Array()
	var p := start_pos.y * w + start_pos.x
	visited[p] = 1
	queue.append(p)

	_run_bfs_transparent(data, visited, queue, w, h, ref_r, ref_g, ref_b, tolerance)
	out.set_data(w, h, false, Image.FORMAT_RGBA8, data)
	return out


static func compute_uniform_character_size(items: Array[Dictionary], side_padding: int = 0, top_padding: int = 0) -> Vector2i:
	## Ermittelt die gemeinsame Zielgröße (Breite × Höhe) über alle geladenen Bilder einer Figur,
	## sodass jedes Einzelbild exakt gleich groß ist, horizontal zentriert und mit den Füßen
	## haargenau auf der untersten Pixelzeile steht (kein Hüpfen/Wackeln beim Gehen!).
	var max_w := 1
	var max_h := 1
	for entry in items:
		var rect: Rect2i = entry.get("crop_rect", Rect2i())
		if rect.size.x > max_w:
			max_w = rect.size.x
		if rect.size.y > max_h:
			max_h = rect.size.y
	return Vector2i(max_w + maxi(0, side_padding) * 2, max_h + maxi(0, top_padding))


static func build_corrected_image(
	source_img: Image,
	crop_rect: Rect2i,
	mode: int = WorkMode.CHARACTER_FOOT_ALIGN,
	uniform_size: Vector2i = Vector2i.ZERO,
	side_padding: int = 0,
	top_padding: int = 0,
	bottom_padding: int = 0,
	square_item: bool = false
) -> Image:
	## Erzeugt das fertig korrigierte RGBA8-Bild nach gewähltem Modus & Zuschnitt-Rechteck.
	if source_img == null or source_img.is_empty():
		return Image.create(1, 1, false, Image.FORMAT_RGBA8)

	var src := _ensure_rgba(source_img)
	var sw := src.get_width()
	var sh := src.get_height()

	var rx := clampi(crop_rect.position.x, 0, maxi(0, sw - 1))
	var ry := clampi(crop_rect.position.y, 0, maxi(0, sh - 1))
	var rw := clampi(crop_rect.size.x, 1, sw - rx)
	var rh := clampi(crop_rect.size.y, 1, sh - ry)
	var safe_rect := Rect2i(rx, ry, rw, rh)

	var cropped := src.get_region(safe_rect)
	var pad_x := maxi(0, side_padding)
	var pad_top := maxi(0, top_padding)
	var pad_bot := maxi(0, bottom_padding)

	if mode == WorkMode.CHARACTER_FOOT_ALIGN:
		# Figur / NPC: Füße sitzen exakt am unteren Rand (+ optional bottom_padding, Standard 0 px!)
		var target_w := maxi(rw + pad_x * 2, uniform_size.x)
		var target_h := maxi(rh + pad_top + pad_bot, uniform_size.y)
		var out := Image.create(target_w, target_h, false, Image.FORMAT_RGBA8)
		out.fill(Color(0, 0, 0, 0))
		var dst_x := (target_w - rw) / 2
		var dst_y := target_h - pad_bot - rh
		out.blit_rect(cropped, Rect2i(0, 0, rw, rh), Vector2i(dst_x, maxi(0, dst_y)))
		return out
	else:
		# Gegenstand / Item: eng zuschneiden (optional quadratisch zentriert fürs Inventar)
		var target_w := rw + pad_x * 2
		var target_h := rh + pad_top + pad_bot
		if square_item:
			var side := maxi(target_w, target_h)
			target_w = side
			target_h = side
		var out := Image.create(target_w, target_h, false, Image.FORMAT_RGBA8)
		out.fill(Color(0, 0, 0, 0))
		var dst_x := (target_w - rw) / 2
		var dst_y := (target_h - rh) / 2
		out.blit_rect(cropped, Rect2i(0, 0, rw, rh), Vector2i(dst_x, dst_y))
		return out


static func save_batch_corrected(
	items: Array[Dictionary],
	output_dir: String,
	mode: int,
	use_uniform_char_size: bool,
	side_padding: int,
	top_padding: int,
	bottom_padding: int,
	square_item: bool
) -> Dictionary:
	## Speichert alle Bilder als verlustfreie transparente PNGs in den Korrektur-Ordner.
	if items.is_empty():
		return {"ok": false, "saved": 0, "failed": 0, "output_dir": output_dir, "files": [], "error": "Keine Bilder in der Liste."}
	if output_dir.strip_edges().is_empty():
		return {"ok": false, "saved": 0, "failed": 0, "output_dir": "", "files": [], "error": "Kein Korrektur-Ordner angegeben."}

	var mk_err := DirAccess.make_dir_recursive_absolute(output_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(output_dir):
		return {"ok": false, "saved": 0, "failed": items.size(), "output_dir": output_dir, "files": [], "error": "Korrektur-Ordner konnte nicht erstellt werden."}

	var uniform_size := Vector2i.ZERO
	if mode == WorkMode.CHARACTER_FOOT_ALIGN and use_uniform_char_size:
		uniform_size = compute_uniform_character_size(items, side_padding, top_padding)
		uniform_size.y += maxi(0, bottom_padding)

	var saved := 0
	var failed := 0
	var out_files: Array[String] = []
	var used_names: Dictionary = {}

	for entry in items:
		var work_img: Image = entry.get("work_image", entry.get("orig_image", null))
		var crop_rect: Rect2i = entry.get("crop_rect", Rect2i())
		var base_name := str(entry.get("output_stem", "bild")).strip_edges()
		if base_name.is_empty():
			base_name = "bild"

		var final_stem := base_name
		var suffix_idx := 2
		while used_names.has(final_stem.to_lower()):
			final_stem = "%s_%d" % [base_name, suffix_idx]
			suffix_idx += 1
		used_names[final_stem.to_lower()] = true

		var result_img := build_corrected_image(
			work_img, crop_rect, mode, uniform_size, side_padding, top_padding, bottom_padding, square_item
		)
		var out_path := output_dir.path_join(final_stem + ".png")
		if result_img.save_png(out_path) == OK:
			saved += 1
			out_files.append(out_path)
		else:
			failed += 1

	return {
		"ok": failed == 0 and saved > 0,
		"saved": saved,
		"failed": failed,
		"output_dir": output_dir,
		"files": out_files,
		"uniform_size": uniform_size,
		"error": "" if failed == 0 else ("%d Datei(en) konnten nicht gespeichert werden." % failed),
	}


static func _ensure_rgba(img: Image) -> Image:
	if img.get_format() == Image.FORMAT_RGBA8:
		return img
	var copy := img.duplicate()
	copy.convert(Image.FORMAT_RGBA8)
	return copy


static func _color_matches(data: PackedByteArray, idx: int, ref_r: int, ref_g: int, ref_b: int, tol: int) -> bool:
	var a := int(data[idx + 3])
	if a <= 10:
		return true
	return (
		absi(int(data[idx]) - ref_r) <= tol
		and absi(int(data[idx + 1]) - ref_g) <= tol
		and absi(int(data[idx + 2]) - ref_b) <= tol
	)


static func _try_seed_flood(
	x: int, y: int, w: int, data: PackedByteArray, visited: PackedByteArray, queue: PackedInt32Array,
	ref_r: int, ref_g: int, ref_b: int, tol: int
) -> void:
	var p := y * w + x
	if visited[p] != 0:
		return
	var idx := p * 4
	if _color_matches(data, idx, ref_r, ref_g, ref_b, tol):
		visited[p] = 1
		queue.append(p)


static func _run_bfs_transparent(
	data: PackedByteArray, visited: PackedByteArray, queue: PackedInt32Array,
	w: int, h: int, ref_r: int, ref_g: int, ref_b: int, tol: int
) -> void:
	var head := 0
	while head < queue.size():
		var p := queue[head]
		head += 1
		var idx := p * 4
		data[idx] = 0
		data[idx + 1] = 0
		data[idx + 2] = 0
		data[idx + 3] = 0

		var x := p % w
		var y := p / w
		if x > 0:
			var np := p - 1
			if visited[np] == 0 and _color_matches(data, np * 4, ref_r, ref_g, ref_b, tol):
				visited[np] = 1
				queue.append(np)
		if x + 1 < w:
			var np := p + 1
			if visited[np] == 0 and _color_matches(data, np * 4, ref_r, ref_g, ref_b, tol):
				visited[np] = 1
				queue.append(np)
		if y > 0:
			var np := p - w
			if visited[np] == 0 and _color_matches(data, np * 4, ref_r, ref_g, ref_b, tol):
				visited[np] = 1
				queue.append(np)
		if y + 1 < h:
			var np := p + w
			if visited[np] == 0 and _color_matches(data, np * 4, ref_r, ref_g, ref_b, tol):
				visited[np] = 1
				queue.append(np)
