class_name SaveManager
extends RefCounted

## Zuverlässige Speicher- und Ladeverwaltung (Stufe 8).
## - 12 konfigurierbare reguläre Spieler-Speicherplätze (saves/slots/slot_XX.json)
## - Unbegrenzte Testmodus-Schnellspeicherpunkte & automatische Auto-Saves (saves/test_snapshots/)
## - Sichere Speicher-Regel: Während laufender Aktion/Sequenz nur an sicheren Speicherpunkten
##   (Testmodus-Snapshots dürfen zum Korrigieren einzelner Szenen jederzeit angelegt werden!)
## - Strikte Trennung Global- vs. Raumzustand beim Wiederherstellen (kein VB6-Leck).

const SLOTS_SUBDIR := "saves/slots"
const SNAPSHOTS_SUBDIR := "saves/test_snapshots"


static func get_slot_count(bundle: Dictionary) -> int:
	var cfg: Dictionary = bundle.get("config", {})
	return clampi(int(cfg.get("save_slot_count", AppConstants.DEFAULT_SAVE_SLOTS)), 1, AppConstants.MAX_SAVE_SLOTS)


static func set_slot_count(bundle: Dictionary, count: int) -> void:
	if not bundle.has("config") or typeof(bundle["config"]) != TYPE_DICTIONARY:
		bundle["config"] = {}
	bundle["config"]["save_slot_count"] = clampi(count, 1, AppConstants.MAX_SAVE_SLOTS)


static func is_thumbnails_enabled(bundle: Dictionary) -> bool:
	var cfg: Dictionary = bundle.get("config", {})
	return bool(cfg.get("save_slot_thumbnails", true))


static func set_thumbnails_enabled(bundle: Dictionary, enabled: bool) -> void:
	if not bundle.has("config") or typeof(bundle["config"]) != TYPE_DICTIONARY:
		bundle["config"] = {}
	bundle["config"]["save_slot_thumbnails"] = enabled


static func get_slot_path(save_root_dir: String, slot_number: int) -> String:
	return save_root_dir.path_join(SLOTS_SUBDIR).path_join("slot_%02d.json" % slot_number)


static func get_slot_thumbnail_path(save_root_dir: String, slot_number: int) -> String:
	return save_root_dir.path_join(SLOTS_SUBDIR).path_join("slot_%02d.png" % slot_number)


static func load_slot_thumbnail(thumb_path: String) -> ImageTexture:
	if thumb_path.is_empty() or not FileAccess.file_exists(thumb_path):
		return null
	var img := Image.new()
	if img.load(thumb_path) == OK:
		return ImageTexture.create_from_image(img)
	return null


static func can_save_player_slot(lock_manager: Node, is_safe_checkpoint: bool = false) -> Dictionary:
	if lock_manager != null and lock_manager.is_locked() and not is_safe_checkpoint:
		return {
			"allowed": false,
			"reason": "Während einer laufenden Aktion oder Zwischensequenz kann nur an sicheren Speicherpunkten gespeichert werden (%s)." % lock_manager.get_active_reason(),
		}
	return {"allowed": true, "reason": ""}


static func save_to_slot(
	save_root_dir: String,
	slot_number: int,
	save_data: Dictionary,
	label: String = "",
	lock_manager: Node = null,
	is_safe_checkpoint: bool = false,
	max_slots: int = AppConstants.DEFAULT_SAVE_SLOTS,
	thumbnail_img: Image = null
) -> Dictionary:
	var safe_max := clampi(max_slots, 1, AppConstants.MAX_SAVE_SLOTS)
	if slot_number < 1 or slot_number > safe_max:
		return {"ok": false, "error": "Ungültiger Speicherplatz: %d (erlaubt: 1 bis %d)." % [slot_number, safe_max]}

	var check := can_save_player_slot(lock_manager, is_safe_checkpoint)
	if not bool(check["allowed"]):
		return {"ok": false, "blocked_by_action": true, "error": str(check["reason"])}

	var copy: Dictionary = save_data.duplicate(true)
	copy["schema_version"] = AppConstants.SCHEMA_VERSION
	copy["save_type"] = "player_slot"
	copy["slot_number"] = slot_number
	copy["timestamp_utc"] = Time.get_datetime_string_from_system(true, true)
	if not label.strip_edges().is_empty():
		copy["label"] = label.strip_edges()
	elif str(copy.get("label", "")).strip_edges().is_empty():
		copy["label"] = "Speicherplatz %02d" % slot_number

	var errors := StateSchema.validate_save(copy)
	if not errors.is_empty():
		return {"ok": false, "error": "Spielstand ungültig: %s" % "; ".join(errors)}

	var slots_dir := save_root_dir.path_join(SLOTS_SUBDIR)
	DirAccess.make_dir_recursive_absolute(slots_dir)
	var path := get_slot_path(save_root_dir, slot_number)
	var write_err := ProjectRepository._write_json_safe(path, copy)
	if not write_err.is_empty():
		return {"ok": false, "error": write_err}

	var thumb_path := get_slot_thumbnail_path(save_root_dir, slot_number)
	var saved_thumb := ""
	if thumbnail_img != null and not thumbnail_img.is_empty():
		if thumbnail_img.save_png(thumb_path) == OK:
			saved_thumb = thumb_path
	elif FileAccess.file_exists(thumb_path):
		DirAccess.remove_absolute(thumb_path)

	return {"ok": true, "path": path, "thumbnail_path": saved_thumb, "save_data": copy, "error": ""}


static func load_from_slot(save_root_dir: String, slot_number: int) -> Dictionary:
	var path := get_slot_path(save_root_dir, slot_number)
	return _load_save_file(path)


static func delete_slot(save_root_dir: String, slot_number: int) -> bool:
	var path := get_slot_path(save_root_dir, slot_number)
	var thumb_path := get_slot_thumbnail_path(save_root_dir, slot_number)
	if FileAccess.file_exists(thumb_path):
		DirAccess.remove_absolute(thumb_path)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK


static func list_slots(save_root_dir: String, slot_count: int = AppConstants.DEFAULT_SAVE_SLOTS) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var clamped_count := clampi(slot_count, 1, AppConstants.MAX_SAVE_SLOTS)
	for i in range(1, clamped_count + 1):
		var path := get_slot_path(save_root_dir, i)
		var thumb := get_slot_thumbnail_path(save_root_dir, i)
		if FileAccess.file_exists(path):
			var loaded := _load_save_file(path)
			if loaded["ok"]:
				var d: Dictionary = loaded["save_data"]
				out.append({
					"slot_number": i,
					"occupied": true,
					"label": str(d.get("label", "Speicherplatz %02d" % i)),
					"timestamp_utc": str(d.get("timestamp_utc", "")),
					"chapter_id": str(d.get("current_chapter_id", "")),
					"room_id": str(d.get("current_room_id", "")),
					"path": path,
					"thumbnail_path": thumb if FileAccess.file_exists(thumb) else "",
				})
				continue
		out.append({
			"slot_number": i,
			"occupied": false,
			"label": "(Frei)",
			"timestamp_utc": "",
			"chapter_id": "",
			"room_id": "",
			"path": path,
			"thumbnail_path": "",
		})
	return out


static func save_test_snapshot(
	save_root_dir: String,
	save_data: Dictionary,
	label: String = "",
	is_auto: bool = false,
	max_auto_snapshots: int = 50
) -> Dictionary:
	## Speichert im Testmodus sofort an JEDER Stelle einen Snapshot
	## (streng getrennt von den 12 regulären Spieler-Speicherplätzen).
	var snap_dir := save_root_dir.path_join(SNAPSHOTS_SUBDIR)
	DirAccess.make_dir_recursive_absolute(snap_dir)

	var copy: Dictionary = save_data.duplicate(true)
	copy["schema_version"] = AppConstants.SCHEMA_VERSION
	copy["save_type"] = "test_auto" if is_auto else "test_manual"
	copy["slot_number"] = 0
	var now_iso := Time.get_datetime_string_from_system(true, true)
	copy["timestamp_utc"] = now_iso
	var prefix := "Auto" if is_auto else "Schnellspeicher"
	var clean_label := label.strip_edges()
	copy["label"] = clean_label if not clean_label.is_empty() else ("%s – %s" % [prefix, str(copy.get("current_room_id", "Raum"))])
	var snap_id := IdGenerator.generate("auto" if is_auto else "snap", clean_label if not clean_label.is_empty() else str(copy.get("current_room_id", "")))
	copy["save_id"] = snap_id

	var errors := StateSchema.validate_save(copy)
	if not errors.is_empty():
		return {"ok": false, "error": "Snapshot ungültig: %s" % "; ".join(errors)}

	var filename := "%s_%s.json" % [now_iso.replace(":", "-").replace("T", "_"), snap_id]
	var path := snap_dir.path_join(filename)
	var write_err := ProjectRepository._write_json_safe(path, copy)
	if not write_err.is_empty():
		return {"ok": false, "error": write_err}

	if is_auto and max_auto_snapshots > 0:
		_prune_old_auto_snapshots(save_root_dir, max_auto_snapshots)

	return {"ok": true, "path": path, "save_data": copy, "error": ""}


static func list_test_snapshots(save_root_dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var snap_dir := save_root_dir.path_join(SNAPSHOTS_SUBDIR)
	var dir := DirAccess.open(snap_dir)
	if dir == null:
		return out
	var files: Array[String] = []
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".json"):
			files.append(fname)
		fname = dir.get_next()
	dir.list_dir_end()

	files.sort()
	files.reverse() # Neueste zuerst

	for f in files:
		var path := snap_dir.path_join(f)
		var loaded := _load_save_file(path)
		if loaded["ok"]:
			var d: Dictionary = loaded["save_data"]
			out.append({
				"save_id": str(d.get("save_id", f.get_basename())),
				"save_type": str(d.get("save_type", "test_manual")),
				"is_auto": str(d.get("save_type", "")) == "test_auto",
				"label": str(d.get("label", f.get_basename())),
				"timestamp_utc": str(d.get("timestamp_utc", "")),
				"chapter_id": str(d.get("current_chapter_id", "")),
				"room_id": str(d.get("current_room_id", "")),
				"path": path,
			})
	return out


static func load_test_snapshot(file_path: String) -> Dictionary:
	return _load_save_file(file_path)


static func delete_test_snapshot(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	return DirAccess.remove_absolute(file_path) == OK


static func build_isolated_room_restore(save_data: Dictionary, target_room_id: String = "") -> Dictionary:
	var rid := target_room_id.strip_edges()
	if rid.is_empty():
		rid = str(save_data.get("current_room_id", ""))
	return StateSchema.get_isolated_room_restore_payload(save_data, rid)


static func _prune_old_auto_snapshots(save_root_dir: String, max_auto: int) -> void:
	var all_snaps := list_test_snapshots(save_root_dir)
	var auto_snaps: Array[Dictionary] = []
	for s in all_snaps:
		if bool(s.get("is_auto", false)):
			auto_snaps.append(s)
	if auto_snaps.size() <= max_auto:
		return
	for i in range(max_auto, auto_snaps.size()):
		delete_test_snapshot(str(auto_snaps[i]["path"]))


static func _load_save_file(path: String) -> Dictionary:
	var res := ProjectRepository._read_json(path)
	if not res["ok"]:
		return {"ok": false, "save_data": {}, "error": str(res["error"])}
	var errors := StateSchema.validate_save(res["data"])
	if not errors.is_empty():
		return {"ok": false, "save_data": {}, "error": "Ungültige Spielstandsdatei: %s" % "; ".join(errors)}
	var data: Dictionary = res["data"]
	return {
		"ok": true,
		"save_data": data,
		"restore_payload": build_isolated_room_restore(data),
		"error": "",
	}
