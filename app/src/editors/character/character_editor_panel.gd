extends Control

## Deutscher Figuren- & Animationseditor (v2.0.4):
## - Maximal 1 Hauptfigur im Projekt (Hauptfigur geschützt, + Hauptfigur-Button falls fehlend)
## - Jedes Löschen (Figur oder Sonder-Aktion) mit Ja/Nein-Bestätigungsdialog
## - Fertige Figuren auf Festplatte sichern (Figuren_Bibliothek/*.pncchar.json) & in neue Projekte importieren
## - 6 Untätigkeits-Slots (Untätigkeit 1–6) mit steuerbarem Zufalls-/Reihenfolge-Generator
## - Name-über-Kopf Feinjustierung (X/Y) & korrigierter Bild-Import (auch vor erstem Speichern)

@onready var char_list_box: VBoxContainer = %CharListBox
@onready var add_char_btn: Button = %AddCharButton
@onready var add_hero_btn: Button = %AddHeroButton
@onready var del_char_btn: Button = %DelCharButton
@onready var export_char_btn: Button = %ExportCharButton
@onready var import_char_btn: Button = %ImportCharButton
@onready var anim_list_box: VBoxContainer = %AnimListBox
@onready var custom_anim_input: LineEdit = %CustomAnimInput
@onready var add_anim_btn: Button = %AddAnimButton
@onready var remove_custom_anim_btn: Button = %RemoveCustomAnimButton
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
@onready var char_role_option: OptionButton = %CharRoleOption
@onready var playable_check: CheckBox = %PlayableCheck
@onready var text_color_picker: ColorPickerButton = %TextColorPicker
@onready var char_dialog_font_option: OptionButton = %CharDialogFontOption
@onready var char_dialog_font_size_spin: SpinBox = %CharDialogFontSizeSpin
@onready var char_outline_color_picker: ColorPickerButton = %CharOutlineColorPicker
@onready var char_outline_size_spin: SpinBox = %CharOutlineSizeSpin
@onready var name_offset_x_spin: SpinBox = %NameOffsetXSpin
@onready var name_offset_y_spin: SpinBox = %NameOffsetYSpin
@onready var idle_mode_option: OptionButton = %IdleModeOption
@onready var idle_min_spin: SpinBox = %IdleMinSpin
@onready var idle_max_spin: SpinBox = %IdleMaxSpin
@onready var voice_profile_option: OptionButton = %VoiceProfileOption
@onready var default_facing_option: OptionButton = %DefaultFacingOption
@onready var walk_speed_spin: SpinBox = %WalkSpeedSpin
@onready var char_scale_spin: SpinBox = %CharScaleSpin
@onready var save_char_btn: Button = %SaveCharButton
@onready var feedback_label: Label = %FeedbackLabel
@onready var frame_file_dialog: FileDialog = %FrameFileDialog
@onready var import_char_file_dialog: FileDialog = %ImportCharFileDialog
@onready var confirm_delete_char_dialog: ConfirmationDialog = %ConfirmDeleteCharDialog
@onready var confirm_delete_anim_dialog: ConfirmationDialog = %ConfirmDeleteAnimDialog

var _selected_char_id: String = ""
var _selected_anim_id: String = "walk_front"
var _voice_profiles: Array[Dictionary] = []
var _updating_ui: bool = false

# v2.0.6: Startraum der Hauptfigur + NPC-Gestaltswechsel (z. B. normal / düster)
var _hero_start_room_row: VBoxContainer
var _hero_start_room_option: OptionButton
var _vstate_box: VBoxContainer
var _vstate_list: ItemList
var _vstate_id_edit: LineEdit
var _vstate_flag_edit: LineEdit
var _vstate_img_edit: LineEdit
var _vstate_img_dialog: FileDialog
var char_dialog_font_preview_label: Label


func _ready() -> void:
	AppTheme.style_primary_button(save_char_btn)
	_build_v206_character_sections()
	_build_v211_font_live_preview()
	_populate_static_dropdowns()

	add_char_btn.pressed.connect(_on_add_character)
	add_hero_btn.pressed.connect(_on_add_main_hero)
	del_char_btn.pressed.connect(_on_request_delete_character)
	confirm_delete_char_dialog.confirmed.connect(_on_confirm_delete_character)
	export_char_btn.pressed.connect(_on_export_character_to_library)
	import_char_btn.pressed.connect(_on_import_character_pressed)
	import_char_file_dialog.file_selected.connect(_on_import_character_selected)
	add_anim_btn.pressed.connect(_on_add_custom_animation)
	remove_custom_anim_btn.pressed.connect(_on_request_remove_custom_animation)
	confirm_delete_anim_dialog.confirmed.connect(_on_confirm_remove_custom_animation)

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
	char_role_option.item_selected.connect(_on_role_selected)
	playable_check.toggled.connect(func(_v: bool) -> void: _apply_char_props())
	text_color_picker.color_changed.connect(func(_c: Color) -> void: _apply_char_props())
	char_dialog_font_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	char_dialog_font_size_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	char_outline_color_picker.color_changed.connect(func(_c: Color) -> void: _apply_char_props())
	char_outline_size_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	name_offset_x_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	name_offset_y_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	idle_mode_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	idle_min_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	idle_max_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	voice_profile_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	default_facing_option.item_selected.connect(func(_i: int) -> void: _apply_char_props())
	walk_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	char_scale_spin.value_changed.connect(func(_v: float) -> void: _apply_char_props())
	save_char_btn.pressed.connect(_on_save_all_characters)

	refresh_from_project()


func _build_v211_font_live_preview() -> void:
	char_dialog_font_preview_label = Label.new()
	char_dialog_font_preview_label.text = "Vorschau: „Hallo! So sieht meine Dialog-Schrift aus.“"
	char_dialog_font_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	char_dialog_font_preview_label.custom_minimum_size = Vector2(0, 26)
	char_dialog_font_option.tooltip_text = "Mit Maus drüberfahren oder Pfeiltasten Hoch/Runter zeigt die Schrift sofort live darunter!"

	var p := char_dialog_font_option.get_parent()
	if p != null:
		var host := p.get_parent() if p is HBoxContainer else p
		var idx := (p.get_index() + 1) if (p is HBoxContainer and host != null) else (char_dialog_font_option.get_index() + 1)
		if host != null:
			host.add_child(char_dialog_font_preview_label)
			host.move_child(char_dialog_font_preview_label, clampi(idx, 0, host.get_child_count() - 1))

	FontLivePreviewHelper.bind(
		char_dialog_font_option,
		func(fid: String, _i: int) -> void: _refresh_char_font_preview(fid),
		func() -> void:
			var cur := str(char_dialog_font_option.get_item_metadata(char_dialog_font_option.selected)) if char_dialog_font_option.selected >= 0 else ""
			_refresh_char_font_preview(cur)
	)


func _refresh_char_font_preview(font_id_override: String = "") -> void:
	if char_dialog_font_preview_label == null:
		return
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	var fb := FontManager.DEFAULT_DIALOG_FONT_ID
	if not bundle.is_empty():
		fb = str(UiStyleDocument.get_active_style(bundle).get("dialog_font_id", fb))
	FontLivePreviewHelper.apply_font_to_control(char_dialog_font_preview_label, font_id_override, bundle, fb)
	var cname := char_name_input.text.strip_edges()
	if cname.is_empty():
		cname = "Figur"
	char_dialog_font_preview_label.text = "%s: „Hallo! So sieht meine Schrift im Spiel aus.“" % cname
	char_dialog_font_preview_label.add_theme_color_override("font_color", text_color_picker.color)
	char_dialog_font_preview_label.add_theme_font_size_override("font_size", clampi(int(char_dialog_font_size_spin.value), 12, 26))


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_refresh_voice_profiles()
	_refresh_font_dropdown()
	_refresh_hero_start_room_dropdown()
	var chars := CharacterDocument.get_characters(ProjectManager.current_bundle)
	if chars.is_empty():
		var created := CharacterDocument.create_character_in_bundle(ProjectManager.current_bundle, "Hauptfigur", true, "#FFE066", "voice_female_neutral", "hero")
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

	char_role_option.clear()
	for r in CharacterDocument.CHARACTER_ROLES:
		var idx := char_role_option.item_count
		char_role_option.add_item(str(r["label"]))
		char_role_option.set_item_metadata(idx, str(r["id"]))

	idle_mode_option.clear()
	for m in CharacterDocument.IDLE_BEHAVIOR_MODES:
		var idx2 := idle_mode_option.item_count
		idle_mode_option.add_item(str(m["label"]))
		idle_mode_option.set_item_metadata(idx2, str(m["id"]))


func _refresh_voice_profiles() -> void:
	_voice_profiles = AudioCatalogSchema.load_merged_voice_profiles(ProjectManager.get_project_dir())
	voice_profile_option.clear()
	for vp in _voice_profiles:
		voice_profile_option.add_item(str(vp.get("name", vp.get("id", ""))))


func _get_active_character() -> Dictionary:
	return CharacterDocument.find_character(ProjectManager.current_bundle, _selected_char_id)


func _role_badge(ch: Dictionary) -> String:
	var role := str(ch.get("role", "hero" if bool(ch.get("is_playable", false)) else "npc"))
	if role == "hero":
		return "Hauptfigur"
	if role == "npc_playable":
		return "NPC · Spielfigur"
	return "NPC"


func _rebuild_character_list() -> void:
	for c in char_list_box.get_children():
		c.queue_free()
	var chars := CharacterDocument.get_characters(ProjectManager.current_bundle)
	for ch in chars:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(ch["id"]) == _selected_char_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.text = "%s [%s]" % [str(ch.get("name", "Figur")), _role_badge(ch)]
		var cid := str(ch["id"])
		btn.pressed.connect(func() -> void:
			_selected_char_id = cid
			_rebuild_character_list()
			_load_selected_character()
		)
		char_list_box.add_child(btn)

	var active := _get_active_character()
	var is_hero := (not active.is_empty() and CharacterDocument.is_main_hero(active))
	del_char_btn.disabled = (chars.size() <= 1 or is_hero)
	del_char_btn.tooltip_text = "Die Hauptfigur ist geschützt und kann nicht gelöscht werden." if is_hero else "Gewählten NPC mit Bestätigung entfernen"
	add_hero_btn.disabled = CharacterDocument.has_main_hero(ProjectManager.current_bundle)


func _load_selected_character() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	CharacterDocument.ensure_character_defaults(ch)

	_updating_ui = true
	char_name_input.text = str(ch.get("name", ""))
	var role := str(ch.get("role", "hero" if bool(ch.get("is_playable", false)) else "npc"))
	for i in range(char_role_option.item_count):
		if str(char_role_option.get_item_metadata(i)) == role:
			char_role_option.select(i)
			break
	playable_check.button_pressed = (role == "hero")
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
	_refresh_char_font_preview(cfid)
	name_offset_x_spin.value = float(ch.get("name_offset_x", 0.0))
	name_offset_y_spin.value = float(ch.get("name_offset_y", -8.0))
	var ib: Dictionary = ch.get("idle_behavior", {})
	var imode := str(ib.get("mode", "random_no_repeat"))
	idle_mode_option.select(0)
	for i in range(idle_mode_option.item_count):
		if str(idle_mode_option.get_item_metadata(i)) == imode:
			idle_mode_option.select(i)
			break
	idle_min_spin.value = float(ib.get("min_interval_sec", 4.0))
	idle_max_spin.value = float(ib.get("max_interval_sec", 9.0))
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

	_sync_v206_character_sections(ch)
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
		btn.clip_text = true
		var prefix := "★ " if not CharacterDocument.is_standard_animation_id(aid) else ""
		btn.text = "%s%s (%d)" % [prefix, str(anim.get("label", aid)), count]
		var target_aid := aid
		btn.pressed.connect(func() -> void:
			_selected_anim_id = target_aid
			_rebuild_animation_list()
			_load_selected_animation()
		)
		anim_list_box.add_child(btn)

	remove_custom_anim_btn.disabled = CharacterDocument.is_standard_animation_id(_selected_anim_id)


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
		lbl.text = "Noch keine Einzelbilder. Klicke auf „+ Bilder laden (BMP/PNG/GIF) …“."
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
	var created := CharacterDocument.create_character_in_bundle(ProjectManager.current_bundle, "Neuer NPC", false, "#7DD3FC", "voice_male_neutral", "npc")
	_selected_char_id = str(created["id"])
	ProjectManager.mark_dirty()
	_rebuild_character_list()
	_load_selected_character()
	_set_feedback("Neuer NPC „%s“ angelegt." % created["name"])


func _on_add_main_hero() -> void:
	if not ProjectManager.is_project_open:
		return
	if CharacterDocument.has_main_hero(ProjectManager.current_bundle):
		_set_feedback("Es existiert bereits eine Hauptfigur (maximal 1 Hauptfigur erlaubt).", true)
		return
	var created := CharacterDocument.create_character_in_bundle(ProjectManager.current_bundle, "Hauptfigur", true, "#FFE066", "voice_female_neutral", "hero")
	_selected_char_id = str(created["id"])
	ProjectManager.mark_dirty()
	_rebuild_character_list()
	_load_selected_character()
	_set_feedback("Hauptfigur „%s“ angelegt." % created["name"])


func _on_request_delete_character() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	if CharacterDocument.is_main_hero(ch):
		_set_feedback("Die Hauptfigur ist geschützt und kann nicht gelöscht werden!", true)
		return
	confirm_delete_char_dialog.dialog_text = "Soll die Figur „%s“ [%s] wirklich aus diesem Projekt gelöscht werden?\n(Bereits in der Figuren_Bibliothek gesicherte Dateien bleiben auf der Festplatte erhalten.)" % [str(ch.get("name", "Figur")), _role_badge(ch)]
	if DisplayServer.get_name() != "headless":
		confirm_delete_char_dialog.popup_centered(Vector2i(480, 165))


func _on_confirm_delete_character() -> void:
	var ch := _get_active_character()
	var old_name := str(ch.get("name", "Figur"))
	if CharacterDocument.delete_character_from_bundle(ProjectManager.current_bundle, _selected_char_id, false):
		_selected_char_id = ""
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Figur „%s“ wurde entfernt." % old_name)


func _on_export_character_to_library() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var res := CharacterDocument.export_character_package(ch, ProjectManager.get_project_dir())
	if res["ok"]:
		_set_feedback("Figur „%s“ samt %d Bildern dauerhaft in Figuren_Bibliothek gesichert!" % [str(ch.get("name", "")), int(res["frames_copied"])])
	else:
		_set_feedback("Sichern fehlgeschlagen: %s" % str(res["error"]), true)


func _on_import_character_pressed() -> void:
	var lib_dir := AppConstants.get_character_library_root()
	DirAccess.make_dir_recursive_absolute(lib_dir)
	if DirAccess.dir_exists_absolute(lib_dir):
		import_char_file_dialog.current_dir = lib_dir
	import_char_file_dialog.popup_centered(Vector2i(780, 520))


func _on_import_character_selected(file_path: String) -> void:
	var res := CharacterDocument.import_character_package(ProjectManager.current_bundle, file_path, ProjectManager.get_project_dir())
	if not res["ok"]:
		_set_feedback(str(res["error"]), true)
		return
	var imported: Dictionary = res["character"]
	_selected_char_id = str(imported["id"])
	ProjectManager.mark_dirty()
	_rebuild_character_list()
	_load_selected_character()
	_set_feedback("Figur „%s“ inkl. %d Bildern importiert! Rolle & Name können rechts jederzeit angepasst werden." % [str(imported["name"]), int(res["frames_imported"])])


func _on_save_all_characters() -> void:
	# Jede definierte Figur zusätzlich automatisch in Figuren_Bibliothek auf Festplatte sichern!
	var pdir := ProjectManager.get_project_dir()
	var exported := 0
	for ch in CharacterDocument.get_characters(ProjectManager.current_bundle):
		var ex := CharacterDocument.export_character_package(ch, pdir)
		if bool(ex.get("ok", false)):
			exported += 1
	if not pdir.is_empty():
		ProjectManager.save_current_project()
	_set_feedback("%d Figur(en) gespeichert und in Figuren_Bibliothek auf der Festplatte gesichert!" % exported)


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
	_set_feedback("Sonder-Aktion „%s“ hinzugefügt." % label)


func _on_request_remove_custom_animation() -> void:
	if CharacterDocument.is_standard_animation_id(_selected_anim_id):
		_set_feedback("Standard-Animationen können nicht gelöscht werden.", true)
		return
	var ch := _get_active_character()
	var lbl := str(ch.get("animations", {}).get(_selected_anim_id, {}).get("label", _selected_anim_id))
	confirm_delete_anim_dialog.dialog_text = "Soll die Sonder-Aktion „%s“ wirklich entfernt werden?" % lbl
	if DisplayServer.get_name() != "headless":
		confirm_delete_anim_dialog.popup_centered(Vector2i(440, 150))


func _on_confirm_remove_custom_animation() -> void:
	var ch := _get_active_character()
	if CharacterDocument.remove_custom_animation(ch, _selected_anim_id):
		_selected_anim_id = "walk_front"
		ProjectManager.mark_dirty()
		_rebuild_animation_list()
		_load_selected_animation()
		_set_feedback("Sonder-Aktion entfernt.")


func _on_import_frames_pressed() -> void:
	var pdir := ProjectManager.get_project_dir()
	if not pdir.is_empty():
		var char_dir := pdir.path_join("assets/characters")
		if DirAccess.dir_exists_absolute(char_dir):
			frame_file_dialog.current_dir = char_dir
	frame_file_dialog.popup_centered(Vector2i(780, 540))


func _on_frames_imported(paths: PackedStringArray) -> void:
	var ch := _get_active_character()
	if ch.is_empty() or paths.is_empty():
		return
	var project_dir := ProjectManager.get_project_dir()
	var sorted_paths: Array[String] = []
	for p in paths:
		sorted_paths.append(str(p))
	sorted_paths.sort_custom(func(a: String, b: String) -> bool:
		return a.get_file().naturalnocasecmp_to(b.get_file()) < 0
	)
	var added := 0
	for file_path in sorted_paths:
		var rel := ""
		if not project_dir.is_empty():
			if file_path.begins_with(project_dir):
				rel = file_path.substr(project_dir.length()).trim_prefix("/")
			else:
				var imp := ImageAssetLoader.import_into_project(file_path, project_dir, "assets/characters")
				if imp["ok"]:
					rel = str(imp["relative_path"])
		else:
			# Auch vor dem ersten Projektspeichern den echten Dateipfad behalten, damit Testmodus sofort echte Sprites zeigt!
			if FileAccess.file_exists(file_path):
				rel = file_path
		if not rel.is_empty():
			CharacterDocument.add_frame_to_animation(ch, _selected_anim_id, rel)
			added += 1
	if added > 0:
		# RAM-Cache invalidieren, damit neue Sprites sofort erscheinen
		if ProjectManager.current_bundle.has("_ram_texture_cache"):
			(ProjectManager.current_bundle["_ram_texture_cache"] as Dictionary).clear()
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


func _on_role_selected(idx: int) -> void:
	if _updating_ui or idx < 0:
		return
	var new_role := str(char_role_option.get_item_metadata(idx))
	CharacterDocument.set_character_role(ProjectManager.current_bundle, _selected_char_id, new_role)
	ProjectManager.mark_dirty()
	_rebuild_character_list()
	_load_selected_character()


func _apply_char_props() -> void:
	if _updating_ui:
		return
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var new_name := char_name_input.text.strip_edges()
	if not new_name.is_empty():
		ch["name"] = new_name
	ch["text_color"] = "#" + text_color_picker.color.to_html(false)
	if char_dialog_font_option.selected >= 0:
		ch["dialog_font_id"] = str(char_dialog_font_option.get_item_metadata(char_dialog_font_option.selected))
	ch["dialog_font_size"] = int(char_dialog_font_size_spin.value)
	ch["outline_color"] = "#" + char_outline_color_picker.color.to_html(false)
	ch["outline_size"] = int(char_outline_size_spin.value)
	ch["name_offset_x"] = name_offset_x_spin.value
	ch["name_offset_y"] = name_offset_y_spin.value
	var idle_mode := str(idle_mode_option.get_item_metadata(idle_mode_option.selected)) if idle_mode_option.selected >= 0 else "random_no_repeat"
	var imin := idle_min_spin.value
	var imax := maxf(imin, idle_max_spin.value)
	ch["idle_behavior"] = {
		"mode": idle_mode,
		"min_interval_sec": imin,
		"max_interval_sec": imax,
	}
	ch["walk_speed"] = walk_speed_spin.value
	ch["scale"] = char_scale_spin.value
	if voice_profile_option.selected >= 0 and voice_profile_option.selected < _voice_profiles.size():
		ch["voice_profile_id"] = str(_voice_profiles[voice_profile_option.selected].get("id", ""))
	if default_facing_option.selected >= 0 and default_facing_option.selected < CharacterDocument.FACING_OPTIONS.size():
		ch["default_facing"] = str(CharacterDocument.FACING_OPTIONS[default_facing_option.selected]["id"])
	ProjectManager.mark_dirty()
	_rebuild_character_list()
	_refresh_char_font_preview(str(ch.get("dialog_font_id", "")))


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)


# ------------------------------------------------------------------------------
# v2.0.6: Startraum der Hauptfigur & NPC-Gestaltswechsel (z. B. normal / düster)
# ------------------------------------------------------------------------------
func _build_v206_character_sections() -> void:
	var props_parent := char_scale_spin.get_parent()
	if props_parent == null:
		return
	var host_vbox := props_parent.get_parent() if props_parent is HBoxContainer else props_parent
	if host_vbox == null:
		return

	_hero_start_room_row = VBoxContainer.new()
	_hero_start_room_row.add_theme_constant_override("separation", 4)
	var h_lbl := Label.new()
	h_lbl.text = "Startraum der Hauptfigur („Ohne Prolog testen“):"
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_start_room_option = OptionButton.new()
	_hero_start_room_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_start_room_option.item_selected.connect(_on_hero_start_room_selected)
	_hero_start_room_row.add_child(h_lbl)
	_hero_start_room_row.add_child(_hero_start_room_option)
	host_vbox.add_child(_hero_start_room_row)

	_vstate_box = VBoxContainer.new()
	_vstate_box.add_theme_constant_override("separation", 4)
	_vstate_box.add_child(HSeparator.new())
	var v_hdr := Label.new()
	v_hdr.text = "NPC-Gestalten (z. B. normal / düster per Flag):"
	v_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vstate_box.add_child(v_hdr)

	_vstate_list = ItemList.new()
	_vstate_list.custom_minimum_size = Vector2(0, 56)
	_vstate_box.add_child(_vstate_list)

	var r1 := HBoxContainer.new()
	_vstate_id_edit = LineEdit.new()
	_vstate_id_edit.placeholder_text = "Gestalt (z. B. duester)"
	_vstate_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vstate_flag_edit = LineEdit.new()
	_vstate_flag_edit.placeholder_text = "Flag (z. B. wache_wuetend)"
	_vstate_flag_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(_vstate_id_edit)
	r1.add_child(_vstate_flag_edit)
	_vstate_box.add_child(r1)

	var r2 := HBoxContainer.new()
	_vstate_img_edit = LineEdit.new()
	_vstate_img_edit.placeholder_text = "Bild-Pfad (BMP/PNG/GIF)"
	_vstate_img_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pick_b := Button.new()
	pick_b.text = "Bild…"
	pick_b.pressed.connect(func() -> void: _vstate_img_dialog.popup_centered(Vector2i(720, 480)))
	var add_b := Button.new()
	add_b.text = "+ Speichern"
	add_b.pressed.connect(_on_save_visual_state)
	r2.add_child(_vstate_img_edit)
	r2.add_child(pick_b)
	r2.add_child(add_b)
	_vstate_box.add_child(r2)
	host_vbox.add_child(_vstate_box)

	_vstate_img_dialog = FileDialog.new()
	_vstate_img_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_vstate_img_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_vstate_img_dialog.filters = PackedStringArray(["*.png, *.bmp, *.gif ; Bilder"])
	_vstate_img_dialog.file_selected.connect(_on_visual_state_image_selected)
	add_child(_vstate_img_dialog)


func _refresh_hero_start_room_dropdown() -> void:
	if _hero_start_room_option == null or not ProjectManager.is_project_open:
		return
	_hero_start_room_option.clear()
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var keys := rooms.keys()
	keys.sort()
	for rk in keys:
		var rid := str(rk)
		_hero_start_room_option.add_item("%s (%s)" % [str(rooms[rid].get("name", rid)), rid])
		_hero_start_room_option.set_item_metadata(_hero_start_room_option.item_count - 1, rid)


func _sync_v206_character_sections(ch: Dictionary) -> void:
	var is_hero := CharacterDocument.is_main_hero(ch)
	if _hero_start_room_row != null:
		_hero_start_room_row.visible = is_hero
		if is_hero:
			var cur_sr := CharacterDocument.get_hero_start_room_id(ProjectManager.current_bundle)
			for i in range(_hero_start_room_option.item_count):
				if str(_hero_start_room_option.get_item_metadata(i)) == cur_sr:
					_hero_start_room_option.select(i)
					break
	if _vstate_box != null:
		_vstate_box.visible = not is_hero
		if not is_hero:
			_vstate_list.clear()
			var vstates: Dictionary = ch.get("visual_states", {})
			var vrules: Array = ch.get("visual_state_rules", [])
			for vk in vstates.keys():
				var flag_hint := ""
				for r in vrules:
					if typeof(r) == TYPE_DICTIONARY and str(r.get("state_id", "")) == str(vk):
						flag_hint = " [Flag: %s]" % str(r.get("flag", ""))
						break
				var img_hint := str((vstates[vk] as Dictionary).get("image", "")).get_file()
				_vstate_list.add_item("%s – %s%s" % [str(vk), img_hint if not img_hint.is_empty() else "Standard", flag_hint])


func _on_hero_start_room_selected(idx: int) -> void:
	if _updating_ui or idx < 0 or not ProjectManager.is_project_open:
		return
	var rid := str(_hero_start_room_option.get_item_metadata(idx))
	CharacterDocument.set_hero_start_room_id(ProjectManager.current_bundle, rid)
	ProjectManager.mark_dirty()
	_set_feedback("Startraum der Hauptfigur gesetzt: %s" % rid)


func _on_visual_state_image_selected(file_path: String) -> void:
	var pdir := ProjectManager.get_project_dir()
	var rel := file_path
	if not pdir.is_empty():
		var imp := ImageAssetLoader.import_into_project(file_path, pdir, "assets/characters")
		if bool(imp.get("ok", false)):
			rel = str(imp["relative_path"])
	_vstate_img_edit.text = rel


func _on_save_visual_state() -> void:
	var ch := _get_active_character()
	if ch.is_empty():
		return
	var sid := _vstate_id_edit.text.strip_edges().to_lower()
	if sid.is_empty():
		sid = "duester"
	var img_rel := _vstate_img_edit.text.strip_edges()
	CharacterDocument.set_visual_state(ch, sid, sid.capitalize(), img_rel)
	var fl := _vstate_flag_edit.text.strip_edges()
	if not fl.is_empty():
		CharacterDocument.add_visual_state_rule(ch, fl, true, sid)
	ProjectManager.mark_dirty()
	_sync_v206_character_sections(ch)
	_set_feedback("NPC-Gestalt „%s“ gespeichert." % sid)
