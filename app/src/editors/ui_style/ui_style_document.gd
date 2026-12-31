class_name UiStyleDocument
extends RefCounted

## Datenlogik für mehrere definierbare Inventar- & Aktionsleisten-Schablonen (Update 1.1).
## Ermöglicht eigene Farben, Umrandungen, Fächeranzahl (6–16 + ◀/▶ Blätterpfeile),
## eigene Button-Beschriftungen (z. B. Gehe/Nimm/Benütze/Rede/Schaue),
## Tooltip-Stil (wie VB6 "Wüste") sowie eigene Mauszeiger (.cur / .png) je Aktion!

const CURSOR_SLOTS := [
	{"id": "default", "label": "Standard-Mauszeiger"},
	{"id": "walk", "label": "Aktion: Gehen"},
	{"id": "look", "label": "Aktion: Schauen (z. B. Schaue.cur)"},
	{"id": "take", "label": "Aktion: Nehmen"},
	{"id": "use", "label": "Aktion: Benutzen"},
	{"id": "open", "label": "Aktion: Öffnen"},
	{"id": "close", "label": "Aktion: Schließen"},
	{"id": "talk", "label": "Aktion: Reden"},
]

const DIALOG_POSITIONS := [
	{"id": "bottom", "label": "Unten, direkt oberhalb des Inventars (Klassisch – Empfohlen)"},
	{"id": "top", "label": "Oben am oberen Szenenrand"},
	{"id": "above_speaker", "label": "Über der sprechenden Figur (Sprechblase, immer im Bild)"},
]

const DIALOG_BOX_STYLES := [
	{"id": "shadow_box", "label": "Halbtransparentes Textfeld (Standard – ohne harten Rahmen)"},
	{"id": "floating_outline", "label": "Freischwebender Text mit Umrandung (Retro-Klassik)"},
	{"id": "modern_accent", "label": "Moderne dunkle Box mit Akzentstrich links"},
	{"id": "framed_bubble", "label": "Eingerahmte Sprechblase (Klassik-Rahmen)"},
]

const CHARACTER_NAME_DISPLAY_MODES := [
	{"id": "hover_tooltip", "label": "Als Tooltip über dem Mauspfeil (Standard)"},
	{"id": "above_head", "label": "Dauerhaft über der Figur anzeigen"},
	{"id": "hidden", "label": "Figuren-Namen ausblenden"},
]


static func create_default_ui_styles() -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"active_style_id": "style_ocker_stein",
		"styles": [
			_make_ocker_stein_style(),
			_make_dunkelblau_metall_style(),
			_make_holz_pergament_style(),
			_make_fantasy_style(),
			_make_horror_style(),
		],
	}


static func ensure_ui_styles(bundle: Dictionary) -> Dictionary:
	if not bundle.has("ui_styles") or typeof(bundle["ui_styles"]) != TYPE_DICTIONARY:
		bundle["ui_styles"] = create_default_ui_styles()
	var container: Dictionary = bundle["ui_styles"]
	if not container.has("styles") or typeof(container["styles"]) != TYPE_ARRAY or (container["styles"] as Array).is_empty():
		container["styles"] = create_default_ui_styles()["styles"]
	if str(container.get("active_style_id", "")).is_empty():
		container["active_style_id"] = str(container["styles"][0]["id"])
	for st in container["styles"]:
		if typeof(st) == TYPE_DICTIONARY:
			ensure_style_defaults(st)
	return container


static func ensure_style_defaults(st: Dictionary) -> Dictionary:
	if not st.has("name"):
		st["name"] = "Eigene Schablone"
	if not st.has("inventory_slot_count"):
		st["inventory_slot_count"] = 10
	if not st.has("inventory_bg_color"):
		st["inventory_bg_color"] = "#1E1610"
	if not st.has("slot_fill_color"):
		st["slot_fill_color"] = "#B5844A"
	if not st.has("slot_border_color"):
		st["slot_border_color"] = "#5E3C19"
	if not st.has("outer_frame_color"):
		st["outer_frame_color"] = "#E5A93B"
	if not st.has("outer_frame_width"):
		st["outer_frame_width"] = 3
	if not st.has("slot_border_width"):
		st["slot_border_width"] = 2
	if not st.has("action_bar_bg_color"):
		st["action_bar_bg_color"] = "#3D2D1E"
	if not st.has("action_button_bg_color"):
		st["action_button_bg_color"] = "#C9A16B"
	if not st.has("action_button_text_color"):
		st["action_button_text_color"] = "#1A1208"
	if not st.has("tooltip_bg_color"):
		st["tooltip_bg_color"] = "#FFF7CC"
	if not st.has("tooltip_text_color"):
		st["tooltip_text_color"] = "#111111"
	if not st.has("tooltip_border_color"):
		st["tooltip_border_color"] = "#222222"
	if not st.has("enable_open_close_verbs"):
		st["enable_open_close_verbs"] = true
	if not st.has("dialog_position_mode"):
		st["dialog_position_mode"] = "bottom"
	if not st.has("dialog_box_style"):
		st["dialog_box_style"] = "shadow_box"
	if not st.has("character_name_display_mode"):
		st["character_name_display_mode"] = "hover_tooltip"
	if not st.has("show_speaker_prefix_above_head"):
		st["show_speaker_prefix_above_head"] = false
	if not st.has("dialog_outline_color"):
		st["dialog_outline_color"] = "#000000"
	if not st.has("dialog_outline_size"):
		st["dialog_outline_size"] = 3
	if not st.has("verb_labels") or typeof(st["verb_labels"]) != TYPE_DICTIONARY:
		st["verb_labels"] = {}
	var vl: Dictionary = st["verb_labels"]
	if not vl.has("walk"): vl["walk"] = "Gehe"
	if not vl.has("take"): vl["take"] = "Nimm"
	if not vl.has("use"): vl["use"] = "Benutzen"
	if not vl.has("open"): vl["open"] = "Öffne"
	if not vl.has("close"): vl["close"] = "Schließe"
	if not vl.has("talk"): vl["talk"] = "Rede"
	if not vl.has("look"): vl["look"] = "Schaue"
	if not st.has("title_font_id"):
		st["title_font_id"] = FontManager.DEFAULT_TITLE_FONT_ID
	if not st.has("dialog_font_id"):
		st["dialog_font_id"] = FontManager.DEFAULT_DIALOG_FONT_ID
	if not st.has("dialog_font_size"):
		st["dialog_font_size"] = 18
	if not st.has("ui_font_id"):
		st["ui_font_id"] = FontManager.DEFAULT_PLAYER_UI_FONT_ID
	if not st.has("ui_font_size"):
		st["ui_font_size"] = 15
	if not st.has("cursors") or typeof(st["cursors"]) != TYPE_DICTIONARY:
		st["cursors"] = {}
	var cur: Dictionary = st["cursors"]
	for k in ["default", "walk", "look", "take", "use", "open", "close", "talk"]:
		if not cur.has(k):
			cur[k] = ""
	return st


static func get_styles(bundle: Dictionary) -> Array:
	return ensure_ui_styles(bundle)["styles"]


static func find_style(bundle: Dictionary, style_id: String) -> Dictionary:
	for st in get_styles(bundle):
		if str(st.get("id", "")) == style_id:
			return st
	return {}


static func get_active_style(bundle: Dictionary) -> Dictionary:
	var container := ensure_ui_styles(bundle)
	var aid := str(container.get("active_style_id", ""))
	var found := find_style(bundle, aid)
	if not found.is_empty():
		return found
	return container["styles"][0]


static func set_active_style(bundle: Dictionary, style_id: String) -> bool:
	if find_style(bundle, style_id).is_empty():
		return false
	ensure_ui_styles(bundle)["active_style_id"] = style_id
	return true


static func create_style(bundle: Dictionary, style_name: String, clone_from_id: String = "") -> Dictionary:
	var list := get_styles(bundle)
	var clean := style_name.strip_edges()
	if clean.is_empty():
		clean = "Schablone %d" % (list.size() + 1)
	var base: Dictionary
	if not clone_from_id.is_empty():
		var src := find_style(bundle, clone_from_id)
		if not src.is_empty():
			base = src.duplicate(true)
	if base.is_empty():
		base = _make_classic_warm_style()
	base["id"] = IdGenerator.generate("style", clean)
	base["name"] = clean
	list.append(base)
	return base


static func delete_style(bundle: Dictionary, style_id: String) -> bool:
	var list := get_styles(bundle)
	if list.size() <= 1:
		return false
	for i in range(list.size()):
		if str(list[i].get("id", "")) == style_id:
			list.remove_at(i)
			var container := ensure_ui_styles(bundle)
			if str(container.get("active_style_id", "")) == style_id:
				container["active_style_id"] = str(list[0]["id"])
			return true
	return false


static func set_cursor_for_action(bundle: Dictionary, style_id: String, action_id: String, relative_cursor_path: String) -> bool:
	var st := find_style(bundle, style_id)
	if st.is_empty():
		return false
	st["cursors"][action_id] = relative_cursor_path.strip_edges()
	return true


static func load_cursor_texture_and_hotspot(project_dir: String, relative_cursor_path: String) -> Dictionary:
	## Lädt einen zugewiesenen Mauszeiger (importierte .cur → PNG + .cursor.json Hotspot, oder direktes PNG).
	if project_dir.is_empty() or relative_cursor_path.strip_edges().is_empty():
		return {"ok": false, "texture": null, "hotspot": Vector2.ZERO}
	var abs_path := project_dir.path_join(relative_cursor_path)
	if not FileAccess.file_exists(abs_path):
		return {"ok": false, "texture": null, "hotspot": Vector2.ZERO}
	var img := Image.new()
	if img.load(abs_path) != OK:
		return {"ok": false, "texture": null, "hotspot": Vector2.ZERO}
	var hotspot := Vector2.ZERO
	var meta_path := abs_path + ".cursor.json"
	if not FileAccess.file_exists(meta_path):
		meta_path = abs_path.get_basename() + ".cursor.json"
	if FileAccess.file_exists(meta_path):
		var meta_res := ProjectRepository._read_json(meta_path)
		if meta_res["ok"] and typeof(meta_res["data"]) == TYPE_DICTIONARY:
			var md: Dictionary = meta_res["data"]
			if md.has("hotspot_x") or md.has("hotspot_y"):
				hotspot = Vector2(float(md.get("hotspot_x", 0)), float(md.get("hotspot_y", 0)))
			else:
				var hs: Array = md.get("hotspot", [0, 0])
				if hs.size() >= 2:
					hotspot = Vector2(float(hs[0]), float(hs[1]))
	return {"ok": true, "texture": ImageTexture.create_from_image(img), "hotspot": hotspot}


static func load_cursor_from_bundle(bundle: Dictionary, relative_cursor_path: String) -> Dictionary:
	var clean := relative_cursor_path.strip_edges()
	if clean.is_empty():
		return {"ok": false, "texture": null, "hotspot": Vector2.ZERO}
	var pkg: Variant = bundle.get("package_reader", null)
	if pkg != null and pkg is GamePackage and (pkg as GamePackage).is_open():
		var tex := GamePackage.load_texture_from_bundle(bundle, clean)
		if tex == null:
			return {"ok": false, "texture": null, "hotspot": Vector2.ZERO}
		var hotspot := Vector2.ZERO
		var meta_res := (pkg as GamePackage).read_json(clean + ".cursor.json")
		if meta_res["ok"] and typeof(meta_res["data"]) == TYPE_DICTIONARY:
			var md: Dictionary = meta_res["data"]
			hotspot = Vector2(float(md.get("hotspot_x", 0)), float(md.get("hotspot_y", 0)))
		return {"ok": true, "texture": tex, "hotspot": hotspot}
	return load_cursor_texture_and_hotspot(str(bundle.get("project_dir", "")), clean)


static func apply_cursor_for_verb(bundle: Dictionary, verb: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var st := get_active_style(bundle)
	var cursors: Dictionary = st.get("cursors", {})
	var rel := str(cursors.get(verb, "")).strip_edges()
	if rel.is_empty():
		rel = str(cursors.get("default", "")).strip_edges()
	if rel.is_empty():
		Input.set_custom_mouse_cursor(null)
		return false
	var loaded := load_cursor_from_bundle(bundle, rel)
	if loaded["ok"]:
		Input.set_custom_mouse_cursor(loaded["texture"], Input.CURSOR_ARROW, loaded["hotspot"])
		return true
	Input.set_custom_mouse_cursor(null)
	return false


static func _make_classic_warm_style() -> Dictionary:
	return _make_ocker_stein_style()


static func _make_ocker_stein_style() -> Dictionary:
	return {
		"id": "style_ocker_stein",
		"name": "Ocker-Stein (90er Klassik · 10 Slots)",
		"inventory_slot_count": 10,
		"inventory_bg_color": "#211912",
		"slot_fill_color": "#B5844A",
		"slot_border_color": "#5E3C19",
		"outer_frame_color": "#E5A93B",
		"outer_frame_width": 3,
		"slot_border_width": 2,
		"action_bar_bg_color": "#453322",
		"action_button_bg_color": "#C9A16B",
		"action_button_text_color": "#1A1208",
		"tooltip_bg_color": "#FFF7CC",
		"tooltip_text_color": "#111111",
		"tooltip_border_color": "#222222",
		"verb_labels": {"walk": "Gehe", "take": "Nimm", "use": "Benutzen", "open": "Öffne", "close": "Schließe", "talk": "Rede", "look": "Schaue"},
		"cursors": {"default": "", "walk": "", "look": "", "take": "", "use": "", "open": "", "close": "", "talk": ""},
	}


static func _make_dunkelblau_metall_style() -> Dictionary:
	return {
		"id": "style_dunkelblau_metall",
		"name": "Dunkelblau-Metall (90er Klassik · 12 Slots)",
		"inventory_slot_count": 12,
		"inventory_bg_color": "#0C1524",
		"slot_fill_color": "#1E324D",
		"slot_border_color": "#54779E",
		"outer_frame_color": "#8EB4DB",
		"outer_frame_width": 3,
		"slot_border_width": 2,
		"action_bar_bg_color": "#132238",
		"action_button_bg_color": "#263F5E",
		"action_button_text_color": "#E6F0FA",
		"tooltip_bg_color": "#102033",
		"tooltip_text_color": "#93C5FD",
		"tooltip_border_color": "#60A5FA",
		"verb_labels": {"walk": "Gehe", "take": "Nimm", "use": "Benutzen", "open": "Öffne", "close": "Schließe", "talk": "Rede", "look": "Schaue"},
		"cursors": {"default": "", "walk": "", "look": "", "take": "", "use": "", "open": "", "close": "", "talk": ""},
	}


static func _make_holz_pergament_style() -> Dictionary:
	return {
		"id": "style_holz_pergament",
		"name": "Holz-Pergament (Abenteuer · 10 Slots)",
		"inventory_slot_count": 10,
		"inventory_bg_color": "#2B1B10",
		"slot_fill_color": "#E0C9A1",
		"slot_border_color": "#734B24",
		"outer_frame_color": "#B37A3C",
		"outer_frame_width": 3,
		"slot_border_width": 2,
		"action_bar_bg_color": "#3E2615",
		"action_button_bg_color": "#EBD7B2",
		"action_button_text_color": "#26160A",
		"tooltip_bg_color": "#F8EED3",
		"tooltip_text_color": "#26160A",
		"tooltip_border_color": "#8C6226",
		"verb_labels": {"walk": "Gehe", "take": "Nimm", "use": "Benutzen", "open": "Öffne", "close": "Schließe", "talk": "Rede", "look": "Schaue"},
		"cursors": {"default": "", "walk": "", "look": "", "take": "", "use": "", "open": "", "close": "", "talk": ""},
	}


static func _make_fantasy_style() -> Dictionary:
	return {
		"id": "style_fantasy",
		"name": "Fantasy (Smaragd & Gold · 12 Slots)",
		"inventory_slot_count": 12,
		"inventory_bg_color": "#10211B",
		"slot_fill_color": "#204638",
		"slot_border_color": "#C9A227",
		"outer_frame_color": "#E5C158",
		"outer_frame_width": 3,
		"slot_border_width": 2,
		"action_bar_bg_color": "#163026",
		"action_button_bg_color": "#285745",
		"action_button_text_color": "#FEF3C7",
		"tooltip_bg_color": "#132920",
		"tooltip_text_color": "#FDE68A",
		"tooltip_border_color": "#D4AF37",
		"verb_labels": {"walk": "Gehe", "take": "Nimm", "use": "Benutzen", "open": "Öffne", "close": "Schließe", "talk": "Rede", "look": "Schaue"},
		"cursors": {"default": "", "walk": "", "look": "", "take": "", "use": "", "open": "", "close": "", "talk": ""},
	}


static func _make_horror_style() -> Dictionary:
	return {
		"id": "style_horror",
		"name": "Horror (Obsidian & Blutrot · 10 Slots)",
		"inventory_slot_count": 10,
		"inventory_bg_color": "#0D090B",
		"slot_fill_color": "#22151B",
		"slot_border_color": "#7F1D1D",
		"outer_frame_color": "#B91C1C",
		"outer_frame_width": 3,
		"slot_border_width": 2,
		"action_bar_bg_color": "#160D11",
		"action_button_bg_color": "#2B1820",
		"action_button_text_color": "#FECACA",
		"tooltip_bg_color": "#1A0D10",
		"tooltip_text_color": "#FCA5A5",
		"tooltip_border_color": "#DC2626",
		"verb_labels": {"walk": "Gehe", "take": "Nimm", "use": "Benutzen", "open": "Öffne", "close": "Schließe", "talk": "Rede", "look": "Schaue"},
		"cursors": {"default": "", "walk": "", "look": "", "take": "", "use": "", "open": "", "close": "", "talk": ""},
	}
