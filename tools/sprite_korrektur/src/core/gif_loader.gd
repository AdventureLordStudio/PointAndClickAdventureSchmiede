class_name GifLoader
extends RefCounted

## Eigenständiger Bild- & GIF87a/GIF89a-Lader (inkl. Transparenz & Mehrfach-Einzelbilder).
## Unterstützt GIF, PNG, BMP und WEBP direkt von Festplatte.


static func load_image_frames(file_path: String, extract_all_gif_frames: bool = false) -> Dictionary:
	## Lädt eine Bilddatei und liefert {"ok": bool, "frames": Array[Image], "is_gif": bool, "error": String}.
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "frames": [], "is_gif": false, "error": "Datei nicht gefunden: %s" % file_path}

	var ext := file_path.get_extension().to_lower()
	if ext == "gif":
		var bytes := FileAccess.get_file_as_bytes(file_path)
		return decode_gif_bytes(bytes, extract_all_gif_frames)

	var img := Image.new()
	var err := img.load(file_path)
	if err != OK or img.is_empty():
		return {"ok": false, "frames": [], "is_gif": false, "error": "Bild konnte nicht geladen werden (%s)." % file_path.get_file()}
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return {"ok": true, "frames": [img], "is_gif": false, "error": ""}


static func decode_gif_bytes(bytes: PackedByteArray, extract_all_frames: bool = false) -> Dictionary:
	## Dekodiert GIF87a / GIF89a inkl. LZW, Transparenz-Index, Interlacing & animierter Einzelbilder.
	if bytes.size() < 14:
		return {"ok": false, "frames": [], "is_gif": true, "error": "GIF-Datei ist zu klein oder beschädigt."}
	var header := bytes.slice(0, 6).get_string_from_ascii()
	if header != "GIF87a" and header != "GIF89a":
		return {"ok": false, "frames": [], "is_gif": true, "error": "Ungültiger GIF-Header: %s" % header}

	var screen_w := _u16(bytes, 6)
	var screen_h := _u16(bytes, 8)
	if screen_w <= 0 or screen_h <= 0 or screen_w > 8192 or screen_h > 8192:
		return {"ok": false, "frames": [], "is_gif": true, "error": "Ungültige GIF-Abmessungen."}

	var packed := int(bytes[10])
	var has_gct := (packed & 0x80) != 0
	var gct_size := 1 << ((packed & 0x07) + 1)
	var pos := 13

	var gct: Array[Color] = []
	if has_gct:
		if pos + gct_size * 3 > bytes.size():
			return {"ok": false, "frames": [], "is_gif": true, "error": "GIF-Farbtabelle unvollständig."}
		for i in range(gct_size):
			gct.append(Color8(bytes[pos], bytes[pos + 1], bytes[pos + 2], 255))
			pos += 3

	var frames: Array[Image] = []
	var canvas := Image.create(screen_w, screen_h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))

	var transparent_index := -1
	var has_transparency := false
	var disposal_method := 0

	while pos < bytes.size():
		var intro := int(bytes[pos])
		pos += 1
		if intro == 0x3B: # Trailer
			break
		elif intro == 0x21: # Extension
			if pos >= bytes.size():
				break
			var label := int(bytes[pos])
			pos += 1
			if label == 0xF9 and pos + 5 <= bytes.size(): # Graphics Control Extension
				var blk_len := int(bytes[pos])
				pos += 1
				if blk_len >= 4 and pos + blk_len <= bytes.size():
					var gce_packed := int(bytes[pos])
					disposal_method = (gce_packed >> 2) & 0x07
					has_transparency = (gce_packed & 0x01) != 0
					transparent_index = int(bytes[pos + 3])
				pos += blk_len
				while pos < bytes.size():
					var sb := int(bytes[pos])
					pos += 1
					if sb == 0:
						break
					pos += sb
			else:
				while pos < bytes.size():
					var sb := int(bytes[pos])
					pos += 1
					if sb == 0:
						break
					pos += sb
		elif intro == 0x2C: # Image Descriptor
			if pos + 9 > bytes.size():
				break
			var img_left := _u16(bytes, pos)
			var img_top := _u16(bytes, pos + 2)
			var img_w := _u16(bytes, pos + 4)
			var img_h := _u16(bytes, pos + 6)
			var img_packed := int(bytes[pos + 8])
			pos += 9

			var has_lct := (img_packed & 0x80) != 0
			var interlaced := (img_packed & 0x40) != 0
			var lct_size := 1 << ((img_packed & 0x07) + 1)

			var palette: Array[Color] = gct
			if has_lct:
				if pos + lct_size * 3 > bytes.size():
					break
				palette = []
				for i in range(lct_size):
					palette.append(Color8(bytes[pos], bytes[pos + 1], bytes[pos + 2], 255))
					pos += 3

			if pos >= bytes.size():
				break
			var min_code_size := int(bytes[pos])
			pos += 1

			var lzw_data := PackedByteArray()
			while pos < bytes.size():
				var sub_len := int(bytes[pos])
				pos += 1
				if sub_len == 0:
					break
				if pos + sub_len > bytes.size():
					sub_len = bytes.size() - pos
				lzw_data.append_array(bytes.slice(pos, pos + sub_len))
				pos += sub_len

			var prev_backup: Image = canvas.duplicate() if disposal_method == 3 else null
			var indices := _lzw_decode(lzw_data, min_code_size, img_w * img_h)

			var row_order: Array[int] = []
			if interlaced:
				var starts: Array[int] = [0, 4, 2, 1]
				var steps: Array[int] = [8, 8, 4, 2]
				for p_idx in range(4):
					var y: int = starts[p_idx]
					while y < img_h:
						row_order.append(y)
						y += steps[p_idx]
			else:
				for y in range(img_h):
					row_order.append(y)

			var idx_ptr := 0
			for row_i in range(row_order.size()):
				var dst_y := img_top + row_order[row_i]
				for x in range(img_w):
					if idx_ptr >= indices.size():
						break
					var cidx := indices[idx_ptr]
					idx_ptr += 1
					var dst_x := img_left + x
					if dst_x < 0 or dst_x >= screen_w or dst_y < 0 or dst_y >= screen_h:
						continue
					if has_transparency and cidx == transparent_index:
						if frames.is_empty():
							canvas.set_pixel(dst_x, dst_y, Color(0, 0, 0, 0))
					elif cidx >= 0 and cidx < palette.size():
						canvas.set_pixel(dst_x, dst_y, palette[cidx])

			frames.append(canvas.duplicate())
			if not extract_all_frames:
				break

			# Disposal für nächstes Einzelbild
			if disposal_method == 2:
				for ry in range(img_top, mini(screen_h, img_top + img_h)):
					for rx in range(img_left, mini(screen_w, img_left + img_w)):
						canvas.set_pixel(rx, ry, Color(0, 0, 0, 0))
			elif disposal_method == 3 and prev_backup != null:
				canvas = prev_backup

			transparent_index = -1
			has_transparency = false
			disposal_method = 0
		else:
			break

	if frames.is_empty():
		return {"ok": false, "frames": [], "is_gif": true, "error": "Kein gültiges Bild im GIF gefunden."}
	return {"ok": true, "frames": frames, "is_gif": true, "error": ""}


static func _lzw_decode(data: PackedByteArray, min_code_size: int, expected_pixels: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if min_code_size < 2 or min_code_size > 11 or data.is_empty():
		return out

	var clear_code := 1 << min_code_size
	var eoi_code := clear_code + 1
	var code_size := min_code_size + 1
	var code_mask := (1 << code_size) - 1

	var prefix := PackedInt32Array()
	var suffix := PackedByteArray()
	prefix.resize(4096)
	suffix.resize(4096)
	for i in range(clear_code):
		prefix[i] = -1
		suffix[i] = i
	var next_code := eoi_code + 1

	var bit_buf := 0
	var bit_count := 0
	var byte_pos := 0
	var prev_code := -1
	var first_char := 0
	var stack := PackedByteArray()
	stack.resize(4096)

	while out.size() < expected_pixels:
		while bit_count < code_size and byte_pos < data.size():
			bit_buf |= int(data[byte_pos]) << bit_count
			bit_count += 8
			byte_pos += 1
		if bit_count < code_size:
			break
		var code := bit_buf & code_mask
		bit_buf >>= code_size
		bit_count -= code_size

		if code == clear_code:
			code_size = min_code_size + 1
			code_mask = (1 << code_size) - 1
			next_code = eoi_code + 1
			prev_code = -1
			continue
		if code == eoi_code:
			break

		var in_code := code
		var stack_top := 0
		if code >= next_code:
			if prev_code == -1:
				break
			stack[stack_top] = first_char
			stack_top += 1
			code = prev_code

		while code >= clear_code and stack_top < 4096:
			stack[stack_top] = suffix[code]
			stack_top += 1
			code = prefix[code]
			if code < 0:
				break

		if code < 0 or code >= 4096:
			break
		first_char = suffix[code]
		if stack_top < 4096:
			stack[stack_top] = first_char
			stack_top += 1

		while stack_top > 0 and out.size() < expected_pixels:
			stack_top -= 1
			out.append(int(stack[stack_top]))

		if prev_code != -1 and next_code < 4096:
			prefix[next_code] = prev_code
			suffix[next_code] = first_char
			next_code += 1
			if next_code == (1 << code_size) and code_size < 12:
				code_size += 1
				code_mask = (1 << code_size) - 1
		prev_code = in_code

	return out


static func _u16(b: PackedByteArray, off: int) -> int:
	return int(b[off]) | (int(b[off + 1]) << 8)
