extends Control

## Audio-Browser-Popup (v2.0):
## Kategorien assets/audio/stimmen/ (weiblich, maennlich, alt, jung, kraechzend, quietschend,
## boese, hexe, zauberer, vampir, werwolf, horror, fantasy), wetter/, tiere/, effekte/
## inklusive Tonhöhe-/Tempo-Regler (pitch_scale) mit sofortiger Vorschau.

@onready var category_list: ItemList = %CategoryList
@onready var folder_path_label: Label = %FolderPathLabel
@onready var import_audio_btn: Button = %ImportAudioBtn
@onready var file_list: ItemList = %FileList
@onready var pitch_label: Label = %PitchLabel
@onready var pitch_slider: HSlider = %PitchSlider
@onready var play_btn: Button = %PreviewPlayBtn
@onready var stop_btn: Button = %PreviewStopBtn
@onready var info_label: Label = %AbInfoLabel
@onready var preview_player: AudioStreamPlayer = %PreviewPlayer
@onready var import_dialog: FileDialog = %ImportAudioDialog

var _selected_folder: String = "assets/audio/stimmen/weiblich"
var _selected_file_rel: String = ""


func _ready() -> void:
	AppTheme.style_primary_button(import_audio_btn)
	category_list.clear()
	for cat in AppConstants.AUDIO_FOLDER_CATEGORIES:
		var idx := category_list.item_count
		category_list.add_item(str(cat["label"]))
		category_list.set_item_metadata(idx, str(cat["folder"]))
	if category_list.item_count > 0:
		category_list.select(0)

	category_list.item_selected.connect(func(idx: int) -> void:
		_selected_folder = str(category_list.get_item_metadata(idx))
		_refresh_files()
	)
	file_list.item_selected.connect(func(idx: int) -> void:
		_selected_file_rel = str(file_list.get_item_metadata(idx)) if idx >= 0 else ""
		_sync_pitch_for_selected_file()
	)
	import_audio_btn.pressed.connect(func() -> void: import_dialog.popup_centered(Vector2i(780, 520)))
	import_dialog.file_selected.connect(_on_import_audio_selected)
	pitch_slider.value_changed.connect(_on_pitch_changed)
	play_btn.pressed.connect(_on_play_preview)
	stop_btn.pressed.connect(func() -> void: preview_player.stop())

	refresh_from_project()


func refresh_from_project() -> void:
	_refresh_files()


func _refresh_files() -> void:
	folder_path_label.text = "Ordner: %s/" % _selected_folder
	file_list.clear()
	_selected_file_rel = ""
	if not ProjectManager.is_project_open:
		return
	var pdir := ProjectManager.get_project_dir()
	if pdir.is_empty():
		return
	var abs_dir := pdir.path_join(_selected_folder)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	var files: Array[String] = []
	while not fn.is_empty():
		var low := fn.to_lower()
		if not d.current_is_dir() and (low.ends_with(".wav") or low.ends_with(".ogg") or low.ends_with(".mp3")):
			files.append(fn)
		fn = d.get_next()
	d.list_dir_end()
	files.sort()
	for f in files:
		var rel := _selected_folder.path_join(f)
		var ps := _get_pitch_for_rel(rel)
		var idx := file_list.item_count
		file_list.add_item("%s (Tempo/Tonhöhe: %.2f×)" % [f, ps])
		file_list.set_item_metadata(idx, rel)


func _ensure_pitch_map() -> Dictionary:
	var lib: Dictionary = ProjectManager.current_bundle.get("audio_library", {})
	if not lib.has("pitch_scales") or typeof(lib["pitch_scales"]) != TYPE_DICTIONARY:
		lib["pitch_scales"] = {}
	return lib["pitch_scales"]


func _get_pitch_for_rel(rel: String) -> float:
	if not ProjectManager.is_project_open or rel.is_empty():
		return 1.0
	return clampf(float(_ensure_pitch_map().get(rel, 1.0)), 0.5, 2.0)


func _sync_pitch_for_selected_file() -> void:
	var ps := _get_pitch_for_rel(_selected_file_rel)
	pitch_slider.value = ps
	_update_pitch_label(ps)


func _on_pitch_changed(val: float) -> void:
	_update_pitch_label(val)
	preview_player.pitch_scale = clampf(val, 0.5, 2.0)
	if not _selected_file_rel.is_empty() and ProjectManager.is_project_open:
		_ensure_pitch_map()[_selected_file_rel] = val
		ProjectManager.mark_dirty()


func _update_pitch_label(val: float) -> void:
	var tag := "Tiefer / Langsamer" if val < 0.95 else ("Höher / Schneller" if val > 1.05 else "Normal")
	pitch_label.text = "Tonhöhe / Tempo (pitch_scale): %.2f× (%s)" % [val, tag]


func _on_import_audio_selected(src_path: String) -> void:
	if not ProjectManager.is_project_open or ProjectManager.get_project_dir().is_empty():
		info_label.text = "Bitte zuerst ein Projekt anlegen oder öffnen."
		return
	var pdir := ProjectManager.get_project_dir()
	var dst_dir := pdir.path_join(_selected_folder)
	DirAccess.make_dir_recursive_absolute(dst_dir)
	var fn := IdGenerator.slugify(src_path.get_file().get_basename()) + "." + src_path.get_extension().to_lower()
	var abs_dst := dst_dir.path_join(fn)
	if DirAccess.copy_absolute(src_path, abs_dst) == OK:
		info_label.text = "Audiodatei hinzugefügt: %s" % _selected_folder.path_join(fn)
		_refresh_files()
	else:
		info_label.text = "Audiodatei konnte nicht kopiert werden."


func _on_play_preview() -> void:
	if _selected_file_rel.is_empty() or not ProjectManager.is_project_open:
		return
	var loaded := GamePackage.load_audio_from_bundle(ProjectManager.current_bundle, _selected_file_rel)
	if loaded["ok"]:
		preview_player.stream = loaded["stream"]
		preview_player.pitch_scale = clampf(pitch_slider.value, 0.5, 2.0)
		preview_player.play()
		info_label.text = "Spiele ab: %s (%.2f×)" % [_selected_file_rel.get_file(), preview_player.pitch_scale]
	else:
		info_label.text = str(loaded.get("error", "Konnte Datei nicht abspielen."))
