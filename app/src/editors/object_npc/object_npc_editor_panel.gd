extends Control

## Eigenständiger Werkzeug-Editor „ObjektNPCs & Animationen“ (v2.0.8).
## Ermöglicht das Anlegen, Animieren und Verwalten von Tieren (Vögel, Krähen, Hasen, Spinnen),
## Wetter-Objekten (Wolken, Blitz-Animationen, fallende Schneeflocken) und Effekten
## (Meteor mit/ohne Schweif, Funken …) – komplett mit Live-Vorschau, BMP/PNG/GIF-Import
## und Wiederverwendung in Prolog, Zwischensequenzen, Epilog und allen Raum-Kulissen!

var _list: ItemList
var _name_edit: LineEdit
var _category_opt: OptionButton
var _interval_spin: SpinBox
var _scale_spin: SpinBox
var _behavior_opt: OptionButton
var _path_profile_opt: OptionButton
var _speed_spin: SpinBox
var _after_reach_opt: OptionButton
var _frames_list: ItemList
var _preview_canvas: Control
var _play_btn: Button
var _frame_status_lbl: Label
var _info_lbl: Label
var _img_dialog: FileDialog
var _confirm_delete_entry_dlg: ConfirmationDialog
var _confirm_delete_frame_dlg: ConfirmationDialog

var _selected_id: String = ""
var _syncing: bool = false
var _is_playing: bool = true
var _preview_frame_idx: int = 0
var _preview_elapsed: float = 0.0
var _tex_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_from_project()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _is_playing:
		return
	var entry := _get_selected_entry()
	if entry.is_empty():
		return
	var frames: Array = entry.get("frames", [])
	if frames.size() < 2:
		return
	var interval := maxf(0.03, float(entry.get("frame_interval_sec", 0.25)))
	_preview_elapsed += delta
	if _preview_elapsed >= interval:
		while _preview_elapsed >= interval:
			_preview_elapsed -= interval
			_preview_frame_idx = (_preview_frame_idx + 1) % frames.size()
		_update_frame_status_label()
		if _preview_canvas != null:
			_preview_canvas.queue_redraw()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	margin.add_child(root_vbox)

	# Kopfzeile
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "🐦 ObjektNPCs & Animationen (Tiere, Wolken, Blitze, Schnee, Meteor & Effekte)"
	title.add_theme_font_size_override("font_size", 15)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(title)
	root_vbox.add_child(hdr_row)

	# 3 Spalten
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(cols)

	# --- LINKE SPALTE: Liste aller ObjektNPCs ---
	var left_box := VBoxContainer.new()
	left_box.custom_minimum_size = Vector2(240, 0)
	left_box.add_theme_constant_override("separation", 6)
	cols.add_child(left_box)

	var l_hdr := Label.new()
	l_hdr.text = "Angelegte ObjektNPCs:"
	left_box.add_child(l_hdr)

	var l_btns := HBoxContainer.new()
	l_btns.add_theme_constant_override("separation", 4)
	var add_btn := Button.new()
	add_btn.text = "+ Neu"
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AppTheme.style_primary_button(add_btn)
	add_btn.pressed.connect(_on_add_entry)
	var dup_btn := Button.new()
	dup_btn.text = "Kopie"
	dup_btn.pressed.connect(_on_duplicate_entry)
	var del_btn := Button.new()
	del_btn.text = "Löschen"
	del_btn.pressed.connect(_on_request_delete_entry)
	l_btns.add_child(add_btn)
	l_btns.add_child(dup_btn)
	l_btns.add_child(del_btn)
	left_box.add_child(l_btns)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_entry_selected)
	left_box.add_child(_list)

	var l_hint := Label.new()
	l_hint.text = "Hier definierst du Tiere, Wetter & Effekte einmalig – danach lassen sie sich per Klick in Prolog, Epilog, Zwischensequenzen und Kulissen einfügen."
	l_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_hint.add_theme_color_override("font_color", Color("#94A3B8"))
	left_box.add_child(l_hint)

	# --- MITTLERE SPALTE: Live-Vorschau + Animations-Bilder ---
	var mid_box := VBoxContainer.new()
	mid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_box.add_theme_constant_override("separation", 6)
	cols.add_child(mid_box)

	var prev_hdr := HBoxContainer.new()
	prev_hdr.add_theme_constant_override("separation", 8)
	var plbl := Label.new()
	plbl.text = "Live-Animationsvorschau:"
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn = Button.new()
	_play_btn.text = "⏸ Pause"
	_play_btn.pressed.connect(_on_toggle_play)
	_frame_status_lbl = Label.new()
	_frame_status_lbl.text = "Keine Bilder"
	prev_hdr.add_child(plbl)
	prev_hdr.add_child(_play_btn)
	prev_hdr.add_child(_frame_status_lbl)
	mid_box.add_child(prev_hdr)

	_preview_canvas = Control.new()
	_preview_canvas.custom_minimum_size = Vector2(280, 260)
	_preview_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_canvas.clip_contents = true
	_preview_canvas.draw.connect(_draw_preview)
	mid_box.add_child(_preview_canvas)

	var f_hdr := HBoxContainer.new()
	f_hdr.add_theme_constant_override("separation", 4)
	var flbl := Label.new()
	flbl.text = "Einzelbilder der Animation:"
	flbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var add_img_btn := Button.new()
	add_img_btn.text = "+ Bilder laden (BMP/PNG/GIF)"
	AppTheme.style_primary_button(add_img_btn)
	add_img_btn.pressed.connect(func() -> void:
		if _get_selected_entry().is_empty():
			_info_lbl.text = "Bitte zuerst links einen ObjektNPC anlegen oder auswählen."
			return
		_img_dialog.popup_centered(Vector2i(780, 520))
	)
	f_hdr.add_child(flbl)
	f_hdr.add_child(add_img_btn)
	mid_box.add_child(f_hdr)

	_frames_list = ItemList.new()
	_frames_list.custom_minimum_size = Vector2(0, 150)
	_frames_list.item_selected.connect(func(idx: int) -> void:
		_preview_frame_idx = idx
		_update_frame_status_label()
		_preview_canvas.queue_redraw()
	)
	mid_box.add_child(_frames_list)

	var f_btns := HBoxContainer.new()
	f_btns.add_theme_constant_override("separation", 6)
	var up_btn := Button.new()
	up_btn.text = "▲ Nach oben"
	up_btn.pressed.connect(func() -> void: _move_selected_frame(-1))
	var dn_btn := Button.new()
	dn_btn.text = "▼ Nach unten"
	dn_btn.pressed.connect(func() -> void: _move_selected_frame(1))
	var rem_f_btn := Button.new()
	rem_f_btn.text = "Bild entfernen"
	rem_f_btn.pressed.connect(_on_request_delete_frame)
	f_btns.add_child(up_btn)
	f_btns.add_child(dn_btn)
	f_btns.add_child(rem_f_btn)
	mid_box.add_child(f_btns)

	# --- RECHTE SPALTE: Eigenschaften & Standard-Bewegung ---
	var right_scroll := ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(310, 0)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(right_scroll)

	var right_box := VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 6)
	right_scroll.add_child(right_box)

	var r_hdr := Label.new()
	r_hdr.text = "Eigenschaften & Animation"
	r_hdr.add_theme_font_size_override("font_size", 14)
	right_box.add_child(r_hdr)

	var nl := Label.new()
	nl.text = "Name (z. B. Fliegende Krähe, Blitzwolke, Meteor):"
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_edit = LineEdit.new()
	_name_edit.text_changed.connect(func(_t: String) -> void: _apply_changes())
	right_box.add_child(nl)
	right_box.add_child(_name_edit)

	var cl := Label.new()
	cl.text = "Kategorie:"
	_category_opt = OptionButton.new()
	for c in ObjectNpcDocument.CATEGORIES:
		_category_opt.add_item(str(c["label"]))
		_category_opt.set_item_metadata(_category_opt.item_count - 1, str(c["id"]))
	_category_opt.item_selected.connect(func(_i: int) -> void: _apply_changes())
	right_box.add_child(cl)
	right_box.add_child(_category_opt)

	var int_row := HBoxContainer.new()
	var il := Label.new()
	il.text = "Bildwechsel (Sek./Bild):"
	il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_interval_spin = SpinBox.new()
	_interval_spin.min_value = 0.04
	_interval_spin.max_value = 5.0
	_interval_spin.step = 0.04
	_interval_spin.value = 0.20
	_interval_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	int_row.add_child(il)
	int_row.add_child(_interval_spin)
	right_box.add_child(int_row)

	var sc_row := HBoxContainer.new()
	var scl := Label.new()
	scl.text = "Standard-Größe (Skalierung):"
	scl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_spin = SpinBox.new()
	_scale_spin.min_value = 0.1
	_scale_spin.max_value = 4.0
	_scale_spin.step = 0.05
	_scale_spin.value = 1.0
	_scale_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	sc_row.add_child(scl)
	sc_row.add_child(_scale_spin)
	right_box.add_child(sc_row)

	right_box.add_child(HSeparator.new())

	var bl := Label.new()
	bl.text = "Standard-Verhalten:"
	_behavior_opt = OptionButton.new()
	for b in ObjectNpcDocument.BEHAVIORS:
		_behavior_opt.add_item(str(b["label"]))
		_behavior_opt.set_item_metadata(_behavior_opt.item_count - 1, str(b["id"]))
	_behavior_opt.item_selected.connect(func(_i: int) -> void: _apply_changes())
	right_box.add_child(bl)
	right_box.add_child(_behavior_opt)

	var ppl := Label.new()
	ppl.text = "Standard-Wegpunkt-Profil (Flug-/Fallbahn):"
	ppl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_path_profile_opt = OptionButton.new()
	_path_profile_opt.item_selected.connect(func(_i: int) -> void: _apply_changes())
	right_box.add_child(ppl)
	right_box.add_child(_path_profile_opt)

	var sp_row := HBoxContainer.new()
	var spl := Label.new()
	spl.text = "Tempo (Pixel/Sek.):"
	spl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed_spin = SpinBox.new()
	_speed_spin.min_value = 20.0
	_speed_spin.max_value = 1200.0
	_speed_spin.step = 10.0
	_speed_spin.value = 180.0
	_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	sp_row.add_child(spl)
	sp_row.add_child(_speed_spin)
	right_box.add_child(sp_row)

	var al := Label.new()
	al.text = "Verhalten am Ziel:"
	_after_reach_opt = OptionButton.new()
	for a in ObjectNpcDocument.AFTER_REACH_MODES:
		_after_reach_opt.add_item(str(a["label"]))
		_after_reach_opt.set_item_metadata(_after_reach_opt.item_count - 1, str(a["id"]))
	_after_reach_opt.item_selected.connect(func(_i: int) -> void: _apply_changes())
	right_box.add_child(al)
	right_box.add_child(_after_reach_opt)

	_info_lbl = Label.new()
	_info_lbl.text = "Tipp: GIF-Animationen werden beim Laden automatisch in transparente PNG-Einzelbilder zerlegt."
	_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_lbl.add_theme_color_override("font_color", Color("#93C5FD"))
	root_vbox.add_child(_info_lbl)

	# Datei- & Bestätigungsdialoge
	_img_dialog = FileDialog.new()
	_img_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	_img_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_img_dialog.filters = PackedStringArray(["*.png, *.bmp, *.gif ; Bilder & GIF-Animationen"])
	_img_dialog.files_selected.connect(_on_files_selected)
	add_child(_img_dialog)

	_confirm_delete_entry_dlg = ConfirmationDialog.new()
	_confirm_delete_entry_dlg.title = "ObjektNPC löschen?"
	_confirm_delete_entry_dlg.ok_button_text = "Ja, löschen"
	_confirm_delete_entry_dlg.cancel_button_text = "Abbrechen"
	_confirm_delete_entry_dlg.confirmed.connect(_confirm_delete_selected_entry)
	add_child(_confirm_delete_entry_dlg)

	_confirm_delete_frame_dlg = ConfirmationDialog.new()
	_confirm_delete_frame_dlg.title = "Animationsbild entfernen?"
	_confirm_delete_frame_dlg.ok_button_text = "Ja, entfernen"
	_confirm_delete_frame_dlg.cancel_button_text = "Abbrechen"
	_confirm_delete_frame_dlg.confirmed.connect(_confirm_delete_selected_frame)
	add_child(_confirm_delete_frame_dlg)


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_rebuild_path_profile_options()
	var list := ObjectNpcDocument.get_library(ProjectManager.current_bundle)
	_syncing = true
	_list.clear()
	var sel_idx := -1
	for i in range(list.size()):
		var e: Dictionary = list[i]
		var icon := _category_icon(str(e.get("category", "tiere")))
		var fcnt := (e.get("frames", []) as Array).size()
		_list.add_item("%s %s (%d Bilder)" % [icon, str(e.get("name", "ObjektNPC")), fcnt])
		_list.set_item_metadata(i, str(e["id"]))
		if str(e["id"]) == _selected_id:
			sel_idx = i
	if sel_idx < 0 and not list.is_empty():
		sel_idx = 0
		_selected_id = str(list[0]["id"])
	elif list.is_empty():
		_selected_id = ""
	if sel_idx >= 0 and sel_idx < _list.item_count:
		_list.select(sel_idx)
	_syncing = false
	_sync_selected_ui()


func _rebuild_path_profile_options() -> void:
	_path_profile_opt.clear()
	for p in ObjectNpcDocument.get_all_path_profiles():
		_path_profile_opt.add_item(str(p.get("label", p.get("id", ""))))
		_path_profile_opt.set_item_metadata(_path_profile_opt.item_count - 1, str(p.get("id", "straight")))


func _category_icon(cat_id: String) -> String:
	match cat_id:
		"wetter": return "⛈"
		"effekte": return "☄"
		"sonstiges": return "✨"
		_: return "🐦"


func _get_selected_entry() -> Dictionary:
	if not ProjectManager.is_project_open or _selected_id.is_empty():
		return {}
	return ObjectNpcDocument.find_library_entry(ProjectManager.current_bundle, _selected_id)


func _on_entry_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= _list.item_count:
		return
	_selected_id = str(_list.get_item_metadata(idx))
	_preview_frame_idx = 0
	_preview_elapsed = 0.0
	_sync_selected_ui()


func _sync_selected_ui() -> void:
	var e := _get_selected_entry()
	var has := not e.is_empty()
	for c in [_name_edit, _category_opt, _interval_spin, _scale_spin, _behavior_opt, _path_profile_opt, _speed_spin, _after_reach_opt]:
		if c is LineEdit:
			(c as LineEdit).editable = has
		elif c is SpinBox:
			(c as SpinBox).editable = has
		elif "disabled" in c:
			c.set("disabled", not has)
	_frames_list.clear()
	if not has:
		_name_edit.text = ""
		_update_frame_status_label()
		_preview_canvas.queue_redraw()
		return
	_syncing = true
	_name_edit.text = str(e.get("name", "ObjektNPC"))
	_select_meta(_category_opt, str(e.get("category", "tiere")))
	_interval_spin.value = float(e.get("frame_interval_sec", 0.25))
	_scale_spin.value = float(e.get("scale", 1.0))
	_select_meta(_behavior_opt, str(e.get("behavior", "animate_in_place")))
	_select_meta(_path_profile_opt, str(e.get("path_profile", "straight")))
	_speed_spin.value = float(e.get("move_speed", 180.0))
	_select_meta(_after_reach_opt, str(e.get("after_reach", "hide_at_target")))
	var frames: Array = e.get("frames", [])
	for fi in range(frames.size()):
		_frames_list.add_item("%d. %s" % [fi + 1, str(frames[fi]).get_file()])
	if not frames.is_empty():
		_preview_frame_idx = clampi(_preview_frame_idx, 0, frames.size() - 1)
		_frames_list.select(_preview_frame_idx)
	_syncing = false
	_update_frame_status_label()
	_preview_canvas.queue_redraw()


func _select_meta(opt: OptionButton, target: String) -> void:
	if opt.item_count == 0:
		return
	opt.select(0)
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target:
			opt.select(i)
			return


func _apply_changes() -> void:
	if _syncing:
		return
	var e := _get_selected_entry()
	if e.is_empty():
		return
	e["name"] = _name_edit.text.strip_edges() if not _name_edit.text.strip_edges().is_empty() else "ObjektNPC"
	if _category_opt.selected >= 0:
		e["category"] = str(_category_opt.get_item_metadata(_category_opt.selected))
	e["frame_interval_sec"] = float(_interval_spin.value)
	e["scale"] = float(_scale_spin.value)
	if _behavior_opt.selected >= 0:
		e["behavior"] = str(_behavior_opt.get_item_metadata(_behavior_opt.selected))
	if _path_profile_opt.selected >= 0:
		e["path_profile"] = str(_path_profile_opt.get_item_metadata(_path_profile_opt.selected))
	e["move_speed"] = float(_speed_spin.value)
	if _after_reach_opt.selected >= 0:
		e["after_reach"] = str(_after_reach_opt.get_item_metadata(_after_reach_opt.selected))
	ProjectManager.mark_dirty()
	_refresh_list_labels_only()
	_preview_canvas.queue_redraw()


func _refresh_list_labels_only() -> void:
	var list := ObjectNpcDocument.get_library(ProjectManager.current_bundle)
	for i in range(mini(list.size(), _list.item_count)):
		var e: Dictionary = list[i]
		var icon := _category_icon(str(e.get("category", "tiere")))
		_list.set_item_text(i, "%s %s (%d Bilder)" % [icon, str(e.get("name", "ObjektNPC")), (e.get("frames", []) as Array).size()])


func _on_add_entry() -> void:
	if not ProjectManager.is_project_open:
		return
	var created := ObjectNpcDocument.create_library_entry(ProjectManager.current_bundle, "", "tiere")
	_selected_id = str(created["id"])
	_preview_frame_idx = 0
	ProjectManager.mark_dirty()
	refresh_from_project()
	_info_lbl.text = "Neuer ObjektNPC „%s“ angelegt – füge jetzt rechts/mittig Bilder (BMP/PNG/GIF) hinzu!" % str(created["name"])


func _on_duplicate_entry() -> void:
	if _selected_id.is_empty():
		return
	var dup := ObjectNpcDocument.duplicate_library_entry(ProjectManager.current_bundle, _selected_id)
	if not dup.is_empty():
		_selected_id = str(dup["id"])
		ProjectManager.mark_dirty()
		refresh_from_project()


func _on_request_delete_entry() -> void:
	var e := _get_selected_entry()
	if e.is_empty():
		return
	_confirm_delete_entry_dlg.dialog_text = "Sind Sie sicher, dass Sie den ObjektNPC „%s“ aus dem Projekt löschen möchten?" % str(e.get("name", "ObjektNPC"))
	_confirm_delete_entry_dlg.popup_centered()


func _confirm_delete_selected_entry() -> void:
	if _selected_id.is_empty():
		return
	ObjectNpcDocument.delete_library_entry(ProjectManager.current_bundle, _selected_id)
	_selected_id = ""
	ProjectManager.mark_dirty()
	refresh_from_project()
	_info_lbl.text = "ObjektNPC wurde gelöscht."


func _on_files_selected(paths: PackedStringArray) -> void:
	var e := _get_selected_entry()
	if e.is_empty():
		return
	var pdir := ProjectManager.get_project_dir()
	var added := 0
	for p in paths:
		var imp := ObjectNpcDocument.import_media_as_frames(p, pdir)
		if bool(imp.get("ok", false)):
			for rel in imp.get("paths", []):
				(e["frames"] as Array).append(str(rel))
				added += 1
	if added > 0:
		_tex_cache.clear()
		ProjectManager.mark_dirty()
		refresh_from_project()
		_info_lbl.text = "%d Animationsbild(er) geladen – Vorschau läuft live!" % added


func _move_selected_frame(delta: int) -> void:
	var e := _get_selected_entry()
	var sel := _frames_list.get_selected_items()
	if e.is_empty() or sel.is_empty():
		return
	var frames: Array = e["frames"]
	var idx := sel[0]
	var dst := idx + delta
	if dst < 0 or dst >= frames.size():
		return
	var tmp = frames[idx]
	frames[idx] = frames[dst]
	frames[dst] = tmp
	_preview_frame_idx = dst
	ProjectManager.mark_dirty()
	_sync_selected_ui()


func _on_request_delete_frame() -> void:
	var e := _get_selected_entry()
	var sel := _frames_list.get_selected_items()
	if e.is_empty() or sel.is_empty():
		return
	_confirm_delete_frame_dlg.dialog_text = "Sind Sie sicher, dass Sie Bild %d aus dieser Animation entfernen möchten?" % (sel[0] + 1)
	_confirm_delete_frame_dlg.popup_centered()


func _confirm_delete_selected_frame() -> void:
	var e := _get_selected_entry()
	var sel := _frames_list.get_selected_items()
	if e.is_empty() or sel.is_empty():
		return
	var frames: Array = e["frames"]
	var idx := sel[0]
	if idx >= 0 and idx < frames.size():
		frames.remove_at(idx)
		_preview_frame_idx = maxi(0, idx - 1)
		ProjectManager.mark_dirty()
		refresh_from_project()


func _on_toggle_play() -> void:
	_is_playing = not _is_playing
	_play_btn.text = "⏸ Pause" if _is_playing else "▶ Abspielen"


func _update_frame_status_label() -> void:
	var e := _get_selected_entry()
	var frames: Array = e.get("frames", []) if not e.is_empty() else []
	if frames.is_empty():
		_frame_status_lbl.text = "0 Bilder"
	else:
		_frame_status_lbl.text = "Bild %d / %d" % [clampi(_preview_frame_idx, 0, frames.size() - 1) + 1, frames.size()]


func _load_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path]
	var tex := GamePackage.load_texture_from_bundle(ProjectManager.current_bundle, rel_path)
	if tex != null:
		_tex_cache[rel_path] = tex
	return tex


func _draw_preview() -> void:
	var sz := _preview_canvas.size
	_preview_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0D1320"), true)
	# Dezentes Schachbrettmuster für transparente PNGs
	var cell := 18.0
	var cols := int(ceil(sz.x / cell))
	var rows := int(ceil(sz.y / cell))
	for r in range(rows):
		for c in range(cols):
			if (r + c) % 2 == 0:
				_preview_canvas.draw_rect(Rect2(c * cell, r * cell, cell, cell), Color(1, 1, 1, 0.04), true)
	_preview_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("#334155"), false, 1.5)

	var e := _get_selected_entry()
	var font := ThemeDB.fallback_font
	if e.is_empty():
		_preview_canvas.draw_string(font, Vector2(12, sz.y * 0.5), "Links „+ Neu“ klicken, um einen ObjektNPC anzulegen.", HORIZONTAL_ALIGNMENT_CENTER, sz.x - 24, 13, Color("#94A3B8"))
		return
	var frames: Array = e.get("frames", [])
	if frames.is_empty():
		_preview_canvas.draw_string(font, Vector2(12, sz.y * 0.5), "Unten „+ Bilder laden (BMP/PNG/GIF)“ klicken,\num Einzelbilder für die Animation hinzuzufügen.", HORIZONTAL_ALIGNMENT_CENTER, sz.x - 24, 13, Color("#94A3B8"))
		return
	var fidx := clampi(_preview_frame_idx, 0, frames.size() - 1)
	var tex := _load_tex(str(frames[fidx]))
	if tex != null:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var fit := minf((sz.x - 32.0) / maxf(1.0, tw), (sz.y - 32.0) / maxf(1.0, th))
		fit = minf(fit, 3.0)
		var dw := tw * fit
		var dh := th * fit
		_preview_canvas.draw_texture_rect(tex, Rect2((sz.x - dw) * 0.5, (sz.y - dh) * 0.5, dw, dh), false)
