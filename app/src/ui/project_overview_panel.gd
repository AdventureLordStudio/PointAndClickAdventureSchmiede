extends ScrollContainer

## Projektverwaltung (Stufe 1): Übersicht, Statistiken und editierbare Grundeinstellungen.

@onready var stats_label: Label = %StatsLabel
@onready var path_label: Label = %PathLabel
@onready var title_input: LineEdit = %TitleInput
@onready var author_input: LineEdit = %AuthorInput
@onready var desc_input: TextEdit = %DescInput
@onready var art_style_option: OptionButton = %ArtStyleOption
@onready var resolution_option: OptionButton = %ResolutionOption
@onready var aspect_option: OptionButton = %AspectOption
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var voice_enabled_check: CheckBox = %VoiceEnabledCheck
@onready var sync_voice_check: CheckBox = %SyncVoiceCheck
@onready var text_duration_spin: SpinBox = %TextDurationSpin
@onready var autosave_room_check: CheckBox = %AutoSaveRoomCheck
@onready var autosave_event_check: CheckBox = %AutoSaveEventCheck
@onready var save_slots_spin: SpinBox = %SaveSlotsSpin
@onready var save_button: Button = %SaveButton
@onready var general_card: PanelContainer = %GeneralCard
@onready var display_card: PanelContainer = %DisplayCard
@onready var audio_test_card: PanelContainer = %AudioTestCard

var _is_loading_ui: bool = false


func _ready() -> void:
	AppTheme.style_card_panel(general_card)
	AppTheme.style_card_panel(display_card)
	AppTheme.style_card_panel(audio_test_card)
	AppTheme.style_primary_button(save_button)
	_populate_dropdowns()
	_connect_signals()
	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_is_loading_ui = true

	var config := ProjectManager.get_config()
	var stats := ProjectManager.get_project_stats()

	stats_label.text = (
		"Kapitel: %d   |   Räume: %d   |   Figuren: %d   |   Gegenstände: %d   |   Dialoge: %d   |   Stimmenprofile: %d"
		% [
			stats["chapters"],
			stats["rooms"],
			stats["characters"],
			stats["items"],
			stats["dialogs"],
			stats["voice_profiles"],
		]
	)
	path_label.text = "Projektordner: %s" % ProjectManager.get_project_dir()

	title_input.text = str(config.get("title", ""))
	author_input.text = str(config.get("author", ""))
	desc_input.text = str(config.get("description", ""))

	_select_by_id(art_style_option, AppConstants.ART_STYLES, str(config.get("art_style", "cartoon")))

	var display: Dictionary = config.get("display", {})
	var res: Array = display.get("resolution", [1920, 1080])
	var res_id := "%dx%d" % [int(res[0]), int(res[1])] if res.size() == 2 else "1920x1080"
	_select_by_id(resolution_option, AppConstants.SUPPORTED_RESOLUTIONS, res_id)
	_select_by_id(aspect_option, AppConstants.ASPECT_MODES, str(display.get("aspect_mode", "keep_with_bars")))
	fullscreen_check.button_pressed = bool(display.get("fullscreen", false))

	var audio_cfg: Dictionary = config.get("audio_settings", {})
	voice_enabled_check.button_pressed = bool(audio_cfg.get("voice_enabled", false))
	sync_voice_check.button_pressed = bool(audio_cfg.get("sync_text_to_voice", true))
	text_duration_spin.value = float(audio_cfg.get("default_text_duration_sec", 3.5))

	var test_cfg: Dictionary = config.get("test_mode_settings", {})
	autosave_room_check.button_pressed = bool(test_cfg.get("auto_save_on_room_change", true))
	autosave_event_check.button_pressed = bool(test_cfg.get("auto_save_on_major_event", true))
	save_slots_spin.value = float(config.get("save_slot_count", AppConstants.DEFAULT_SAVE_SLOTS))

	_is_loading_ui = false


func apply_form_to_project() -> void:
	if _is_loading_ui or not ProjectManager.is_project_open:
		return
	var config := ProjectManager.get_config()
	config["title"] = title_input.text.strip_edges()
	config["author"] = author_input.text.strip_edges()
	config["description"] = desc_input.text
	config["art_style"] = str(AppConstants.ART_STYLES[art_style_option.selected]["id"])

	var res_entry: Dictionary = AppConstants.SUPPORTED_RESOLUTIONS[resolution_option.selected]
	config["display"]["resolution"] = [int(res_entry["width"]), int(res_entry["height"])]
	config["display"]["aspect_mode"] = str(AppConstants.ASPECT_MODES[aspect_option.selected]["id"])
	config["display"]["fullscreen"] = fullscreen_check.button_pressed

	config["audio_settings"]["voice_enabled"] = voice_enabled_check.button_pressed
	config["audio_settings"]["sync_text_to_voice"] = sync_voice_check.button_pressed
	config["audio_settings"]["default_text_duration_sec"] = text_duration_spin.value

	config["test_mode_settings"]["auto_save_on_room_change"] = autosave_room_check.button_pressed
	config["test_mode_settings"]["auto_save_on_major_event"] = autosave_event_check.button_pressed
	config["save_slot_count"] = int(save_slots_spin.value)

	ProjectManager.mark_dirty()


func _populate_dropdowns() -> void:
	art_style_option.clear()
	for entry in AppConstants.ART_STYLES:
		art_style_option.add_item(entry["label"])

	resolution_option.clear()
	for entry in AppConstants.SUPPORTED_RESOLUTIONS:
		resolution_option.add_item(entry["label"])

	aspect_option.clear()
	for entry in AppConstants.ASPECT_MODES:
		aspect_option.add_item(entry["label"])


func _connect_signals() -> void:
	title_input.text_changed.connect(func(_t: String) -> void: apply_form_to_project())
	author_input.text_changed.connect(func(_t: String) -> void: apply_form_to_project())
	desc_input.text_changed.connect(apply_form_to_project)
	art_style_option.item_selected.connect(func(_i: int) -> void: apply_form_to_project())
	resolution_option.item_selected.connect(func(_i: int) -> void: apply_form_to_project())
	aspect_option.item_selected.connect(func(_i: int) -> void: apply_form_to_project())
	fullscreen_check.toggled.connect(func(_v: bool) -> void: apply_form_to_project())
	voice_enabled_check.toggled.connect(func(_v: bool) -> void: apply_form_to_project())
	sync_voice_check.toggled.connect(func(_v: bool) -> void: apply_form_to_project())
	text_duration_spin.value_changed.connect(func(_v: float) -> void: apply_form_to_project())
	autosave_room_check.toggled.connect(func(_v: bool) -> void: apply_form_to_project())
	autosave_event_check.toggled.connect(func(_v: bool) -> void: apply_form_to_project())
	save_slots_spin.value_changed.connect(func(_v: float) -> void: apply_form_to_project())
	save_button.pressed.connect(func() -> void:
		apply_form_to_project()
		ProjectManager.save_current_project()
		refresh_from_project()
	)


func _select_by_id(option: OptionButton, entries: Array, target_id: String) -> void:
	for i in range(entries.size()):
		if str(entries[i]["id"]) == target_id:
			option.select(i)
			return
	if entries.size() > 0:
		option.select(0)
