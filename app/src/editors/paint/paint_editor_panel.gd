extends Control

## Deutscher Grafik- & Zeicheneditor (Stufe 2) – einfach bedienbar mit Ebenen & Transparenz.

signal asset_saved_to_project(relative_path: String)

const QUICK_PALETTE := [
	Color("#000000"), Color("#FFFFFF"), Color("#E11D48"), Color("#F97316"),
	Color("#FACC15"), Color("#22C55E"), Color("#0EA5E9"), Color("#6366F1"),
	Color("#A855F7"), Color("#854D0E"), Color("#94A3B8"), Color("#334155"),
]

@onready var tool_grid: VBoxContainer = %ToolGrid
@onready var color_picker: ColorPickerButton = %ColorPicker
@onready var palette_grid: GridContainer = %PaletteGrid
@onready var size_slider: HSlider = %SizeSlider
@onready var size_label: Label = %SizeLabel
@onready var filled_check: CheckBox = %FilledCheck
@onready var undo_btn: Button = %UndoButton
@onready var redo_btn: Button = %RedoButton
@onready var zoom_label: Label = %ZoomLabel
@onready var coord_label: Label = %CoordLabel
@onready var paint_canvas: PaintCanvas = %PaintCanvas
@onready var layer_list: VBoxContainer = %LayerList
@onready var layer_name_input: LineEdit = %LayerNameInput
@onready var layer_opacity_slider: HSlider = %LayerOpacitySlider
@onready var layer_opacity_label: Label = %LayerOpacityLabel
@onready var add_layer_btn: Button = %AddLayerButton
@onready var del_layer_btn: Button = %DelLayerButton
@onready var up_layer_btn: Button = %UpLayerButton
@onready var down_layer_btn: Button = %DownLayerButton
@onready var save_target_option: OptionButton = %SaveTargetOption
@onready var filename_input: LineEdit = %FilenameInput
@onready var save_png_btn: Button = %SavePngButton
@onready var import_btn: Button = %ImportButton
@onready var new_canvas_option: OptionButton = %NewCanvasOption
@onready var new_canvas_btn: Button = %NewCanvasButton
@onready var del_selection_btn: Button = %DelSelectionButton
@onready var import_dialog: FileDialog = %ImportDialog
@onready var text_dialog: AcceptDialog = %TextDialog
@onready var text_input: LineEdit = %TextInput
@onready var text_scale_spin: SpinBox = %TextScaleSpin
@onready var info_label: Label = %InfoLabel

var document: PaintDocument = PaintDocument.new(1024, 768, true)
var _tool_buttons: Dictionary = {}
var _pending_text_pos: Vector2i = Vector2i.ZERO
var _updating_layer_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_png_btn)
	_build_tool_buttons()
	_build_palette()
	_populate_options()

	paint_canvas.set_document(document)
	paint_canvas.primary_color = color_picker.color
	paint_canvas.document_modified.connect(_on_document_modified)
	paint_canvas.color_picked.connect(_on_color_picked)
	paint_canvas.cursor_moved.connect(func(px: Vector2i) -> void: coord_label.text = "Position: %d × %d px" % [px.x, px.y])
	paint_canvas.zoom_changed.connect(func(z: float) -> void: zoom_label.text = "%d%%" % int(round(z * 100.0)))
	paint_canvas.text_place_requested.connect(_on_text_place_requested)

	color_picker.color_changed.connect(func(c: Color) -> void: paint_canvas.primary_color = c)
	size_slider.value_changed.connect(_on_size_changed)
	filled_check.toggled.connect(func(v: bool) -> void: paint_canvas.shape_filled = v)
	undo_btn.pressed.connect(_on_undo)
	redo_btn.pressed.connect(_on_redo)
	%ZoomInButton.pressed.connect(func() -> void: paint_canvas.set_zoom_level(paint_canvas.zoom * 1.25))
	%ZoomOutButton.pressed.connect(func() -> void: paint_canvas.set_zoom_level(paint_canvas.zoom / 1.25))
	%ZoomFitButton.pressed.connect(func() -> void: paint_canvas.fit_to_view())

	add_layer_btn.pressed.connect(_on_add_layer)
	del_layer_btn.pressed.connect(_on_delete_layer)
	up_layer_btn.pressed.connect(func() -> void: _move_active_layer(1))
	down_layer_btn.pressed.connect(func() -> void: _move_active_layer(-1))
	layer_name_input.text_submitted.connect(_on_layer_renamed)
	layer_opacity_slider.value_changed.connect(_on_layer_opacity_changed)
	del_selection_btn.pressed.connect(_on_delete_selection)

	save_png_btn.pressed.connect(_on_save_png_pressed)
	import_btn.pressed.connect(func() -> void: import_dialog.popup_centered(Vector2i(760, 520)))
	import_dialog.file_selected.connect(_on_import_file_selected)
	new_canvas_btn.pressed.connect(_on_new_canvas_pressed)
	text_dialog.confirmed.connect(_on_text_confirmed)

	_select_tool(PaintCanvas.Tool.BRUSH)
	_refresh_layer_ui()
	_refresh_undo_buttons()


func _build_tool_buttons() -> void:
	var defs := [
		[PaintCanvas.Tool.PENCIL, "Stift (Pixel)"],
		[PaintCanvas.Tool.BRUSH, "Pinsel (Weich)"],
		[PaintCanvas.Tool.ERASER, "Radierer"],
		[PaintCanvas.Tool.FILL, "Füllwerkzeug"],
		[PaintCanvas.Tool.LINE, "Linie"],
		[PaintCanvas.Tool.RECT, "Rechteck"],
		[PaintCanvas.Tool.ELLIPSE, "Ellipse"],
		[PaintCanvas.Tool.SELECT, "Auswahl"],
		[PaintCanvas.Tool.EYEDROPPER, "Pipette"],
		[PaintCanvas.Tool.TEXT, "Text"],
		[PaintCanvas.Tool.PAN, "Ansicht verschieben"],
	]
	for d in defs:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = str(d[1])
		var tool_id: int = int(d[0])
		btn.pressed.connect(func() -> void: _select_tool(tool_id))
		tool_grid.add_child(btn)
		_tool_buttons[tool_id] = btn


func _build_palette() -> void:
	for c in QUICK_PALETTE:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(28, 24)
		var box := StyleBoxFlat.new()
		box.bg_color = c
		box.border_color = Color("#475569")
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.pressed.connect(func() -> void:
			color_picker.color = c
			paint_canvas.primary_color = c
		)
		palette_grid.add_child(btn)


func _populate_options() -> void:
	save_target_option.clear()
	save_target_option.add_item("Objekt / Möbel (assets/objects)", 0)
	save_target_option.add_item("Raum-Hintergrund (assets/backgrounds)", 1)
	save_target_option.add_item("Figur / Einzelbild (assets/characters)", 2)
	save_target_option.add_item("Inventar-Symbol (assets/ui)", 3)

	new_canvas_option.clear()
	new_canvas_option.add_item("1024 × 768 (4:3 Klassik)", 0)
	new_canvas_option.add_item("1280 × 720 (HD)", 1)
	new_canvas_option.add_item("1920 × 1080 (Full HD)", 2)
	new_canvas_option.add_item("512 × 512 (Gegenstand / Figur)", 3)
	new_canvas_option.select(0)


func _select_tool(tool_id: int) -> void:
	paint_canvas.active_tool = tool_id
	for k in _tool_buttons.keys():
		_tool_buttons[k].button_pressed = (int(k) == tool_id)


func _on_size_changed(v: float) -> void:
	paint_canvas.brush_size = int(v)
	size_label.text = "Größe: %d px" % int(v)


func _on_color_picked(c: Color) -> void:
	color_picker.color = c
	_set_info("Farbe aufgenommen.")


func _on_document_modified() -> void:
	_refresh_undo_buttons()


func _on_undo() -> void:
	if document.undo():
		paint_canvas.refresh_texture()
		_refresh_layer_ui()
		_refresh_undo_buttons()
		_set_info("Rückgängig ausgeführt.")


func _on_redo() -> void:
	if document.redo():
		paint_canvas.refresh_texture()
		_refresh_layer_ui()
		_refresh_undo_buttons()
		_set_info("Wiederholt.")


func _refresh_undo_buttons() -> void:
	undo_btn.disabled = not document.can_undo()
	redo_btn.disabled = not document.can_redo()


func _refresh_layer_ui() -> void:
	_updating_layer_ui = true
	for child in layer_list.get_children():
		child.queue_free()

	# Oberste Ebene zuerst anzeigen (wie in Zeichenprogrammen üblich)
	for i in range(document.layers.size() - 1, -1, -1):
		var layer: Dictionary = document.layers[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var vis_check := CheckBox.new()
		vis_check.button_pressed = bool(layer["visible"])
		vis_check.tooltip_text = "Ebene anzeigen / ausblenden"
		var idx_vis := i
		vis_check.toggled.connect(func(v: bool) -> void:
			document.set_layer_visible(idx_vis, v)
			paint_canvas.refresh_texture()
		)
		row.add_child(vis_check)

		var sel_btn := Button.new()
		sel_btn.toggle_mode = true
		sel_btn.button_pressed = (i == document.active_layer_index)
		sel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sel_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sel_btn.text = "%s (%d%%)" % [str(layer["name"]), int(round(float(layer["opacity"]) * 100.0))]
		var idx_sel := i
		sel_btn.pressed.connect(func() -> void:
			document.active_layer_index = idx_sel
			_refresh_layer_ui()
		)
		row.add_child(sel_btn)
		layer_list.add_child(row)

	var active := document.get_active_layer()
	if not active.is_empty():
		layer_name_input.text = str(active["name"])
		var pct := int(round(float(active["opacity"]) * 100.0))
		layer_opacity_slider.value = pct
		layer_opacity_label.text = "Deckkraft: %d%%" % pct
	del_layer_btn.disabled = document.layers.size() <= 1
	_updating_layer_ui = false


func _on_add_layer() -> void:
	document.add_layer("Neue Ebene %d" % (document.layers.size() + 1))
	paint_canvas.refresh_texture()
	_refresh_layer_ui()
	_refresh_undo_buttons()


func _on_delete_layer() -> void:
	if document.remove_layer(document.active_layer_index):
		paint_canvas.refresh_texture()
		_refresh_layer_ui()
		_refresh_undo_buttons()


func _move_active_layer(delta: int) -> void:
	if document.move_layer(document.active_layer_index, delta):
		paint_canvas.refresh_texture()
		_refresh_layer_ui()
		_refresh_undo_buttons()


func _on_layer_renamed(new_name: String) -> void:
	if _updating_layer_ui:
		return
	document.rename_layer(document.active_layer_index, new_name)
	_refresh_layer_ui()


func _on_layer_opacity_changed(val: float) -> void:
	if _updating_layer_ui:
		return
	document.set_layer_opacity(document.active_layer_index, val / 100.0)
	layer_opacity_label.text = "Deckkraft: %d%%" % int(val)
	paint_canvas.refresh_texture()
	_refresh_layer_ui()


func _on_delete_selection() -> void:
	if document.delete_selection():
		paint_canvas.refresh_texture()
		_refresh_undo_buttons()
		_set_info("Ausgewählter Bereich gelöscht.")


func _on_text_place_requested(px: Vector2i) -> void:
	_pending_text_pos = px
	text_input.text = ""
	text_dialog.popup_centered(Vector2i(420, 180))
	text_input.grab_focus()


func _on_text_confirmed() -> void:
	var txt := text_input.text.strip_edges()
	if txt.is_empty():
		return
	document.push_undo_snapshot()
	document.stamp_text(_pending_text_pos, txt, paint_canvas.primary_color, int(text_scale_spin.value))
	paint_canvas.refresh_texture()
	_refresh_undo_buttons()
	_set_info("Text auf Ebene eingefügt.")


func _on_new_canvas_pressed() -> void:
	var sizes := [Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(512, 512)]
	var s: Vector2i = sizes[clampi(new_canvas_option.selected, 0, sizes.size() - 1)]
	document.reset(s.x, s.y, true)
	paint_canvas.set_document(document)
	_refresh_layer_ui()
	_refresh_undo_buttons()
	_set_info("Neue Leinwand angelegt (%d × %d px, 5 Standard-Ebenen)." % [s.x, s.y])


func _on_import_file_selected(file_path: String) -> void:
	var res := ImageAssetLoader.load_image_any(file_path)
	if not res["ok"]:
		_set_info(res["error"], true)
		return
	var img: Image = res["image"]
	document.import_image_as_layer(img, file_path.get_file().get_basename(), false)
	paint_canvas.refresh_texture()
	_refresh_layer_ui()
	_refresh_undo_buttons()
	_set_info("Bild als neue Ebene importiert (%d × %d px)." % [img.get_width(), img.get_height()])


func _on_save_png_pressed() -> void:
	if not ProjectManager.is_project_open:
		_set_info("Bitte zuerst ein Projekt öffnen.", true)
		return
	var folders := ["assets/objects", "assets/backgrounds", "assets/characters", "assets/ui"]
	var subfolder: String = folders[clampi(save_target_option.selected, 0, folders.size() - 1)]
	var slug := IdGenerator.slugify(filename_input.text if not filename_input.text.strip_edges().is_empty() else "zeichnung")
	var rel_png := subfolder.path_join(slug + ".png")
	var abs_png := ProjectManager.get_project_dir().path_join(rel_png)
	DirAccess.make_dir_recursive_absolute(abs_png.get_base_dir())

	var err := document.export_png(abs_png)
	if err != OK:
		_set_info("PNG konnte nicht gespeichert werden (Fehler %d)." % err, true)
		return

	# Zusätzlich mehrschichtige Projektdatei sichern, damit Ebenen später bearbeitbar bleiben
	document.save_layered_file(abs_png + ".pncpaint.json")
	asset_saved_to_project.emit(rel_png)
	_set_info("Als PNG (mit Transparenz & Ebenen-Sicherung) gespeichert: %s" % rel_png)


func _set_info(msg: String, is_error: bool = false) -> void:
	info_label.text = msg
	info_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
