class_name GifAndBmpCodec
extends RefCounted

## Reiner GDScript-Codec für:
## 1. 24-Bit-BMP-Export (unkomprimiert BI_RGB, Windows-Standard, ideal für 1024x768-Kulissen)
## 2. GIF87a / GIF89a-Import inkl. LZW-Dekomprimierung & Transparenz (für Items, NPCs & Figuren)


static func encode_bmp_24(img: Image, bg_color: Color = Color(0.0, 0.0, 0.0, 1.0)) -> PackedByteArray:
	## Kodiert ein Godot-Image als standardkonforme unkomprimierte 24-Bit-BMP-Datei (BGR, Bottom-Up).
	if img == null or img.is_empty():
		return PackedByteArray()
	var w := img.get_width()
	var h := img.get_height()
	var rgba := img.duplicate()
	if rgba.get_format() != Image.FORMAT_RGBA8:
		rgba.convert(Image.FORMAT_RGBA8)

	var row_stride := ((w * 3 + 3) / 4) * 4
	var pixel_bytes := row_stride * h
	var file_size := 54 + pixel_bytes

	var out := PackedByteArray()
	out.resize(file_size)

	# BITMAPFILEHEADER (14 Bytes)
	out[0] = 0x42 # 'B'
	out[1] = 0x4D # 'M'
	_put_u32(out, 2, file_size)
	_put_u16(out, 6, 0)
	_put_u16(out, 8, 0)
	_put_u32(out, 10, 54)

	# BITMAPINFOHEADER (40 Bytes)
	_put_u32(out, 14, 40)
	_put_u32(out, 18, w)
	_put_u32(out, 22, h) # positiv = Bottom-Up (klassisches Windows-BMP)
	_put_u16(out, 26, 1) # planes
	_put_u16(out, 28, 24) # 24 Bit pro Pixel
	_put_u32(out, 30, 0) # BI_RGB (unkomprimiert)
	_put_u32(out, 34, pixel_bytes)
	_put_u32(out, 38, 2835) # 72 DPI
	_put_u32(out, 42, 2835)
	_put_u32(out, 46, 0)
	_put_u32(out, 50, 0)

	var src_data: PackedByteArray = rgba.get_data()
	for y in range(h):
		var src_y := h - 1 - y
		var dst_row := 54 + y * row_stride
		var src_row := src_y * w * 4
		for x in range(w):
			var si := src_row + x * 4
			var a := float(src_data[si + 3]) / 255.0
			var r := int(roundf(lerpf(bg_color.r * 255.0, float(src_data[si]), a)))
			var g := int(roundf(lerpf(bg_color.g * 255.0, float(src_data[si + 1]), a)))
			var b := int(roundf(lerpf(bg_color.b * 255.0, float(src_data[si + 2]), a)))
			var di := dst_row + x * 3
			out[di] = clampi(b, 0, 255)
			out[di + 1] = clampi(g, 0, 255)
			out[di + 2] = clampi(r, 0, 255)
	return out


static func save_bmp_24(img: Image, file_path: String, bg_color: Color = Color(0.0, 0.0, 0.0, 1.0)) -> Error:
	var bytes := encode_bmp_24(img, bg_color)
	if bytes.is_empty():
		return ERR_INVALID_DATA
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_buffer(bytes)
	f.flush()
	f.close()
	return OK


static func load_gif_first_frame(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "GIF-Datei nicht gefunden: %s" % file_path}
	var bytes := FileAccess.get_file_as_bytes(file_path)
	return decode_gif_bytes(bytes)


static func load_gif_all_frames(file_path: String) -> Dictionary:
	## Lädt alle Einzelbilder eines (auch animierten) GIFs inkl. Transparenz für ObjektNPCs & Figuren.
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "frames": [], "error": "GIF-Datei nicht gefunden: %s" % file_path}
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var first := decode_gif_bytes(bytes)
	if not bool(first.get("ok", false)):
		return {"ok": false, "frames": [], "error": str(first.get("error", "Ungültiges GIF."))}
	return decode_gif_all_bytes(bytes)


static func decode_gif_all_bytes(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 14:
		return {"ok": false, "frames": [], "error": "GIF-Datei zu klein."}
	var header := bytes.slice(0, 6).get_string_from_ascii()
	if header != "GIF87a" and header != "GIF89a":
		return {"ok": false, "frames": [], "error": "Ungültiger GIF-Header."}
	var screen_w := _u16(bytes, 6)
	var screen_h := _u16(bytes, 8)
	if screen_w <= 0 or screen_h <= 0 or screen_w > 8192 or screen_h > 8192:
		return {"ok": false, "frames": [], "error": "Ungültige GIF-Abmessungen."}
	var packed := int(bytes[10])
	var has_gct := (packed & 0x80) != 0
	var gct_size := 1 << ((packed & 0x07) + 1)
	var pos := 13
	var gct: Array[Color] = []
	if has_gct:
		if pos + gct_size * 3 > bytes.size():
			return {"ok": false, "frames": [], "error": "GIF-Farbtabelle unvollständig."}
		for i in range(gct_size):
			gct.append(Color8(bytes[pos], bytes[pos + 1], bytes[pos + 2], 255))
			pos += 3
	var frames: Array[Image] = []
	var canvas := Image.create(screen_w, screen_h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var transparent_index := -1
	var has_transparency := false
	var disposal := 0
	while pos < bytes.size():
		var intro := int(bytes[pos])
		pos += 1
		if intro == 0x3B:
			break
		elif intro == 0x21:
			if pos >= bytes.size():
				break
			var label := int(bytes[pos])
			pos += 1
			if label == 0xF9 and pos + 5 <= bytes.size():
				var blk_len := int(bytes[pos])
				pos += 1
				if blk_len >= 4 and pos + blk_len <= bytes.size():
					var gce_p := int(bytes[pos])
					disposal = (gce_p >> 2) & 0x07
					has_transparency = (gce_p & 0x01) != 0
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
		elif intro == 0x2C:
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
			var backup: Image = canvas.duplicate() if disposal == 3 else null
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
			var snap: Image = canvas.duplicate()
			frames.append(snap)
			if disposal == 2:
				for ry in range(img_top, mini(screen_h, img_top + img_h)):
					for rx in range(img_left, mini(screen_w, img_left + img_w)):
						canvas.set_pixel(rx, ry, Color(0, 0, 0, 0))
			elif disposal == 3 and backup != null:
				canvas = backup
			transparent_index = -1
			has_transparency = false
			disposal = 0
		else:
			break
	return {"ok": not frames.is_empty(), "frames": frames, "error": "" if not frames.is_empty() else "Kein gültiges Bild im GIF."}


static func decode_gif_bytes(bytes: PackedByteArray) -> Dictionary:
	## Dekodiert das erste Bild eines GIF87a/GIF89a-Datenstroms inklusive Transparenz-Index & LZW.
	if bytes.size() < 14:
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "GIF-Datei ist zu klein oder beschädigt."}
	var header := bytes.slice(0, 6).get_string_from_ascii()
	if header != "GIF87a" and header != "GIF89a":
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Ungültiger GIF-Header: %s" % header}

	var screen_w := _u16(bytes, 6)
	var screen_h := _u16(bytes, 8)
	if screen_w <= 0 or screen_h <= 0 or screen_w > 8192 or screen_h > 8192:
		return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Ungültige GIF-Abmessungen."}

	var packed := int(bytes[10])
	var has_gct := (packed & 0x80) != 0
	var gct_size := 1 << ((packed & 0x07) + 1)
	var pos := 13

	var gct: Array[Color] = []
	if has_gct:
		if pos + gct_size * 3 > bytes.size():
			return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "GIF-Farbtabelle unvollständig."}
		for i in range(gct_size):
			gct.append(Color8(bytes[pos], bytes[pos + 1], bytes[pos + 2], 255))
			pos += 3

	var transparent_index := -1
	var has_transparency := false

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
					has_transparency = (gce_packed & 0x01) != 0
					transparent_index = int(bytes[pos + 3])
				pos += blk_len
				# Sub-Block-Terminator überspringen
				while pos < bytes.size():
					var sb := int(bytes[pos])
					pos += 1
					if sb == 0:
						break
					pos += sb
			else:
				# Beliebige sonstige Extension überspringen
				while pos < bytes.size():
					var sb := int(bytes[pos])
					pos += 1
					if sb == 0:
						break
					pos += sb
		elif intro == 0x2C: # Image Descriptor
			if pos + 9 > bytes.size():
				return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "GIF-Bildbeschreibung unvollständig."}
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
					return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "GIF lokale Farbtabelle unvollständig."}
				palette = []
				for i in range(lct_size):
					palette.append(Color8(bytes[pos], bytes[pos + 1], bytes[pos + 2], 255))
					pos += 3

			if pos >= bytes.size():
				return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "GIF-LZW-Daten fehlen."}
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

			var indices := _lzw_decode(lzw_data, min_code_size, img_w * img_h)
			var out := Image.create(screen_w, screen_h, false, Image.FORMAT_RGBA8)
			out.fill(Color(0, 0, 0, 0))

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
						out.set_pixel(dst_x, dst_y, Color(0, 0, 0, 0))
					elif cidx >= 0 and cidx < palette.size():
						out.set_pixel(dst_x, dst_y, palette[cidx])

			return {"ok": true, "image": out, "hotspot": Vector2i.ZERO, "error": ""}
		else:
			break

	return {"ok": false, "image": null, "hotspot": Vector2i.ZERO, "error": "Kein gültiges Bild im GIF gefunden."}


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


static func _put_u16(b: PackedByteArray, off: int, val: int) -> void:
	b[off] = val & 0xFF
	b[off + 1] = (val >> 8) & 0xFF


static func _put_u32(b: PackedByteArray, off: int, val: int) -> void:
	b[off] = val & 0xFF
	b[off + 1] = (val >> 8) & 0xFF
	b[off + 2] = (val >> 16) & 0xFF
	b[off + 3] = (val >> 24) & 0xFF
