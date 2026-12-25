extends Control

## Deutscher Szenen- & Raumeditor (Stufe 2 + Stufe 3: Laufbereiche, Hindernisse, A*-Testlauf & Figuren).

@onready var room_list_box: VBoxContainer = %RoomListBox
@onready var add_room_btn: Button = %AddRoomButton
@onready var del_room_btn: Button = %DelRoomButton
@onready var object_list_box: VBoxContainer = %ObjectListBox
@onready var load_bg_btn: Button = %LoadBgButton
@onready var add_object_btn: Button = %AddObjectButton
@onready var add_hotspot_btn: Button = %AddHotspotButton
@onready var place_char_option: OptionButton = %PlaceCharOption
@onready var place_char_btn: Button = %PlaceCharButton
@onready var clear_walk_btn: Button = %ClearWalkButton
@onready var clear_obs_btn: Button = %ClearObsButton
@onready var mode_select_btn: Button = %ModeSelectButton
@onready var mode_hotspot_btn: Button = %ModeHotspotButton
@onready var mode_walkable_btn: Button = %ModeWalkableButton
@onready var mode_obstacle_btn: Button = %ModeObstacleButton
@onready var mode_test_walk_btn: Button = %ModeTestWalkButton
@onready var zoom_label: Label = %ZoomLabel
@onready var coord_label: Label = %CoordLabel
@onready var room_viewport: RoomViewport = %RoomViewport
@onready var room_name_input: LineEdit = %RoomNameInput
@onready var logical_size_option: OptionButton = %LogicalSizeOption
@onready var bg_path_label: Label = %BgPathLabel
@onready var dark_room_check: CheckBox = %DarkRoomCheck
@onready var light_spin: SpinBox = %LightSpin
@onready var persist_bg_check: CheckBox = %PersistBgCheck
@onready var bg_variant_id_input: LineEdit = %BgVariantIdInput
@onready var add_bg_variant_btn: Button = %AddBgVariantButton
@onready var bg_variant_list: ItemList = %BgVariantList
@onready var del_bg_variant_btn: Button = %DelBgVariantButton
@onready var obj_props_box: VBoxContainer = %ObjPropsBox
@onready var no_obj_label: Label = %NoObjLabel
@onready var obj_name_input: LineEdit = %ObjNameInput
@onready var obj_tooltip_input: LineEdit = %ObjTooltipInput
@onready var obj_only_variants_input: LineEdit = %ObjOnlyVariantsInput
@onready var obj_persist_state_check: CheckBox = %ObjPersistStateCheck
@onready var add_obj_state_img_btn: Button = %AddObjStateImgButton
@onready var obj_state_imgs_label: Label = %ObjStateImgsLabel
@onready var obj_cat_option: OptionButton = %ObjCatOption
@onready var pos_x_spin: SpinBox = %PosXSpin
@onready var pos_y_spin: SpinBox = %PosYSpin
@onready var scale_x_spin: SpinBox = %ScaleXSpin
@onready var scale_y_spin: SpinBox = %ScaleYSpin
@onready var z_index_spin: SpinBox = %ZIndexSpin
@onready var baseline_y_spin: SpinBox = %BaselineYSpin
@onready var z_front_btn: Button = %ZFrontButton
@onready var z_back_btn: Button = %ZBackButton
@onready var obj_opacity_slider: HSlider = %ObjOpacitySlider
@onready var obj_opacity_label: Label = %ObjOpacityLabel
@onready var obj_visible_check: CheckBox = %ObjVisibleCheck
@onready var obj_hotspot_label: Label = %ObjHotspotLabel
@onready var del_obj_btn: Button = %DelObjButton
@onready var save_room_btn: Button = %SaveRoomButton
@onready var undo_btn: Button = %RoomUndoButton
@onready var redo_btn: Button = %RoomRedoButton
@onready var pop_poly_btn: Button = %PopPolyPointButton
@onready var feedback_label: Label = %FeedbackLabel
@onready var image_file_dialog: FileDialog = %ImageFileDialog
@onready var confirm_delete_dialog: ConfirmationDialog = %ConfirmDeleteDialog

const LOGICAL_SIZE_PRESETS := [
	{"id": "1024x768", "label": "1024 × 768 (4:3 Klassik)", "size": Vector2i(1024, 768)},
	{"id": "1280x720", "label": "1280 × 720 (HD 16:9)", "size": Vector2i(1280, 720)},
	{"id": "1920x1080", "label": "1920 × 1080 (Full HD 16:9)", "size": Vector2i(1920, 1080)},
]
const MAX_UNDO_STEPS := 40

var _active_room_id: String = ""
var _selected_obj_id: String = ""
var _import_intent: String = "background"
var _updating_ui: bool = false
var _available_char_ids: Array[String] = []
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _pending_confirm_action: String = ""


func _ready() -> void:
	AppTheme.style_primary_button(save_room_btn)
	_populate_static_options()

	add_room_btn.pressed.connect(_on_add_room)
	del_room_btn.pressed.connect(_request_delete_room)
	load_bg_btn.pressed.connect(func() -> void: _open_image_picker("background"))
	add_bg_variant_btn.pressed.connect(func() -> void: _open_image_picker("background_variant"))
	del_bg_variant_btn.pressed.connect(_on_delete_bg_variant)
	add_object_btn.pressed.connect(func() -> void: _open_image_picker("object"))
	add_obj_state_img_btn.pressed.connect(func() -> void: _open_image_picker("object_state_image"))
	add_hotspot_btn.pressed.connect(_on_add_hotspot_object)
	place_char_btn.pressed.connect(_on_place_character)
	clear_walk_btn.pressed.connect(_request_clear_walkable)
	clear_obs_btn.pressed.connect(_request_clear_obstacles)
	image_file_dialog.file_selected.connect(_on_image_picked)
	confirm_delete_dialog.confirmed.connect(_on_confirm_delete_accepted)

	undo_btn.pressed.connect(undo_room_edit)
	redo_btn.pressed.connect(redo_room_edit)
	pop_poly_btn.pressed.connect(func() -> void: room_viewport.undo_last_polygon_point())

	mode_select_btn.pressed.connect(func() -> void: _set_edit_mode(RoomViewport.EditMode.SELECT_MOVE))
	mode_hotspot_btn.pressed.connect(func() -> void: _set_edit_mode(RoomViewport.EditMode.DRAW_HOTSPOT))
	mode_walkable_btn.pressed.connect(func() -> void: _set_edit_mode(RoomViewport.EditMode.DRAW_WALKABLE))
	mode_obstacle_btn.pressed.connect(func() -> void: _set_edit_mode(RoomViewport.EditMode.DRAW_OBSTACLE))
	mode_test_walk_btn.pressed.connect(func() -> void: _set_edit_mode(RoomViewport.EditMode.TEST_WALK))
	%ZoomOutButton.pressed.connect(func() -> void: room_viewport.set_zoom_level(room_viewport.zoom / 1.2))
	%ZoomInButton.pressed.connect(func() -> void: room_viewport.set_zoom_level(room_viewport.zoom * 1.2))
	%ZoomFitButton.pressed.connect(func() -> void: room_viewport.fit_to_view())

	room_viewport.object_selected.connect(_on_viewport_object_selected)
	room_viewport.about_to_modify.connect(_push_undo_snapshot)
	room_viewport.room_modified.connect(_on_viewport_room_modified)
	room_viewport.cursor_moved.connect(func(p: Vector2) -> void: coord_label.text = "Raum-Position: %d × %d" % [int(p.x), int(p.y)])
	room_viewport.zoom_changed.connect(func(z: float) -> void: zoom_label.text = "%d%%" % int(round(z * 100.0)))
	room_viewport.navigation_feedback.connect(func(m: String) -> void: _set_feedback(m, false))

	room_name_input.text_changed.connect(_on_room_props_changed)
	logical_size_option.item_selected.connect(_on_logical_size_changed)
	dark_room_check.toggled.connect(func(_v: bool) -> void: _on_room_props_changed(""))
	light_spin.value_changed.connect(func(_v: float) -> void: _on_room_props_changed(""))
	persist_bg_check.toggled.connect(func(_v: bool) -> void: _on_room_props_changed(""))

	obj_name_input.text_changed.connect(func(_t: String) -> void: _apply_object_props())
	obj_tooltip_input.text_changed.connect(func(_t: String) -> void: _apply_object_props())
	obj_only_variants_input.text_changed.connect(func(_t: String) -> void: _apply_object_props())
	obj_persist_state_check.toggled.connect(func(_v: bool) -> void: _apply_object_props())
	obj_cat_option.item_selected.connect(func(_i: int) -> void: _apply_object_props())
	pos_x_spin.value_changed.connect(func(_v: float) -> void: _apply_object_props())
	pos_y_spin.value_changed.connect(func(_v: float) -> void: _apply_object_props())
	scale_x_spin.value_changed.connect(func(_v: float) -> void: _apply_object_props())
	scale_y_spin.value_changed.connect(func(_v: float) -> void: _apply_object_props())
	z_index_spin.value_changed.connect(func(_v: float) -> void: _apply_object_props())
	baseline_y_spin.value_changed.connect(func(_v: float) -> void: _apply_object_props())
	z_front_btn.pressed.connect(func() -> void:
		_push_undo_snapshot()
		z_index_spin.value += 5
		_apply_object_props()
	)
	z_back_btn.pressed.connect(func() -> void:
		_push_undo_snapshot()
		z_index_spin.value -= 5
		_apply_object_props()
	)
	obj_opacity_slider.value_changed.connect(func(v: float) -> void:
		obj_opacity_label.text = "Transparenz / Deckkraft: %d%%" % int(v)
		_apply_object_props()
	)
	obj_visible_check.toggled.connect(func(_v: bool) -> void: _apply_object_props())
	del_obj_btn.pressed.connect(_request_delete_object)
	save_room_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	_set_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	refresh_from_project()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not ProjectManager.is_project_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_Z:
			undo_room_edit()
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_Y:
			redo_room_edit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_BACKSPACE:
			if room_viewport.undo_last_polygon_point():
				get_viewport().set_input_as_handled()


func _push_undo_snapshot() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_undo_stack.append(room.duplicate(true))
	if _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.remove_at(0)
	_redo_stack.clear()
	_update_undo_redo_buttons()


func undo_room_edit() -> bool:
	if _undo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	if not rooms.has(_active_room_id):
		return false
	_redo_stack.append((rooms[_active_room_id] as Dictionary).duplicate(true))
	var prev: Dictionary = _undo_stack.pop_back()
	rooms[_active_room_id] = prev
	ProjectManager.mark_dirty()
	_load_active_room_into_view()
	_update_undo_redo_buttons()
	_set_feedback("↶ Letzte Änderung im Raum rückgängig gemacht.")
	return true


func redo_room_edit() -> bool:
	if _redo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	if not rooms.has(_active_room_id):
		return false
	_undo_stack.append((rooms[_active_room_id] as Dictionary).duplicate(true))
	var nxt: Dictionary = _redo_stack.pop_back()
	rooms[_active_room_id] = nxt
	ProjectManager.mark_dirty()
	_load_active_room_into_view()
	_update_undo_redo_buttons()
	_set_feedback("↷ Änderung im Raum wiederhergestellt.")
	return true


func _update_undo_redo_buttons() -> void:
	if undo_btn != null:
		undo_btn.disabled = _undo_stack.is_empty()
	if redo_btn != null:
		redo_btn.disabled = _redo_stack.is_empty()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	if rooms.is_empty():
		var created := RoomDocument.create_room_in_bundle(ProjectManager.current_bundle, "Startraum")
		_active_room_id = str(created["id"])
	elif not rooms.has(_active_room_id):
		_active_room_id = str(rooms.keys()[0])
	_undo_stack.clear()
	_redo_stack.clear()
	_update_undo_redo_buttons()
	_refresh_character_picker()
	_rebuild_room_list()
	_load_active_room_into_view()


func _populate_static_options() -> void:
	obj_cat_option.clear()
	for entry in RoomDocument.OBJECT_CATEGORIES:
		obj_cat_option.add_item(entry["label"])

	logical_size_option.clear()
	for preset in LOGICAL_SIZE_PRESETS:
		logical_size_option.add_item(str(preset["label"]))


func _refresh_character_picker() -> void:
	place_char_option.clear()
	_available_char_ids.clear()
	var chars := CharacterDocument.get_characters(ProjectManager.current_bundle)
	var test_hero: Dictionary = {}
	for ch in chars:
		place_char_option.add_item(str(ch.get("name", ch.get("id", "Figur"))))
		_available_char_ids.append(str(ch["id"]))
		if test_hero.is_empty() or bool(ch.get("is_playable", false)):
			test_hero = ch
	room_viewport.set_test_character(test_hero)


func _set_edit_mode(mode: int) -> void:
	room_viewport.cancel_active_polygon()
	room_viewport.edit_mode = mode
	mode_select_btn.button_pressed = (mode == RoomViewport.EditMode.SELECT_MOVE)
	mode_hotspot_btn.button_pressed = (mode == RoomViewport.EditMode.DRAW_HOTSPOT)
	mode_walkable_btn.button_pressed = (mode == RoomViewport.EditMode.DRAW_WALKABLE)
	mode_obstacle_btn.button_pressed = (mode == RoomViewport.EditMode.DRAW_OBSTACLE)
	mode_test_walk_btn.button_pressed = (mode == RoomViewport.EditMode.TEST_WALK)
	match mode:
		RoomViewport.EditMode.DRAW_WALKABLE:
			_set_feedback("Laufbereich (Grün): Klicke Punkte mit der linken Maustaste, Rechtsklick schließt die Fläche.")
		RoomViewport.EditMode.DRAW_OBSTACLE:
			_set_feedback("Hindernis (Rot): Klicke Sperrfläche um Möbel/Wände, Rechtsklick schließt das Polygon.")
		RoomViewport.EditMode.TEST_WALK:
			_set_feedback("Wegfindung testen: Klicke irgendwo in den Raum – die Figur läuft per A* um Hindernisse herum.")


func _get_active_room() -> Dictionary:
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	return rooms.get(_active_room_id, {})


func _rebuild_room_list() -> void:
	for c in room_list_box.get_children():
		c.queue_free()
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	for rid in rooms.keys():
		var room: Dictionary = rooms[rid]
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(rid) == _active_room_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = str(room.get("name", rid))
		var target_rid := str(rid)
		btn.pressed.connect(func() -> void:
			_active_room_id = target_rid
			_selected_obj_id = ""
			_rebuild_room_list()
			_load_active_room_into_view()
		)
		room_list_box.add_child(btn)
	del_room_btn.disabled = rooms.size() <= 1


func _load_active_room_into_view() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	var cfg := ProjectManager.get_config()
	var aspect := str(cfg.get("display", {}).get("aspect_mode", "keep_with_bars"))
	var ls := RoomDocument.get_logical_size(room)

	room_viewport.load_room(room, ProjectManager.get_project_dir(), ls, aspect)
	room_viewport.selected_object_id = _selected_obj_id

	_updating_ui = true
	room_name_input.text = str(room.get("name", ""))
	var ls_id := "%dx%d" % [int(ls.x), int(ls.y)]
	for i in range(LOGICAL_SIZE_PRESETS.size()):
		if str(LOGICAL_SIZE_PRESETS[i]["id"]) == ls_id:
			logical_size_option.select(i)
			break
	var bg := str(room.get("background_image", ""))
	bg_path_label.text = "Hintergrund: %s" % (bg if not bg.is_empty() else "(noch kein Bild geladen)")
	dark_room_check.button_pressed = bool(room.get("is_dark", false))
	light_spin.value = float(room.get("required_light_level", 0))
	persist_bg_check.button_pressed = RoomDocument.get_persist_background_state(room)
	_rebuild_bg_variant_list(room)
	_updating_ui = false

	_rebuild_object_list()
	_refresh_selected_object_ui()


func _rebuild_bg_variant_list(room: Dictionary) -> void:
	bg_variant_list.clear()
	for v in RoomDocument.get_background_variants(room):
		var idx := bg_variant_list.item_count
		bg_variant_list.add_item("%s → %s" % [str(v.get("id", "")), str(v.get("image", "")).get_file()])
		bg_variant_list.set_item_metadata(idx, str(v.get("id", "")))


func _on_delete_bg_variant() -> void:
	var sel := bg_variant_list.get_selected_items()
	var room := _get_active_room()
	if sel.is_empty() or room.is_empty():
		return
	var vid := str(bg_variant_list.get_item_metadata(sel[0]))
	if RoomDocument.remove_background_variant(room, vid):
		ProjectManager.mark_dirty()
		_rebuild_bg_variant_list(room)
		_set_feedback("Hintergrund-Variante „%s“ entfernt." % vid)


func _rebuild_object_list() -> void:
	for c in object_list_box.get_children():
		c.queue_free()
	var room := _get_active_room()
	if room.is_empty():
		return
	var sorted := RoomDocument.get_objects_sorted(room)
	for i in range(sorted.size() - 1, -1, -1):
		var obj: Dictionary = sorted[i]
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(obj["id"]) == _selected_obj_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s (Z=%d, %d%%)" % [
			str(obj.get("name", "Objekt")),
			int(obj.get("z_index", 0)),
			int(round(float(obj.get("opacity", 1.0)) * 100.0)),
		]
		var oid := str(obj["id"])
		btn.pressed.connect(func() -> void:
			_selected_obj_id = oid
			room_viewport.selected_object_id = oid
			room_viewport.queue_redraw()
			_rebuild_object_list()
			_refresh_selected_object_ui()
		)
		object_list_box.add_child(btn)


func _refresh_selected_object_ui() -> void:
	var room := _get_active_room()
	var obj := RoomDocument.find_object(room, _selected_obj_id)
	var has_obj := not obj.is_empty()
	obj_props_box.visible = has_obj
	no_obj_label.visible = not has_obj
	if not has_obj:
		return

	_updating_ui = true
	obj_name_input.text = str(obj.get("name", ""))
	var cat := str(obj.get("category", "furniture"))
	for i in range(RoomDocument.OBJECT_CATEGORIES.size()):
		if str(RoomDocument.OBJECT_CATEGORIES[i]["id"]) == cat:
			obj_cat_option.select(i)
			break
	var pos := RoomDocument.get_object_position(obj)
	var sc := RoomDocument.get_object_scale(obj)
	pos_x_spin.value = pos.x
	pos_y_spin.value = pos.y
	scale_x_spin.value = sc.x
	scale_y_spin.value = sc.y
	z_index_spin.value = float(obj.get("z_index", 10))
	baseline_y_spin.value = float(obj.get("baseline_y", 0.0))
	var pct := int(round(float(obj.get("opacity", 1.0)) * 100.0))
	obj_opacity_slider.value = pct
	obj_opacity_label.text = "Transparenz / Deckkraft: %d%%" % pct
	obj_visible_check.button_pressed = bool(obj.get("visible_by_default", true))
	obj_tooltip_input.text = str(obj.get("tooltip_text", obj.get("name", "")))
	var only_vars: Array = obj.get("only_in_variants", [])
	obj_only_variants_input.text = ", ".join(only_vars)
	obj_persist_state_check.button_pressed = bool(obj.get("persist_state", true))
	var state_imgs: Array = obj.get("state_images", [])
	obj_state_imgs_label.text = "Zustandsbilder: %d (%s)" % [
		state_imgs.size(),
		", ".join(state_imgs.map(func(s: Variant) -> String: return str(s).get_file())) if not state_imgs.is_empty() else "Standardbild"
	]
	var hr: Array = obj.get("hotspot_rect", [])
	obj_hotspot_label.text = (
		"Interaktionsfläche: %d × %d px" % [int(hr[2]), int(hr[3])]
		if hr.size() == 4
		else "Interaktionsfläche: Automatisch über Bildgröße"
	)
	_updating_ui = false


func _on_add_room() -> void:
	if not ProjectManager.is_project_open:
		return
	var created := RoomDocument.create_room_in_bundle(ProjectManager.current_bundle, "")
	_active_room_id = str(created["id"])
	_selected_obj_id = ""
	ProjectManager.mark_dirty()
	_rebuild_room_list()
	_load_active_room_into_view()
	_set_feedback("Neuer Raum „%s“ angelegt." % created["name"])


func _request_delete_room() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	var rname := str(room.get("name", _active_room_id))
	_pending_confirm_action = "delete_room"
	confirm_delete_dialog.title = "Raum wirklich löschen?"
	confirm_delete_dialog.dialog_text = "Möchtest du den Raum „%s“ wirklich dauerhaft aus dem Projekt löschen?\n(Alle Objekte und Laufbereiche in diesem Raum werden entfernt.)" % rname
	confirm_delete_dialog.popup_centered()


func _request_clear_walkable() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_pending_confirm_action = "clear_walkable"
	confirm_delete_dialog.title = "Laufbereiche leeren?"
	confirm_delete_dialog.dialog_text = "Alle begehbaren Laufbereiche (Grün) in diesem Raum entfernen?\n(Kann mit Strg+Z / Rückgängig wiederhergestellt werden.)"
	confirm_delete_dialog.popup_centered()


func _request_clear_obstacles() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_pending_confirm_action = "clear_obstacles"
	confirm_delete_dialog.title = "Hindernisse leeren?"
	confirm_delete_dialog.dialog_text = "Alle Hindernis-Sperrflächen (Rot) in diesem Raum entfernen?\n(Kann mit Strg+Z / Rückgängig wiederhergestellt werden.)"
	confirm_delete_dialog.popup_centered()


func _request_delete_object() -> void:
	var room := _get_active_room()
	var obj := RoomDocument.find_object(room, _selected_obj_id)
	if obj.is_empty():
		return
	_pending_confirm_action = "delete_object"
	confirm_delete_dialog.title = "Objekt entfernen?"
	confirm_delete_dialog.dialog_text = "Möchtest du „%s“ wirklich aus diesem Raum entfernen?\n(Kann mit Strg+Z / Rückgängig wiederhergestellt werden.)" % str(obj.get("name", _selected_obj_id))
	confirm_delete_dialog.popup_centered()


func _on_confirm_delete_accepted() -> void:
	var act := _pending_confirm_action
	_pending_confirm_action = ""
	match act:
		"delete_room":
			_on_delete_room()
		"clear_walkable":
			_on_clear_walkable()
		"clear_obstacles":
			_on_clear_obstacles()
		"delete_object":
			_on_delete_object()


func _on_delete_room() -> void:
	if RoomDocument.delete_room_from_bundle(ProjectManager.current_bundle, _active_room_id):
		_active_room_id = ""
		_selected_obj_id = ""
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Raum entfernt.")


func _on_place_character() -> void:
	var room := _get_active_room()
	if room.is_empty() or _available_char_ids.is_empty():
		return
	_push_undo_snapshot()
	var idx := clampi(place_char_option.selected, 0, _available_char_ids.size() - 1)
	var cid := _available_char_ids[idx]
	var ls := RoomDocument.get_logical_size(room)
	RoomDocument.place_character_in_room(room, cid, Vector2(ls.x * 0.5, ls.y * 0.72), "front")
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()
	_set_feedback("Figur im Raum platziert.")


func _on_clear_walkable() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_push_undo_snapshot()
	RoomDocument.clear_walkable_polygons(room)
	room_viewport.rebuild_navigation()
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()
	_set_feedback("Laufbereiche zurückgesetzt (gesamter Raum begehbar – Strg+Z stellt sie wieder her).")


func _on_clear_obstacles() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_push_undo_snapshot()
	RoomDocument.clear_obstacle_polygons(room)
	room_viewport.rebuild_navigation()
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()
	_set_feedback("Alle Hindernisse in diesem Raum entfernt (Strg+Z stellt sie wieder her).")


func _open_image_picker(intent: String) -> void:
	_import_intent = intent
	var is_bg := (intent == "background" or intent == "background_variant")
	image_file_dialog.title = "Hintergrundbild wählen (BMP/PNG)" if is_bg else "Objekt-Bild wählen (BMP/PNG/CUR)"
	var default_dir := ProjectManager.get_project_dir().path_join("assets/backgrounds" if is_bg else "assets/objects")
	if DirAccess.dir_exists_absolute(default_dir):
		image_file_dialog.current_dir = default_dir
	image_file_dialog.popup_centered(Vector2i(780, 540))


func _on_image_picked(file_path: String) -> void:
	if not ProjectManager.is_project_open:
		return
	var room := _get_active_room()
	if room.is_empty():
		return

	var project_dir := ProjectManager.get_project_dir()
	var is_bg := (_import_intent == "background" or _import_intent == "background_variant")
	var rel_path := ""
	if file_path.begins_with(project_dir):
		rel_path = file_path.substr(project_dir.length()).trim_prefix("/")
	else:
		var target_sub := "assets/backgrounds" if is_bg else "assets/objects"
		var imp := ImageAssetLoader.import_into_project(file_path, project_dir, target_sub)
		if not imp["ok"]:
			_set_feedback(imp["error"], true)
			return
		rel_path = str(imp["relative_path"])

	_push_undo_snapshot()
	if _import_intent == "background":
		RoomDocument.set_background(room, rel_path)
		ProjectManager.mark_dirty()
		room_viewport.invalidate_textures()
		_load_active_room_into_view()
		_set_feedback("Hintergrundbild geladen: %s" % rel_path)
	elif _import_intent == "background_variant":
		var vid := bg_variant_id_input.text.strip_edges()
		if vid.is_empty():
			vid = file_path.get_file().get_basename()
		RoomDocument.add_background_variant(room, vid, vid, rel_path)
		bg_variant_id_input.text = ""
		ProjectManager.mark_dirty()
		_rebuild_bg_variant_list(room)
		_set_feedback("Hintergrund-Variante „%s“ hinzugefügt (%s)." % [vid, rel_path.get_file()])
	elif _import_intent == "object_state_image":
		var obj := RoomDocument.find_object(room, _selected_obj_id)
		if not obj.is_empty():
			var imgs: Array = obj.get("state_images", [])
			if imgs.is_empty() and not str(obj.get("image", "")).is_empty():
				imgs.append(str(obj["image"]))
			imgs.append(rel_path)
			RoomDocument.set_object_state_images(room, _selected_obj_id, imgs)
			ProjectManager.mark_dirty()
			_refresh_selected_object_ui()
			_set_feedback("Zustandsbild #%d hinzugefügt (%s)." % [imgs.size() - 1, rel_path.get_file()])
	else:
		var obj := RoomDocument.add_object(room, file_path.get_file().get_basename(), rel_path, Vector2(360, 260))
		_selected_obj_id = str(obj["id"])
		room_viewport.selected_object_id = _selected_obj_id
		ProjectManager.mark_dirty()
		room_viewport.invalidate_textures()
		_rebuild_object_list()
		_refresh_selected_object_ui()
		_set_feedback("Objekt „%s“ im Raum platziert." % obj["name"])


func _on_add_hotspot_object() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_push_undo_snapshot()
	var obj := RoomDocument.add_object(room, "Interaktionsfläche", "", Vector2(400, 320), "hotspot", 30, 1.0, Vector2(180, 120))
	_selected_obj_id = str(obj["id"])
	room_viewport.selected_object_id = _selected_obj_id
	ProjectManager.mark_dirty()
	_rebuild_object_list()
	_refresh_selected_object_ui()
	room_viewport.queue_redraw()
	_set_feedback("Interaktionsfläche hinzugefügt.")


func _on_room_props_changed(_unused: String) -> void:
	if _updating_ui:
		return
	var room := _get_active_room()
	if room.is_empty():
		return
	room["name"] = room_name_input.text.strip_edges() if not room_name_input.text.strip_edges().is_empty() else room["name"]
	room["is_dark"] = dark_room_check.button_pressed
	room["required_light_level"] = int(light_spin.value)
	RoomDocument.set_persist_background_state(room, persist_bg_check.button_pressed)
	ProjectManager.mark_dirty()
	_rebuild_room_list()


func _on_logical_size_changed(index: int) -> void:
	if _updating_ui:
		return
	var room := _get_active_room()
	if room.is_empty() or index < 0 or index >= LOGICAL_SIZE_PRESETS.size():
		return
	_push_undo_snapshot()
	RoomDocument.set_logical_size(room, LOGICAL_SIZE_PRESETS[index]["size"])
	ProjectManager.mark_dirty()
	_load_active_room_into_view()
	_set_feedback("Logische Raumgröße auf %s umgestellt." % LOGICAL_SIZE_PRESETS[index]["label"])


func _apply_object_props() -> void:
	if _updating_ui or _selected_obj_id.is_empty():
		return
	var room := _get_active_room()
	var obj := RoomDocument.find_object(room, _selected_obj_id)
	if obj.is_empty():
		return
	obj["name"] = obj_name_input.text.strip_edges() if not obj_name_input.text.strip_edges().is_empty() else obj["name"]
	obj["category"] = str(RoomDocument.OBJECT_CATEGORIES[clampi(obj_cat_option.selected, 0, RoomDocument.OBJECT_CATEGORIES.size() - 1)]["id"])
	RoomDocument.move_object(room, _selected_obj_id, Vector2(pos_x_spin.value, pos_y_spin.value))
	RoomDocument.scale_object(room, _selected_obj_id, Vector2(scale_x_spin.value, scale_y_spin.value))
	RoomDocument.set_object_z_index(room, _selected_obj_id, int(z_index_spin.value))
	RoomDocument.set_object_baseline_y(room, _selected_obj_id, baseline_y_spin.value)
	RoomDocument.set_object_opacity(room, _selected_obj_id, obj_opacity_slider.value / 100.0)
	obj["visible_by_default"] = obj_visible_check.button_pressed
	RoomDocument.set_object_tooltip(room, _selected_obj_id, obj_tooltip_input.text)
	var vars_arr: Array = []
	for part in obj_only_variants_input.text.split(","):
		var s := part.strip_edges()
		if not s.is_empty():
			vars_arr.append(s)
	RoomDocument.set_object_only_in_variants(room, _selected_obj_id, vars_arr)
	RoomDocument.set_object_persist_state(room, _selected_obj_id, obj_persist_state_check.button_pressed)
	ProjectManager.mark_dirty()
	_rebuild_object_list()
	room_viewport.queue_redraw()


func _on_delete_object() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_push_undo_snapshot()
	if RoomDocument.remove_object(room, _selected_obj_id):
		_selected_obj_id = ""
		room_viewport.selected_object_id = ""
		ProjectManager.mark_dirty()
		_rebuild_object_list()
		_refresh_selected_object_ui()
		room_viewport.queue_redraw()
		_set_feedback("Objekt aus dem Raum entfernt (Strg+Z stellt es wieder her).")


func _on_viewport_object_selected(obj_id: String) -> void:
	_selected_obj_id = obj_id
	_rebuild_object_list()
	_refresh_selected_object_ui()


func _on_viewport_room_modified() -> void:
	ProjectManager.mark_dirty()
	_rebuild_object_list()
	_refresh_selected_object_ui()


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
