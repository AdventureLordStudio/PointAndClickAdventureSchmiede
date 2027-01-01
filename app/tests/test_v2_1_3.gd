extends SceneTree

## Automatisierte End-to-End-Prüfung für Point&Click Adventure Schmiede v2.1.3:
## 1. Version & Fenstertitel ("Point&Click Adventure Schmiede v2.1.3")
## 2. *X3 Gemeinsame manuelle Fenster-Profile (Standard v2.1.1 + Profil 1–3) ohne Teils-Vollbild / Zwangs-Vollbild
## 3. Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder pro Unterschritt (Position, Schrift+Hover-Live,
##    Größe, Textfarbe, Rand, Hintergrundfarbe+Deckkraft, Start-Verzögerung & Dauer, JSON-Roundtrip & Laufzeit)
## 4. Dauerhaft animierte Wetter-ObjektNPCs + zeitversetzte ObjektNPC-Wellen (5 + 4), Steuerung per Gruppe
##    (Ausblenden & Neu starten inkl. Wellen-Verzögerung) + Ebenen-Sortierung (Hinter Figuren = NPC läuft drüber!)
## 5. Bugfix Live-Blickrichtung im Prolog-/Epilog-/Zwischensequenzen-Editor beim Auswählen/Ändern einer Dialogzeile

var _passed := 0
var _failed := 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [OK] %s" % msg)
	else:
		_failed += 1
		push_error("  [FEHLER] %s" % msg)


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Starte v2.1.3 Prüfung (*X3 Fenster-Profile, 5 freie Szenen-Textfelder, Wetter/Schnee-Wellen & Live-Blickrichtung) ===")
	var pm := root.get_node_or_null("/root/ProjectManager")
	var lm := root.get_node_or_null("/root/LockManager")
	if pm == null:
		_assert(false, "ProjectManager Autoload fehlt")
		quit(1)
		return

	var tmp_root := "/tmp/pnc_test_v2_1_3_%d" % Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(tmp_root)

	# ------------------------------------------------------------------
	# 1. Version & Fenstertitel
	# ------------------------------------------------------------------
	print("[1] Version & Fenstertitel")
	var vinfo: Dictionary = AppConstants.load_version_info()
	_assert(int(vinfo.get("major", 0)) == 2 and int(vinfo.get("minor", 0)) == 1 and int(vinfo.get("patch", 0)) >= 3,
		"version.json liefert v2.1.3+ (ist %d.%d.%d)" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))])
	var exp_title := "Point&Click Adventure Schmiede v%d.%d.%d" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))]
	_assert(AppConstants.get_app_title() == exp_title, "Fenstertitel lautet exakt '%s'" % exp_title)

	# ------------------------------------------------------------------
	# 2. *X3 Gemeinsame manuelle Fenster-Profile (Standard v2.1.1 + Profil 1-3)
	# ------------------------------------------------------------------
	print("[2] *X3 Gemeinsame manuelle Fenster-Profile (Standard v2.1.1 + Profil 1–3)")
	var prof_file := tmp_root.path_join("story_window_profiles.json")
	_assert(StoryWindowProfiles.get_active_profile_id(prof_file) == "standard",
		"Standardmäßig ist 'standard' (Standard v2.1.1) aktiv")
	var sv1 := StoryWindowProfiles.save_profile_rect("profile_1", Rect2i(140, 88, 1480, 860), prof_file)
	var sv2 := StoryWindowProfiles.save_profile_rect("profile_2", Rect2i(40, 50, 1720, 960), prof_file)
	var sv3 := StoryWindowProfiles.save_profile_rect("profile_3", Rect2i(220, 110, 1180, 720), prof_file)
	_assert(bool(sv1["ok"]) and bool(sv2["ok"]) and bool(sv3["ok"]),
		"Alle 3 Benutzer-Fensterprofile (Profil 1–3) lassen sich dauerhaft speichern")
	var r1 := StoryWindowProfiles.get_profile_rect("profile_1", prof_file)
	_assert(bool(r1["saved"]) and (r1["rect"] as Rect2i) == Rect2i(140, 88, 1480, 860),
		"Profil 1 wird exakt mit Position (140,88) & Größe (1480×860) wiederhergestellt")
	_assert(StoryWindowProfiles.get_profile_display_label("standard", prof_file) == "Standard (v2.1.1)",
		"Standard-Eintrag heißt exakt 'Standard (v2.1.1)'")
	_assert(StoryWindowProfiles.get_profile_display_label("profile_2", prof_file) == "Profil 2 (1720×960)",
		"Gespeichertes Profil zeigt seine Größe im Namen an")
	var clamped := StoryWindowProfiles.clamp_rect_to_usable_screen(Rect2i(3500, 1900, 2400, 1500), Rect2i(0, 0, 1920, 1040))
	_assert(clamped.size.x <= 1920 and clamped.size.y <= 1040 and clamped.end.x <= 1920 and clamped.end.y <= 1040,
		"Fenster-Clamp verhindert Abschneiden beim Wechsel auf kleineren Bildschirm (%s)" % str(clamped))

	var shell: Control = load("res://src/ui/single_window_shell.tscn").instantiate()
	root.add_child(shell)
	var test_win := Window.new()
	test_win.size = Vector2i(1360, 840)
	test_win.position = Vector2i(120, 70)
	root.add_child(test_win)
	var res_save: Dictionary = shell.save_story_window_profile(test_win, "profile_1", prof_file)
	_assert(bool(res_save.get("ok", false)), "SingleWindowShell speichert manuelle Fenstergröße in Profil 1")
	var applied_r: Rect2i = shell.apply_story_window_profile(test_win, "profile_1", prof_file)
	_assert(applied_r.size == Vector2i(1360, 840) and applied_r.position == Vector2i(120, 70),
		"SingleWindowShell stellt Profil 1 exakt wieder her (%s)" % str(applied_r))
	test_win.queue_free()

	# Testprojekt anlegen
	var proj_dir := tmp_root.path_join("test_v213_proj")
	var cr: Dictionary = pm.create_project(proj_dir, "V213 Testspiel", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	_assert(bool(cr.get("ok", false)), "Testprojekt erfolgreich angelegt")
	var bundle: Dictionary = pm.current_bundle
	var hero := CharacterDocument.find_main_hero(bundle)
	hero["name"] = "Herbert"
	var hero_id := str(hero.get("id", ""))
	var npc := CharacterDocument.create_character_in_bundle(bundle, "Besucher", false)
	var npc_id := str(npc.get("id", ""))

	# ------------------------------------------------------------------
	# 3. Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder + Live-Blickrichtung
	# ------------------------------------------------------------------
	print("[3] Bis zu 5 freie Szenen-Textfelder & Live-Blickrichtung im Editor")
	var prolog := StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
	var pmain := StorySequenceDocument.ensure_v205_structure(prolog)
	pmain.clear()
	var ms0 := StorySequenceDocument.create_default_main_step("Unwetter im Sommer")
	ms0["scene_characters"] = [
		{"character_id": hero_id, "name": "Herbert", "start_pos": [520.0, 560.0], "start_facing": "front"},
	]

	# Gewitterwolke oben im Hauptschritt (bleibt dauerhaft & blitzt in Endlosschleife, Ebene 4 = Vor Figuren)
	var cloud := ObjectNpcDocument.create_object_npc("Gewitterwolke", Vector2(512.0, 95.0))
	cloud["group_name"] = "Gewitter"
	cloud["frames"] = ["assets/wolke_1.png", "assets/wolke_blitz.png"]
	cloud["frame_interval_sec"] = 0.25
	cloud["behavior"] = "animate_in_place"
	cloud["layer_level"] = 4
	ms0["object_npcs"] = [cloud]

	# Unterschritt 1: Punkt-Dialoge (Zeile 1 = Vorne, Zeile 2 = Links) + 5 freie Szenen-Textfelder + 5+4 Schneeflocken!
	var sub0 := StorySequenceDocument.create_default_substep("")
	StorySequenceDocument.set_actor_motion(sub0, hero_id, {
		"action": "stand_look",
		"facing": "front",
		"point_dialogs": {
			"start": [
				ObjectNpcDocument.create_point_dialog_line("Was passiert hier?!", "front", 1.5),
				ObjectNpcDocument.create_point_dialog_line("Da blitzt es ja im Sommer!", "left", 1.5),
			],
		},
	})
	# 5 freie Szenen-Textfelder anlegen (6. muss abgewiesen werden!)
	var f1 := StorySequenceDocument.add_free_scene_text(sub0, "* * PLING * *", Vector2(300.0, 210.0))
	f1["font_id"] = "butcherman"
	f1["font_size"] = 32
	f1["text_color"] = "#FACC15"
	f1["outline_color"] = "#111111"
	f1["outline_size"] = 4
	f1["show_bg"] = true
	f1["bg_color"] = "#1E1B4B"
	f1["bg_alpha"] = 0.9
	var f2 := StorySequenceDocument.add_free_scene_text(sub0, "Ja, ich komme gleich!", Vector2(760.0, 190.0))
	f2["start_delay_sec"] = 0.5
	f2["duration_sec"] = 2.0
	var f3 := StorySequenceDocument.add_free_scene_text(sub0, "*Dong..Dong*", Vector2(220.0, 340.0))
	var f4 := StorySequenceDocument.add_free_scene_text(sub0, "*Dong..Dong*", Vector2(520.0, 320.0))
	var f5 := StorySequenceDocument.add_free_scene_text(sub0, "*Dong..Dong*", Vector2(820.0, 340.0))
	var f6 := StorySequenceDocument.add_free_scene_text(sub0, "Sechstes Feld", Vector2(500.0, 500.0))
	_assert((sub0["free_texts"] as Array).size() == 5 and f6.is_empty(),
		"Exakt maximal 5 freie Szenen-Textfelder pro Unterschritt erlaubt (6. wird blockiert)")

	# 9 Schneeflocken (Welle 1: 5 Stück sofort; Welle 2: 4 Stück mit 0.8 s Verzögerung)
	# Alle liegen am Boden auf Ebene 2 (Hinter Figuren!) & persist_across_substeps = true & Gruppe "Schneeflocken"!
	var snow_arr: Array = []
	for i in range(9):
		var fl := ObjectNpcDocument.create_object_npc("Schneeflocke %d" % (i + 1), Vector2(180.0 + float(i) * 80.0, 120.0))
		fl["group_name"] = "Schneeflocken"
		fl["behavior"] = "move_to_target"
		fl["target_pos"] = [180.0 + float(i) * 80.0, 560.0]
		fl["move_speed"] = 500.0
		fl["after_reach"] = "stay"
		fl["persist_across_substeps"] = true
		fl["layer_level"] = 2 # Hinter Figuren -> NPC läuft sauber darüber!
		fl["start_delay_sec"] = 0.0 if i < 5 else 0.8
		snow_arr.append(fl)
	sub0["object_npcs"] = snow_arr

	# Unterschritt 2: Schneeflocken am Boden verschwinden nach 0.4 s per Gruppen-Regel ("hide")
	var sub1 := StorySequenceDocument.create_default_substep("Kurze Pause …")
	sub1["object_npc_controls"] = [
		StorySequenceDocument.create_object_npc_control("group", "Schneeflocken", "hide", 0.4),
	]

	# Unterschritt 3: Neuer NPC betritt die Szene, Schneeflocken fallen per "restart" ERNEUT herunter,
	# bleiben liegen & der NPC läuft direkt über sie hinweg und spricht!
	var sub2 := StorySequenceDocument.create_default_substep("")
	StorySequenceDocument.add_substep_character(sub2, npc_id, "Besucher", Vector2(120.0, 560.0), "right")
	sub2["object_npc_controls"] = [
		StorySequenceDocument.create_object_npc_control("group", "Schneeflocken", "restart", 0.0),
	]
	StorySequenceDocument.set_actor_motion(sub2, npc_id, {
		"action": "walk_to",
		"target_pos": [760.0, 560.0],
		"walk_speed": 260.0,
		"after_reach": "stay",
		"point_dialogs": {
			"target": [
				ObjectNpcDocument.create_point_dialog_line("Ich spüre den Schnee sogar wenn ich drüber laufe – im Hochsommer?!", "front", 2.0),
			],
		},
	})

	ms0["substeps"] = [sub0, sub1, sub2]
	pmain.append(ms0)
	StorySequenceDocument.sync_legacy_steps_mirror(prolog)

	# Editor-Live-Prüfung (Blickrichtung + Freie Textfelder + Maus-Hover-Schrift + Ziehen!)
	var story_panel: Control = load("res://src/editors/story/story_sequence_editor_panel.tscn").instantiate()
	root.add_child(story_panel)
	story_panel.setup_mode("prolog", "chap_01")
	story_panel._on_preview_character_selected(hero_id)

	var sim_f1 := str(story_panel.stage_preview.simulated_positions.get(hero_id, {}).get("facing", ""))
	_assert(sim_f1 == "front", "Bei Dialogzeile 1 (Vorne) schaut Herbert in der Live-Vorschau nach vorne (%s)" % sim_f1)

	# Zeile 2 auswählen (Blick: Links) -> Figur muss SOFORT live nach links schauen!
	var char_line_list: ItemList = story_panel._char_pdlg_ui["line_list"]
	char_line_list.select(1)
	char_line_list.item_selected.emit(1)
	var sim_f2 := str(story_panel.stage_preview.simulated_positions.get(hero_id, {}).get("facing", ""))
	_assert(sim_f2 == "left", "Bugfix Screenshot 3: Bei Dialogzeile 2 (Links) dreht sich Herbert SOFORT live nach links (%s)" % sim_f2)

	# Blick-Dropdown live auf 'Rechts' umstellen -> sofort live rechts!
	var char_fac_opt: OptionButton = story_panel._char_pdlg_ui["facing_opt"]
	var right_idx := -1
	for fi in range(char_fac_opt.item_count):
		if str(char_fac_opt.get_item_metadata(fi)) == "right":
			right_idx = fi
			break
	char_fac_opt.select(right_idx)
	char_fac_opt.item_selected.emit(right_idx)
	var sim_f3 := str(story_panel.stage_preview.simulated_positions.get(hero_id, {}).get("facing", ""))
	_assert(sim_f3 == "right", "Umstellen des Blick-Dropdowns auf 'Rechts' dreht die Figur SOFORT live nach rechts (%s)" % sim_f3)
	# Wieder zurück auf 'left' stellen
	for fi in range(char_fac_opt.item_count):
		if str(char_fac_opt.get_item_metadata(fi)) == "left":
			char_fac_opt.select(fi)
			char_fac_opt.item_selected.emit(fi)
			break

	# Freies Szenen-Textfeld per Maus verschieben + Maus-Hover Schriftart
	story_panel.stage_preview.free_text_selected.emit(0)
	story_panel.stage_preview.free_text_pos_changed.emit(0, Vector2(345.0, 235.0))
	_assert(int(sub0["free_texts"][0]["pos"][0]) == 345 and int(sub0["free_texts"][0]["pos"][1]) == 235,
		"Freies Szenen-Textfeld #1 lässt sich auf 1024×768 frei verschieben (345, 235)")
	var ft_font_opt: OptionButton = story_panel._ftxt_font_opt
	var creep_idx := -1
	for i in range(ft_font_opt.item_count):
		if str(ft_font_opt.get_item_metadata(i)) == "creepster":
			creep_idx = i
			break
	_assert(creep_idx >= 0, "Schriften-Dropdown der freien Szenen-Textfelder enthält 'creepster'")
	FontLivePreviewHelper.simulate_mouse_hover_in_popup(ft_font_opt, creep_idx)
	_assert(story_panel.stage_preview.free_text_font_override_id == "creepster",
		"Maus-Hover im Font-Dropdown des Szenen-Textfelds zeigt die Schrift SOFORT live auf der 1024×768-Kulisse")
	ft_font_opt.get_popup().popup_hide.emit()
	await process_frame
	_assert(story_panel.stage_preview.free_text_font_override_id == "",
		"Nach Schließen ohne Klick wird das Live-Override des Szenen-Textfelds sauber zurückgesetzt")

	# Speichern & Neuladen (JSON-Roundtrip)
	var sv_res: Dictionary = pm.save_current_project()
	_assert(bool(sv_res.get("ok", false)), "Projekt mit v2.1.3 Daten gespeichert")
	var rel := ProjectRepository.load_project(proj_dir)
	_assert(bool(rel.get("ok", false)), "Projekt erfolgreich neu geladen")
	var rel_prolog := StorySequenceDocument.get_chapter_prolog(rel["bundle"], "chap_01")
	var rel_s0: Dictionary = rel_prolog["main_steps"][0]["substeps"][0]
	_assert((rel_s0.get("free_texts", []) as Array).size() == 5 and str(rel_s0["free_texts"][0]["bg_color"]) == "#1E1B4B",
		"Alle 5 freien Szenen-Textfelder inkl. Hintergrundfarbe & Position überleben JSON-Roundtrip")
	var rel_s1: Dictionary = rel_prolog["main_steps"][0]["substeps"][1]
	_assert((rel_s1.get("object_npc_controls", []) as Array).size() == 1 and str(rel_s1["object_npc_controls"][0]["action"]) == "hide",
		"ObjektNPC-Steuerungsregeln überleben JSON-Roundtrip")

	# ------------------------------------------------------------------
	# 4. Laufzeit-Simulation: 5 Szenen-Textfelder, Gewitterwolke, 5+4 Schnee-Wellen, Hide, Restart & Drüberlaufen!
	# ------------------------------------------------------------------
	print("[4] Laufzeit: Freie Textfelder, Gewitterwolke, 5+4 Schneeflocken, Hide/Restart & Boden-Ebene")
	var sess := AdventureSession.new()
	sess.start_test_session(rel["bundle"], {"skip_prolog": false}, lm, tmp_root)
	_assert(sess.is_story_sequence_active(), "Prolog-Laufzeit erfolgreich gestartet")

	# Bei t=0.0: 4 sofortige freie Textfelder sichtbar (#2 hat 0.5 s Verzögerung!)
	var ft_t0 := sess.get_active_story_free_texts()
	_assert(ft_t0.size() == 4, "Bei t=0.0 sind exakt 4 sofortige Szenen-Textfelder sichtbar (Feld #2 verzögert)")

	# Nach 0.6 s: ALLE 5 freien Textfelder gleichzeitig sichtbar + Welle 1 (5 Flocken) fällt schon, Welle 2 (4 Flocken) wartet noch!
	for _k in range(6):
		sess.advance(0.1)
	var ft_t06 := sess.get_active_story_free_texts()
	_assert(ft_t06.size() == 5, "Nach 0.6 s sind alle 5 freien Szenen-Textfelder gleichzeitig sichtbar")
	var wave1_moved := 0
	var wave2_waiting := 0
	var cloud_frame_seen := false
	for srt in sess.story_object_npcs:
		var nm := str(srt.get("name", ""))
		if nm == "Gewitterwolke":
			cloud_frame_seen = (int(srt.get("frame_index", 0)) >= 0 and bool(srt.get("visible", false)))
		elif nm.begins_with("Schneeflocke"):
			var py: float = (srt["pos"] as Vector2).y
			if py > 150.0:
				wave1_moved += 1
			elif float(srt.get("start_delay_rem", 0.0)) > 0.0:
				wave2_waiting += 1
	_assert(cloud_frame_seen, "Gewitterwolke läuft dauerhaft animiert in der Szene")
	_assert(wave1_moved == 5 and wave2_waiting == 4,
		"Zeitversetzte Wellen: 5 Flocken fallen zuerst, 4 Flocken warten auf Verzögerung (gefallen=%d, wartend=%d)" % [wave1_moved, wave2_waiting])

	# Weitere 1.8 s laufen lassen: Alle 9 Schneeflocken liegen am Boden (Y=560) & bleiben liegen!
	for _k in range(18):
		sess.advance(0.1)
	var landed_cnt := 0
	var ground_layer_cnt := 0
	for srt in sess.story_object_npcs:
		if str(srt.get("group_name", "")) == "Schneeflocken":
			if bool(srt.get("visible", false)) and absf((srt["pos"] as Vector2).y - 560.0) <= 2.0:
				landed_cnt += 1
			if int(srt.get("layer_level", 4)) <= 3:
				ground_layer_cnt += 1
	_assert(landed_cnt == 9, "Alle 9 Schneeflocken sind gelandet und bleiben am Boden liegen (%d/9)" % landed_cnt)
	_assert(ground_layer_cnt == 9, "Alle 9 Schneeflocken liegen auf Boden-Ebene (layer_level <= 3 -> Figuren laufen drüber!)")

	# Nach 2.6 s ist Feld #2 (start=0.5, dur=2.0 -> Ende 2.5 s) sauber wieder ausgeblendet!
	for _k in range(3):
		sess.advance(0.1)
	_assert(sess.get_active_story_free_texts().size() == 4,
		"Zeitbegrenztes Szenen-Textfeld #2 (2.0 s Dauer) blendet nach Ablauf automatisch wieder aus")

	# Weiter zu Unterschritt 2 (force_skip_dialogs=true) -> Schneeflocken liegen erst noch 0.4 s, dann blendet Regel "hide" alle 9 aus!
	sess.advance_story_sequence(true)
	var vis_before_hide := 0
	for srt in sess.story_object_npcs:
		if str(srt.get("group_name", "")) == "Schneeflocken" and bool(srt.get("visible", false)):
			vis_before_hide += 1
	_assert(vis_before_hide == 9, "In Unterschritt 2 bleiben die 9 Flocken vor Ablauf der 0.4s-Verzögerung sichtbar (%d/9)" % vis_before_hide)
	for _k in range(5):
		sess.advance(0.1)
	var vis_after_hide := 0
	var cloud_still_vis := false
	for srt in sess.story_object_npcs:
		if str(srt.get("group_name", "")) == "Schneeflocken" and bool(srt.get("visible", false)):
			vis_after_hide += 1
		if str(srt.get("name", "")) == "Gewitterwolke" and bool(srt.get("visible", false)):
			cloud_still_vis = true
	_assert(vis_after_hide == 0 and cloud_still_vis,
		"Gruppen-Regel 'Ausblenden' blendet alle 9 Schneeflocken aus, Gewitterwolke bleibt sichtbar & aktiv!")

	# Weiter zu Unterschritt 3 -> Gruppen-Regel "restart" lässt ALLE 9 Schneeflocken ERNEUT von oben fallen,
	# während der NPC direkt über Y=560 läuft und am Ziel seinen Schnee-Dialog spricht!
	sess.advance_story_sequence(true)
	var restarted_at_top := 0
	for srt in sess.story_object_npcs:
		if str(srt.get("group_name", "")) == "Schneeflocken" and bool(srt.get("visible", false)) and absf((srt["pos"] as Vector2).y - 120.0) <= 2.0:
			restarted_at_top += 1
	_assert(restarted_at_top == 9,
		"Gruppen-Regel 'Neu starten' setzt alle 9 Schneeflocken wieder sichtbar an den oberen Startpunkt (%d/9)" % restarted_at_top)
	for _k in range(30):
		sess.advance(0.1)
	var landed_again := 0
	for srt in sess.story_object_npcs:
		if str(srt.get("group_name", "")) == "Schneeflocken" and bool(srt.get("visible", false)) and absf((srt["pos"] as Vector2).y - 560.0) <= 2.0:
			landed_again += 1
	var npc_x: float = (sess.story_characters[npc_id]["pos"] as Vector2).x
	var npc_dlg_txt := str(sess.story_characters[npc_id].get("active_dialog_line", {}).get("text", ""))
	_assert(landed_again == 9, "Nach 'Neu starten' sind alle 9 Schneeflocken erneut gefallen und liegen wieder am Boden (%d/9)" % landed_again)
	_assert(npc_x >= 750.0 and "Schnee" in npc_dlg_txt,
		"NPC ist sauber über die liegenden Boden-Schneeflocken gelaufen (X=%.0f) und spricht seinen Schnee-Dialog" % npc_x)

	# Aufräumen
	for n in [story_panel, shell]:
		if is_instance_valid(n):
			n.queue_free()
	if lm != null:
		lm.release_lock()

	print("=== v2.1.3 Prüfung abgeschlossen: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
