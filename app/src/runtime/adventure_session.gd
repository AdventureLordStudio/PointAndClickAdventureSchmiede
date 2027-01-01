class_name AdventureSession
extends RefCounted

## Vollständige Laufzeit-Sitzung für Testmodus & eigenständigen Player (Stufe 8 & 9).
## Verbindet Kapitelablauf (Prolog → Adventure → Epilog → nächstes Kapitel),
## A*-Bewegung, Inventar, Dialoge, Ereignisse, Rätsel, Zwischensequenzen,
## 12 Spieler-Speicherplätze sowie Testmodus-Schnellspeichern & Auto-Save.

signal state_changed()
signal room_entered(room_id: String, restore_payload: Dictionary)
signal phase_changed(new_phase: String, chapter_id: String)
signal snapshot_created(info: Dictionary)
signal log_event(message: String)
signal game_completed()
signal epilog_test_finished()
signal single_section_test_finished()
signal story_sequence_started(seq_data: Dictionary)
signal story_sequence_finished(seq_data: Dictionary)
signal story_step_changed(step_data: Dictionary)
signal story_audio_state_initialized(initial_tracks: Dictionary)
signal story_voice_requested(voice_path: String, volume_pct: int)

var is_active: bool = false
var is_test_mode: bool = false
var phase: String = "idle" # "idle", "prolog", "gameplay", "epilog", "game_completed"
var bundle: Dictionary = {}
var save_data: Dictionary = {}
var save_root_dir: String = ""
var active_room_restore: Dictionary = {}

var lock_manager: Node = null
var navigation: RoomNavigation = RoomNavigation.new()
var mover: CharacterMover = CharacterMover.new()
var dialog_runner: DialogRunner = DialogRunner.new()
var interaction_engine: InteractionEngine = InteractionEngine.new()
var cutscene_runner: CutsceneRunner = CutsceneRunner.new()

var auto_save_on_room_change: bool = false
var auto_save_on_major_event: bool = false
var max_auto_snapshots: int = 50
var skip_prolog_in_test: bool = false
var skip_epilog_in_test: bool = false
var event_log: Array[String] = []
var _last_auto_snapshot_path: String = ""
var _pending_interaction: Dictionary = {}
var _pending_return_to_start: bool = false
var room_fade_alpha: float = 0.0
var _fade_state: String = "" # "", "out", "in"
var _fade_target_room_id: String = ""
var _fade_target_facing: String = ""
const ROOM_FADE_DURATION_SEC := 0.22

# Lebende ObjektNPCs in normaler Kulisse & in Story-Sequenzen (v2.0.6)
var room_object_npcs: Array[Dictionary] = []
var story_object_npcs: Array[Dictionary] = []

# Aktive Schritt-Sequenz (Prolog, Epilog oder einzelne benannte Zwischensequenz v2.0.6)
var active_story_sequence: Dictionary = {}
var story_flat_steps: Array[Dictionary] = []
var story_step_index: int = -1
var story_step_timer: float = 0.0
var story_step_elapsed_sec: float = 0.0
var _story_pending_onpc_controls: Array[Dictionary] = []
var story_return_mode: String = "" # "", "prolog", "cutscene", "epilog", "epilog_only", "single_section"
var story_single_section_only: bool = false
var story_section_end_flat_idx: int = -1
var story_characters: Dictionary = {}
var story_black_fade_state: String = "" # "", "out", "hold", "in"
var story_black_fade_alpha: float = 0.0
var _story_black_fade_hold: float = 0.0
var _story_pending_next_idx: int = -1
var _story_lock_token: int = -1
var _epilog_only_mode: bool = false
const STORY_BLACK_FADE_SEC := 0.28
const STORY_BLACK_HOLD_SEC := 0.14


func start_normal_game(
	project_bundle: Dictionary,
	p_lock_manager: Node = null,
	p_save_root_dir: String = "",
	options: Dictionary = {}
) -> Dictionary:
	return _start_session(project_bundle, options, false, p_lock_manager, p_save_root_dir)


func start_test_session(
	project_bundle: Dictionary,
	options: Dictionary = {},
	p_lock_manager: Node = null,
	p_save_root_dir: String = ""
) -> Dictionary:
	return _start_session(project_bundle, options, true, p_lock_manager, p_save_root_dir)


func stop_session() -> void:
	_pending_interaction.clear()
	_pending_return_to_start = false
	_abort_running_actions()
	_epilog_only_mode = false
	is_active = false
	phase = "idle"
	state_changed.emit()


func is_story_sequence_active() -> bool:
	return not active_story_sequence.is_empty() and story_step_index >= 0


func get_current_story_step() -> Dictionary:
	if not is_story_sequence_active():
		return {}
	if story_step_index < 0 or story_step_index >= story_flat_steps.size():
		return {}
	return story_flat_steps[story_step_index]


func is_action_bar_locked() -> bool:
	## WICHTIGE LAUFZEIT-REGEL v2.0:
	## Sobald Interaktion, Dialog, Zwischensequenz, Prolog/Epilog oder Raumblende läuft,
	## werden die 7 Aktions-Buttons (Gehe, Nimm, Benutzen, Öffne, Rede, Schaue, Schließe)
	## automatisch gesperrt; nur "Weiter" bleibt anklickbar!
	if lock_manager != null and lock_manager.is_locked():
		return true
	if dialog_runner.is_active or cutscene_runner.is_running or is_story_sequence_active():
		return true
	if not _fade_state.is_empty():
		return true
	return false


func can_advance_weiter() -> bool:
	return dialog_runner.is_active or is_story_sequence_active()


func start_story_sequence(
	seq_data: Dictionary,
	return_mode: String = "cutscene",
	start_main_idx: int = 0,
	start_sub_idx: int = 0,
	single_section_only: bool = false,
	section_is_main_step: bool = false
) -> Dictionary:
	var flat := StorySequenceDocument.flatten_playback_steps(seq_data)
	if flat.is_empty():
		return {"ok": false, "error": "Diese Sequenz enthält noch keine Schritte."}
	_pending_interaction.clear()
	mover.stop()
	if dialog_runner.is_active:
		dialog_runner.abort_dialog()
	if cutscene_runner.is_running:
		cutscene_runner.abort_cutscene()
	if _story_lock_token > 0 and lock_manager != null:
		lock_manager.release_lock(_story_lock_token)
		_story_lock_token = -1

	active_story_sequence = seq_data.duplicate(true)
	story_flat_steps = flat
	story_return_mode = "single_section" if single_section_only else return_mode
	story_single_section_only = single_section_only
	story_black_fade_state = ""
	story_black_fade_alpha = 0.0
	_story_pending_next_idx = -1
	if lock_manager != null:
		_story_lock_token = int(lock_manager.acquire_lock("story_sequence:%s" % str(seq_data.get("id", "seq"))))

	var chap_id := str(save_data.get("current_chapter_id", "chap_01"))
	if return_mode == "prolog":
		phase = "prolog"
		phase_changed.emit(phase, chap_id)
	elif return_mode == "epilog" or return_mode == "epilog_only":
		phase = "epilog"
		phase_changed.emit(phase, chap_id)

	var start_flat := StorySequenceDocument.find_flat_index(story_flat_steps, start_main_idx, start_sub_idx)
	if single_section_only:
		if section_is_main_step:
			var end_idx := start_flat
			for fi in range(start_flat, story_flat_steps.size()):
				if int(story_flat_steps[fi]["main_idx"]) == start_main_idx:
					end_idx = fi
				else:
					break
			story_section_end_flat_idx = end_idx
		else:
			story_section_end_flat_idx = start_flat
	else:
		story_section_end_flat_idx = story_flat_steps.size() - 1

	var pre_state := StorySequenceDocument.compute_state_before_flat_index(active_story_sequence, story_flat_steps, start_flat)
	story_characters = pre_state.get("characters", {})
	for ck in story_characters.keys():
		if typeof(story_characters[ck]) == TYPE_DICTIONARY:
			_ensure_story_character_runtime_fields(story_characters[ck])
	var pre_persist: Array = pre_state.get("persistent_object_npcs", [])

	_log("Sequenz gestartet: „%s“ (Schritt %d/%d%s)" % [
		str(seq_data.get("name", "Sequenz")),
		start_flat + 1,
		story_flat_steps.size(),
		" · Nur gewählter Abschnitt" if single_section_only else "",
	])
	story_sequence_started.emit(active_story_sequence)
	story_audio_state_initialized.emit(pre_state.get("audio_tracks", {}))
	_enter_story_step(start_flat, true, pre_persist)
	state_changed.emit()
	return {
		"ok": true,
		"steps": story_flat_steps.size(),
		"start_flat_index": start_flat,
		"end_flat_index": story_section_end_flat_idx,
		"single_section_only": single_section_only,
	}


func _ensure_story_character_runtime_fields(cd: Dictionary) -> void:
	if not cd.has("walk_target"):
		cd["walk_target"] = cd.get("pos", Vector2(512.0, 580.0))
	if not cd.has("walk_path"):
		cd["walk_path"] = []
	if not cd.has("walk_path_idx"):
		cd["walk_path_idx"] = 1
	if not cd.has("walk_speed"):
		cd["walk_speed"] = 180.0
	if not cd.has("after_reach"):
		cd["after_reach"] = "stay"
	if not cd.has("visible"):
		cd["visible"] = true
	if not cd.has("alpha"):
		cd["alpha"] = 1.0
	if not cd.has("fading_out"):
		cd["fading_out"] = false
	if not cd.has("point_dialogs"):
		cd["point_dialogs"] = {}
	if not cd.has("start_delay_rem"):
		cd["start_delay_rem"] = 0.0
	if not cd.has("start_dialog_fired"):
		cd["start_dialog_fired"] = false
	if not cd.has("active_dialog_queue"):
		cd["active_dialog_queue"] = []
	if not cd.has("active_dialog_line"):
		cd["active_dialog_line"] = {}
	if not cd.has("active_dialog_timer"):
		cd["active_dialog_timer"] = 0.0
	if not cd.has("paused_for_dialog"):
		cd["paused_for_dialog"] = false
	if not cd.has("target_reached_pending_after"):
		cd["target_reached_pending_after"] = false
	if not cd.has("exiting_offscreen"):
		cd["exiting_offscreen"] = false
	if not cd.has("offscreen_exit_target"):
		cd["offscreen_exit_target"] = Vector2.ZERO
	if not cd.has("anim_elapsed_sec"):
		cd["anim_elapsed_sec"] = 0.0


func _queue_story_char_point_dialog(cd: Dictionary, point_key: String) -> bool:
	if point_key == "start":
		cd["start_dialog_fired"] = true
	var pmap: Dictionary = cd.get("point_dialogs", {})
	if not pmap.has(point_key):
		return false
	var lines: Array = pmap[point_key]
	if lines.is_empty():
		return false
	var q: Array = cd.get("active_dialog_queue", [])
	var added_any := false
	for ln in lines:
		if typeof(ln) == TYPE_DICTIONARY and not str((ln as Dictionary).get("text", "")).strip_edges().is_empty():
			q.append((ln as Dictionary).duplicate(true))
			added_any = true
	cd["active_dialog_queue"] = q
	if added_any and (cd.get("active_dialog_line", {}) as Dictionary).is_empty():
		_start_next_story_char_dialog_line(cd)
	return added_any


func _start_next_story_char_dialog_line(cd: Dictionary) -> bool:
	var q: Array = cd.get("active_dialog_queue", [])
	if q.is_empty():
		cd["active_dialog_line"] = {}
		cd["active_dialog_timer"] = 0.0
		cd["paused_for_dialog"] = false
		if bool(cd.get("is_walking", false)):
			var wpath: Array = cd.get("walk_path", [])
			var pidx := int(cd.get("walk_path_idx", 1))
			if pidx >= 0 and pidx < wpath.size():
				var cur_p: Vector2 = cd.get("pos", Vector2.ZERO)
				var nxt_p: Vector2 = wpath[pidx]
				cd["facing"] = StorySequenceDocument.compute_facing_from_delta(nxt_p - cur_p, str(cd.get("facing", "front")))
		if bool(cd.get("target_reached_pending_after", false)):
			_apply_story_char_after_reach(cd)
		return false
	var nxt: Dictionary = q.pop_front()
	cd["active_dialog_queue"] = q
	cd["active_dialog_line"] = nxt
	cd["active_dialog_timer"] = maxf(0.2, float(nxt.get("duration_sec", 3.0)))
	cd["paused_for_dialog"] = bool(nxt.get("pause_movement", true))
	var lf := str(nxt.get("facing", ""))
	if lf in ["front", "back", "left", "right"]:
		cd["facing"] = lf
	var vf := str(nxt.get("voice_file", "")).strip_edges()
	if not vf.is_empty():
		story_voice_requested.emit(vf, 100)
	return true


func _apply_story_char_after_reach(cd: Dictionary) -> void:
	cd["target_reached_pending_after"] = false
	var ar := str(cd.get("after_reach", "stay"))
	if ObjectNpcDocument.is_offscreen_exit_mode(ar):
		var cur_p: Vector2 = cd.get("pos", Vector2(512.0, 580.0))
		var exit_pt := ObjectNpcDocument.compute_offscreen_exit_point(cur_p, ar)
		cd["is_walking"] = false
		cd["exiting_offscreen"] = true
		cd["offscreen_exit_target"] = exit_pt
		cd["facing"] = StorySequenceDocument.compute_facing_from_delta(exit_pt - cur_p, str(cd.get("facing", "front")))
	elif ar == "hide_at_target":
		cd["visible"] = false
		cd["alpha"] = 0.0
	elif ar == "fade_out_at_target":
		cd["fading_out"] = true


func has_pending_story_actions() -> bool:
	## Liefert true, solange eine Figur oder ein ObjektNPC in diesem Abschnitt noch läuft,
	## einen Wegpunkt-Dialog spricht, auf Start-Verzögerung wartet, eine verzögerte ObjektNPC-Regel
	## ansteht oder ein zeitgesteuertes Szenen-Textfeld noch aktiv ist.
	if not _story_pending_onpc_controls.is_empty():
		return true
	var cur_step := get_current_story_step()
	for ft in cur_step.get("free_texts", []):
		if typeof(ft) != TYPE_DICTIONARY:
			continue
		var dly := maxf(0.0, float((ft as Dictionary).get("start_delay_sec", 0.0)))
		var dur := maxf(0.0, float((ft as Dictionary).get("duration_sec", 0.0)))
		if dur > 0.0 and story_step_elapsed_sec < dly + dur:
			return true
		elif dly > 0.0 and story_step_elapsed_sec < dly:
			return true
	for cid_k in story_characters.keys():
		var cd: Dictionary = story_characters[cid_k]
		if float(cd.get("start_delay_rem", 0.0)) > 0.0:
			return true
		if bool(cd.get("is_walking", false)) or bool(cd.get("exiting_offscreen", false)) or bool(cd.get("fading_out", false)):
			return true
		if not (cd.get("active_dialog_line", {}) as Dictionary).is_empty() or not (cd.get("active_dialog_queue", []) as Array).is_empty():
			return true
		if bool(cd.get("target_reached_pending_after", false)):
			return true
	for srt in story_object_npcs:
		if typeof(srt) == TYPE_DICTIONARY and ObjectNpcDocument.has_pending_runtime_work(srt):
			return true
	return false


func get_active_story_free_texts() -> Array[Dictionary]:
	## Liefert alle aktuell sichtbaren freien Szenen-/Ereignis-/Off-Stimmen-Textfelder (bis zu 5 pro Unterschritt).
	var out: Array[Dictionary] = []
	var step := get_current_story_step()
	if step.is_empty():
		return out
	for ft in step.get("free_texts", []):
		if typeof(ft) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = ft
		if str(d.get("text", "")).strip_edges().is_empty():
			continue
		var dly := maxf(0.0, float(d.get("start_delay_sec", 0.0)))
		var dur := maxf(0.0, float(d.get("duration_sec", 0.0)))
		if story_step_elapsed_sec + 0.0001 < dly:
			continue
		if dur > 0.0 and story_step_elapsed_sec >= dly + dur:
			continue
		out.append(d)
	return out


func _apply_story_object_npc_control(ctrl: Dictionary) -> int:
	## Wendet eine ObjektNPC-Steuerungsregel (keep / hide / restart) auf alle passenden laufenden ObjektNPCs an.
	var tmode := str(ctrl.get("target_mode", "group"))
	var tval := str(ctrl.get("target_value", "")).strip_edges()
	var act := str(ctrl.get("action", "keep"))
	if tval.is_empty() or act == "keep":
		return 0
	var affected := 0
	for srt in story_object_npcs:
		if typeof(srt) != TYPE_DICTIONARY:
			continue
		if not ObjectNpcDocument.matches_control_target(srt, tmode, tval):
			continue
		if act == "hide":
			ObjectNpcDocument.hide_runtime_state(srt)
			affected += 1
		elif act == "restart":
			ObjectNpcDocument.restart_runtime_state(srt)
			affected += 1
	return affected


func get_active_story_point_dialogs() -> Array[Dictionary]:
	## Liefert alle gerade aktiv sprechenden Figuren & ObjektNPCs (Wegpunkt-, Start- oder Flug-Dialoge)
	## zum direkten Zeichnen als Sprechblase über der Figur / dem ObjektNPC!
	var out: Array[Dictionary] = []
	for cid_k in story_characters.keys():
		var cd: Dictionary = story_characters[cid_k]
		var ln: Dictionary = cd.get("active_dialog_line", {})
		if ln.is_empty():
			continue
		var txt := str(ln.get("text", "")).strip_edges()
		if txt.is_empty():
			continue
		var cid := str(cd.get("character_id", cid_k))
		var col := str(ln.get("text_color", "")).strip_edges()
		var font_id := str(ln.get("font_id", "")).strip_edges()
		var font_size := int(ln.get("font_size", 0))
		var outline_col := "#000000"
		var outline_sz := 3
		if not cid.is_empty():
			var ch := CharacterDocument.find_character(bundle, cid)
			if not ch.is_empty():
				if col.is_empty():
					col = str(ch.get("text_color", ch.get("dialog_color", "#FFF1A8")))
				if font_id.is_empty():
					font_id = str(ch.get("dialog_font_id", ch.get("font_id", "")))
				if font_size <= 0:
					font_size = int(ch.get("dialog_font_size", 20))
				outline_col = str(ch.get("outline_color", ch.get("dialog_outline_color", "#000000")))
				outline_sz = int(ch.get("outline_size", ch.get("dialog_outline_size", 3)))
		if font_size <= 0:
			font_size = 20
		if col.is_empty():
			col = "#FFF1A8"
		var raw_cpos: Variant = ln.get("custom_pos", [])
		var cpos: Array = raw_cpos if (typeof(raw_cpos) == TYPE_ARRAY and (raw_cpos as Array).size() >= 2) else []
		out.append({
			"kind": "char",
			"id": cid,
			"name": str(cd.get("name", "Figur")),
			"pos": cd.get("pos", Vector2(512.0, 580.0)),
			"custom_pos": cpos,
			"text": txt,
			"color": col,
			"font_id": font_id,
			"font_size": clampi(font_size, 10, 56),
			"outline_color": outline_col,
			"outline_size": outline_sz,
			"voice_file": str(ln.get("voice_file", "")),
		})
	for srt in story_object_npcs:
		if typeof(srt) != TYPE_DICTIONARY:
			continue
		var ln: Dictionary = srt.get("active_dialog_line", {})
		if ln.is_empty():
			continue
		var txt := str(ln.get("text", "")).strip_edges()
		if txt.is_empty():
			continue
		var col := str(ln.get("text_color", "")).strip_edges()
		if col.is_empty():
			col = str(srt.get("text_color", "#67E8F9"))
		var ofsize := int(ln.get("font_size", 0))
		if ofsize <= 0:
			ofsize = 19
		var raw_ocpos: Variant = ln.get("custom_pos", [])
		var ocpos: Array = raw_ocpos if (typeof(raw_ocpos) == TYPE_ARRAY and (raw_ocpos as Array).size() >= 2) else []
		out.append({
			"kind": "onpc",
			"id": str(srt.get("id", "")),
			"name": str(srt.get("name", "ObjektNPC")),
			"pos": srt.get("pos", Vector2(512.0, 300.0)),
			"custom_pos": ocpos,
			"text": txt,
			"color": col,
			"font_id": str(ln.get("font_id", "")).strip_edges(),
			"font_size": clampi(ofsize, 10, 56),
			"outline_color": "#000000",
			"outline_size": 3,
			"voice_file": str(ln.get("voice_file", "")),
		})
	return out


func _enter_story_step(idx: int, preserve_preloaded_chars: bool = false, pre_persistent_onpcs: Array = []) -> void:
	story_step_index = idx
	story_step_elapsed_sec = 0.0
	_story_pending_onpc_controls.clear()
	var step := get_current_story_step()
	var adv := str(step.get("advance_mode", "click"))
	story_step_timer = maxf(0.1, float(step.get("duration_sec", 4.0))) if (adv == "timer" or adv == "both") else 0.0
	var ch_room := str(step.get("change_room_id", "")).strip_edges()
	if not ch_room.is_empty() and bundle.get("rooms", {}).has(ch_room):
		enter_room(ch_room, null, false, false)

	# 1. Eventuell noch laufende Bewegungen/Ausblendungen aus dem VORHERIGEN Schritt sauber abschließen
	for cid_k in story_characters.keys():
		var cd: Dictionary = story_characters[cid_k]
		_ensure_story_character_runtime_fields(cd)
		cd["active_dialog_line"] = {}
		cd["active_dialog_queue"] = []
		cd["active_dialog_timer"] = 0.0
		cd["paused_for_dialog"] = false
		cd["start_delay_rem"] = 0.0
		cd["target_reached_pending_after"] = false
		if bool(cd.get("exiting_offscreen", false)):
			cd["pos"] = cd.get("offscreen_exit_target", cd.get("pos", Vector2(512, 580)))
			cd["exiting_offscreen"] = false
			cd["visible"] = false
			cd["alpha"] = 0.0
		elif bool(cd.get("is_walking", false)):
			cd["pos"] = cd.get("walk_target", cd.get("pos", Vector2(512, 580)))
			cd["is_walking"] = false
			var prev_ar := str(cd.get("after_reach", "stay"))
			if prev_ar == "hide_at_target" or prev_ar == "fade_out_at_target" or ObjectNpcDocument.is_offscreen_exit_mode(prev_ar):
				cd["visible"] = false
				cd["alpha"] = 0.0
				cd["fading_out"] = false
		elif bool(cd.get("fading_out", false)):
			cd["visible"] = false
			cd["alpha"] = 0.0
			cd["fading_out"] = false

	# 2. Beim ersten Unterschritt eines Hauptschritts Grundfiguren laden (sofern nicht vorgeladen)
	if bool(step.get("is_first_in_main", false)) and not preserve_preloaded_chars:
		story_characters.clear()
		for sc in step.get("scene_characters", []):
			if typeof(sc) != TYPE_DICTIONARY:
				continue
			var cid := str(sc.get("character_id", ""))
			if cid.is_empty():
				continue
			var sp: Array = sc.get("start_pos", [512.0, 580.0])
			var entry := {
				"character_id": cid,
				"name": str(sc.get("name", "Figur")),
				"pos": Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(512.0, 580.0),
				"facing": str(sc.get("start_facing", "front")),
				"is_walking": false,
				"walk_target": Vector2.ZERO,
				"walk_path": [],
				"walk_path_idx": 1,
				"walk_speed": 180.0,
				"after_reach": "stay",
				"visible": true,
				"alpha": 1.0,
				"fading_out": false,
			}
			_ensure_story_character_runtime_fields(entry)
			story_characters[cid] = entry

	# 3. Unterschritt-eigene Änderungen anwenden (added_characters, removed_characters, char_start_overrides, char_facing_overrides)!
	StorySequenceDocument._apply_substep_char_entry_changes(story_characters, step)
	for ck in story_characters.keys():
		if typeof(story_characters[ck]) == TYPE_DICTIONARY:
			_ensure_story_character_runtime_fields(story_characters[ck])

	# 4. ObjektNPCs dieses Haupt-/Unterschritts initialisieren (inkl. persist_across_substeps z. B. Schneeflocken 2.3 -> 2.4!)
	if bool(step.get("is_first_in_main", false)) or preserve_preloaded_chars:
		story_object_npcs.clear()
		for mo in step.get("main_object_npcs", []):
			if typeof(mo) == TYPE_DICTIONARY:
				var mrt := ObjectNpcDocument.create_runtime_state(mo, "A", true, false)
				mrt["_from_main_step"] = true
				story_object_npcs.append(mrt)
		for po in pre_persistent_onpcs:
			if typeof(po) == TYPE_DICTIONARY:
				var pid := str((po as Dictionary).get("id", ""))
				var exists := false
				for ex_rt in story_object_npcs:
					if str(ex_rt.get("id", "")) == pid:
						exists = true
						break
				if not exists:
					var prt := ObjectNpcDocument.create_runtime_state(po, "A", true, false)
					story_object_npcs.append(prt)
	else:
		# Beim Übergang innerhalb derselben Szene: Hauptschritt-ObjektNPCs & durchlaufende ObjektNPCs behalten!
		var kept: Array[Dictionary] = []
		for ex_rt in story_object_npcs:
			if bool(ex_rt.get("_from_main_step", false)) or bool(ex_rt.get("persist_across_substeps", false)):
				kept.append(ex_rt)
		story_object_npcs = kept

	for so in step.get("sub_object_npcs", []):
		if typeof(so) == TYPE_DICTIONARY:
			var sid := str(so.get("id", ""))
			var replaced := false
			for i in range(story_object_npcs.size()):
				if str(story_object_npcs[i].get("id", "")) == sid:
					story_object_npcs[i] = ObjectNpcDocument.create_runtime_state(so, "A", true, false)
					replaced = true
					break
			if not replaced:
				story_object_npcs.append(ObjectNpcDocument.create_runtime_state(so, "A", true, false))

	# 4b. Steuerungsregeln dieses Unterschritts für bestehende/dauerhafte ObjektNPCs (keep / hide / restart, optional verzögert!)
	for ctrl_v in step.get("object_npc_controls", []):
		if typeof(ctrl_v) != TYPE_DICTIONARY:
			continue
		var ctrl: Dictionary = (ctrl_v as Dictionary).duplicate(true)
		var dly := maxf(0.0, float(ctrl.get("delay_sec", 0.0)))
		if dly <= 0.001:
			_apply_story_object_npc_control(ctrl)
		else:
			ctrl["remaining_sec"] = dly
			_story_pending_onpc_controls.append(ctrl)

	# Sofort fällige Start-Sprachdateien von ObjektNPCs auslösen
	for srt in story_object_npcs:
		var pvf := str(srt.get("pending_voice_file", "")).strip_edges()
		if not pvf.is_empty():
			srt["pending_voice_file"] = ""
			story_voice_requested.emit(pvf, 100)

	# 5. Jede Spielfigur & jeder NPC im Abschnitt führt seine EIGENE unabhängige Aktion, Laufbahn & Wegpunkt-Dialoge aus!
	var step_motions := StorySequenceDocument.get_substep_actor_motions(step)
	for aid_k in step_motions.keys():
		var aid := str(aid_k).strip_edges()
		var md: Dictionary = step_motions[aid_k]
		var act := str(md.get("action", "none"))
		var pmap: Dictionary = ObjectNpcDocument.normalize_point_dialogs(md.get("point_dialogs", {}))
		if aid.is_empty() or (act == "none" and pmap.is_empty()):
			continue
		if not story_characters.has(aid):
			var ch_def := CharacterDocument.find_character(bundle, aid)
			var new_actor := {
				"character_id": aid,
				"name": str(ch_def.get("name", "Figur")),
				"pos": Vector2(512.0, 580.0),
				"facing": "front",
				"is_walking": false,
				"walk_target": Vector2(512.0, 580.0),
				"walk_path": [],
				"walk_path_idx": 1,
				"walk_speed": 180.0,
				"after_reach": "stay",
				"visible": true,
				"alpha": 1.0,
				"fading_out": false,
			}
			_ensure_story_character_runtime_fields(new_actor)
			story_characters[aid] = new_actor
		var actor: Dictionary = story_characters[aid]
		_ensure_story_character_runtime_fields(actor)
		actor["visible"] = true
		actor["alpha"] = 1.0
		actor["fading_out"] = false
		actor["exiting_offscreen"] = false
		actor["point_dialogs"] = pmap
		var delay_s := maxf(0.0, float(md.get("start_delay_sec", 0.0)))
		actor["start_delay_rem"] = delay_s
		actor["start_dialog_fired"] = false
		actor["active_dialog_queue"] = []
		actor["active_dialog_line"] = {}
		actor["active_dialog_timer"] = 0.0
		actor["paused_for_dialog"] = false
		actor["target_reached_pending_after"] = false

		if act == "stand_look" or act == "none":
			if act == "stand_look":
				actor["facing"] = str(md.get("facing", "front"))
			actor["is_walking"] = false
			if delay_s <= 0.0:
				_queue_story_char_point_dialog(actor, "start")
		elif act == "walk_to":
			var tp: Array = md.get("target_pos", [640.0, 580.0])
			var target_v := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(640.0, 580.0)
			var cur_pos: Vector2 = actor.get("pos", Vector2(512.0, 580.0))
			var prof := str(md.get("path_profile", "straight"))
			var wps: Array = md.get("waypoints", [])
			var full_path := ObjectNpcDocument.build_full_path_points(cur_pos, target_v, prof, wps)
			actor["walk_target"] = target_v
			actor["walk_path"] = full_path
			actor["walk_path_idx"] = 1
			actor["walk_speed"] = maxf(20.0, float(md.get("walk_speed", 180.0)))
			actor["after_reach"] = str(md.get("after_reach", "stay"))
			var first_next: Vector2 = full_path[1] if full_path.size() > 1 else target_v
			actor["facing"] = StorySequenceDocument.compute_facing_from_delta(first_next - cur_pos, str(actor.get("facing", "front")))
			actor["is_walking"] = (full_path.size() >= 2 and (cur_pos.distance_to(target_v) > 2.0 or full_path.size() > 2))
			if delay_s <= 0.0:
				_queue_story_char_point_dialog(actor, "start")
				if not bool(actor["is_walking"]):
					if _queue_story_char_point_dialog(actor, "target"):
						actor["target_reached_pending_after"] = true
					else:
						_apply_story_char_after_reach(actor)

	story_step_changed.emit(step)


func advance_story_sequence(force_skip_dialogs: bool = false) -> bool:
	if not is_story_sequence_active():
		return false
	if not story_black_fade_state.is_empty() and _story_pending_next_idx >= 0:
		var target_i := _story_pending_next_idx
		_story_pending_next_idx = -1
		story_black_fade_state = ""
		story_black_fade_alpha = 0.0
		_enter_story_step(target_i, false)
		state_changed.emit()
		return true

	# Zuerst aktive Wegpunkt-/Startpunkt-/Flug-Dialogzeilen per „Weiter“ weiterschalten,
	# statt den kompletten Abschnitt vorschnell zu überspringen!
	if not force_skip_dialogs:
		var advanced_dialog := false
		for cid_k in story_characters.keys():
			var cd: Dictionary = story_characters[cid_k]
			if not (cd.get("active_dialog_line", {}) as Dictionary).is_empty():
				_start_next_story_char_dialog_line(cd)
				advanced_dialog = true
		for srt in story_object_npcs:
			if typeof(srt) == TYPE_DICTIONARY and ObjectNpcDocument.advance_runtime_dialog(srt):
				var pvf := str(srt.get("pending_voice_file", "")).strip_edges()
				if not pvf.is_empty():
					srt["pending_voice_file"] = ""
					story_voice_requested.emit(pvf, 100)
				advanced_dialog = true
		if advanced_dialog:
			state_changed.emit()
			return true

	var cur_step := get_current_story_step()
	var next_idx := story_step_index + 1
	var stop_now := story_single_section_only and (story_step_index >= story_section_end_flat_idx)
	if not stop_now and next_idx < story_flat_steps.size():
		if bool(cur_step.get("fade_after_this_step", false)):
			_story_pending_next_idx = next_idx
			story_black_fade_state = "out"
			story_black_fade_alpha = 0.0
			story_step_timer = 0.0
			state_changed.emit()
			return true
		_enter_story_step(next_idx, false)
		state_changed.emit()
		return true

	# Sequenz sauber beenden und Aktionssperre freigeben!
	var finished_seq := active_story_sequence.duplicate(true)
	var ret_mode := story_return_mode
	var was_single := story_single_section_only
	active_story_sequence = {}
	story_flat_steps.clear()
	story_characters.clear()
	story_object_npcs.clear()
	story_step_index = -1
	story_step_timer = 0.0
	story_return_mode = ""
	story_single_section_only = false
	story_section_end_flat_idx = -1
	story_black_fade_state = ""
	story_black_fade_alpha = 0.0
	_story_pending_next_idx = -1
	if _story_lock_token > 0 and lock_manager != null:
		lock_manager.release_lock(_story_lock_token)
	_story_lock_token = -1
	story_sequence_finished.emit(finished_seq)

	var chap_id := str(save_data.get("current_chapter_id", ""))
	if was_single or ret_mode == "single_section":
		_log("Einzel-Abschnitt-Test abgeschlossen – Rückkehr in den Editor.")
		single_section_test_finished.emit()
	elif ret_mode == "prolog":
		var target_room := str(save_data.get("current_room_id", ""))
		phase = "gameplay"
		phase_changed.emit(phase, chap_id)
		enter_room(target_room, null, false)
	elif ret_mode == "epilog_only":
		phase = "game_completed"
		phase_changed.emit(phase, chap_id)
		_log("Epilog-Test sauber abgeschlossen.")
		epilog_test_finished.emit()
		game_completed.emit()
	elif ret_mode == "epilog":
		_advance_after_epilog()
	state_changed.emit()
	return false


func advance_active_dialog_or_sequence() -> Dictionary:
	if dialog_runner.is_active:
		return advance_dialog()
	if is_story_sequence_active():
		var more := advance_story_sequence()
		return {"ok": true, "finished": not more}
	return {}


func _start_session(
	project_bundle: Dictionary,
	options: Dictionary,
	test_mode: bool,
	p_lock_manager: Node,
	p_save_root_dir: String
) -> Dictionary:
	_pending_interaction.clear()
	_abort_running_actions()
	bundle = project_bundle
	lock_manager = p_lock_manager
	is_test_mode = test_mode
	save_root_dir = p_save_root_dir if not p_save_root_dir.is_empty() else str(bundle.get("project_dir", ""))
	event_log.clear()

	var test_cfg: Dictionary = bundle.get("config", {}).get("test_mode_settings", {})
	auto_save_on_room_change = bool(options.get("auto_save_on_room_change", test_cfg.get("auto_save_on_room_change", true))) if test_mode else false
	auto_save_on_major_event = bool(options.get("auto_save_on_major_event", test_cfg.get("auto_save_on_major_event", true))) if test_mode else false
	max_auto_snapshots = int(test_cfg.get("max_auto_snapshots", 50))
	skip_prolog_in_test = bool(options.get("skip_prolog", true if test_mode else false))
	skip_epilog_in_test = bool(options.get("skip_epilog", false))
	_epilog_only_mode = bool(options.get("epilog_only", false))

	var chapter: Dictionary
	var req_chap := str(options.get("chapter_id", "")).strip_edges()
	if not req_chap.is_empty():
		chapter = ChapterDocument.find_chapter(bundle, req_chap)
	if chapter.is_empty():
		chapter = ChapterDocument.get_start_chapter(bundle)
	if chapter.is_empty():
		return {"ok": false, "error": "Kein Kapitel im Projekt vorhanden."}

	var chap_id := str(chapter["id"])
	var req_room := str(options.get("room_id", "")).strip_edges()
	var use_hero_start := bool(options.get("use_hero_start_room", false))
	var target_room := ""
	if use_hero_start:
		target_room = CharacterDocument.get_hero_start_room_id(bundle)
	elif not req_room.is_empty() and bundle.get("rooms", {}).has(req_room):
		target_room = req_room
	else:
		target_room = CharacterDocument.get_hero_start_room_id(bundle)
	if target_room.is_empty() or not bundle.get("rooms", {}).has(target_room):
		target_room = ChapterDocument.resolve_chapter_start_room(bundle, chapter)
	if target_room.is_empty():
		return {"ok": false, "error": "Kein gültiger Startraum im Projekt vorhanden."}

	save_data = StateSchema.create_empty_save(
		"test_manual" if test_mode else "player_slot",
		chap_id,
		target_room,
		"Teststart" if test_mode else "Neues Spiel",
		0 if test_mode else 1
	)
	save_data["player"]["character_id"] = _find_playable_character_id()
	InventoryService.initialize_runtime_item_states(bundle, save_data)

	# Laufgeschwindigkeit aus Startmenü / Optionen anwenden
	var walk_speed_key := str(options.get("walk_speed", StartMenuDocument.ensure_startmenu(bundle).get("default_walk_speed", "medium")))
	mover.walk_speed = StartMenuDocument.get_walk_speed_px(walk_speed_key)

	# Optionales Start-Inventar & Start-Flags im Testmodus (verändert niemals das Projekt!)
	var start_inv: Array = options.get("starting_inventory", [])
	for raw_iid in start_inv:
		var iid := str(raw_iid)
		if iid.is_empty():
			continue
		if not save_data["player"]["inventory_item_ids"].has(iid):
			save_data["player"]["inventory_item_ids"].append(iid)
		var ist := InventoryService.get_item_state(bundle, save_data, iid)
		if not ist.is_empty():
			ist["status"] = "in_inventory"
			ist["room_id"] = ""

	var init_flags: Dictionary = options.get("initial_flags", {})
	for fk in init_flags.keys():
		save_data["global_state"]["flags"][str(fk)] = init_flags[fk]

	is_active = true
	_log("Sitzung gestartet (%s): Kapitel „%s“, Zielraum „%s“." % [
		"Testmodus" if test_mode else "Normalmodus",
		str(chapter.get("title", chap_id)),
		target_room,
	])

	if _epilog_only_mode:
		enter_room(target_room, null, false, false)
		trigger_chapter_epilog()
		state_changed.emit()
		return {"ok": true, "chapter_id": chap_id, "room_id": target_room, "phase": phase}

	if not skip_prolog_in_test:
		var story_prolog := StorySequenceDocument.get_chapter_prolog(bundle, chap_id)
		if not StorySequenceDocument.flatten_playback_steps(story_prolog).is_empty():
			save_data["current_chapter_id"] = chap_id
			save_data["current_room_id"] = target_room
			start_story_sequence(story_prolog, "prolog")
			state_changed.emit()
			return {"ok": true, "chapter_id": chap_id, "room_id": target_room, "phase": phase}

	var prolog_id := str(chapter.get("prolog_cutscene_id", "")).strip_edges()
	if not prolog_id.is_empty() and not skip_prolog_in_test:
		_start_chapter_prolog(chap_id, prolog_id, target_room)
	else:
		phase = "gameplay"
		phase_changed.emit(phase, chap_id)
		enter_room(target_room)

	state_changed.emit()
	return {"ok": true, "chapter_id": chap_id, "room_id": target_room, "phase": phase}


func enter_room(
	room_id: String,
	custom_spawn: Variant = null,
	allow_enter_cutscene: bool = true,
	allow_auto_save: bool = true
) -> Dictionary:
	_pending_interaction.clear()
	_pending_return_to_start = false
	var rooms: Dictionary = bundle.get("rooms", {})
	if not rooms.has(room_id):
		return {"ok": false, "error": "Raum nicht gefunden: %s" % room_id}

	save_data["current_room_id"] = room_id
	var rstate := StateSchema.ensure_room_state(save_data, room_id)
	rstate["visited"] = true
	var room_data: Dictionary = rooms[room_id]
	var flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
	var manual_prev := str(rstate.get("active_room_state", "A"))
	var active_sk := RoomDocument.evaluate_active_room_state(room_data, flags, manual_prev if not manual_prev.is_empty() else "A")
	rstate["active_room_state"] = active_sk

	if not RoomDocument.get_persist_background_state(room_data):
		rstate["active_background_variant_id"] = "default"
	elif str(rstate.get("active_background_variant_id", "")).is_empty():
		rstate["active_background_variant_id"] = "default"

	var obj_states: Dictionary = rstate.get("object_states", {})
	for obj in room_data.get("objects", []):
		if typeof(obj) == TYPE_DICTIONARY and not bool(obj.get("persist_state", true)):
			var oid := str(obj.get("id", ""))
			if obj_states.has(oid):
				obj_states[oid]["state"] = int(obj.get("default_state", 0))

	# Strikte Raum-Isolation: immer nur den Zustand dieses Raumes wiederherstellen
	active_room_restore = SaveManager.build_isolated_room_restore(save_data, room_id)

	navigation.build_from_room(room_data, 16, active_sk)

	# Nur ObjektNPCs laden, die im aktiven Kulissen-Zustand (A–H) aktiv sind!
	_rebuild_room_object_npcs(room_data, active_sk)

	var spawn := _resolve_spawn_position(room_data, custom_spawn)
	var ps := RoomDocument.get_player_start(room_data)
	var facing := str(ps.get("facing", save_data["player"].get("facing", "front")))
	mover.set_start_position(spawn, facing)
	save_data["player"]["position"] = [roundf(spawn.x), roundf(spawn.y)]
	save_data["player"]["facing"] = facing

	_log("Raum betreten: %s (%s, Zustand %s)" % [str(room_data.get("name", room_id)), room_id, active_sk])
	room_entered.emit(room_id, active_room_restore)

	if is_test_mode and allow_auto_save and auto_save_on_room_change and not save_root_dir.is_empty():
		var snap := SaveManager.save_test_snapshot(
			save_root_dir, save_data, "Auto: %s" % str(room_data.get("name", room_id)), true, max_auto_snapshots
		)
		if snap["ok"]:
			_last_auto_snapshot_path = str(snap["path"])
			snapshot_created.emit(snap)

	if allow_enter_cutscene and not cutscene_runner.is_running:
		var match_cut := CutsceneRunner.find_matching_cutscene(bundle, save_data, "enter_room", room_id)
		if not match_cut.is_empty():
			var cid := str(match_cut["id"])
			_log("Zwischensequenz ausgelöst (Raum betreten): %s" % str(match_cut.get("name", cid)))
			cutscene_runner.start_cutscene(bundle, save_data, cid, lock_manager, dialog_runner)

	state_changed.emit()
	return {"ok": true, "room_id": room_id, "active_room_state": active_sk, "restore_payload": active_room_restore}


func _rebuild_room_object_npcs(room_data: Dictionary, state_key: String) -> void:
	room_object_npcs.clear()
	for onpc in RoomDocument.get_object_npcs(room_data):
		if typeof(onpc) == TYPE_DICTIONARY and RoomDocument.is_active_in_room_state(onpc, state_key):
			room_object_npcs.append(ObjectNpcDocument.create_runtime_state(onpc, state_key, false))


func refresh_room_state_from_flags() -> String:
	var rid := str(save_data.get("current_room_id", ""))
	if rid.is_empty() or not bundle.get("rooms", {}).has(rid):
		return "A"
	var room_data: Dictionary = bundle["rooms"][rid]
	var rstate := StateSchema.ensure_room_state(save_data, rid)
	var flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
	var prev_sk := str(rstate.get("active_room_state", "A"))
	var next_sk := RoomDocument.evaluate_active_room_state(room_data, flags, prev_sk)
	if next_sk != prev_sk:
		rstate["active_room_state"] = next_sk
		navigation.build_from_room(room_data, 16, next_sk)
		_rebuild_room_object_npcs(room_data, next_sk)
		refresh_active_room_restore()
		state_changed.emit()
	return next_sk


func trigger_room_object_npc(obj_npc_id: String, with_item_id: String = "") -> bool:
	for rt in room_object_npcs:
		if str(rt.get("id", "")) != obj_npc_id:
			continue
		var trig := str(rt.get("trigger", "on_enter"))
		if trig == "on_click" and with_item_id.is_empty():
			return ObjectNpcDocument.trigger_runtime_state(rt)
		if trig == "on_use_item":
			var req_item := str(rt.get("required_item_id", "")).strip_edges()
			if req_item.is_empty() or req_item == with_item_id:
				return ObjectNpcDocument.trigger_runtime_state(rt)
	return false


func get_active_room_state_key() -> String:
	var rid := str(save_data.get("current_room_id", ""))
	if rid.is_empty():
		return "A"
	var rstate := StateSchema.ensure_room_state(save_data, rid)
	return RoomDocument.normalize_state_key(str(rstate.get("active_room_state", "A")))


func set_room_state_key(room_id: String, state_key: String) -> bool:
	## Schaltet einen Raum dauerhaft zwischen Zustand A, B, C und D um (eigenes Bild + eigene Walkmap).
	if not bundle.get("rooms", {}).has(room_id):
		return false
	var clean_key := RoomDocument.normalize_state_key(state_key)
	var rstate := StateSchema.ensure_room_state(save_data, room_id)
	rstate["active_room_state"] = clean_key
	if str(save_data.get("current_room_id", "")) == room_id:
		navigation.build_from_room(bundle["rooms"][room_id], 16, clean_key)
		refresh_active_room_restore()
		state_changed.emit()
	_log("Raum „%s“ dauerhaft auf Zustand %s umgeschaltet." % [room_id, clean_key])
	return true


func walk_to_exit_and_transition(exit_id: String) -> Dictionary:
	## Klassischer Ausgangs-Übergang: Figur läuft zuerst zum Zielpunkt des Ausgangs,
	## prüft eine eventuelle Weg-Blockade (NPC, Objekt-Feld oder Ausgang selbst),
	## spricht bei Blockade den Weigerungstext, setzt optional ein Flag und läuft zum Startpunkt zurück;
	## ansonsten blendet ein schwarzes 1024×768-Bild kurz ein & aus und lädt den Zielraum.
	if not is_active or phase != "gameplay":
		return {"ok": false, "error": "Ausgang aktuell nicht aktiv."}
	if lock_manager != null and lock_manager.is_locked():
		return {"ok": false, "blocked_by_lock": true, "error": "Aktion gesperrt."}
	var room := get_current_room()
	var ex := RoomDocument.find_exit(room, exit_id)
	if ex.is_empty():
		return {"ok": false, "error": "Ausgang nicht gefunden: %s" % exit_id}

	# Allgemeine Weg-Blockade prüfen (NPC, Objekt-Feld oder Ausgang selbst im aktuellen Zustand A–H!)
	var flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
	var block := RoomDocument.evaluate_exit_blockade(room, exit_id, get_active_room_state_key(), flags)
	if bool(block.get("blocked", false)):
		return _execute_exit_blockade(room, block)

	var linked_cid := str(ex.get("linked_cutscene_id", "")).strip_edges()
	if not linked_cid.is_empty():
		var cseq := StorySequenceDocument.find_named_cutscene(bundle, linked_cid)
		if not cseq.is_empty():
			return start_story_sequence(cseq, "cutscene")
	var target_room := str(ex.get("target_room_id", "")).strip_edges()
	var is_epilog_exit := (target_room == "__epilog__" or bool(ex.get("triggers_epilog", false)))
	if is_epilog_exit:
		target_room = "__epilog__"
	elif target_room.is_empty() or not bundle.get("rooms", {}).has(target_room):
		return {"ok": false, "error": "Für diesen Ausgang ist noch kein gültiger Zielraum gewählt."}
	var wt: Array = ex.get("walk_target", [512, 580])
	var walk_pos := Vector2(float(wt[0]), float(wt[1])) if wt.size() >= 2 else mover.position
	var target_facing := str(ex.get("target_facing", "front"))

	_pending_interaction.clear()
	var path := navigation.find_path(mover.position, walk_pos, true)
	if path.size() >= 2 and mover.position.distance_to(path[path.size() - 1]) > 26.0:
		_pending_interaction = {
			"kind": "exit_transition",
			"exit_id": exit_id,
			"target_room_id": target_room,
			"target_facing": target_facing,
		}
		mover.start_path(path)
		state_changed.emit()
		return {"ok": true, "walking_to_exit": true, "target_room_id": target_room}

	_begin_room_fade_transition(target_room, target_facing)
	return {"ok": true, "fading_to_room": true, "target_room_id": target_room}


func _execute_exit_blockade(room: Dictionary, block: Dictionary) -> Dictionary:
	mover.stop()
	_pending_interaction.clear()
	var sflag := str(block.get("set_flag", "")).strip_edges()
	if not sflag.is_empty():
		save_data["global_state"]["flags"][sflag] = block.get("set_flag_value", true)
		_log("Weg-Blockade setzt Flag „%s“ = %s." % [sflag, str(block.get("set_flag_value", true))])

	var refusal := str(block.get("refusal_text", "Hier komme ich nicht vorbei.")).strip_edges()
	var lines: Array[String] = []
	for raw_ln in refusal.split("\n"):
		var t := raw_ln.strip_edges()
		if not t.is_empty():
			lines.append(t)

	var ret_start := bool(block.get("return_to_start", true))
	var player_id := str(save_data.get("player", {}).get("character_id", _find_playable_character_id()))
	if not lines.is_empty():
		_pending_return_to_start = ret_start
		dialog_runner.start_inline_lines(bundle, save_data, player_id, lines, _collect_character_positions(), lock_manager, "blockade_" + str(block.get("blocker_id", "exit")))
	elif ret_start:
		_start_return_to_room_start()

	refresh_room_state_from_flags()
	state_changed.emit()
	return {
		"ok": true,
		"blocked": true,
		"blocker_id": str(block.get("blocker_id", "")),
		"refusal_text": refusal,
		"set_flag": sflag,
		"return_to_start": ret_start,
	}


func _start_return_to_room_start() -> void:
	var room := get_current_room()
	if room.is_empty():
		return
	var ps := RoomDocument.get_player_start(room)
	var pa: Array = ps.get("position", [512.0, 580.0])
	var start_pos := Vector2(float(pa[0]), float(pa[1])) if pa.size() >= 2 else Vector2(512.0, 580.0)
	var path := navigation.find_path(mover.position, start_pos, true)
	if path.size() >= 2:
		mover.start_path(path)
	else:
		mover.set_start_position(start_pos, str(ps.get("facing", "front")))
		save_data["player"]["position"] = [roundf(start_pos.x), roundf(start_pos.y)]
		save_data["player"]["facing"] = mover.facing
	state_changed.emit()


func _begin_room_fade_transition(target_room_id: String, target_facing: String = "front") -> void:
	_fade_state = "out"
	_fade_target_room_id = target_room_id
	_fade_target_facing = target_facing
	room_fade_alpha = maxf(room_fade_alpha, 0.02)
	state_changed.emit()


func get_active_background_variant_id() -> String:
	var rid := str(save_data.get("current_room_id", ""))
	if rid.is_empty():
		return "default"
	var rstate := StateSchema.ensure_room_state(save_data, rid)
	var vid := str(rstate.get("active_background_variant_id", "default")).strip_edges()
	return vid if not vid.is_empty() else "default"


func refresh_active_room_restore() -> void:
	var rid := str(save_data.get("current_room_id", ""))
	if not rid.is_empty():
		active_room_restore = SaveManager.build_isolated_room_restore(save_data, rid)


func has_rule_for_target(trigger: String, target_id: String, with_item_id: String = "") -> bool:
	if not is_active or target_id.is_empty():
		return false
	var room_id := str(save_data.get("current_room_id", ""))
	for rule in EventDocument.get_rules(bundle):
		var r_room := str(rule.get("room_id", ""))
		if not r_room.is_empty() and r_room != room_id:
			continue
		if str(rule.get("trigger", "")) != trigger:
			continue
		var r_target := str(rule.get("target_id", ""))
		if not r_target.is_empty() and r_target != target_id:
			continue
		var r_item := str(rule.get("with_item_id", ""))
		if not r_item.is_empty() and r_item != with_item_id:
			continue
		return true
	return false


func get_target_walk_position(target_id: String, hit_kind: String, fallback_pos: Vector2) -> Vector2:
	var room := get_current_room()
	if hit_kind == "object":
		var obj := RoomDocument.find_object(room, target_id)
		if not obj.is_empty():
			var hr: Array = obj.get("hotspot_rect", [])
			if hr.size() == 4:
				return Vector2(float(hr[0]) + float(hr[2]) * 0.5, float(hr[1]) + float(hr[3]))
			var poly: Array = obj.get("interaction_polygon", [])
			if poly.size() >= 3:
				var sx := 0.0
				var max_y := -1e9
				for pt in poly:
					if typeof(pt) == TYPE_ARRAY and pt.size() >= 2:
						sx += float(pt[0])
						max_y = maxf(max_y, float(pt[1]))
				return Vector2(sx / float(poly.size()), max_y)
			var pos_arr: Array = obj.get("position", [fallback_pos.x, fallback_pos.y])
			return Vector2(float(pos_arr[0]), float(pos_arr[1]))
	elif hit_kind == "npc":
		var active_sk := get_active_room_state_key()
		for npc in RoomDocument.get_npcs(room):
			if typeof(npc) != TYPE_DICTIONARY or not RoomDocument.is_active_in_room_state(npc, active_sk):
				continue
			if str(npc.get("id", "")) == target_id or str(npc.get("character_id", "")) == target_id:
				var tf := RoomDocument.get_entry_transform_for_state(npc, active_sk)
				var pa: Array = tf.get("position", [fallback_pos.x, fallback_pos.y])
				var np := Vector2(float(pa[0]), float(pa[1])) if pa.size() >= 2 else fallback_pos
				var dir_x := -56.0 if mover.position.x < np.x else 56.0
				return Vector2(np.x + dir_x, np.y)
		for pc in room.get("placed_characters", []):
			if typeof(pc) == TYPE_DICTIONARY and str(pc.get("character_id", "")) == target_id:
				var pa: Array = pc.get("position", [fallback_pos.x, fallback_pos.y])
				var np := Vector2(float(pa[0]), float(pa[1]))
				var dir_x := -48.0 if mover.position.x < np.x else 48.0
				return Vector2(np.x + dir_x, np.y)
	elif hit_kind == "item":
		var ist := InventoryService.get_item_state(bundle, save_data, target_id)
		var pa: Array = ist.get("position", [fallback_pos.x, fallback_pos.y])
		if pa.size() >= 2:
			return Vector2(float(pa[0]), float(pa[1]))
	return fallback_pos


func click_walk_to(logical_pos: Vector2) -> Dictionary:
	if not is_active or phase != "gameplay":
		return {"ok": false, "error": "Bewegung aktuell nicht aktiv."}
	if lock_manager != null and lock_manager.is_locked():
		return {"ok": false, "blocked_by_lock": true, "error": "Bewegung gesperrt: %s" % lock_manager.get_active_reason()}
	_pending_interaction.clear()
	var path := navigation.find_path(mover.position, logical_pos)
	if path.is_empty():
		return {"ok": false, "error": "Kein begehbarer Weg gefunden."}
	mover.start_path(path)
	state_changed.emit()
	return {"ok": true, "waypoints": path.size()}


func walk_and_perform_verb(
	verb: String,
	target_id: String,
	target_pos: Vector2,
	with_item_id: String = ""
) -> Dictionary:
	## Klassisches Point-and-Click-Verhalten:
	## - Beim Anschauen ("look") wird sofort geschaut/gesprochen.
	## - Bei physischen Aktionen (Gehen zu Durchgang/Tunnel, Nehmen, Benutzen, Öffnen, Schließen, Reden)
	##   läuft die Spielfigur zuerst flüssig per A* zum Zielobjekt und führt die Aktion ERST bei Ankunft aus!
	if not is_active or phase != "gameplay":
		return {"ok": false, "error": "Interaktion aktuell nicht aktiv."}
	if lock_manager != null and lock_manager.is_locked():
		return {"ok": false, "blocked_by_lock": true, "error": "Aktion gesperrt: %s" % lock_manager.get_active_reason()}

	_pending_interaction.clear()
	if verb == "look":
		mover.stop()
		if absf(target_pos.x - mover.position.x) > 12.0:
			mover.facing = "right" if target_pos.x > mover.position.x else "left"
			save_data["player"]["facing"] = mover.facing
		return perform_verb(verb, target_id, with_item_id)

	var path := navigation.find_path(mover.position, target_pos, true)
	if path.size() >= 2:
		var goal := path[path.size() - 1]
		if mover.position.distance_to(goal) > 26.0:
			_pending_interaction = {
				"verb": verb,
				"target_id": target_id,
				"with_item_id": with_item_id,
			}
			mover.start_path(path)
			state_changed.emit()
			return {"ok": true, "walking_to_target": true, "waypoints": path.size()}

	return perform_verb(verb, target_id, with_item_id)


func perform_verb(verb: String, target_id: String, with_item_id: String = "") -> Dictionary:
	if not is_active or phase != "gameplay":
		return {"ok": false, "error": "Interaktion aktuell nicht aktiv."}
	var room_id := str(save_data.get("current_room_id", ""))
	var res := interaction_engine.perform_action(
		bundle, save_data, room_id, verb, target_id, with_item_id, lock_manager, dialog_runner, _collect_character_positions()
	)
	if bool(res.get("blocked_by_lock", false)):
		_log("Aktion „%s“ gesperrt (laufende Aktion: %s)." % [verb, str(res.get("active_lock_reason", ""))])
		return res

	if bool(res.get("ok", false)):
		_log("Aktion ausgeführt: %s auf %s" % [verb, target_id])
		if bool(res.get("triggered_epilog", false)):
			trigger_chapter_epilog()
		else:
			var changed_room := str(res.get("room_changed_to", ""))
			if not changed_room.is_empty():
				enter_room(changed_room)
			else:
				refresh_room_state_from_flags()
				refresh_active_room_restore()
				if is_test_mode and auto_save_on_major_event and not save_root_dir.is_empty():
					var snap := SaveManager.save_test_snapshot(
						save_root_dir, save_data, "Auto: %s (%s)" % [verb, target_id], true, max_auto_snapshots
					)
					if snap["ok"]:
						_last_auto_snapshot_path = str(snap["path"])
						snapshot_created.emit(snap)
	else:
		# Prüfen, ob am angeklickten Grauschleier-Feld direkt eine Zwischensequenz gekoppelt ist!
		var cur_room := get_current_room()
		var hit_obj := RoomDocument.find_object(cur_room, target_id)
		var linked_cid := str(hit_obj.get("linked_cutscene_id", "")).strip_edges()
		if not linked_cid.is_empty():
			var cseq := StorySequenceDocument.find_named_cutscene(bundle, linked_cid)
			if not cseq.is_empty():
				return start_story_sequence(cseq, "cutscene")
		_log("Keine Regel für „%s“ auf „%s“." % [verb, target_id])

	state_changed.emit()
	return res


func advance_dialog() -> Dictionary:
	if not dialog_runner.is_active:
		return {}
	var res := dialog_runner.advance_line()
	if bool(res.get("finished", false)):
		var pending: Array = res.get("pending_actions", [])
		var room_changed := false
		if not pending.is_empty():
			var room_id := str(save_data.get("current_room_id", ""))
			var exec := interaction_engine.execute_actions(
				bundle, save_data, room_id, pending, lock_manager, dialog_runner, _collect_character_positions()
			)
			if bool(exec.get("triggered_epilog", false)):
				trigger_chapter_epilog()
				room_changed = true
			else:
				var next_room := str(exec.get("room_changed_to", ""))
				if not next_room.is_empty():
					enter_room(next_room)
					room_changed = true
				else:
					refresh_room_state_from_flags()
					refresh_active_room_restore()
		if _pending_return_to_start and not room_changed:
			_pending_return_to_start = false
			_start_return_to_room_start()
	state_changed.emit()
	return res


func trigger_chapter_epilog() -> Dictionary:
	if not is_active:
		return {"ok": false, "error": "Keine aktive Sitzung."}
	var chap_id := str(save_data.get("current_chapter_id", ""))
	var chapter := ChapterDocument.find_chapter(bundle, chap_id)
	if chapter.is_empty():
		return {"ok": false, "error": "Aktuelles Kapitel nicht gefunden."}

	if not skip_epilog_in_test:
		var story_epilog := StorySequenceDocument.get_chapter_epilog(bundle, chap_id)
		if not StorySequenceDocument.flatten_playback_steps(story_epilog).is_empty():
			var rmode := "epilog_only" if _epilog_only_mode else "epilog"
			start_story_sequence(story_epilog, rmode)
			return {"ok": true, "phase": phase, "story_sequence": true}

	var epilog_id := str(chapter.get("epilog_cutscene_id", "")).strip_edges()
	if not epilog_id.is_empty() and not skip_epilog_in_test:
		phase = "epilog"
		phase_changed.emit(phase, chap_id)
		_log("Epilog gestartet für Kapitel „%s“." % str(chapter.get("title", chap_id)))
		var start_res := cutscene_runner.start_cutscene(bundle, save_data, epilog_id, lock_manager, dialog_runner)
		if not start_res["ok"]:
			_advance_after_epilog()
		state_changed.emit()
		return {"ok": true, "phase": phase, "epilog_id": epilog_id}

	_advance_after_epilog()
	state_changed.emit()
	return {"ok": true, "phase": phase, "skipped_epilog": true}


func advance(delta: float) -> void:
	if not is_active or delta <= 0.0:
		return

	# Aktive v2.0.5 Schritt-Sequenz (Prolog, Epilog oder einzelne Zwischensequenz)
	if is_story_sequence_active():
		# 1. Black.bmp-Aus-/Einblendung zwischen Hauptschritten
		if story_black_fade_state == "out":
			story_black_fade_alpha = minf(1.0, story_black_fade_alpha + delta / STORY_BLACK_FADE_SEC)
			if story_black_fade_alpha >= 1.0:
				story_black_fade_state = "hold"
				_story_black_fade_hold = STORY_BLACK_HOLD_SEC
			state_changed.emit()
			return
		elif story_black_fade_state == "hold":
			_story_black_fade_hold -= delta
			if _story_black_fade_hold <= 0.0:
				var next_i := _story_pending_next_idx
				_story_pending_next_idx = -1
				story_black_fade_state = "in"
				if next_i >= 0 and next_i < story_flat_steps.size():
					_enter_story_step(next_i, false)
			state_changed.emit()
			return
		elif story_black_fade_state == "in":
			story_black_fade_alpha = maxf(0.0, story_black_fade_alpha - delta / STORY_BLACK_FADE_SEC)
			if story_black_fade_alpha <= 0.0:
				story_black_fade_state = ""
			state_changed.emit()
			return

		# 1b. Schritt-Zeit hochzählen & verzögerte ObjektNPC-Steuerungsregeln ausführen
		story_step_elapsed_sec += delta
		if not _story_pending_onpc_controls.is_empty():
			var still_pending: Array[Dictionary] = []
			for pc in _story_pending_onpc_controls:
				var rem_c := float(pc.get("remaining_sec", 0.0)) - delta
				if rem_c <= 0.0:
					_apply_story_object_npc_control(pc)
				else:
					pc["remaining_sec"] = rem_c
					still_pending.append(pc)
			_story_pending_onpc_controls = still_pending

		# 2. Walkmap-freie Laufbewegung, Start-/Wegpunkt-Dialoge, Blickwechsel & Rand-Verlassen der Figuren
		for cid_k in story_characters.keys():
			var cd: Dictionary = story_characters[cid_k]
			_ensure_story_character_runtime_fields(cd)
			cd["anim_elapsed_sec"] = float(cd.get("anim_elapsed_sec", 0.0)) + delta
			var drem := float(cd.get("start_delay_rem", 0.0))
			if drem > 0.0:
				drem = maxf(0.0, drem - delta)
				cd["start_delay_rem"] = drem
				if drem <= 0.0 and not bool(cd.get("start_dialog_fired", false)):
					_queue_story_char_point_dialog(cd, "start")
					if not bool(cd.get("is_walking", false)) and (cd.get("active_dialog_line", {}) as Dictionary).is_empty():
						if _queue_story_char_point_dialog(cd, "target"):
							cd["target_reached_pending_after"] = true
						else:
							_apply_story_char_after_reach(cd)
				else:
					continue

			if not (cd.get("active_dialog_line", {}) as Dictionary).is_empty():
				var dtimer := float(cd.get("active_dialog_timer", 0.0)) - delta
				if dtimer <= 0.0:
					_start_next_story_char_dialog_line(cd)
				else:
					cd["active_dialog_timer"] = dtimer

			if bool(cd.get("fading_out", false)):
				var ca := maxf(0.0, float(cd.get("alpha", 1.0)) - delta / 0.40)
				cd["alpha"] = ca
				if ca <= 0.0:
					cd["fading_out"] = false
					cd["visible"] = false
				continue

			if bool(cd.get("exiting_offscreen", false)):
				var cur_e: Vector2 = cd.get("pos", Vector2(512.0, 580.0))
				var dst_e: Vector2 = cd.get("offscreen_exit_target", cur_e)
				var diff_e := dst_e - cur_e
				var step_e := maxf(20.0, float(cd.get("walk_speed", 180.0))) * delta
				if diff_e.length() <= step_e or diff_e.length() <= 2.0:
					cd["pos"] = dst_e
					cd["exiting_offscreen"] = false
					cd["visible"] = false
					cd["alpha"] = 0.0
				else:
					cd["pos"] = cur_e + diff_e.normalized() * step_e
					cd["facing"] = StorySequenceDocument.compute_facing_from_delta(diff_e, str(cd.get("facing", "front")))
				continue

			if bool(cd.get("target_reached_pending_after", false)):
				if not bool(cd.get("paused_for_dialog", false)) and (cd.get("active_dialog_line", {}) as Dictionary).is_empty():
					_apply_story_char_after_reach(cd)
				continue

			if bool(cd.get("paused_for_dialog", false)):
				continue

			if bool(cd.get("is_walking", false)):
				var cur_p: Vector2 = cd.get("pos", Vector2(512.0, 580.0))
				var wpath: Array = cd.get("walk_path", [])
				if wpath.size() < 2:
					wpath = [cur_p, cd.get("walk_target", cur_p)]
					cd["walk_path"] = wpath
				var pidx := clampi(int(cd.get("walk_path_idx", 1)), 1, wpath.size() - 1)
				var rem := maxf(20.0, float(cd.get("walk_speed", 180.0))) * delta
				while rem > 0.0 and pidx < wpath.size():
					var dst_p: Vector2 = wpath[pidx]
					var diff := dst_p - cur_p
					var dist := diff.length()
					if dist <= rem or dist <= 1.5:
						cur_p = dst_p
						rem -= dist
						var reached_key := ObjectNpcDocument.get_point_key_for_path_index(pidx, wpath.size())
						pidx += 1
						var triggered_dlg := _queue_story_char_point_dialog(cd, reached_key)
						if triggered_dlg:
							if pidx >= wpath.size():
								cd["is_walking"] = false
								cd["target_reached_pending_after"] = true
							if bool(cd.get("paused_for_dialog", false)):
								rem = 0.0
								break
					else:
						cur_p = cur_p + diff.normalized() * rem
						if (cd.get("active_dialog_line", {}) as Dictionary).is_empty():
							cd["facing"] = StorySequenceDocument.compute_facing_from_delta(diff, str(cd.get("facing", "front")))
						rem = 0.0
				cd["pos"] = cur_p
				cd["walk_path_idx"] = pidx
				if pidx >= wpath.size() and not bool(cd.get("target_reached_pending_after", false)):
					cd["is_walking"] = false
					_apply_story_char_after_reach(cd)

		# 2b. ObjektNPCs in Prolog/Epilog/Zwischensequenz animieren, frei bewegen & sprechen lassen
		var story_flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
		for srt in story_object_npcs:
			if typeof(srt) == TYPE_DICTIONARY:
				ObjectNpcDocument.tick_runtime_state(srt, delta, Vector2(-9999.0, -9999.0), story_flags)
				var pvf := str(srt.get("pending_voice_file", "")).strip_edges()
				if not pvf.is_empty():
					srt["pending_voice_file"] = ""
					story_voice_requested.emit(pvf, 100)

		# 3. Optionaler Auto-Weiter-Timer (startet ERST, wenn alle Aktionen & Wegpunkt-Dialoge dieses Abschnitts fertig sind!)
		if story_step_timer > 0.0 and not has_pending_story_actions():
			story_step_timer -= delta
			if story_step_timer <= 0.0:
				advance_story_sequence(true)
		state_changed.emit()
		return

	# Kurze Schwarzblende (1024×768) beim Raumwechsel ohne Tür-Animation
	if _fade_state == "out":
		room_fade_alpha = minf(1.0, room_fade_alpha + delta / ROOM_FADE_DURATION_SEC)
		if room_fade_alpha >= 1.0:
			var next_rid := _fade_target_room_id
			var next_fac := _fade_target_facing
			_fade_target_room_id = ""
			if next_rid == "__epilog__":
				_fade_state = ""
				room_fade_alpha = 0.0
				trigger_chapter_epilog()
				state_changed.emit()
				return
			_fade_state = "in"
			if not next_rid.is_empty():
				enter_room(next_rid)
				if not next_fac.is_empty():
					mover.facing = next_fac
					save_data["player"]["facing"] = next_fac
		state_changed.emit()
		return
	elif _fade_state == "in":
		room_fade_alpha = maxf(0.0, room_fade_alpha - delta / ROOM_FADE_DURATION_SEC)
		if room_fade_alpha <= 0.0:
			_fade_state = ""
		state_changed.emit()
		return

	if cutscene_runner.is_running:
		var prev_room := str(save_data.get("current_room_id", ""))
		var finished := cutscene_runner.advance(delta)
		var now_room := str(save_data.get("current_room_id", ""))
		if now_room != prev_room and bundle.get("rooms", {}).has(now_room):
			enter_room(now_room, null, false, false)
		if finished:
			_on_cutscene_completed()
		state_changed.emit()
		return

	if interaction_engine.has_pending_followups():
		var execs := interaction_engine.advance_delayed_followups(
			delta, bundle, save_data, lock_manager, dialog_runner, _collect_character_positions()
		)
		for ex in execs:
			if bool(ex.get("triggered_epilog", false)):
				trigger_chapter_epilog()
				break
			var next_room := str(ex.get("room_changed_to", ""))
			if not next_room.is_empty():
				enter_room(next_room)
		if not execs.is_empty():
			refresh_room_state_from_flags()
			refresh_active_room_restore()
			state_changed.emit()

	# ObjektNPCs in der aktuellen Kulisse animieren & bewegen (ohne Walkmap, auch in der Luft)
	if phase == "gameplay" and not room_object_npcs.is_empty():
		var gflags: Dictionary = save_data.get("global_state", {}).get("flags", {})
		var before_flag_count := gflags.size()
		for rrt in room_object_npcs:
			if typeof(rrt) == TYPE_DICTIONARY:
				ObjectNpcDocument.tick_runtime_state(rrt, delta, mover.position, gflags)
		if gflags.size() != before_flag_count:
			refresh_room_state_from_flags()

	if phase == "gameplay" and mover.is_moving and (lock_manager == null or not lock_manager.is_locked()):
		mover.advance(delta)
		save_data["player"]["position"] = [roundf(mover.position.x), roundf(mover.position.y)]
		save_data["player"]["facing"] = mover.facing
		var room_id := str(save_data.get("current_room_id", ""))
		var pos_cut := CutsceneRunner.find_matching_cutscene(bundle, save_data, "reach_position", room_id, mover.position)
		if not pos_cut.is_empty():
			mover.stop()
			_pending_interaction.clear()
			cutscene_runner.start_cutscene(bundle, save_data, str(pos_cut["id"]), lock_manager, dialog_runner)
		elif not mover.is_moving and not _pending_interaction.is_empty():
			var pend := _pending_interaction.duplicate()
			_pending_interaction.clear()
			if str(pend.get("kind", "")) == "exit_transition":
				_begin_room_fade_transition(str(pend.get("target_room_id", "")), str(pend.get("target_facing", "front")))
			else:
				perform_verb(str(pend.get("verb", "")), str(pend.get("target_id", "")), str(pend.get("with_item_id", "")))
		state_changed.emit()


func save_to_player_slot(slot_number: int, label: String = "", is_safe_checkpoint: bool = false, thumbnail_img: Image = null) -> Dictionary:
	if not is_active:
		return {"ok": false, "error": "Keine aktive Spielsitzung."}
	_sync_player_to_save()
	var max_slots := SaveManager.get_slot_count(bundle)
	var use_thumb := thumbnail_img if SaveManager.is_thumbnails_enabled(bundle) else null
	var res := SaveManager.save_to_slot(
		save_root_dir, slot_number, save_data, label, lock_manager, is_safe_checkpoint, max_slots, use_thumb
	)
	if res["ok"]:
		_log("Spielstand gespeichert in Platz %02d (%s)." % [slot_number, str(res["save_data"]["label"])])
	else:
		_log("Speichern abgelehnt: %s" % str(res["error"]))
	return res


func load_from_player_slot(slot_number: int) -> Dictionary:
	var res := SaveManager.load_from_slot(save_root_dir, slot_number)
	if not res["ok"]:
		return res
	return _apply_loaded_save(res["save_data"], "Spielstand aus Platz %02d geladen." % slot_number)


func quick_save_test_snapshot(label: String = "") -> Dictionary:
	if not is_active:
		return {"ok": false, "error": "Keine aktive Testsitzung."}
	_sync_player_to_save()
	var res := SaveManager.save_test_snapshot(save_root_dir, save_data, label, false, max_auto_snapshots)
	if res["ok"]:
		_log("Test-Schnellspeicherpunkt erstellt: %s" % str(res["save_data"]["label"]))
		snapshot_created.emit(res)
	return res


func load_test_snapshot(file_path: String) -> Dictionary:
	var res := SaveManager.load_test_snapshot(file_path)
	if not res["ok"]:
		return res
	return _apply_loaded_save(res["save_data"], "Test-Snapshot geladen: %s" % str(res["save_data"].get("label", "")))


func get_current_room() -> Dictionary:
	var rid := str(save_data.get("current_room_id", ""))
	return bundle.get("rooms", {}).get(rid, {})


func get_last_auto_snapshot_path() -> String:
	return _last_auto_snapshot_path


func _apply_loaded_save(loaded_data: Dictionary, log_msg: String) -> Dictionary:
	_abort_running_actions()
	save_data = loaded_data.duplicate(true)
	is_active = true
	phase = "gameplay"
	var target_room := str(save_data.get("current_room_id", ""))
	var pos_arr: Array = save_data.get("player", {}).get("position", [])
	var saved_pos: Variant = Vector2(float(pos_arr[0]), float(pos_arr[1])) if pos_arr.size() >= 2 else null
	var enter_res := enter_room(target_room, saved_pos, false, false)
	if not enter_res["ok"]:
		return enter_res
	_log(log_msg)
	phase_changed.emit(phase, str(save_data.get("current_chapter_id", "")))
	state_changed.emit()
	return {"ok": true, "room_id": target_room, "restore_payload": active_room_restore}


func _start_chapter_prolog(chapter_id: String, prolog_id: String, target_room: String) -> void:
	phase = "prolog"
	save_data["current_chapter_id"] = chapter_id
	save_data["current_room_id"] = target_room
	phase_changed.emit(phase, chapter_id)
	var start_res := cutscene_runner.start_cutscene(bundle, save_data, prolog_id, lock_manager, dialog_runner)
	if not start_res["ok"]:
		phase = "gameplay"
		phase_changed.emit(phase, chapter_id)
		enter_room(target_room)


func _on_cutscene_completed() -> void:
	if phase == "prolog":
		var chap_id := str(save_data.get("current_chapter_id", ""))
		var target_room := str(save_data.get("current_room_id", ""))
		phase = "gameplay"
		phase_changed.emit(phase, chap_id)
		enter_room(target_room, null, false)
	elif phase == "epilog":
		_advance_after_epilog()


func _advance_after_epilog() -> void:
	var chap_id := str(save_data.get("current_chapter_id", ""))
	if _epilog_only_mode:
		phase = "game_completed"
		phase_changed.emit(phase, chap_id)
		_log("Epilog-Test abgeschlossen – Rückkehr in den Editor.")
		epilog_test_finished.emit()
		game_completed.emit()
		return
	var next_chap := ChapterDocument.get_next_chapter(bundle, chap_id)
	if next_chap.is_empty():
		phase = "game_completed"
		phase_changed.emit(phase, chap_id)
		_log("Adventure vollständig abgeschlossen!")
		game_completed.emit()
		return

	var next_id := str(next_chap["id"])
	var next_room := ChapterDocument.resolve_chapter_start_room(bundle, next_chap)
	save_data["current_chapter_id"] = next_id
	_log("Wechsel zu nächstem Kapitel: „%s“." % str(next_chap.get("title", next_id)))

	if not skip_prolog_in_test:
		var next_story_prolog := StorySequenceDocument.get_chapter_prolog(bundle, next_id)
		if not StorySequenceDocument.flatten_playback_steps(next_story_prolog).is_empty():
			save_data["current_room_id"] = next_room
			start_story_sequence(next_story_prolog, "prolog")
			return

	var next_prolog := str(next_chap.get("prolog_cutscene_id", "")).strip_edges()
	if not next_prolog.is_empty() and not skip_prolog_in_test:
		_start_chapter_prolog(next_id, next_prolog, next_room)
	else:
		phase = "gameplay"
		phase_changed.emit(phase, next_id)
		enter_room(next_room)


func _abort_running_actions() -> void:
	active_story_sequence = {}
	story_flat_steps.clear()
	story_characters.clear()
	story_object_npcs.clear()
	room_object_npcs.clear()
	story_step_index = -1
	story_step_timer = 0.0
	story_return_mode = ""
	story_single_section_only = false
	story_section_end_flat_idx = -1
	story_black_fade_state = ""
	story_black_fade_alpha = 0.0
	_story_pending_next_idx = -1
	_story_lock_token = -1
	_pending_return_to_start = false
	if dialog_runner.is_active:
		dialog_runner.abort_dialog()
	if cutscene_runner.is_running:
		cutscene_runner.abort_cutscene()
	mover.stop()
	if lock_manager != null and lock_manager.is_locked():
		lock_manager.force_unlock_all("session_reset")


func _sync_player_to_save() -> void:
	if not save_data.has("player"):
		return
	save_data["player"]["position"] = [roundf(mover.position.x), roundf(mover.position.y)]
	save_data["player"]["facing"] = mover.facing


func _resolve_spawn_position(room_data: Dictionary, custom_spawn: Variant) -> Vector2:
	if custom_spawn is Vector2:
		return custom_spawn
	var spawns: Dictionary = room_data.get("spawn_points", {})
	var def_arr: Array = spawns.get("default", [])
	if def_arr.size() >= 2:
		return Vector2(float(def_arr[0]), float(def_arr[1]))
	var lsize := RoomDocument.get_logical_size(room_data)
	return Vector2(float(lsize.x) * 0.5, float(lsize.y) * 0.72)


func _find_playable_character_id() -> String:
	for c in CharacterDocument.get_characters(bundle):
		if bool(c.get("is_playable", false)):
			return str(c["id"])
	return "char_hauptfigur"


func _collect_character_positions() -> Dictionary:
	var out: Dictionary = {}
	var player_id := str(save_data.get("player", {}).get("character_id", "char_hauptfigur"))
	out[player_id] = mover.position
	var room_data := get_current_room()
	var active_sk := get_active_room_state_key()
	for npc in RoomDocument.get_npcs(room_data):
		if typeof(npc) != TYPE_DICTIONARY or not RoomDocument.is_active_in_room_state(npc, active_sk):
			continue
		var tf := RoomDocument.get_entry_transform_for_state(npc, active_sk)
		var pa: Array = tf.get("position", [512.0, 540.0])
		var npos := Vector2(float(pa[0]), float(pa[1])) if pa.size() >= 2 else Vector2(512.0, 540.0)
		var cid := str(npc.get("character_id", ""))
		var nid := str(npc.get("id", ""))
		if not cid.is_empty():
			out[cid] = npos
		if not nid.is_empty():
			out[nid] = npos
	for pc in room_data.get("placed_characters", []):
		if typeof(pc) == TYPE_DICTIONARY:
			var cid := str(pc.get("character_id", ""))
			var pos_arr: Array = pc.get("position", [512, 540])
			if not cid.is_empty() and pos_arr.size() >= 2:
				out[cid] = Vector2(float(pos_arr[0]), float(pos_arr[1]))
	return out


func _log(msg: String) -> void:
	event_log.append(msg)
	if event_log.size() > 100:
		event_log.remove_at(0)
	log_event.emit(msg)
