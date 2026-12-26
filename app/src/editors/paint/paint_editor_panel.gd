extends Control

## Deutscher Grafik- & Zeicheneditor (v2.0 Relaise 001):
## - Alle Paint-Werkzeuge (Stift/Freihand, Radierer, Fülleimer, Pipette, Linie, Pfeil, Rechteck,
##   Abgerundetes Rechteck, Ellipse + Shift=Kreis, Perfekter Kreis, Dreieck, Stern, Polygon,
##   Verschieben für Ebenen, Auswahl, Text)
## - Echte Live-Vorschau beim Ziehen jeder Form
## - 36 direkt anklickbare Grundfarben (Links = Umriss/Hauptfarbe, Rechts = Füllfarbe)
## - Mehrere Ebenen + 60 Schritte Undo/Redo (Strg+Z / Strg+Y)
## - Direkter Export als transparentes PNG oder 24-Bit-BMP (1024×768) ins Projekt

signal asset_saved_to_project(relative_path: String)

const QUICK_PALETTE_36 := [
	# Zeile 1: Schwarz, Weiß & Graustufen
	Color("#000000"), Color("#333333"), Color("#666666"), Color("#999999"), Color("#CCCCCC"), Color("#FFFFFF"),
	# Zeile 2: Rot-, Rosa- & Orangetöne
	Color("#7F1D1D"), Color("#DC2626"), Color("#F87171"), Color("#EC4899"), Color("#EA580C"), Color("#FB923C"),
	# Zeile 3: Gelb- & Grüntöne
	Color("#CA8A04"), Color("#FACC15"), Color("#FEF08A"), Color("#14532D"), Color("#16A34A"), Color("#86EFAC"),
	# Zeile 4: Türkis- & Blautöne
	Color("#115E59"), Color("#14B8A6"), Color("#67E8F9"), Color("#1E3A8A"), Color("#2563EB"), Color("#93C5FD"),
	# Zeile 5: Violett- & Brauntöne
	Color("#4C1D95"), Color("#7C3AED"), Color("#C4B5FD"), Color("#451A03"), Color("#854D0E"), Color("#B45309"),
	# Zeile 6: Natur-, Holz- & Hauttöne
	Color("#D97706"), Color("#92400E"), Color("#D4A373"), Color("#F1C27D"), Color("#FFDBAC"), Color("#FDE2D2"),
]

@onready var tool_grid: GridContainer = %ToolGrid
@onready var color_picker: ColorPickerButton = %ColorPicker
@onready var secondary_color_picker: ColorPickerButton = %SecondaryColorPicker
@onready var palette_grid: GridContainer = %PaletteGrid
@onready var shape_style_option: OptionButton = %ShapeStyleOption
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
@onready var save_bmp_btn: Button = %SaveBmpButton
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
	paint_canvas.secondary_color = secondary_color_picker.color
	paint_canvas.document_modified.connect(_on_document_modified)
	paint_canvas.color_picked.connect(_on_color_picked)
	paint_canvas.cursor_moved.connect(func(px: Vector2i) -> void: coord_label.text = "Position: %d × %d px" % [px.x, px.y])
	paint_canvas.zoom_changed.connect(func(z: float) -> void: zoom_label.text = "%d%%" % int(round(z * 100.0)))
	paint_canvas.text_place_requested.connect(_on_text_place_requested)

	color_picker.color_changed.connect(func(c: Color) -> void: paint_canvas.primary_color = c)
	secondary_color_picker.color_changed.connect(func(c: Color) -> void: paint_canvas.secondary_color = c)
	shape_style_option.item_selected.connect(func(idx: int) -> void:
		paint_canvas.shape_style = idx
		paint_canvas.shape_filled = (idx == PaintDocument.SHAPE_FILLED)
	)
	size_slider.value_changed.connect(_on_size_changed)
	filled_check.toggled.connect(func(v: bool) -> void:
		paint_canvas.shape_filled = v
		paint_canvas.shape_style = PaintDocument.SHAPE_FILLED if v else PaintDocument.SHAPE_OUTLINE
		shape_style_option.select(paint_canvas.shape_style)
	)
	undo_btn.pressed.connect(undo_edit)
	redo_btn.pressed.connect(redo_edit)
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
	save_bmp_btn.pressed.connect(_on_save_bmp_pressed)
	import_btn.pressed.connect(func() -> void: import_dialog.popup_centered(Vector2i(780, 520)))
	import_dialog.file_selected.connect(_on_import_file_selected)
	new_canvas_btn.pressed.connect(_on_new_canvas_pressed)
	text_dialog.confirmed.connect(_on_text_confirmed)

	_select_tool(PaintCanvas.Tool.BRUSH)
	_refresh_layer_ui()
	_refresh_undo_buttons()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_Z:
			undo_edit()
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_Y:
			redo_edit()
			get_viewport().set_input_as_handled()


func _build_tool_buttons() -> void:
	var defs := [
		[PaintCanvas.Tool.PENCIL, "Stift"],
		[PaintCanvas.Tool.BRUSH, "Pinsel"],
		[PaintCanvas.Tool.ERASER, "Radierer"],
		[PaintCanvas.Tool.FILL, "Fülleimer"],
		[PaintCanvas.Tool.EYEDROPPER, "Pipette"],
		[PaintCanvas.Tool.MOVE_LAYER, "Verschieben"],
		[PaintCanvas.Tool.LINE, "Linie"],
		[PaintCanvas.Tool.ARROW, "Pfeil"],
		[PaintCanvas.Tool.RECT, "Rechteck"],
		[PaintCanvas.Tool.ROUNDED_RECT, "Abgerundet"],
		[PaintCanvas.Tool.ELLIPSE, "Ellipse"],
		[PaintCanvas.Tool.CIRCLE, "Kreis"],
		[PaintCanvas.Tool.TRIANGLE, "Dreieck"],
		[PaintCanvas.Tool.STAR, "Stern"],
		[PaintCanvas.Tool.POLYGON, "Polygon"],
		[PaintCanvas.Tool.SELECT, "Auswahl"],
		[PaintCanvas.Tool.TEXT, "Text"],
		[PaintCanvas.Tool.PAN, "Ansicht"],
	]
	for d in defs:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = str(d[1])
		var tool_id: int = int(d[0])
		btn.pressed.connect(func() -> void: _select_tool(tool_id))
		tool_grid.add_child(btn)
		_tool_buttons[tool_id] = btn


func _build_palette() -> void:
	for c in QUICK_PALETTE_36:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(36, 26)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.tooltip_text = "Linksklick: Haupt-/Umrissfarbe · Rechtsklick: Füllfarbe"
		var box := StyleBoxFlat.new()
		box.bg_color = c
		box.border_color = Color("#475569")
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		var hover_box := box.duplicate()
		hover_box.border_color = Color("#F59E0B")
		hover_box.set_border_width_all(2)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", hover_box)
		btn.add_theme_stylebox_override("pressed", hover_box)
		var col: Color = c
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_RIGHT:
					secondary_color_picker.color = col
					paint_canvas.secondary_color = col
					_set_info("Füllfarbe gewählt.")
					btn.accept_event()
		)
		btn.pressed.connect(func() -> void:
			color_picker.color = col
			paint_canvas.primary_color = col
		)
		palette_grid.add_child(btn)


func _populate_options() -> void:
	shape_style_option.clear()
	shape_style_option.add_item("Nur Umriss", PaintDocument.SHAPE_OUTLINE)
	shape_style_option.add_item("Gefüllt", PaintDocument.SHAPE_FILLED)
	shape_style_option.add_item("Umriss + Füllung", PaintDocument.SHAPE_OUTLINE_AND_FILL)
	shape_style_option.select(0)

	save_target_option.clear()
	save_target_option.add_item("Raum-Hintergrund (assets/backgrounds)", 0)
	save_target_option.add_item("Objekt / Möbel (assets/objects)", 1)
	save_target_option.add_item("Figur / NPC (assets/characters)", 2)
	save_target_option.add_item("Inventar-Symbol (assets/ui)", 3)

	new_canvas_option.clear()
	new_canvas_option.add_item("1024 × 768 (Klassik-Kulisse)", 0)
	new_canvas_option.add_item("1280 × 720 (HD)", 1)
	new_canvas_option.add_item("1920 × 1080 (Full HD)", 2)
	new_canvas_option.add_item("512 × 512 (Gegenstand / Figur)", 3)
	new_canvas_option.select(0)


func _select_tool(tool_id: int) -> void:
	paint_canvas.cancel_polygon()
	paint_canvas.active_tool = tool_id
	for k in _tool_buttons.keys():
		_tool_buttons[k].button_pressed = (int(k) == tool_id)


func _on_size_changed(v: float) -> void:
	paint_canvas.brush_size = int(v)
	size_label.text = "Strichstärke: %d px" % int(v)


func _on_color_picked(c: Color) -> void:
	color_picker.color = c
	_set_info("Farbe mit Pipette aufgenommen.")


func _on_document_modified() -> void:
	_refresh_undo_buttons()


func undo_edit() -> bool:
	if document.undo():
		paint_canvas.refresh_texture()
		_refresh_layer_ui()
		_refresh_undo_buttons()
		_set_info("Rückgängig ausgeführt.")
		return true
	return false


func redo_edit() -> bool:
	if document.redo():
		paint_canvas.refresh_texture()
		_refresh_layer_ui()
		_refresh_undo_buttons()
		_set_info("Wiederhergestellt.")
		return true
	return false


func _refresh_undo_buttons() -> void:
	undo_btn.disabled = not document.can_undo()
	redo_btn.disabled = not document.can_redo()


func _refresh_layer_ui() -> void:
	_updating_layer_ui = true
	for child in layer_list.get_children():
		layer_list.remove_child(child)
		child.queue_free()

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
	document.add_layer("Ebene %d" % (document.layers.size() + 1))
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
	_set_info("Neue Leinwand angelegt (%d × %d px)." % [s.x, s.y])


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
	_set_info("Bild als neue Ebene geladen (%d × %d px)." % [img.get_width(), img.get_height()])


func _get_selected_save_subfolder() -> String:
	var folders := ["assets/backgrounds", "assets/objects", "assets/characters", "assets/ui"]
	return folders[clampi(save_target_option.selected, 0, folders.size() - 1)]


func _on_save_png_pressed() -> void:
	if not ProjectManager.is_project_open:
		_set_info("Bitte zuerst ein Projekt anlegen oder öffnen.", true)
		return
	var subfolder := _get_selected_save_subfolder()
	var slug := IdGenerator.slugify(filename_input.text if not filename_input.text.strip_edges().is_empty() else "zeichnung")
	var rel_png := subfolder.path_join(slug + ".png")
	var abs_png := ProjectManager.get_project_dir().path_join(rel_png)
	DirAccess.make_dir_recursive_absolute(abs_png.get_base_dir())

	var err := document.export_png(abs_png)
	if err != OK:
		_set_info("PNG konnte nicht gespeichert werden (Fehler %d)." % err, true)
		return
	document.save_layered_file(abs_png + ".pncpaint.json")
	asset_saved_to_project.emit(rel_png)
	_set_info("Als transparentes PNG gespeichert: %s" % rel_png)


func _on_save_bmp_pressed() -> void:
	if not ProjectManager.is_project_open:
		_set_info("Bitte zuerst ein Projekt anlegen oder öffnen.", true)
		return
	var subfolder := _get_selected_save_subfolder()
	var slug := IdGenerator.slugify(filename_input.text if not filename_input.text.strip_edges().is_empty() else "kulisse")
	var rel_bmp := subfolder.path_join(slug + ".bmp")
	var abs_bmp := ProjectManager.get_project_dir().path_join(rel_bmp)
	DirAccess.make_dir_recursive_absolute(abs_bmp.get_base_dir())

	var err := document.export_bmp_24(abs_bmp, true)
	if err != OK:
		_set_info("24-Bit-BMP konnte nicht gespeichert werden (Fehler %d)." % err, true)
		return
	asset_saved_to_project.emit(rel_bmp)
	_set_info("Als 24-Bit-BMP (1024×768) gespeichert: %s" % rel_bmp)


func _set_info(msg: String, is_error: bool = false) -> void:
	info_label.text = msg
	info_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
