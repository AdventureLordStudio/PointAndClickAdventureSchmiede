extends SceneTree

## Automatisierte End-to-End-Prüfung für Point&Click Adventure Schmiede v2.1.2:
## 1. Version & Fenstertitel ("Point&Click Adventure Schmiede v2.1.2")
## 2. Live-Vorschau des gewählten Punkt-Dialogs (Start/Wegpunkt/Ziel) direkt auf der 1024×768-Kulisse,
##    inkl. Schriftgröße pro Zeile, freiem Verschieben per Maus, „↺ Über Kopf“-Reset & JSON-Roundtrip
## 3. Maus-Hover über Schriften im geöffneten Dropdown aktualisiert SOFORT live sowohl das Textfeld
##    als auch den Dialog auf der 1024×768-Kulisse (und setzt beim Schließen sauber zurück)
## 4. Teils-Vollbildmodus im Prolog-/Epilog-/Zwischensequenzen-Editor (lässt „☰ Werkzeuge ▾“ unter
##    „Neues Projekt“ immer frei, nichts abgeschnitten) + Vollbild-Präsentation beim Sequenz-Test
## 5. Bugfix Sprech- & Geh-Animation in Prolog / Epilog / Zwischensequenzen:
##    - Mund öffnet & schließt im Wechsel (auch bei 1-Frame-Sprechanimation per idle-Fallback!)
##    - Geh-Animation wechselt sauber zwischen allen Walk-Frames während der Laufbewegung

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
	print("=== Starte v2.1.2 Prüfung (Live-Dialog-Bühne, Maus-Hover-Schrift, Teils-Vollbild, Vollbild-Test & Sprech-/Geh-Animation) ===")
	var pm := root.get_node_or_null("/root/ProjectManager")
	var lm := root.get_node_or_null("/root/LockManager")
	if pm == null:
		_assert(false, "ProjectManager Autoload fehlt")
		quit(1)
		return

	var tmp_root := "/tmp/pnc_test_v2_1_2_%d" % Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(tmp_root)

	# ------------------------------------------------------------------
	# 1. Version & Fenstertitel
	# ------------------------------------------------------------------
	print("[1] Version & Fenstertitel")
	var vinfo: Dictionary = AppConstants.load_version_info()
	_assert(int(vinfo.get("major", 0)) == 2 and int(vinfo.get("minor", 0)) == 1 and int(vinfo.get("patch", 0)) >= 2,
		"version.json liefert v2.1.2+ (ist %d.%d.%d)" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))])
	var exp_title := "Point&Click Adventure Schmiede v%d.%d.%d" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))]
	_assert(AppConstants.get_app_title() == exp_title, "Fenstertitel lautet exakt '%s'" % exp_title)

	# Testprojekt mit Herbert (2 Talk-Frames, 2 Walk-Frames, 1-Frame talk_right)
	var proj_dir := tmp_root.path_join("test_v212_proj")
	var cr: Dictionary = pm.create_project(proj_dir, "V212 Testspiel", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	_assert(bool(cr.get("ok", false)), "Testprojekt erfolgreich angelegt")
	var bundle: Dictionary = pm.current_bundle
	var herbert := CharacterDocument.find_main_hero(bundle)
	herbert["name"] = "Herbert"
	var herbert_id := str(herbert.get("id", ""))
	herbert["animations"]["idle_front"]["frames"] = ["assets/h_idle_f.png"]
	herbert["animations"]["idle_right"]["frames"] = ["assets/h_idle_r.png"]
	herbert["animations"]["talk_front"]["frames"] = ["assets/h_talk_f_open.png", "assets/h_idle_f.png"]
	herbert["animations"]["talk_front"]["frame_duration_ms"] = 200
	herbert["animations"]["talk_right"]["frames"] = ["assets/h_talk_r_open.png"]
	herbert["animations"]["talk_right"]["frame_duration_ms"] = 200
	herbert["animations"]["walk_left"]["frames"] = ["assets/h_walk_l_1.png", "assets/h_walk_l_2.png"]
	herbert["animations"]["walk_left"]["frame_duration_ms"] = 125

	# Prolog mit Startpunkt-Dialog + Geh-Bewegung nach links anlegen
	var prolog_seq := StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
	var prolog_main := StorySequenceDocument.ensure_v205_structure(prolog_seq)
	prolog_main.clear()
	var pm0 := StorySequenceDocument.create_default_main_step("Düsterer Wald")
	pm0["scene_characters"] = [
		{"character_id": herbert_id, "name": "Herbert", "start_pos": [775.0, 561.0], "start_facing": "front"},
	]
	var ps0 := StorySequenceDocument.create_default_substep("Tief in der Nacht zieht ein eisiger Wind …")
	StorySequenceDocument.set_actor_motion(ps0, herbert_id, {
		"action": "walk_to",
		"facing": "front",
		"target_pos": [420.0, 561.0],
		"walk_speed": 180.0,
		"after_reach": "stay",
		"path_profile": "straight",
		"waypoints": [],
		"point_dialogs": {
			"start": [
				ObjectNpcDocument.create_point_dialog_line("ohh Mann was für ein düsterer Wald", "front", 1.2, "", true, "", "", 0, []),
				ObjectNpcDocument.create_point_dialog_line("uff diese Krähen sind furchterregend", "left", 1.0, "", true, "", "", 26, [520.0, 210.0]),
			],
		},
	})
	pm0["substeps"] = [ps0]
	prolog_main.append(pm0)
	StorySequenceDocument.sync_legacy_steps_mirror(prolog_seq)

	# ------------------------------------------------------------------
	# 2. Live-Vorschau des Punkt-Dialogs auf der 1024×768-Kulisse + Größe + Ziehen
	# ------------------------------------------------------------------
	print("[2] Live-Vorschau Punkt-Dialog, Schriftgröße, Verschieben & Maus-Hover-Schrift")
	var story_panel: Control = load("res://src/editors/story/story_sequence_editor_panel.tscn").instantiate()
	root.add_child(story_panel)
	story_panel.setup_mode("prolog", "chap_01")
	story_panel._on_preview_character_selected(herbert_id)

	var pv_dlg: Dictionary = story_panel.stage_preview.preview_point_dialog
	_assert(not pv_dlg.is_empty() and str(pv_dlg.get("text", "")) == "ohh Mann was für ein düsterer Wald",
		"Punkt-Dialog Zeile 1 wird SOFORT live in der 1024×768-Prolog-Kulisse angezeigt")

	var fsize_spin: SpinBox = story_panel._char_pdlg_ui.get("font_size_spin")
	_assert(fsize_spin != null, "Punkt-Dialog besitzt eigenes Schriftgrößen-Feld (font_size_spin)")
	fsize_spin.value = 30
	fsize_spin.value_changed.emit(30.0)
	_assert(int(story_panel.stage_preview.preview_point_dialog.get("font_size", 0)) == 30,
		"Änderung der Schriftgröße (30 px) erscheint SOFORT in der Live-Kulissenvorschau")

	# Dialog auf der Kulisse frei per Maus verschieben
	story_panel.stage_preview.point_dialog_pos_changed.emit(Vector2(615.0, 240.0))
	var cpos_now: Array = story_panel.stage_preview.preview_point_dialog.get("custom_pos", [])
	_assert(cpos_now.size() == 2 and int(cpos_now[0]) == 615 and int(cpos_now[1]) == 240,
		"Verschieben des Dialogs auf der Kulisse speichert custom_pos=[615, 240] sofort live")

	# Maus-Hover über Schriftart im geöffneten Dropdown -> Live im Textfeld UND auf der 1024×768-Kulisse!
	var font_opt: OptionButton = story_panel._char_pdlg_ui.get("font_opt")
	var text_ed: LineEdit = story_panel._char_pdlg_ui.get("text_edit")
	var butcher_idx := -1
	for i in range(font_opt.item_count):
		if str(font_opt.get_item_metadata(i)) == "butcherman":
			butcher_idx = i
			break
	_assert(butcher_idx >= 0, "Horror-Schrift 'butcherman' in Punkt-Dialog-Dropdown vorhanden")
	_assert(not font_opt.get_item_text(butcher_idx).ends_with("()"),
		"Font-Eintrag hat saubere Kategorie ohne leeres '()' (%s)" % font_opt.get_item_text(butcher_idx))
	FontLivePreviewHelper.simulate_mouse_hover_in_popup(font_opt, butcher_idx)
	var exp_butcher: Font = FontManager.load_font("butcherman", bundle)
	_assert(text_ed.get_theme_font("font") == exp_butcher,
		"Maus-Hover über 'Butcherman' im geöffneten Dropdown aktualisiert SOFORT die Dialogtext-Zeile")
	_assert(story_panel.stage_preview.point_dialog_font_override_id == "butcherman",
		"Maus-Hover über 'Butcherman' aktualisiert SOFORT den Dialog über dem Charakter auf der 1024×768-Kulisse")
	font_opt.get_popup().popup_hide.emit()
	await process_frame
	_assert(story_panel.stage_preview.point_dialog_font_override_id == "",
		"Nach Schließen ohne Klick wird das Live-Override auf der Kulisse sauber zurückgesetzt")

	# Speichern & Neuladen (font_size=30 & custom_pos=[615, 240] bleiben erhalten!)
	var sv_res: Dictionary = pm.save_current_project()
	_assert(bool(sv_res.get("ok", false)), "Projekt mit v2.1.2 Dialog-Einstellungen gespeichert")
	var rel := ProjectRepository.load_project(proj_dir)
	_assert(bool(rel.get("ok", false)), "Projekt erfolgreich neu geladen")
	var rel_prolog := StorySequenceDocument.get_chapter_prolog(rel["bundle"], "chap_01")
	var rel_sub0: Dictionary = rel_prolog["main_steps"][0]["substeps"][0]
	var rel_md := StorySequenceDocument.get_actor_motion(rel_sub0, herbert_id, Vector2(775, 561))
	var rel_ln0: Dictionary = rel_md["point_dialogs"]["start"][0]
	_assert(int(rel_ln0.get("font_size", 0)) == 30, "Individuelle Schriftgröße (30 px) überlebt JSON-Roundtrip")
	var rel_cpos: Array = rel_ln0.get("custom_pos", [])
	_assert(rel_cpos.size() == 2 and int(rel_cpos[0]) == 615 and int(rel_cpos[1]) == 240,
		"Frei verschobene Dialog-Position [615, 240] überlebt JSON-Roundtrip")

	# Reset-Button „↺ Über Kopf“ setzt custom_pos wieder auf Auto zurück
	story_panel._on_pdlg_reset_pos("char")
	_assert((story_panel.stage_preview.preview_point_dialog.get("custom_pos", []) as Array).is_empty(),
		"Button '↺ Über Kopf' setzt verschobenen Dialog sauber auf Automatik zurück")

	# ------------------------------------------------------------------
	# 3. Teils-Vollbild-Geometrie & Vollbild-Sequenz-Test
	# ------------------------------------------------------------------
	print("[3] Teils-Vollbild im Prolog-Editor & Vollbild-Präsentation im Sequenz-Test")
	_assert(story_panel.partial_fullscreen_btn != null, "Prolog/Epilog/Zwischensequenz-Editor besitzt '⛶ Teils-Vollbild'-Button")
	var shell: Control = load("res://src/ui/single_window_shell.tscn").instantiate()
	root.add_child(shell)
	# FullHD 1920×1080: Werkzeuge-Button (~206 px links) & Reihe 1 (~38 px oben) bleiben frei!
	var r_fhd: Rect2i = shell.compute_story_partial_fullscreen_rect(Vector2i(0, 0), Vector2i(1920, 1080), 206, 38, 76, 26)
	_assert(r_fhd.position.x >= 206 and r_fhd.position.y >= 38,
		"FullHD Teils-Vollbild lässt Reihe 1 & '☰ Werkzeuge' komplett frei (pos=%s)" % str(r_fhd.position))
	_assert(r_fhd.size.x >= 1700 and r_fhd.size.y >= 1000,
		"FullHD Teils-Vollbild nutzt volle Restfläche ohne Abschneiden (size=%s)" % str(r_fhd.size))
	# Schmalerer Laptop 1280×720: startet unterhalb der kompletten Kopfzeile (y >= 78) über volle Breite!
	var r_hd: Rect2i = shell.compute_story_partial_fullscreen_rect(Vector2i(0, 0), Vector2i(1280, 720), 206, 38, 76, 26)
	_assert(r_hd.position.y >= 78 and r_hd.size.x >= 1260,
		"Kleiner Bildschirm startet unterhalb '☰ Werkzeuge' über volle Breite (pos=%s, size=%s)" % [str(r_hd.position), str(r_hd.size)])

	var test_panel: Control = load("res://src/editors/testing/test_mode_panel.tscn").instantiate()
	root.add_child(test_panel)
	test_panel.set_story_fullscreen_presentation(true)
	var left_scroll := test_panel.get_node_or_null("RootMargin/Columns/LeftScroll") as Control
	_assert(left_scroll != null and not left_scroll.visible,
		"Vollbild-Sequenztest blendet linke Debug-Leiste sauber aus")
	_assert(test_panel._exit_fullscreen_btn != null and test_panel._exit_fullscreen_btn.visible,
		"Vollbild-Sequenztest zeigt '✕ Vollbild beenden (Esc)'-Button an")
	test_panel.set_story_fullscreen_presentation(false)
	_assert(left_scroll.visible and not test_panel._exit_fullscreen_btn.visible,
		"Normaler Testmodus stellt linke Leiste sauber wieder her")

	# ------------------------------------------------------------------
	# 4. Bugfix Sprech- & Geh-Animation in Prolog / Epilog / Zwischensequenzen
	# ------------------------------------------------------------------
	print("[4] Bugfix Sprech- & Geh-Animation in Prolog / Epilog / Zwischensequenzen")
	var sess := AdventureSession.new()
	sess.start_test_session(rel["bundle"], {"skip_prolog": false}, lm, tmp_root)
	_assert(sess.is_story_sequence_active(), "Prolog-Test für Animations-Prüfung gestartet")
	var pds_rt := sess.get_active_story_point_dialogs()
	_assert(pds_rt.size() == 1 and int(pds_rt[0].get("font_size", 0)) == 30,
		"Laufzeit übernimmt per-Zeile Schriftgröße (30 px) sauber")
	var rt_cpos: Array = pds_rt[0].get("custom_pos", [])
	_assert(rt_cpos.size() == 2 and int(rt_cpos[0]) == 615 and int(rt_cpos[1]) == 240,
		"Laufzeit übernimmt verschobene Dialog-Position [615, 240] sauber")

	# Sprechanimation: über 0.8 s müssen BEIDE Frames (Mund offen UND Mund zu) erscheinen!
	var talk_seen: Dictionary = {}
	for _k in range(8):
		var hc: Dictionary = sess.story_characters[herbert_id]
		var el := float(hc.get("anim_elapsed_sec", 0.0))
		var fp := CharacterDocument.get_frame_path_for_visual_state(herbert, "talk_front", el, {})
		talk_seen[fp] = true
		sess.advance(0.1)
	_assert(talk_seen.has("assets/h_talk_f_open.png") and talk_seen.has("assets/h_idle_f.png"),
		"Sprech-Animation wechselt sauber zwischen Mund-offen & Mund-zu (gesehen: %s)" % str(talk_seen.keys()))

	# 1-Frame-Sprech-Animation Fallback: muss automatisch mit idle_right abwechseln!
	var f_t0 := CharacterDocument.get_frame_path_at_time(herbert, "talk_right", 0.05)
	var f_t1 := CharacterDocument.get_frame_path_at_time(herbert, "talk_right", 0.25)
	_assert(f_t0 == "assets/h_talk_r_open.png" and f_t1 == "assets/h_idle_r.png",
		"Auch 1-Bild-Sprechanimation wechselt automatisch mit Stehen-Bild (t0=%s, t1=%s)" % [f_t0, f_t1])

	# Warten bis Start-Dialog fertig ist und Herbert losläuft -> Geh-Animation muss Frames wechseln!
	for _k in range(25):
		sess.advance(0.1)
	var walk_seen: Dictionary = {}
	var start_walk_x := (sess.story_characters[herbert_id]["pos"] as Vector2).x
	for _k in range(10):
		var hc_w: Dictionary = sess.story_characters[herbert_id]
		var el_w := float(hc_w.get("anim_elapsed_sec", 0.0))
		var fac_w := str(hc_w.get("facing", "left"))
		var fp_w := CharacterDocument.get_frame_path_for_visual_state(herbert, "walk_" + fac_w, el_w, {})
		walk_seen[fp_w] = true
		sess.advance(0.08)
	var end_walk_x := (sess.story_characters[herbert_id]["pos"] as Vector2).x
	_assert(end_walk_x < start_walk_x - 30.0,
		"Herbert läuft nach Start-Dialog sauber nach links (%.1f -> %.1f)" % [start_walk_x, end_walk_x])
	_assert(walk_seen.has("assets/h_walk_l_1.png") and walk_seen.has("assets/h_walk_l_2.png"),
		"Geh-Animation wechselt sauber zwischen beiden Geh-Bildern (gesehen: %s)" % str(walk_seen.keys()))

	# Aufräumen
	for n in [story_panel, shell, test_panel]:
		if is_instance_valid(n):
			n.queue_free()
	if lm != null:
		lm.release_lock()

	print("=== v2.1.2 Prüfung abgeschlossen: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
