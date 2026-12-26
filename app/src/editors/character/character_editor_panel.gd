extends Control

## Deutscher Figuren- & Animationseditor (Stufe 3).

@onready var char_list_box: VBoxContainer = %CharListBox
@onready var add_char_btn: Button = %AddCharButton
@onready var del_char_btn: Button = %DelCharButton
@onready var anim_list_box: VBoxContainer = %AnimListBox
@onready var custom_anim_input: LineEdit = %CustomAnimInput
@onready var add_anim_btn: Button = %AddAnimButton
@onready var preview: CharacterPreview = %CharacterPreview
@onready var play_pause_btn: Button = %PlayPauseButton
@onready var prev_frame_btn: Button = %PrevFrameButton
@onready var next_frame_btn: Button = %NextFrameButton
@onready var frame_status_label: Label = %FrameStatusLabel
@onready var fps_spin: SpinBox = %FpsSpin
@onready var duration_ms_spin: SpinBox = %DurationMsSpin
@onready var loop_check: CheckBox = %LoopCheck
@onready var import_frames_btn: Button = %ImportFramesButton
@onready var frame_list_box: HBoxContainer = %FrameListBox
@onready var char_name_input: LineEdit = %CharNameInput
@onready var playable_check: CheckBox = %PlayableCheck
@onready var text_color_picker: ColorPickerButton = %TextColorPicker
@onready var char_dialog_font_option: OptionButton = %CharDialogFontOption
@onready var char_dialog_font_size_spin: SpinBox = %CharDialogFontSizeSpin
@onready var char_outline_color_picker: ColorPickerButton = %CharOutlineColorPicker
@onready var char_outline_size_spin: SpinBox = %CharOutlineSizeSpin
@onready var voice_profile_option: OptionButton = %VoiceProfileOption
@onready var default_facing_option: OptionButton = %DefaultFacingOption
@onready var walk_speed_spin: SpinBox = %WalkSpeedSpin
@onready var char_scale_spin: SpinBox = %CharScaleSpin
@onready var save_char_btn: Button = %SaveCharButton
@onready var feedback_label: Label = %FeedbackLabel
@onready var frame_file_dialog: FileDialog = %FrameFileDialog

var _selected_char_id: String = ""
var _selected_anim_id: String = "walk_front"
var _voice_profiles: Array[Dictionary] = []
var _updating_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_char_btn)
	_populate_static_dropdowns()

	add_char_btn.pressed.connect(_on_add_character)
	del_char_btn.pressed.connect(_on_delete_character)
	add_anim_btn.pressed.connect(_on_add_custom_animation)

	play_pause_btn.pressed.connect(_on_toggle_play)
	prev_frame_btn.pressed.connect(func() -> void: preview.step_frame(-1))
	next_frame_btn.pressed.connect(func() -> void: preview.step_frame(1))
	preview.frame_changed.connect(_on_preview_frame_changed)

	fps_spin.value_changed.connect(_on_fps_changed)
	duration_ms_spin.value_changed.connect(_on_duration_ms_changed)
	loop_check.toggled.connect(_on_loop_changed)
	import_frames_btn.pressed.connect(_on_import_frames_pressed)
	frame_file_dialog.files_selected.connect(_on_frames_imported)

	char_name_input.text_changed.connect(func(_t: String) -> void: _apply_char_props())
	playable_check.toggled.connect(func(_v: bool) -> void: _apply_char_props())
	text_color_picker.color_changed.connect(func(_c: Color) -> void: _apply_char_props())
	char_dialog_font_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	char_dialog_font_size_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	char_outline_color_picker.color_changed.connect(func(_c: Color) -> void: _apply_char_props())
	char_outline_size_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	voice_profile_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	default_facing_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	walk_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	char_scale_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	save_char_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_refresh_voice_profiles()
	_refresh_font_dropdown()
	var chars := CharacterDocument.get_characters(ProjectManager.current_bundle)
	if chars.is_empty():
		var created := CharacterDocument.create_character_in_bundle(ProjectManager.current_bundle, "Hauptfigur", true, "#FFE066", "voice_female_neutral")
		_selected_char_id = str(created["id"])
	elif CharacterDocument.find_character(ProjectManager.current_bundle, _selected_char_id).is_empty():
		_selected_char_id = str(chars[0]["id"])

	_rebuild_character_list()
	_load_selected_character()


func _refresh_font_dropdown() -> void:
	char_dialog_font_option.clear()
	char_dialog_font_option.add_item("(Globale Dialog-Standardschrift)")
	char_dialog_font_option.set_item_metadata(0, "")
	for f in FontManager.get_all_fonts(ProjectManager.current_bundle):
		var idx := char_dialog_font_option.item_count
		char_dialog_font_option.add_item(str(f.get("name", f.get("label", f.get("id", "")))))
		char_dialog_font_option.set_item_metadata(idx, str(f.get("id", "")))


func _populate_static_dropdowns() -> void:
	default_facing_option.clear()
	for f in CharacterDocument.FACING_OPTIONS:
		default_facing_option.add_item(str(f["label"]))


func _refresh_voice_profiles() -> void:
	_voice_profiles = AudioCatalogSchema.load_merged_voice_profiles(ProjectManager.get_project_dir())
	voice_profile_option.clear()
	for vp in _voice_profiles:
		voice_profile_option.add_item(str(vp.get("name", vp.get("id", ""))))


func _get_active_character() -> Dictionary:
	return CharacterDocument.find_character(ProjectManager.current_bundle, _selected_char_id)


func _rebuild_character_list() -> void:
	for c in char_list_box.get_children():
		c.queue_free()
	var chars := CharacterDocument.get_characters(ProjectManager.current_bundle)
	for ch in chars:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(ch["id"]) == _selected_char_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var role := "Spielfigur" if bool(ch.get("is_playable", false)) else "NPC"
		btn.text = "%s  [%s]" % [str(ch.get("name", "Figur")), role]
		var cid := str(ch["id"])
		btn.pressed.connect(func() -> void:
			_selected_char_id = cid
			_rebuild_character_list()
			_load_selected_character()
		)
		char_list_box.add_child(btn)
	del_char_btn.disabled = chars.size() <= 1


func _load_selected_character() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	CharacterDocument.ensure_character_defaults(ch)

	_updating_ui = true
	char_name_input.text = str(ch.get("name", ""))
	playable_check.button_pressed = bool(ch.get("is_playable", false))
	text_color_picker.color = Color(str(ch.get("text_color", "#FFE066")))
	var cfid := str(ch.get("dialog_font_id", ""))
	char_dialog_font_option.select(0)
	for i in range(char_dialog_font_option.item_count):
		if str(char_dialog_font_option.get_item_metadata(i)) == cfid:
			char_dialog_font_option.select(i)
			break
	char_dialog_font_size_spin.value = float(ch.get("dialog_font_size", 18))
	char_outline_color_picker.color = Color.html(str(ch.get("outline_color", "#000000")))
	char_outline_size_spin.value = float(ch.get("outline_size", 2))
	walk_speed_spin.value = float(ch.get("walk_speed", 220.0))
	char_scale_spin.value = float(ch.get("scale", 1.0))

	var vp_id := str(ch.get("voice_profile_id", ""))
	for i in range(_voice_profiles.size()):
		if str(_voice_profiles[i].get("id", "")) == vp_id:
			voice_profile_option.select(i)
			break

	var facing := str(ch.get("default_facing", "front"))
	for i in range(CharacterDocument.FACING_OPTIONS.size()):
		if str(CharacterDocument.FACING_OPTIONS[i]["id"]) == facing:
			default_facing_option.select(i)
			break

	var anims: Dictionary = ch["animations"]
	if not anims.has(_selected_anim_id):
		_selected_anim_id = "walk_front"
	_updating_ui = false

	_rebuild_animation_list()
	_load_selected_animation()


func _rebuild_animation_list() -> void:
	for c in anim_list_box.get_children():
		c.queue_free()
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var anims: Dictionary = ch["animations"]
	var ordered_keys: Array[String] = []
	for spec in CharacterDocument.STANDARD_ANIMATIONS:
		if anims.has(spec["id"]):
			ordered_keys.append(str(spec["id"]))
	for k in anims.keys():
		if not ordered_keys.has(str(k)):
			ordered_keys.append(str(k))

	for aid in ordered_keys:
		var anim: Dictionary = anims[aid]
		var count: int = anim.get("frames", []).size()
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (aid == _selected_anim_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s (%d Bilder)" % [str(anim.get("label", aid)), count]
		var target_aid := aid
		btn.pressed.connect(func() -> void:
			_selected_anim_id = target_aid
			_rebuild_animation_list()
			_load_selected_animation()
		)
		anim_list_box.add_child(btn)


func _load_selected_animation() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var anim: Dictionary = ch["animations"].get(_selected_anim_id, {})
	if anim.is_empty():
		return

	_updating_ui = true
	fps_spin.value = float(anim.get("fps", 8.0))
	duration_ms_spin.value = float(anim.get("frame_duration_ms", 125))
	loop_check.button_pressed = bool(anim.get("loop", true))
	_updating_ui = false

	preview.set_animation(
		ProjectManager.get_project_dir(),
		anim.get("frames", []),
		int(anim.get("frame_duration_ms", 125)),
		bool(anim.get("loop", true))
	)
	_rebuild_frame_strip(anim.get("frames", []))


func _rebuild_frame_strip(frames: Array) -> void:
	for c in frame_list_box.get_children():
		c.queue_free()
	if frames.is_empty():
		var lbl := Label.new()
		lbl.text = "Noch keine Einzelbilder. Klicke auf „+ Einzelbilder importieren …“."
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		frame_list_box.add_child(lbl)
		return

	for i in range(frames.size()):
		var card := PanelContainer.new()
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		var title := Label.new()
		title.text = "Bild %d: %s" % [i + 1, str(frames[i]).get_file()]
		title.add_theme_font_size_override("font_size", 12)
		vb.add_child(title)

		var row := HBoxContainer.new()
		var left_b := Button.new()
		left_b.text = "←"
		left_b.disabled = (i == 0)
		var idx_l := i
		left_b.pressed.connect(func() -> void: _move_frame(idx_l, -1))
		row.add_child(left_b)

		var right_b := Button.new()
		right_b.text = "→"
		right_b.disabled = (i == frames.size() - 1)
		var idx_r := i
		right_b.pressed.connect(func() -> void: _move_frame(idx_r, 1))
		row.add_child(right_b)

		var del_b := Button.new()
		del_b.text = "✕"
		var idx_d := i
		del_b.pressed.connect(func() -> void: _remove_frame(idx_d))
		row.add_child(del_b)

		vb.add_child(row)
		card.add_child(vb)
		frame_list_box.add_child(card)


func _on_add_character() -> void:
	if not ProjectManager.is_project_open:
		return
	var created := CharacterDocument.create_character_in_bundle(ProjectManager.current_bundle, "Neuer NPC")
	_selected_char_id = str(created["id"])
	ProjectManager.mark_dirty()
	_rebuild_character_list()
	_load_selected_character()
	_set_feedback("Neue Figur „%s“ angelegt." % created["name"])


func _on_delete_character() -> void:
	if CharacterDocument.delete_character_from_bundle(ProjectManager.current_bundle, _selected_char_id):
		_selected_char_id = ""
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Figur entfernt.")


func _on_add_custom_animation() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var label := custom_anim_input.text.strip_edges()
	if label.is_empty():
		label = "Sonder-Aktion"
	_selected_anim_id = CharacterDocument.add_custom_animation(ch, label, 8.0, false)
	custom_anim_input.text = ""
	ProjectManager.mark_dirty()
	_rebuild_animation_list()
	_load_selected_animation()
	_set_feedback("Eigene Animation „%s“ hinzugefügt." % label)


func _on_import_frames_pressed() -> void:
	var char_dir := ProjectManager.get_project_dir().path_join("assets/characters")
	if DirAccess.dir_exists_absolute(char_dir):
		frame_file_dialog.current_dir = char_dir
	frame_file_dialog.popup_centered(Vector2i(780, 540))


func _on_frames_imported(paths: PackedStringArray) -> void:
	var ch := _get_active_character()
	if ch.is_empty() or paths.is_empty():
		return
	var project_dir := ProjectManager.get_project_dir()
	var added := 0
	for file_path in paths:
		var rel := ""
		if file_path.begins_with(project_dir):
			rel = file_path.substr(project_dir.length()).trim_prefix("/")
		else:
			var imp := ImageAssetLoader.import_into_project(file_path, project_dir, "assets/characters")
			if imp["ok"]:
				rel = str(imp["relative_path"])
		if not rel.is_empty():
			CharacterDocument.add_frame_to_animation(ch, _selected_anim_id, rel)
			added += 1
	if added > 0:
		ProjectManager.mark_dirty()
		_rebuild_animation_list()
		_load_selected_animation()
		_set_feedback("%d Einzelbild(er) hinzugefügt." % added)


func _move_frame(idx: int, delta: int) -> void:
	var ch := _get_active_character()
	if CharacterDocument.move_frame_in_animation(ch, _selected_anim_id, idx, delta):
		ProjectManager.mark_dirty()
		_load_selected_animation()


func _remove_frame(idx: int) -> void:
	var ch := _get_active_character()
	if CharacterDocument.remove_frame_from_animation(ch, _selected_anim_id, idx):
		ProjectManager.mark_dirty()
		_rebuild_animation_list()
		_load_selected_animation()


func _on_fps_changed(v: float) -> void:
	if _updating_ui:
		return
	var ch := _get_active_character()
	if ch.is_empty():
		return
	CharacterDocument.set_animation_timing(ch, _selected_anim_id, v, loop_check.button_pressed)
	ProjectManager.mark_dirty()
	_load_selected_animation()


func _on_duration_ms_changed(v: float) -> void:
	if _updating_ui:
		return
	var ch := _get_active_character()
	if ch.is_empty():
		return
	CharacterDocument.set_animation_duration_ms(ch, _selected_anim_id, int(v))
	ProjectManager.mark_dirty()
	_load_selected_animation()


func _on_loop_changed(v: bool) -> void:
	if _updating_ui:
		return
	var ch := _get_active_character()
	if ch.is_empty():
		return
	CharacterDocument.set_animation_timing(ch, _selected_anim_id, fps_spin.value, v)
	ProjectManager.mark_dirty()
	_load_selected_animation()


func _on_toggle_play() -> void:
	preview.is_playing = not preview.is_playing
	play_pause_btn.text = "Pause" if preview.is_playing else "Abspielen"


func _on_preview_frame_changed(idx: int, total: int) -> void:
	frame_status_label.text = "Bild %d / %d" % [idx + 1, total] if total > 0 else "0 Bilder"


func _apply_char_props() -> void:
	if _updating_ui:
		return
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var new_name := char_name_input.text.strip_edges()
	if not new_name.is_empty():
		ch["name"] = new_name
	ch["is_playable"] = playable_check.button_pressed
	ch["text_color"] = "#" + text_color_picker.color.to_html(false)
	if char_dialog_font_option.selected >= 0:
		ch["dialog_font_id"] = str(char_dialog_font_option.get_item_metadata(char_dialog_font_option.selected))
	ch["dialog_font_size"] = int(char_dialog_font_size_spin.value)
	ch["outline_color"] = "#" + char_outline_color_picker.color.to_html(false)
	ch["outline_size"] = int(char_outline_size_spin.value)
	ch["walk_speed"] = walk_speed_spin.value
	ch["scale"] = char_scale_spin.value
	if voice_profile_option.selected >= 0 and voice_profile_option.selected < _voice_profiles.size():
		ch["voice_profile_id"] = str(_voice_profiles[voice_profile_option.selected].get("id", ""))
	if default_facing_option.selected >= 0 and default_facing_option.selected < CharacterDocument.FACING_OPTIONS.size():
		ch["default_facing"] = str(CharacterDocument.FACING_OPTIONS[default_facing_option.selected]["id"])
	ProjectManager.mark_dirty()
	_rebuild_character_list()


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
