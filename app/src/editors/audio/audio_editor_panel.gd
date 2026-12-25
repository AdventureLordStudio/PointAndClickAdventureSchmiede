extends Control

## Deutscher Audio-, Sprachdatei- & Stimmenprofil-Editor (Stufe 9).
## - Importiert WAV-, OGG- und MP3-Dateien (Geräusche, Umgebung, Musik, Sprache)
## - Bietet Live-Vorschau (Anhören/Stopp) und 1-Klick-Basis-Geräuschpaket
## - Konfiguriert Sprachausgabe-Option & automatische Audio-Text-Synchronisierung
## - Verwaltet erweiterbare Stimmenprofile ohne Neukompilieren (v1.0 & v2.0-ready)

@onready var voice_enabled_check: CheckBox = %VoiceEnabledCheck
@onready var sync_voice_check: CheckBox = %SyncTextToVoiceCheck
@onready var default_dur_spin: SpinBox = %DefaultTextDurSpin
@onready var title_music_option: OptionButton = %TitleMusicOption
@onready var prolog_music_option: OptionButton = %PrologMusicOption
@onready var music_vol_label: Label = %MusicVolLabel
@onready var music_vol_slider: HSlider = %MusicVolSlider
@onready var voice_vol_label: Label = %VoiceVolLabel
@onready var voice_vol_slider: HSlider = %VoiceVolSlider
@onready var sfx_vol_label: Label = %SfxVolLabel
@onready var sfx_vol_slider: HSlider = %SfxVolSlider

@onready var category_option: OptionButton = %AudioCategoryOption
@onready var import_audio_btn: Button = %ImportAudioButton
@onready var starter_sfx_btn: Button = %StarterSfxButton
@onready var play_audio_btn: Button = %PlayAudioButton
@onready var stop_audio_btn: Button = %StopAudioButton
@onready var delete_audio_btn: Button = %DeleteAudioButton
@onready var audio_list: ItemList = %AudioEntryList
@onready var audio_info_label: Label = %AudioInfoLabel

@onready var voice_list: ItemList = %VoiceProfileList
@onready var voice_name_edit: LineEdit = %VoiceNameEdit
@onready var voice_cat_option: OptionButton = %VoiceCategoryOption
@onready var voice_pitch_spin: SpinBox = %VoicePitchSpin
@onready var voice_speed_spin: SpinBox = %VoiceSpeedSpin
@onready var voice_desc_edit: LineEdit = %VoiceDescEdit
@onready var add_voice_btn: Button = %AddVoiceProfileButton
@onready var del_voice_btn: Button = %DeleteVoiceProfileButton
@onready var save_btn: Button = %SaveAudioButton
@onready var import_dialog: FileDialog = %ImportAudioDialog
@onready var preview_player: AudioStreamPlayer = %AudioPreviewPlayer

var _rebuilding: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	AppTheme.style_primary_button(import_audio_btn)

	import_audio_btn.pressed.connect(func() -> void: import_dialog.popup_centered(Vector2i(820, 520)))
	import_dialog.file_selected.connect(_on_audio_file_chosen)
	starter_sfx_btn.pressed.connect(_on_generate_starter_sfx)
	play_audio_btn.pressed.connect(_on_play_selected)
	stop_audio_btn.pressed.connect(func() -> void: preview_player.stop())
	delete_audio_btn.pressed.connect(_on_delete_selected_audio)
	audio_list.item_selected.connect(_on_audio_selected)

	add_voice_btn.pressed.connect(_on_add_voice_profile)
	del_voice_btn.pressed.connect(_on_delete_voice_profile)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	voice_enabled_check.toggled.connect(func(v: bool) -> void:
		if _rebuilding or not ProjectManager.is_project_open:
			return
		ProjectManager.current_bundle["config"]["audio_settings"]["voice_enabled"] = v
		ProjectManager.mark_dirty()
	)
	sync_voice_check.toggled.connect(func(v: bool) -> void:
		if _rebuilding or not ProjectManager.is_project_open:
			return
		ProjectManager.current_bundle["config"]["audio_settings"]["sync_text_to_voice"] = v
		ProjectManager.mark_dirty()
	)
	default_dur_spin.value_changed.connect(func(v: float) -> void:
		if _rebuilding or not ProjectManager.is_project_open:
			return
		ProjectManager.current_bundle["config"]["audio_settings"]["default_text_duration_sec"] = v
		ProjectManager.mark_dirty()
	)
	title_music_option.item_selected.connect(func(idx: int) -> void:
		if _rebuilding or not ProjectManager.is_project_open:
			return
		ProjectManager.current_bundle["config"]["audio_settings"]["title_music_id"] = str(title_music_option.get_item_metadata(idx))
		ProjectManager.mark_dirty()
	)
	prolog_music_option.item_selected.connect(func(idx: int) -> void:
		if _rebuilding or not ProjectManager.is_project_open:
			return
		ProjectManager.current_bundle["config"]["audio_settings"]["prolog_music_id"] = str(prolog_music_option.get_item_metadata(idx))
		ProjectManager.mark_dirty()
	)
	music_vol_slider.value_changed.connect(func(_v: float) -> void: _on_volumes_changed())
	voice_vol_slider.value_changed.connect(func(_v: float) -> void: _on_volumes_changed())
	sfx_vol_slider.value_changed.connect(func(_v: float) -> void: _on_volumes_changed())

	_populate_static_dropdowns()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_rebuilding = true
	var cfg: Dictionary = ProjectManager.current_bundle.get("config", {})
	var asets: Dictionary = cfg.get("audio_settings", {})
	voice_enabled_check.button_pressed = bool(asets.get("voice_enabled", false))
	sync_voice_check.button_pressed = bool(asets.get("sync_text_to_voice", true))
	default_dur_spin.value = float(asets.get("default_text_duration_sec", 3.5))

	var vols := AudioAssetManager.get_audio_volumes(ProjectManager.current_bundle)
	music_vol_slider.value = roundf(float(vols["music_volume"]) * 100.0)
	voice_vol_slider.value = roundf(float(vols["voice_volume"]) * 100.0)
	sfx_vol_slider.value = roundf(float(vols["sfx_volume"]) * 100.0)
	_update_volume_labels()

	_rebuild_audio_list()
	_rebuild_music_option(title_music_option, str(asets.get("title_music_id", "")), "(Keine Titelmusik)")
	_rebuild_music_option(prolog_music_option, str(asets.get("prolog_music_id", "")), "(Keine Prolog-Musik)")
	_rebuild_voice_list()
	_rebuilding = false


func _on_volumes_changed() -> void:
	_update_volume_labels()
	if _rebuilding or not ProjectManager.is_project_open:
		return
	AudioAssetManager.set_audio_volumes(
		ProjectManager.current_bundle,
		music_vol_slider.value / 100.0,
		voice_vol_slider.value / 100.0,
		sfx_vol_slider.value / 100.0
	)
	ProjectManager.mark_dirty()


func _update_volume_labels() -> void:
	music_vol_label.text = "Musik: %d%%" % int(music_vol_slider.value)
	voice_vol_label.text = "Dialog: %d%%" % int(voice_vol_slider.value)
	sfx_vol_label.text = "Geräusche: %d%%" % int(sfx_vol_slider.value)


func _populate_static_dropdowns() -> void:
	category_option.clear()
	for cat in AudioCatalogSchema.load_default_audio_categories():
		var idx := category_option.item_count
		category_option.add_item("%s (%s)" % [str(cat.get("name", "")), str(cat.get("examples", ""))])
		category_option.set_item_metadata(idx, str(cat.get("id", "schritte")))
	var v_idx := category_option.item_count
	category_option.add_item("Sprachdateien / Dialog-Vertonung (WAV/OGG/MP3)")
	category_option.set_item_metadata(v_idx, "voice")

	voice_cat_option.clear()
	for vc in AudioAssetManager.VOICE_CATEGORIES:
		var idx := voice_cat_option.item_count
		voice_cat_option.add_item(str(vc["label"]))
		voice_cat_option.set_item_metadata(idx, str(vc["id"]))


func _rebuild_audio_list() -> void:
	audio_list.clear()
	for entry in AudioAssetManager.get_entries(ProjectManager.current_bundle):
		var idx := audio_list.item_count
		audio_list.add_item("%s [%s · %.2fs] (%s)" % [
			str(entry.get("name", entry["id"])),
			str(entry.get("format", "wav")).to_upper(),
			float(entry.get("duration_sec", 0.0)),
			str(entry.get("category_id", "")),
		])
		audio_list.set_item_metadata(idx, str(entry["id"]))


func _rebuild_music_option(opt: OptionButton, current_id: String, none_label: String) -> void:
	opt.clear()
	opt.add_item(none_label)
	opt.set_item_metadata(0, "")
	var sel := 0
	for entry in AudioAssetManager.get_entries(ProjectManager.current_bundle):
		var idx := opt.item_count
		opt.add_item("%s (%s)" % [str(entry.get("name", "")), str(entry["id"])])
		opt.set_item_metadata(idx, str(entry["id"]))
		if str(entry["id"]) == current_id:
			sel = idx
	opt.select(sel)


func _rebuild_voice_list() -> void:
	voice_list.clear()
	var merged := AudioCatalogSchema.load_merged_voice_profiles(ProjectManager.get_project_dir())
	var custom_ids: Dictionary = {}
	for cp in ProjectManager.current_bundle.get("voice_profiles", {}).get("custom_profiles", []):
		custom_ids[str(cp.get("id", ""))] = true

	# Auch noch nicht auf Platte gespeicherte custom_profiles anzeigen
	var seen: Dictionary = {}
	for p in merged:
		seen[str(p.get("id", ""))] = true
		var pid := str(p.get("id", ""))
		var tag := " [Eigenes Profil]" if custom_ids.has(pid) else " [Standard]"
		var idx := voice_list.item_count
		voice_list.add_item("%s%s · Tonhöhe %+.1f · Tempo %.2fx" % [
			str(p.get("name", pid)), tag, float(p.get("pitch_semitones", 0.0)), float(p.get("speed", 1.0))
		])
		voice_list.set_item_metadata(idx, pid)

	for cp in ProjectManager.current_bundle.get("voice_profiles", {}).get("custom_profiles", []):
		var cid := str(cp.get("id", ""))
		if seen.has(cid):
			continue
		var idx := voice_list.item_count
		voice_list.add_item("%s [Eigenes Profil] · Tonhöhe %+.1f · Tempo %.2fx" % [
			str(cp.get("name", cid)), float(cp.get("pitch_semitones", 0.0)), float(cp.get("speed", 1.0))
		])
		voice_list.set_item_metadata(idx, cid)


func _on_audio_file_chosen(path: String) -> void:
	if not ProjectManager.is_project_open:
		return
	var cat_id := str(category_option.get_item_metadata(category_option.selected)) if category_option.selected >= 0 else "schritte"
	var res := AudioAssetManager.import_audio_file(ProjectManager.current_bundle, path, cat_id)
	if not res["ok"]:
		ProjectManager.status_message.emit(str(res["error"]), true)
		return
	ProjectManager.mark_dirty()
	refresh_from_project()
	var entry: Dictionary = res["entry"]
	ProjectManager.status_message.emit("Audiodatei „%s“ importiert (%.2f Sek., %s)." % [
		str(entry["name"]), float(entry["duration_sec"]), str(entry["file"])
	], false)


func _on_generate_starter_sfx() -> void:
	if not ProjectManager.is_project_open:
		return
	var created := AudioAssetManager.generate_starter_sfx_pack(ProjectManager.current_bundle)
	ProjectManager.mark_dirty()
	refresh_from_project()
	ProjectManager.status_message.emit("Basis-Geräuschpaket erzeugt (%d abspielbare WAV-Geräusche im Projektordner)." % created.size(), false)


func _on_audio_selected(idx: int) -> void:
	if idx < 0:
		return
	var eid := str(audio_list.get_item_metadata(idx))
	var entry := AudioAssetManager.find_entry(ProjectManager.current_bundle, eid)
	if entry.is_empty():
		return
	audio_info_label.text = "ID: %s | Datei: %s | Dauer: %.2f Sek." % [
		eid, str(entry.get("file", "")), float(entry.get("duration_sec", 0.0))
	]


func _on_play_selected() -> void:
	var sel := audio_list.get_selected_items()
	if sel.is_empty():
		return
	var eid := str(audio_list.get_item_metadata(sel[0]))
	var entry := AudioAssetManager.find_entry(ProjectManager.current_bundle, eid)
	if entry.is_empty():
		return
	var abs_path := ProjectManager.get_project_dir().path_join(str(entry.get("file", "")))
	var loaded := AudioAssetManager.load_audio_stream(abs_path)
	if not loaded["ok"]:
		ProjectManager.status_message.emit(str(loaded["error"]), true)
		return
	preview_player.stream = loaded["stream"]
	preview_player.play()


func _on_delete_selected_audio() -> void:
	var sel := audio_list.get_selected_items()
	if sel.is_empty():
		return
	var eid := str(audio_list.get_item_metadata(sel[0]))
	if AudioAssetManager.delete_entry(ProjectManager.current_bundle, eid):
		ProjectManager.mark_dirty()
		refresh_from_project()


func _on_add_voice_profile() -> void:
	if not ProjectManager.is_project_open:
		return
	var pname := voice_name_edit.text.strip_edges()
	if pname.is_empty():
		ProjectManager.status_message.emit("Bitte gib einen Namen für das neue Stimmenprofil ein.", true)
		return
	var cat := str(voice_cat_option.get_item_metadata(voice_cat_option.selected)) if voice_cat_option.selected >= 0 else "fantasy"
	AudioAssetManager.add_custom_voice_profile(
		ProjectManager.current_bundle, pname, cat, voice_pitch_spin.value, voice_speed_spin.value, voice_desc_edit.text
	)
	voice_name_edit.text = ""
	voice_desc_edit.text = ""
	ProjectManager.mark_dirty()
	refresh_from_project()
	ProjectManager.status_message.emit("Neues Stimmenprofil „%s“ angelegt – sofort ohne Neukompilieren nutzbar." % pname, false)


func _on_delete_voice_profile() -> void:
	var sel := voice_list.get_selected_items()
	if sel.is_empty():
		return
	var pid := str(voice_list.get_item_metadata(sel[0]))
	if not AudioAssetManager.delete_custom_voice_profile(ProjectManager.current_bundle, pid):
		ProjectManager.status_message.emit("Standard-Stimmenprofile bleiben erhalten; nur eigene Profile können gelöscht werden.", true)
		return
	ProjectManager.mark_dirty()
	refresh_from_project()
