class_name UiStylePreview
extends Control

## Live-Vorschau für die aktuell bearbeitete Inventar- & Aktionsleisten-Schablone.

var style_data: Dictionary = {}


func set_style_data(st: Dictionary) -> void:
	style_data = st
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.14), true)
	if style_data.is_empty():
		return

	var font := ThemeDB.fallback_font
	var pad := 10.0

	# Beispiel-Tooltip (wie "Wüste" im VB6-Screenshot)
	var tt_rect := Rect2(pad + 18, pad, 136, 26)
	draw_rect(tt_rect, Color.html(str(style_data.get("tooltip_bg_color", "#FFF7CC"))), true)
	draw_rect(tt_rect, Color.html(str(style_data.get("tooltip_border_color", "#222222"))), false, 1.5)
	draw_string(font, tt_rect.position + Vector2(10, 18), "Wüste / Gemälde", HORIZONTAL_ALIGNMENT_LEFT, 120, 12, Color.html(str(style_data.get("tooltip_text_color", "#111111"))))

	# Untere Leiste: Links Aktionsbox, Rechts Inventar-Kästchen mit Rahmen + ◀/▶
	var bar_y := pad + 38.0
	var bar_h := maxf(68.0, size.y - bar_y - pad)
	var action_w := minf(240.0, size.x * 0.34)
	var action_rect := Rect2(pad, bar_y, action_w, bar_h)
	draw_rect(action_rect, Color.html(str(style_data.get("action_bar_bg_color", "#DCDCDC"))), true)
	draw_rect(action_rect, Color(0.15, 0.15, 0.15, 0.8), false, 1.5)

	var vlabels: Dictionary = style_data.get("verb_labels", {})
	var show_oc := bool(style_data.get("enable_open_close_verbs", true))
	var verbs: Array[String] = [
		str(vlabels.get("walk", "Gehe")),
		str(vlabels.get("take", "Nimm")),
		str(vlabels.get("use", "Benütze")),
		str(vlabels.get("talk", "Rede")),
		str(vlabels.get("look", "Schaue")),
	]
	if show_oc:
		verbs.append(str(vlabels.get("open", "Öffne")))
		verbs.append(str(vlabels.get("close", "Schließe")))
	var cols := 4 if show_oc else 3
	var btn_bg := Color.html(str(style_data.get("action_button_bg_color", "#EFEFEF")))
	var btn_fg := Color.html(str(style_data.get("action_button_text_color", "#181818")))
	var bw := (action_w - 6.0 * float(cols + 1)) / float(cols)
	var bh := (bar_h - 18.0) / 2.0
	for i in range(verbs.size()):
		var col := i % cols
		var row := int(i / cols)
		var br := Rect2(action_rect.position.x + 6 + col * (bw + 6), action_rect.position.y + 6 + row * (bh + 6), bw, bh)
		draw_rect(br, btn_bg, true)
		draw_rect(br, Color(0.25, 0.25, 0.25, 0.7), false, 1.0)
		draw_string(font, br.position + Vector2(4, bh * 0.65), verbs[i], HORIZONTAL_ALIGNMENT_LEFT, bw - 6, 10, btn_fg)

	# Inventar-Kasten rechts
	var inv_x := action_rect.end.x + 10.0
	var inv_w := maxf(100.0, size.x - inv_x - pad)
	var inv_rect := Rect2(inv_x, bar_y, inv_w, bar_h)
	draw_rect(inv_rect, Color.html(str(style_data.get("inventory_bg_color", "#0A0A0A"))), true)
	var outer_w := clampf(float(style_data.get("outer_frame_width", 3)), 1.0, 8.0)
	var outer_col := Color.html(str(style_data.get("outer_frame_color", "#E5A93B")))
	draw_rect(inv_rect.grow(-outer_w * 0.5), outer_col, false, outer_w)

	var slot_count := clampi(int(style_data.get("inventory_slot_count", 10)), 6, 16)
	var inner_pad := outer_w + 5.0
	var arrow_w := 20.0
	var slots_area_w := maxf(40.0, inv_w - inner_pad * 2.0 - arrow_w * 2.0 - 8.0)
	var gap := 3.0
	var slot_w := maxf(12.0, (slots_area_w - gap * float(slot_count - 1)) / float(slot_count))
	var slot_h := maxf(24.0, bar_h - inner_pad * 2.0)
	var slot_fill := Color.html(str(style_data.get("slot_fill_color", "#A66B4C")))
	var slot_border := Color.html(str(style_data.get("slot_border_color", "#7A1818")))
	var slot_bw := clampf(float(style_data.get("slot_border_width", 2)), 1.0, 6.0)

	# ◀ / ▶ Blätterpfeile
	draw_string(font, Vector2(inv_x + inner_pad + 3, bar_y + bar_h * 0.58), "◀", HORIZONTAL_ALIGNMENT_LEFT, arrow_w, 13, outer_col)
	draw_string(font, Vector2(inv_rect.end.x - inner_pad - arrow_w + 3, bar_y + bar_h * 0.58), "▶", HORIZONTAL_ALIGNMENT_LEFT, arrow_w, 13, outer_col)

	var start_x := inv_x + inner_pad + arrow_w + 4.0
	for s in range(slot_count):
		var sr := Rect2(start_x + float(s) * (slot_w + gap), bar_y + inner_pad, slot_w, slot_h)
		draw_rect(sr, slot_fill, true)
		draw_rect(sr, slot_border, false, slot_bw)
