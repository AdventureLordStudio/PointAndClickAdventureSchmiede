extends Control

## Hauptsteuerung für das eigenständige Programm „Charakter- & Item-Korrektur 1.0“.
## - Lädt beliebig viele GIF-, PNG- oder BMP-Dateien (einzeln oder ganzer Ordner)
## - Bietet vollautomatische Erkennung UND manuelle Maus-/Pixel-Korrektur
## - Speichert verlustfreie transparente PNGs in einen separaten „Korrigiert“-Ordner

@onready var open_files_btn: Button = %OpenFilesBtn
@onready var open_folder_btn: Button = %OpenFolderBtn
@onready var clear_list_btn: Button = %ClearListBtn
@onready var auto_all_btn: Button = %AutoAllBtn
@onready var save_all_btn: Button = %SaveAllBtn
@onready var open_out_dir_btn: Button = %OpenOutDirBtn

@onready var list_header_label: Label = %ListHeaderLabel
@onready var gif_all_frames_check: CheckBox = %GifAllFramesCheck
@onready var file_list: ItemList = %FileList
@onready var remove_selected_btn: Button = %RemoveSelectedBtn

@onready var view_before_btn: Button = %ViewBeforeBtn
@onready var view_after_btn: Button = %ViewAfterBtn
@onready var tool_crop_btn: Button = %ToolCropBtn
@onready var tool_wand_btn: Button = %ToolWandBtn
@onready var undo_wand_btn: Button = %UndoWandBtn
@onready var anim_preview_btn: Button = %AnimPreviewBtn
@onready var zoom_out_btn: Button = %ZoomOutBtn
@onready var zoom_fit_btn: Button = %ZoomFitBtn
@onready var zoom_in_btn: Button = %ZoomInBtn
@onready var preview_canvas: SpritePreviewCanvas = %PreviewCanvas
@onready var metrics_label: Label = %MetricsLabel

@onready var work_mode_option: OptionButton = %WorkModeOption
@onready var uniform_char_check: CheckBox = %UniformCharCheck
@onready var square_item_check: CheckBox = %SquareItemCheck
@onready var remove_bg_check: CheckBox = %RemoveBgCheck
@onready var bg_tol_spin: SpinBox = %BgTolSpin
@onready var opaque_warn_label: Label = %OpaqueWarnLabel
@onready var alpha_thresh_spin: SpinBox = %AlphaThreshSpin
@onready var pad_side_spin: SpinBox = %PadSideSpin
@onready var pad_top_spin: SpinBox = %PadTopSpin
@onready var pad_bot_spin: SpinBox = %PadBotSpin

@onready var crop_left_spin: SpinBox = %CropLeftSpin
@onready var crop_top_spin: SpinBox = %CropTopSpin
@onready var crop_right_spin: SpinBox = %CropRightSpin
@onready var crop_bot_spin: SpinBox = %CropBotSpin
@onready var reset_auto_one_btn: Button = %ResetAutoOneBtn

@onready var out_dir_edit: LineEdit = %OutDirEdit
@onready var choose_out_dir_btn: Button = %ChooseOutDirBtn
@onready var save_one_btn: Button = %SaveOneBtn
@onready var save_all_side_btn: Button = %SaveAllSideBtn
@onready var status_label: Label = %StatusLabel

@onready var open_files_dialog: FileDialog = %OpenFilesDialog
@onready var open_folder_dialog: FileDialog = %OpenFolderDialog
@onready var choose_out_dir_dialog: FileDialog = %ChooseOutDirDialog
@onready var notice_dialog: AcceptDialog = %NoticeDialog
@onready var anim_timer: Timer = %AnimTimer

var items: Array[Dictionary] = []
var selected_idx: int = -1
var _syncing_ui: bool = false
var _custom_out_dir: bool = false
var _anim_index: int = 0


func _ready() -> void:
	_apply_clean_theme()
	if not DisplayServer.get_name().to_lower().contains("headless"):
		DisplayServer.window_set_title("Charakter- & Item-Korrektur 1.0")
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

	work_mode_option.clear()
	work_mode_option.add_item("Figur / NPC (Füße exakt auf Bodenlinie)", SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN)
	work_mode_option.add_item("Gegenstand / Item (eng zuschneiden)", SpriteProcessor.WorkMode.ITEM_TIGHT_CROP)
	work_mode_option.select(0)

	open_files_dialog.filters = PackedStringArray(["*.gif, *.png, *.bmp, *.webp ; Bilder (GIF, PNG, BMP, WEBP)"])

	# Signale verbinden
	open_files_btn.pressed.connect(func() -> void: open_files_dialog.popup_centered_ratio(0.75))
	open_folder_btn.pressed.connect(func() -> void: open_folder_dialog.popup_centered_ratio(0.75))
	clear_list_btn.pressed.connect(_on_clear_list)
	auto_all_btn.pressed.connect(recompute_all_auto)
	save_all_btn.pressed.connect(_on_save_all_pressed)
	save_all_side_btn.pressed.connect(_on_save_all_pressed)
	save_one_btn.pressed.connect(_on_save_one_pressed)
	open_out_dir_btn.pressed.connect(_on_open_out_dir_pressed)
	choose_out_dir_btn.pressed.connect(func() -> void: choose_out_dir_dialog.popup_centered_ratio(0.7))
	remove_selected_btn.pressed.connect(_on_remove_selected)

	open_files_dialog.files_selected.connect(load_files)
	open_folder_dialog.dir_selected.connect(load_folder)
	choose_out_dir_dialog.dir_selected.connect(_on_out_dir_chosen)
	out_dir_edit.text_changed.connect(func(_t: String) -> void: _custom_out_dir = true)

	file_list.item_selected.connect(_on_file_selected)
	view_before_btn.pressed.connect(func() -> void: _set_view_after(false))
	view_after_btn.pressed.connect(func() -> void: _set_view_after(true))
	tool_crop_btn.pressed.connect(func() -> void: _set_canvas_tool(SpritePreviewCanvas.CanvasTool.CROP_HANDLES))
	tool_wand_btn.pressed.connect(func() -> void: _set_canvas_tool(SpritePreviewCanvas.CanvasTool.MAGIC_WAND))
	undo_wand_btn.pressed.connect(_on_undo_current_image)
	anim_preview_btn.toggled.connect(_on_anim_preview_toggled)
	anim_timer.timeout.connect(_on_anim_tick)
	zoom_out_btn.pressed.connect(func() -> void: preview_canvas.zoom_by(1.0 / 1.25))
	zoom_fit_btn.pressed.connect(func() -> void: preview_canvas.fit_view())
	zoom_in_btn.pressed.connect(func() -> void: preview_canvas.zoom_by(1.25))

	preview_canvas.crop_rect_changed.connect(_on_canvas_crop_changed)
	preview_canvas.magic_wand_clicked.connect(_on_magic_wand_clicked)

	work_mode_option.item_selected.connect(_on_mode_changed)
	uniform_char_check.toggled.connect(func(_b: bool) -> void: _refresh_preview_and_list(false))
	square_item_check.toggled.connect(func(_b: bool) -> void: _refresh_preview_and_list(false))
	remove_bg_check.toggled.connect(func(_b: bool) -> void: _rebuild_all_work_images_and_auto())
	bg_tol_spin.value_changed.connect(func(_v: float) -> void:
		if remove_bg_check.button_pressed:
			_rebuild_all_work_images_and_auto()
	)
	alpha_thresh_spin.value_changed.connect(func(_v: float) -> void: recompute_all_auto())
	pad_side_spin.value_changed.connect(func(_v: float) -> void: _refresh_preview_and_list(false))
	pad_top_spin.value_changed.connect(func(_v: float) -> void: _refresh_preview_and_list(false))
	pad_bot_spin.value_changed.connect(func(_v: float) -> void: _refresh_preview_and_list(false))

	crop_left_spin.value_changed.connect(_on_manual_margin_spin_changed)
	crop_top_spin.value_changed.connect(_on_manual_margin_spin_changed)
	crop_right_spin.value_changed.connect(_on_manual_margin_spin_changed)
	crop_bot_spin.value_changed.connect(_on_manual_margin_spin_changed)
	reset_auto_one_btn.pressed.connect(_on_reset_auto_current)

	_update_buttons_enabled()


func _apply_clean_theme() -> void:
	var th := Theme.new()
	th.default_font_size = 13

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color("#161E2B")
	panel_sb.border_color = Color("#2C394E")
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(6)
	panel_sb.set_content_margin_all(8)
	th.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color("#243146")
	btn_norm.border_color = Color("#3D506E")
	btn_norm.set_border_width_all(1)
	btn_norm.set_corner_radius_all(5)
	btn_norm.content_margin_left = 10
	btn_norm.content_margin_right = 10
	btn_norm.content_margin_top = 5
	btn_norm.content_margin_bottom = 5
	th.set_stylebox("normal", "Button", btn_norm)

	var btn_hov := btn_norm.duplicate()
	btn_hov.bg_color = Color("#314461")
	th.set_stylebox("hover", "Button", btn_hov)

	var btn_prs := btn_norm.duplicate()
	btn_prs.bg_color = Color("#1D4ED8")
	btn_prs.border_color = Color("#60A5FA")
	th.set_stylebox("pressed", "Button", btn_prs)

	th.set_color("font_color", "Label", Color("#E2E8F0"))
	th.set_color("font_color", "Button", Color("#F8FAFC"))
	th.set_color("font_color", "CheckBox", Color("#E2E8F0"))
	theme = th

	# Primäre Speichern-Buttons farblich hervorheben
	var prim := btn_norm.duplicate()
	prim.bg_color = Color("#15803D")
	prim.border_color = Color("#4ADE80")
	var prim_hov := prim.duplicate()
	prim_hov.bg_color = Color("#16A34A")
	for b in [save_all_btn, save_all_side_btn]:
		b.add_theme_stylebox_override("normal", prim)
		b.add_theme_stylebox_override("hover", prim_hov)


func load_folder(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_show_notice("Ordnerfehler", "Der Ordner konnte nicht geöffnet werden:\n" + dir_path)
		return
	var found: Array[String] = []
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if not dir.current_is_dir():
			var ext := fn.get_extension().to_lower()
			if ext in ["gif", "png", "bmp", "webp"]:
				found.append(dir_path.path_join(fn))
		fn = dir.get_next()
	dir.list_dir_end()
	found.sort_custom(func(a: String, b: String) -> bool: return a.get_file().naturalnocasecmp_to(b.get_file()) < 0)
	if found.is_empty():
		_show_notice("Keine Bilder gefunden", "Im gewählten Ordner wurden keine GIF-, PNG- oder BMP-Dateien gefunden.")
		return
	load_files(PackedStringArray(found))


func load_files(paths: PackedStringArray) -> void:
	var sorted_paths: Array[String] = []
	for p in paths:
		sorted_paths.append(str(p))
	sorted_paths.sort_custom(func(a: String, b: String) -> bool: return a.get_file().naturalnocasecmp_to(b.get_file()) < 0)

	var added := 0
	var errors: Array[String] = []
	var extract_all := gif_all_frames_check.button_pressed
	var first_source_dir := ""

	for p in sorted_paths:
		var res := GifLoader.load_image_frames(p, extract_all)
		if not bool(res.get("ok", false)):
			errors.append("%s: %s" % [p.get_file(), str(res.get("error", "Unbekannter Fehler"))])
			continue
		if first_source_dir.is_empty():
			first_source_dir = p.get_base_dir()
		var frames: Array = res.get("frames", [])
		var stem := p.get_file().get_basename()
		for fi in range(frames.size()):
			var orig_img: Image = frames[fi]
			var out_stem := stem if frames.size() == 1 else "%s_%02d" % [stem, fi + 1]
			var work_img := _prepare_work_image(orig_img)
			var rect := SpriteProcessor.detect_content_bounds(work_img, int(alpha_thresh_spin.value))
			items.append({
				"source_path": p,
				"display_name": p.get_file() if frames.size() == 1 else "%s [Bild %d]" % [p.get_file(), fi + 1],
				"output_stem": out_stem,
				"orig_image": orig_img,
				"work_image": work_img,
				"undo_images": [],
				"crop_rect": rect,
				"manual_edited": false,
			})
			added += 1

	if not _custom_out_dir and not first_source_dir.is_empty():
		out_dir_edit.text = first_source_dir.path_join("Korrigiert")

	if selected_idx < 0 and not items.is_empty():
		selected_idx = 0
	_refresh_preview_and_list(true)
	_update_buttons_enabled()

	if added > 0:
		status_label.text = "%d Bild(er) geladen und automatisch vermessen. Prüfe die Vorschau oder klicke direkt auf „Alle korrigieren & speichern“!" % added
	if not errors.is_empty():
		_show_notice("Einige Dateien konnten nicht geladen werden", "\n".join(errors))


func _prepare_work_image(orig_img: Image) -> Image:
	if remove_bg_check.button_pressed:
		return SpriteProcessor.remove_outer_background_floodfill(orig_img, int(bg_tol_spin.value))
	return orig_img.duplicate()


func _rebuild_all_work_images_and_auto() -> void:
	for entry in items:
		entry["work_image"] = _prepare_work_image(entry["orig_image"])
		entry["undo_images"] = []
		entry["crop_rect"] = SpriteProcessor.detect_content_bounds(entry["work_image"], int(alpha_thresh_spin.value))
		entry["manual_edited"] = false
	_refresh_preview_and_list(false)
	status_label.text = "Hintergrund-Filter & automatischer Zuschnitt auf alle %d Bild(er) angewendet." % items.size()


func recompute_all_auto() -> void:
	for entry in items:
		entry["crop_rect"] = SpriteProcessor.detect_content_bounds(entry["work_image"], int(alpha_thresh_spin.value))
		entry["manual_edited"] = false
	_refresh_preview_and_list(false)
	status_label.text = "Automatischer Zuschnitt für alle %d Bild(er) neu berechnet." % items.size()


func _on_reset_auto_current() -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		return
	var entry := items[selected_idx]
	entry["crop_rect"] = SpriteProcessor.detect_content_bounds(entry["work_image"], int(alpha_thresh_spin.value))
	entry["manual_edited"] = false
	_refresh_preview_and_list(false)
	status_label.text = "Automatik für „%s“ wiederhergestellt." % str(entry["display_name"])


func _on_clear_list() -> void:
	anim_preview_btn.button_pressed = false
	items.clear()
	selected_idx = -1
	_refresh_preview_and_list(true)
	_update_buttons_enabled()
	status_label.text = "Liste geleert."


func _on_remove_selected() -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		return
	items.remove_at(selected_idx)
	if items.is_empty():
		selected_idx = -1
	else:
		selected_idx = clampi(selected_idx, 0, items.size() - 1)
	_refresh_preview_and_list(true)
	_update_buttons_enabled()


func _on_file_selected(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	selected_idx = index
	_refresh_preview_and_list(true)


func _on_mode_changed(_idx: int) -> void:
	var mode := _get_work_mode()
	var is_char := (mode == SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN)
	uniform_char_check.visible = is_char
	square_item_check.visible = not is_char
	preview_canvas.show_ground_line = is_char
	_refresh_preview_and_list(false)


func _get_work_mode() -> int:
	return int(work_mode_option.get_selected_id())


func _set_view_after(after: bool) -> void:
	view_before_btn.set_pressed_no_signal(not after)
	view_after_btn.set_pressed_no_signal(after)
	preview_canvas.show_after_result = after
	preview_canvas.fit_view()


func _set_canvas_tool(tool_id: int) -> void:
	tool_crop_btn.set_pressed_no_signal(tool_id == SpritePreviewCanvas.CanvasTool.CROP_HANDLES)
	tool_wand_btn.set_pressed_no_signal(tool_id == SpritePreviewCanvas.CanvasTool.MAGIC_WAND)
	preview_canvas.active_tool = tool_id
	if tool_id == SpritePreviewCanvas.CanvasTool.MAGIC_WAND:
		_set_view_after(false)
		status_label.text = "Zauberstab aktiv: Klicke im Bild auf eine weiße Innenfläche (z. B. zwischen den Beinen), um sie transparent zu machen."
	else:
		status_label.text = "Rahmen-Werkzeug aktiv: Ziehe den grünen Rahmen an den Ecken oder Kanten direkt mit der Maus."
	preview_canvas.queue_redraw()


func _on_canvas_crop_changed(new_rect: Rect2i) -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		return
	items[selected_idx]["crop_rect"] = new_rect
	items[selected_idx]["manual_edited"] = true
	_refresh_preview_and_list(false)


func _on_manual_margin_spin_changed(_val: float) -> void:
	if _syncing_ui or selected_idx < 0 or selected_idx >= items.size():
		return
	var entry := items[selected_idx]
	var img: Image = entry["work_image"]
	var w := img.get_width()
	var h := img.get_height()
	var m_left := clampi(int(crop_left_spin.value), 0, maxi(0, w - 1))
	var m_top := clampi(int(crop_top_spin.value), 0, maxi(0, h - 1))
	var m_right := clampi(int(crop_right_spin.value), 0, maxi(0, w - 1 - m_left))
	var m_bot := clampi(int(crop_bot_spin.value), 0, maxi(0, h - 1 - m_top))
	var rw := maxi(1, w - m_left - m_right)
	var rh := maxi(1, h - m_top - m_bot)
	entry["crop_rect"] = Rect2i(m_left, m_top, rw, rh)
	entry["manual_edited"] = true
	_refresh_preview_and_list(false)


func _on_magic_wand_clicked(pixel_pos: Vector2i) -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		return
	var entry := items[selected_idx]
	var cur_img: Image = entry["work_image"]
	var undo_list: Array = entry["undo_images"]
	undo_list.append(cur_img.duplicate())
	if undo_list.size() > 15:
		undo_list.pop_front()
	entry["work_image"] = SpriteProcessor.magic_wand_transparent_at(cur_img, pixel_pos, int(bg_tol_spin.value))
	if not bool(entry.get("manual_edited", false)):
		entry["crop_rect"] = SpriteProcessor.detect_content_bounds(entry["work_image"], int(alpha_thresh_spin.value))
	_refresh_preview_and_list(false)
	status_label.text = "Zauberstab angewendet bei Pixel (%d, %d). Mit „Rückgängig“ jederzeit widerrufbar." % [pixel_pos.x, pixel_pos.y]


func _on_undo_current_image() -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		return
	var entry := items[selected_idx]
	var undo_list: Array = entry["undo_images"]
	if undo_list.is_empty():
		return
	entry["work_image"] = undo_list.pop_back()
	if not bool(entry.get("manual_edited", false)):
		entry["crop_rect"] = SpriteProcessor.detect_content_bounds(entry["work_image"], int(alpha_thresh_spin.value))
	_refresh_preview_and_list(false)
	status_label.text = "Letzten Zauberstab-Schritt rückgängig gemacht."


func _on_anim_preview_toggled(playing: bool) -> void:
	if playing and items.size() >= 2:
		_set_view_after(true)
		_anim_index = maxi(0, selected_idx)
		anim_preview_btn.text = "⏸ Animation stoppen"
		anim_timer.start()
	else:
		anim_timer.stop()
		anim_preview_btn.set_pressed_no_signal(false)
		anim_preview_btn.text = "▶ Animation testen"


func _on_anim_tick() -> void:
	if items.is_empty():
		anim_timer.stop()
		return
	_anim_index = (_anim_index + 1) % items.size()
	selected_idx = _anim_index
	file_list.select(selected_idx)
	_refresh_preview_only(false)


func _compute_uniform_size_if_enabled() -> Vector2i:
	if _get_work_mode() == SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN and uniform_char_check.button_pressed:
		var u := SpriteProcessor.compute_uniform_character_size(items, int(pad_side_spin.value), int(pad_top_spin.value))
		u.y += int(pad_bot_spin.value)
		return u
	return Vector2i.ZERO


func _build_result_for_entry(entry: Dictionary, uniform_sz: Vector2i) -> Image:
	return SpriteProcessor.build_corrected_image(
		entry["work_image"],
		entry["crop_rect"],
		_get_work_mode(),
		uniform_sz,
		int(pad_side_spin.value),
		int(pad_top_spin.value),
		int(pad_bot_spin.value),
		square_item_check.button_pressed
	)


func _refresh_preview_and_list(reset_fit: bool) -> void:
	var uniform_sz := _compute_uniform_size_if_enabled()
	file_list.clear()
	for i in range(items.size()):
		var e := items[i]
		var orig: Image = e["orig_image"]
		var rect: Rect2i = e["crop_rect"]
		var target_w := maxi(rect.size.x + int(pad_side_spin.value) * 2, uniform_sz.x) if _get_work_mode() == SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN else (rect.size.x + int(pad_side_spin.value) * 2)
		var target_h := maxi(rect.size.y + int(pad_top_spin.value) + int(pad_bot_spin.value), uniform_sz.y) if _get_work_mode() == SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN else (rect.size.y + int(pad_top_spin.value) + int(pad_bot_spin.value))
		if _get_work_mode() == SpriteProcessor.WorkMode.ITEM_TIGHT_CROP and square_item_check.button_pressed:
			var side := maxi(target_w, target_h)
			target_w = side
			target_h = side
		var tag := "✎" if bool(e.get("manual_edited", false)) else "✓"
		file_list.add_item("%s %s  (%d×%d → %d×%d)" % [tag, str(e["display_name"]), orig.get_width(), orig.get_height(), target_w, target_h])

	list_header_label.text = "Geladene Bilder (%d)" % items.size()
	if selected_idx >= 0 and selected_idx < items.size():
		file_list.select(selected_idx)
	_refresh_preview_only(reset_fit)


func _refresh_preview_only(reset_fit: bool) -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		preview_canvas.set_images(null, null, Rect2i(), true)
		opaque_warn_label.visible = false
		metrics_label.text = "Tipp: Öffne ein oder mehrere GIF/PNG-Bilder. Grün = neuer Zuschnitt, Orange = Bodenlinie (Wegpunkt)."
		return

	var entry := items[selected_idx]
	var work_img: Image = entry["work_image"]
	var rect: Rect2i = entry["crop_rect"]
	var uniform_sz := _compute_uniform_size_if_enabled()
	var result_img := _build_result_for_entry(entry, uniform_sz)

	preview_canvas.show_ground_line = (_get_work_mode() == SpriteProcessor.WorkMode.CHARACTER_FOOT_ALIGN)
	preview_canvas.set_images(work_img, result_img, rect, reset_fit)

	var has_alpha := SpriteProcessor.image_has_transparency(work_img)
	opaque_warn_label.visible = (not has_alpha and not remove_bg_check.button_pressed)

	var w := work_img.get_width()
	var h := work_img.get_height()
	var m_l := rect.position.x
	var m_t := rect.position.y
	var m_r := maxi(0, w - (rect.position.x + rect.size.x))
	var m_b := maxi(0, h - (rect.position.y + rect.size.y))

	_syncing_ui = true
	crop_left_spin.max_value = maxi(0, w - 1)
	crop_right_spin.max_value = maxi(0, w - 1)
	crop_top_spin.max_value = maxi(0, h - 1)
	crop_bot_spin.max_value = maxi(0, h - 1)
	crop_left_spin.value = m_l
	crop_top_spin.value = m_t
	crop_right_spin.value = m_r
	crop_bot_spin.value = m_b
	_syncing_ui = false

	undo_wand_btn.disabled = (entry["undo_images"] as Array).is_empty()
	metrics_label.text = "Bild: %s | Original: %d×%d px | Entfernte Ränder: L %d, O %d, R %d, U %d px | Fertig: %d×%d px" % [
		str(entry["display_name"]), w, h, m_l, m_t, m_r, m_b, result_img.get_width(), result_img.get_height()
	]


func _on_out_dir_chosen(dir_path: String) -> void:
	_custom_out_dir = true
	out_dir_edit.text = dir_path
	status_label.text = "Korrektur-Ordner gesetzt: " + dir_path


func _resolve_output_dir() -> String:
	var txt := out_dir_edit.text.strip_edges()
	if not txt.is_empty():
		return txt
	if not items.is_empty():
		var fallback := str(items[0]["source_path"]).get_base_dir().path_join("Korrigiert")
		out_dir_edit.text = fallback
		return fallback
	return OS.get_executable_path().get_base_dir().path_join("Korrigiert")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		anim_timer.stop()
		items.clear()
		get_tree().quit(0)


func _on_save_one_pressed() -> void:
	if selected_idx < 0 or selected_idx >= items.size():
		return
	var out_dir := _resolve_output_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(out_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(out_dir):
		_show_notice("Speicherfehler", "Korrektur-Ordner konnte nicht erstellt werden.")
		return
	var entry := items[selected_idx]
	var uniform_sz := _compute_uniform_size_if_enabled()
	var result_img := _build_result_for_entry(entry, uniform_sz)
	var out_path := out_dir.path_join(str(entry.get("output_stem", "bild")) + ".png")
	if result_img.save_png(out_path) == OK:
		status_label.text = "Gespeichert: %s (%d×%d px)" % [out_path, result_img.get_width(), result_img.get_height()]
	else:
		_show_notice("Speicherfehler", "Bild konnte nicht gespeichert werden:\n" + out_path)


func _on_save_all_pressed() -> void:
	if items.is_empty():
		_show_notice("Keine Bilder", "Bitte öffne zuerst ein oder mehrere GIF- bzw. PNG-Bilder.")
		return
	var out_dir := _resolve_output_dir()
	var res := SpriteProcessor.save_batch_corrected(
		items,
		out_dir,
		_get_work_mode(),
		uniform_char_check.button_pressed,
		int(pad_side_spin.value),
		int(pad_top_spin.value),
		int(pad_bot_spin.value),
		square_item_check.button_pressed
	)
	if bool(res.get("ok", false)):
		var msg := "%d Bild(er) erfolgreich korrigiert und als transparente PNGs gespeichert!\n\nKorrektur-Ordner:\n%s\n\nDeine Originalbilder wurden nicht verändert." % [int(res["saved"]), out_dir]
		status_label.text = "%d Bild(er) im Korrektur-Ordner gespeichert: %s" % [int(res["saved"]), out_dir]
		_show_notice("Korrektur abgeschlossen", msg)
	else:
		_show_notice("Fehler beim Speichern", str(res.get("error", "Unbekannter Fehler.")))


func _on_open_out_dir_pressed() -> void:
	var out_dir := _resolve_output_dir()
	DirAccess.make_dir_recursive_absolute(out_dir)
	OS.shell_open(out_dir)


func _update_buttons_enabled() -> void:
	var has := not items.is_empty()
	clear_list_btn.disabled = not has
	auto_all_btn.disabled = not has
	save_all_btn.disabled = not has
	save_all_side_btn.disabled = not has
	save_one_btn.disabled = not has
	remove_selected_btn.disabled = not has
	reset_auto_one_btn.disabled = not has
	anim_preview_btn.disabled = items.size() < 2


func _show_notice(title_txt: String, body_txt: String) -> void:
	notice_dialog.title = title_txt
	notice_dialog.dialog_text = body_txt
	notice_dialog.popup_centered(Vector2i(520, 220))
