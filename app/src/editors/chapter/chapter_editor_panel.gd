extends Control

## Deutscher Kapiteleditor (Stufe 8).
## Ermöglicht mehrere Kapitel mit eigenem Prolog, eigenen Räumen und eigenem Epilog,
## wobei ein Epilog nicht automatisch das gesamte Spiel beendet.

@onready var chapter_list: ItemList = %ChapterList
@onready var new_chapter_btn: Button = %NewChapterButton
@onready var up_chapter_btn: Button = %UpChapterButton
@onready var down_chapter_btn: Button = %DownChapterButton
@onready var delete_chapter_btn: Button = %DeleteChapterButton
@onready var template_btn: Button = %TemplateButton

@onready var chapter_title_edit: LineEdit = %ChapterTitleEdit
@onready var chapter_desc_edit: TextEdit = %ChapterDescEdit
@onready var start_chapter_check: CheckBox = %StartChapterCheck
@onready var prolog_option: OptionButton = %PrologOption
@onready var epilog_option: OptionButton = %EpilogOption
@onready var start_room_option: OptionButton = %StartRoomOption
@onready var music_edit: LineEdit = %MusicEdit
@onready var next_chapter_option: OptionButton = %NextChapterOption
@onready var ends_game_check: CheckBox = %EndsGameCheck
@onready var rooms_box: VBoxContainer = %RoomsCheckBoxList
@onready var info_label: Label = %ChapterInfoLabel
@onready var save_btn: Button = %SaveChaptersButton

var _selected_chapter_id: String = ""
var _rebuilding_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	chapter_list.item_selected.connect(_on_chapter_selected)
	new_chapter_btn.pressed.connect(_on_new_chapter)
	up_chapter_btn.pressed.connect(func() -> void: _move_selected(-1))
	down_chapter_btn.pressed.connect(func() -> void: _move_selected(1))
	delete_chapter_btn.pressed.connect(_on_delete_chapter)
	template_btn.pressed.connect(_on_apply_template)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	chapter_title_edit.text_changed.connect(func(v: String) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["title"] = v
			ProjectManager.mark_dirty()
			_rebuild_chapter_list()
	)
	chapter_desc_edit.text_changed.connect(func() -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["description"] = chapter_desc_edit.text
			ProjectManager.mark_dirty()
	)
	start_chapter_check.toggled.connect(func(pressed: bool) -> void:
		if _rebuilding_ui or not pressed:
			return
		if not _selected_chapter_id.is_empty():
			ProjectManager.current_bundle["config"]["start_chapter_id"] = _selected_chapter_id
			ProjectManager.mark_dirty()
			_rebuild_chapter_list()
	)
	prolog_option.item_selected.connect(func(idx: int) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["prolog_cutscene_id"] = str(prolog_option.get_item_metadata(idx))
			ProjectManager.mark_dirty()
	)
	epilog_option.item_selected.connect(func(idx: int) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["epilog_cutscene_id"] = str(epilog_option.get_item_metadata(idx))
			ProjectManager.mark_dirty()
	)
	start_room_option.item_selected.connect(func(idx: int) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			var rid := str(start_room_option.get_item_metadata(idx))
			c["start_room_id"] = rid
			if not rid.is_empty():
				ChapterDocument.assign_room_to_chapter(ProjectManager.current_bundle, str(c["id"]), rid)
			ProjectManager.mark_dirty()
			_rebuild_rooms_checkboxes(c)
	)
	music_edit.text_changed.connect(func(v: String) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["music_id"] = v.strip_edges()
			ProjectManager.mark_dirty()
	)
	next_chapter_option.item_selected.connect(func(idx: int) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["next_chapter_id"] = str(next_chapter_option.get_item_metadata(idx))
			ProjectManager.mark_dirty()
	)
	ends_game_check.toggled.connect(func(pressed: bool) -> void:
		if _rebuilding_ui:
			return
		var c := _get_selected_chapter()
		if not c.is_empty():
			c["ends_game_after_epilog"] = pressed
			ProjectManager.mark_dirty()
	)


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var chapters := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	if _selected_chapter_id.is_empty() or ChapterDocument.find_chapter(ProjectManager.current_bundle, _selected_chapter_id).is_empty():
		_selected_chapter_id = str(chapters[0]["id"]) if not chapters.is_empty() else ""
	_rebuild_chapter_list()
	_refresh_detail_panel()


func _rebuild_chapter_list() -> void:
	_rebuilding_ui = true
	chapter_list.clear()
	var start_id := str(ProjectManager.current_bundle.get("config", {}).get("start_chapter_id", ""))
	var chapters := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	var select_idx := -1
	for i in range(chapters.size()):
		var c: Dictionary = chapters[i]
		var cid := str(c["id"])
		var prefix := "★ " if cid == start_id else ""
		var rcount := (c.get("room_ids", []) as Array).size()
		chapter_list.add_item("%d. %s%s (%d Räume)" % [i + 1, prefix, str(c.get("title", cid)), rcount])
		chapter_list.set_item_metadata(i, cid)
		if cid == _selected_chapter_id:
			select_idx = i
	if select_idx >= 0:
		chapter_list.select(select_idx)
	_rebuilding_ui = false


func _refresh_detail_panel() -> void:
	_rebuilding_ui = true
	var c := _get_selected_chapter()
	if c.is_empty():
		info_label.text = "Bitte wähle links ein Kapitel aus."
		_rebuilding_ui = false
		return

	var cid := str(c["id"])
	var start_id := str(ProjectManager.current_bundle.get("config", {}).get("start_chapter_id", ""))
	chapter_title_edit.text = str(c.get("title", ""))
	chapter_desc_edit.text = str(c.get("description", ""))
	start_chapter_check.button_pressed = (cid == start_id)
	music_edit.text = str(c.get("music_id", ""))
	ends_game_check.button_pressed = bool(c.get("ends_game_after_epilog", false))

	_populate_cutscene_option(prolog_option, str(c.get("prolog_cutscene_id", "")), "(Kein Prolog)")
	_populate_cutscene_option(epilog_option, str(c.get("epilog_cutscene_id", "")), "(Kein Epilog)")
	_populate_room_option(start_room_option, str(c.get("start_room_id", "")))
	_populate_next_chapter_option(cid, str(c.get("next_chapter_id", "")))
	_rebuild_rooms_checkboxes(c)

	var next_chap := ChapterDocument.get_next_chapter(ProjectManager.current_bundle, cid)
	if bool(c.get("ends_game_after_epilog", false)) or next_chap.is_empty():
		info_label.text = "Ablauf: Prolog → Adventure-Räume → Epilog → Spielende."
	else:
		info_label.text = "Ablauf: Prolog → Adventure-Räume → Epilog → weiter mit „%s“." % str(next_chap.get("title", ""))
	_rebuilding_ui = false


func _populate_cutscene_option(opt: OptionButton, current_id: String, none_label: String) -> void:
	opt.clear()
	opt.add_item(none_label)
	opt.set_item_metadata(0, "")
	var sel := 0
	var cuts := CutsceneDocument.get_cutscenes(ProjectManager.current_bundle)
	for i in range(cuts.size()):
		var cut: Dictionary = cuts[i]
		var idx := i + 1
		opt.add_item("%s (%s)" % [str(cut.get("name", cut["id"])), str(cut["id"])])
		opt.set_item_metadata(idx, str(cut["id"]))
		if str(cut["id"]) == current_id:
			sel = idx
	opt.select(sel)


func _populate_room_option(opt: OptionButton, current_id: String) -> void:
	opt.clear()
	opt.add_item("(Automatisch erster Raum)")
	opt.set_item_metadata(0, "")
	var sel := 0
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var keys := rooms.keys()
	keys.sort()
	for i in range(keys.size()):
		var rid := str(keys[i])
		var rname := str(rooms[rid].get("name", rid))
		var idx := i + 1
		opt.add_item("%s (%s)" % [rname, rid])
		opt.set_item_metadata(idx, rid)
		if rid == current_id:
			sel = idx
	opt.select(sel)


func _populate_next_chapter_option(self_id: String, current_next_id: String) -> void:
	next_chapter_option.clear()
	next_chapter_option.add_item("(Automatisch nächstes Kapitel in der Liste)")
	next_chapter_option.set_item_metadata(0, "")
	var sel := 0
	var idx := 1
	for ch in ChapterDocument.get_chapters(ProjectManager.current_bundle):
		var cid := str(ch["id"])
		if cid == self_id:
			continue
		next_chapter_option.add_item("%s (%s)" % [str(ch.get("title", cid)), cid])
		next_chapter_option.set_item_metadata(idx, cid)
		if cid == current_next_id:
			sel = idx
		idx += 1
	next_chapter_option.select(sel)


func _rebuild_rooms_checkboxes(chapter: Dictionary) -> void:
	for child in rooms_box.get_children():
		child.queue_free()
	var assigned: Array = chapter.get("room_ids", [])
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var keys := rooms.keys()
	keys.sort()
	var cid := str(chapter["id"])
	for k in keys:
		var rid := str(k)
		var cb := CheckBox.new()
		cb.text = "%s (%s)" % [str(rooms[rid].get("name", rid)), rid]
		cb.button_pressed = assigned.has(rid)
		cb.toggled.connect(func(pressed: bool) -> void:
			if _rebuilding_ui:
				return
			if pressed:
				ChapterDocument.assign_room_to_chapter(ProjectManager.current_bundle, cid, rid)
			else:
				ChapterDocument.remove_room_from_chapter(ProjectManager.current_bundle, cid, rid)
			ProjectManager.mark_dirty()
			_rebuild_chapter_list()
		)
		rooms_box.add_child(cb)


func _on_chapter_selected(index: int) -> void:
	if _rebuilding_ui or index < 0:
		return
	_selected_chapter_id = str(chapter_list.get_item_metadata(index))
	_refresh_detail_panel()


func _on_new_chapter() -> void:
	if not ProjectManager.is_project_open:
		return
	var num := ChapterDocument.get_chapters(ProjectManager.current_bundle).size() + 1
	var c := ChapterDocument.create_chapter(ProjectManager.current_bundle, "Kapitel %d" % num)
	_selected_chapter_id = str(c["id"])
	ProjectManager.mark_dirty()
	_rebuild_chapter_list()
	_refresh_detail_panel()


func _move_selected(delta: int) -> void:
	if not ProjectManager.is_project_open or _selected_chapter_id.is_empty():
		return
	var idx := ChapterDocument.find_chapter_index(ProjectManager.current_bundle, _selected_chapter_id)
	var new_idx := ChapterDocument.move_chapter(ProjectManager.current_bundle, idx, delta)
	if new_idx != idx:
		ProjectManager.mark_dirty()
		_rebuild_chapter_list()
		_refresh_detail_panel()


func _on_delete_chapter() -> void:
	if not ProjectManager.is_project_open or _selected_chapter_id.is_empty():
		return
	if not ChapterDocument.delete_chapter(ProjectManager.current_bundle, _selected_chapter_id):
		ProjectManager.status_message.emit("Es muss mindestens ein Kapitel im Adventure vorhanden sein.", true)
		return
	var arr := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	_selected_chapter_id = str(arr[0]["id"]) if not arr.is_empty() else ""
	ProjectManager.mark_dirty()
	_rebuild_chapter_list()
	_refresh_detail_panel()


func _on_apply_template() -> void:
	if not ProjectManager.is_project_open:
		return
	var res := ChapterDocument.apply_two_chapter_template(ProjectManager.current_bundle)
	_selected_chapter_id = str(res["chapter1"]["id"])
	ProjectManager.mark_dirty()
	_rebuild_chapter_list()
	_refresh_detail_panel()
	ProjectManager.status_message.emit("Vorlage angelegt: Kapitel 1 & Kapitel 2 jeweils mit eigenem Prolog und Epilog.", false)


func _get_selected_chapter() -> Dictionary:
	if not ProjectManager.is_project_open or _selected_chapter_id.is_empty():
		return {}
	return ChapterDocument.find_chapter(ProjectManager.current_bundle, _selected_chapter_id)
