extends SceneTree

## Automatisierte End-to-End-Prüfung für Point&Click Adventure Schmiede v2.1.1:
## 1. Version & Fenstertitel ("Point&Click Adventure Schmiede v2.1.1")
## 2. Kopfsichere Dialog-Positionierung (über echter Sprite-Oberkante, niemals über dem Kopf,
##    niemals außerhalb des 1024×768-Bildes – links, rechts, oben & bei Name-über-Kopf)
## 3. 4 wählbare Dialog-Stile (Standard: Schatten-Hintergrund + 3 Alternativen) + JSON-Roundtrip
## 4. Figuren-/NPC-Namen-Anzeige (Standard: Tooltip über Mauspfeil) in Prolog, Epilog,
##    Zwischensequenz UND normaler Kulisse
## 5. Live-Schriftvorschau beim Maus-Drüberfahren & Pfeiltasten (↑/↓) in ALLEN Editoren:
##    Prolog/Epilog/Zwischensequenz (Erzähler + Wegpunkt-Dialog), Dialogeditor, Figuren-Editor,
##    Spiel-Design-Editor + sauberes Zurücksetzen beim Abbrechen (popup_hide)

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
	print("=== Starte v2.1.1 Prüfung (Kopfsichere Dialoge, 4 Dialog-Stile, Namens-Tooltip & Live-Schriftvorschau) ===")
	var pm := root.get_node_or_null("/root/ProjectManager")
	var lm := root.get_node_or_null("/root/LockManager")
	if pm == null:
		_assert(false, "ProjectManager Autoload fehlt")
		quit(1)
		return

	var tmp_root := "/tmp/pnc_test_v2_1_1_%d" % Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(tmp_root)

	# ------------------------------------------------------------------
	# 1. Version & Fenstertitel
	# ------------------------------------------------------------------
	print("[1] Version & Fenstertitel")
	var vinfo: Dictionary = AppConstants.load_version_info()
	_assert(int(vinfo.get("major", 0)) == 2 and int(vinfo.get("minor", 0)) == 1 and int(vinfo.get("patch", 0)) >= 1,
		"version.json liefert v2.1.1+ (ist %d.%d.%d)" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))])
	var exp_title := "Point&Click Adventure Schmiede v%d.%d.%d" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))]
	_assert(AppConstants.get_app_title() == exp_title,
		"Fenstertitel lautet exakt '%s'" % exp_title)

	# Testprojekt mit hoher Figur "Herbert" (120×240 px Sprite!) + NPC "Wächter"
	var proj_dir := tmp_root.path_join("test_v211_proj")
	var cr: Dictionary = pm.create_project(proj_dir, "V211 Testspiel", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	_assert(bool(cr.get("ok", false)), "Testprojekt erfolgreich angelegt")
	var bundle: Dictionary = pm.current_bundle

	var tall_rel := "assets/characters/herbert_tall.png"
	var tall_abs := proj_dir.path_join(tall_rel)
	DirAccess.make_dir_recursive_absolute(tall_abs.get_base_dir())
	var img := Image.create(120, 240, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.25, 0.55, 0.85, 1.0))
	img.save_png(tall_abs)

	var herbert := CharacterDocument.find_main_hero(bundle)
	herbert["name"] = "Herbert"
	herbert["scale"] = 1.0
	herbert["animations"]["idle_front"]["frames"] = [tall_rel]
	var herbert_id := str(herbert.get("id", ""))

	var npc_char := CharacterDocument.create_character_in_bundle(bundle, "Geheimnisvoller Wächter", false, "#93C5FD", "voice_male_neutral", "npc")
	npc_char["animations"]["idle_front"]["frames"] = [tall_rel]
	var npc_char_id := str(npc_char.get("id", ""))

	# ------------------------------------------------------------------
	# 2. Kopfsichere Dialog-Positionierung & strikte 1024×768-Begrenzung
	# ------------------------------------------------------------------
	print("[2] Kopfsichere Dialog-Positionierung & strikte Bildbegrenzung")
	var active_st := UiStyleDocument.get_active_style(bundle)
	_assert(str(active_st.get("dialog_box_style", "")) == "shadow_box", "Standard-Dialog-Stil ist 'shadow_box'")
	_assert(str(active_st.get("character_name_display_mode", "")) == "hover_tooltip", "Standard-Namensanzeige ist 'hover_tooltip' (Tooltip über Mauspfeil)")
	_assert(not bool(active_st.get("show_speaker_prefix_above_head", true)), "Standard: kein doppeltes 'Herbert: ' direkt über dem Kopf")
	_assert(UiStyleDocument.DIALOG_BOX_STYLES.size() >= 4, "Mindestens 4 wählbare Dialog-Stile vorhanden (%d)" % UiStyleDocument.DIALOG_BOX_STYLES.size())

	var session := AdventureSession.new()
	session.start_test_session(bundle, {"skip_prolog": true}, lm, tmp_root)
	var stage_view := AdventureStageView.new()
	stage_view.size = Vector2(1024.0, 768.0)
	stage_view.session = session
	root.add_child(stage_view)

	var stage_rect := Rect2(0.0, 0.0, 1024.0, 768.0)
	var h_foot := Vector2(512.0, 660.0)
	var head_y := stage_view.compute_character_head_top_y(herbert_id, h_foot, stage_rect, 1.0, false)
	_assert(absf(head_y - 420.0) < 2.0, "Echte Kopf-Oberkante bei 240px-Sprite erkannt (erwartet ~420, ist %.1f)" % head_y)

	var dlg_mid := stage_view.compute_floating_dialog_rect(stage_rect, h_foot.x, head_y, 380.0, 88.0, 1.0, 14.0)
	_assert(dlg_mid.end.y <= head_y - 12.0, "Dialog in der Mitte liegt sauber ÜBER dem Kopf (box.end.y=%.1f <= head=%.1f)" % [dlg_mid.end.y, head_y])
	_assert(stage_rect.encloses(dlg_mid), "Dialog in der Mitte bleibt komplett innerhalb von 1024×768")

	# Linker & rechter Bildrand: darf niemals aus dem Bild ragen!
	var dlg_left := stage_view.compute_floating_dialog_rect(stage_rect, 18.0, head_y, 420.0, 90.0, 1.0, 14.0)
	_assert(stage_rect.encloses(dlg_left) and dlg_left.position.x >= 10.0,
		"Dialog ganz links bleibt sauber im Bild (x=%.1f, w=%.1f)" % [dlg_left.position.x, dlg_left.size.x])
	_assert(dlg_left.end.y <= head_y - 12.0, "Dialog ganz links verdeckt den Kopf nicht")

	var dlg_right := stage_view.compute_floating_dialog_rect(stage_rect, 1010.0, head_y, 420.0, 90.0, 1.0, 14.0)
	_assert(stage_rect.encloses(dlg_right) and dlg_right.end.x <= 1014.0,
		"Dialog ganz rechts bleibt sauber im Bild (end.x=%.1f)" % dlg_right.end.x)
	_assert(dlg_right.end.y <= head_y - 12.0, "Dialog ganz rechts verdeckt den Kopf nicht")

	# Figur steht ganz weit oben am oberen Rand: Box weicht seitlich aus statt Kopf zu überdecken!
	var high_head_y := 54.0
	var dlg_top := stage_view.compute_floating_dialog_rect(stage_rect, 300.0, high_head_y, 320.0, 84.0, 1.0, 14.0)
	_assert(stage_rect.encloses(dlg_top), "Dialog am oberen Rand bleibt strikt im Bild")
	_assert(dlg_top.position.x > 340.0, "Dialog am oberen Rand weicht seitlich neben den Kopf aus (x=%.1f)" % dlg_top.position.x)

	# Wenn Name dauerhaft über der Figur aktiv ist, rückt der Dialog noch etwas höher über den Namen!
	active_st["character_name_display_mode"] = "above_head"
	var head_y_with_name := stage_view.compute_character_head_top_y(herbert_id, h_foot, stage_rect, 1.0, false)
	_assert(head_y_with_name < head_y - 16.0,
		"Bei 'above_head' lässt die Kopf-Oberkante zusätzlich Platz über dem Namensschild (%.1f < %.1f)" % [head_y_with_name, head_y])
	active_st["character_name_display_mode"] = "hover_tooltip"

	# ------------------------------------------------------------------
	# 3. Namens-Tooltip über Mauspfeil in Prolog, Epilog, Zwischensequenz & Kulisse
	# ------------------------------------------------------------------
	print("[3] Namens-Tooltip in Prolog, Epilog, Zwischensequenz & Kulisse")
	var prolog_seq := StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
	var prolog_main := StorySequenceDocument.ensure_v205_structure(prolog_seq)
	prolog_main.clear()
	var pm0 := StorySequenceDocument.create_default_main_step("Düsterer Wald")
	pm0["scene_characters"] = [
		{"character_id": herbert_id, "name": "Herbert", "start_pos": [320.0, 620.0], "start_facing": "front"},
		{"character_id": npc_char_id, "name": "Geheimnisvoller Wächter", "start_pos": [720.0, 620.0], "start_facing": "left"},
	]
	var ps0 := StorySequenceDocument.create_default_substep("")
	ps0["show_text_bar"] = false
	StorySequenceDocument.set_actor_motion(ps0, herbert_id, {
		"action": "stand_look",
		"facing": "front",
		"target_pos": [320.0, 620.0],
		"walk_speed": 180.0,
		"after_reach": "stay",
		"path_profile": "straight",
		"waypoints": [],
		"point_dialogs": {
			"start": [ObjectNpcDocument.create_point_dialog_line("Oh Mann, was für ein düsterer Wald!", "front", 4.0, "", true, "", "creepster")],
		},
	})
	pm0["substeps"] = [ps0]
	prolog_main.append(pm0)
	StorySequenceDocument.sync_legacy_steps_mirror(prolog_seq)

	session.start_test_session(bundle, {"skip_prolog": false}, lm, tmp_root)
	session.advance(0.05)
	_assert(session.is_story_sequence_active(), "Prolog läuft für Tooltip- und Punkt-Dialog-Prüfung")
	var pds := session.get_active_story_point_dialogs()
	_assert(pds.size() == 1 and str(pds[0].get("font_id", "")) == "creepster",
		"Wegpunkt-Dialogzeile übernimmt ihre eigene Schriftart 'creepster' in der Laufzeit")
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(320.0, 500.0)) == "Herbert",
		"Im Prolog zeigt Maus-Hover über Herbert exakt den Tooltip 'Herbert'")
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(720.0, 500.0)) == "Geheimnisvoller Wächter",
		"Im Prolog zeigt Maus-Hover über NPC exakt den Tooltip 'Geheimnisvoller Wächter'")
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(50.0, 50.0)) == "",
		"Im Prolog zeigt Maus-Hover auf leerer Fläche keinen Tooltip")

	# Zwischensequenz-Check
	var cut_seq := StorySequenceDocument.create_named_cutscene(bundle, "Test_Cutscene")
	cut_seq["main_steps"] = prolog_main.duplicate(true)
	StorySequenceDocument.sync_legacy_steps_mirror(cut_seq)
	session.start_story_sequence(cut_seq, "cutscene")
	session.advance(0.05)
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(320.0, 500.0)) == "Herbert",
		"In Zwischensequenz zeigt Maus-Hover über Herbert exakt den Tooltip 'Herbert'")

	# Epilog-Check
	var ep_seq := StorySequenceDocument.get_chapter_epilog(bundle, "chap_01")
	ep_seq["main_steps"] = prolog_main.duplicate(true)
	StorySequenceDocument.sync_legacy_steps_mirror(ep_seq)
	session.start_story_sequence(ep_seq, "epilog")
	session.advance(0.05)
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(720.0, 500.0)) == "Geheimnisvoller Wächter",
		"Im Epilog zeigt Maus-Hover über NPC exakt den Tooltip 'Geheimnisvoller Wächter'")

	# Normale Spiel-Kulisse: Herbert + platzierter NPC per Maus-Hover
	var room_id := str(bundle.get("rooms", {}).keys()[0])
	var room: Dictionary = bundle["rooms"][room_id]
	RoomDocument.add_npc_to_room(room, "Geheimnisvoller Wächter", npc_char_id, Vector2(680.0, 580.0))
	room["start_position"] = [300.0, 580.0]
	session.start_test_session(bundle, {"skip_prolog": true}, lm, tmp_root)
	session.mover.position = Vector2(300.0, 580.0)
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(300.0, 480.0)) == "Herbert",
		"In der Spiel-Kulisse zeigt Maus-Hover über Hauptfigur exakt 'Herbert'")
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(680.0, 480.0)) == "Geheimnisvoller Wächter",
		"In der Spiel-Kulisse zeigt Maus-Hover über NPC exakt 'Geheimnisvoller Wächter'")

	active_st["character_name_display_mode"] = "hidden"
	_assert(stage_view.get_tooltip_at_logical_pos(Vector2(300.0, 480.0)) == "",
		"Bei 'hidden' wird kein Figuren-Namens-Tooltip angezeigt")
	active_st["character_name_display_mode"] = "hover_tooltip"

	# ------------------------------------------------------------------
	# 4. Live-Schriftvorschau (Hover & Pfeiltasten ↑/↓) in ALLEN Editoren
	# ------------------------------------------------------------------
	print("[4] Live-Schriftvorschau in Prolog/Epilog/Zwischensequenz, Dialog-, Figuren- & Spiel-Design-Editor")

	# 4a) StorySequenceEditorPanel (Erzähler-Schrift + Wegpunkt-Dialog-Schrift)
	var story_panel: Control = load("res://src/editors/story/story_sequence_editor_panel.tscn").instantiate()
	root.add_child(story_panel)
	story_panel.setup_mode("prolog", "chap_01")
	var horror_idx := -1
	for i in range(story_panel.step_font_option.item_count):
		if str(story_panel.step_font_option.get_item_metadata(i)) == "creepster":
			horror_idx = i
			break
	_assert(horror_idx >= 0, "Horror-Schrift 'creepster' in Prolog step_font_option vorhanden")
	var before_saved_fid := str(ps0.get("font_id", ""))
	FontLivePreviewHelper.simulate_hover_or_arrow_focus(story_panel.step_font_option, horror_idx)
	var preview_f: Font = story_panel.step_text_edit.get_theme_font("font")
	var expected_horror_f: Font = FontManager.load_font("creepster", bundle)
	_assert(preview_f == expected_horror_f,
		"Prolog Erzähler-Textfeld übernimmt Schrift SOFORT live bei Hover/Pfeiltaste ohne Klick")
	_assert(story_panel.stage_preview.preview_font_override_id == "creepster",
		"Prolog 1024×768-Vorschau übernimmt Schrift SOFORT live bei Hover/Pfeiltaste")
	_assert(str(ps0.get("font_id", "")) == before_saved_fid,
		"Bloßes Drüberfahren ändert den gespeicherten Wert noch nicht")
	# Abbrechen per popup_hide stellt die ursprüngliche Schrift wieder her
	story_panel.step_font_option.get_popup().popup_hide.emit()
	await process_frame
	_assert(story_panel.stage_preview.preview_font_override_id == "",
		"Nach Schließen ohne Klick wird Live-Vorschau-Override sauber zurückgesetzt")

	# Wegpunkt-Dialog Schrift-Dropdown direkt neben dem Dialogtextfeld!
	story_panel._focus_character(herbert_id)
	var char_pdlg_font_opt: OptionButton = story_panel._char_pdlg_ui.get("font_opt")
	var char_pdlg_text_ed: LineEdit = story_panel._char_pdlg_ui.get("text_edit")
	_assert(char_pdlg_font_opt != null and char_pdlg_text_ed != null,
		"Wegpunkt-Dialog-Editor besitzt eigenes Schrift-Dropdown direkt beim Textfeld")
	var fantasy_idx := -1
	for i in range(char_pdlg_font_opt.item_count):
		if str(char_pdlg_font_opt.get_item_metadata(i)) == "cinzel":
			fantasy_idx = i
			break
	var hover_fid := FontLivePreviewHelper.simulate_hover_or_arrow_focus(char_pdlg_font_opt, fantasy_idx)
	var pdlg_live_f: Font = char_pdlg_text_ed.get_theme_font("font")
	_assert(pdlg_live_f == FontManager.load_font(hover_fid, bundle),
		"Wegpunkt-Dialog Textfeld zeigt Schrift '%s' SOFORT live bei Hover/Pfeiltaste" % hover_fid)

	# 4b) DialogEditorPanel (Schriftart direkt neben line_text_edit)
	var dlg := DialogDocument.create_dialog_in_bundle(bundle, "Testdialog v211")
	DialogDocument.add_node(dlg, herbert_id, "Das ist eine Testzeile für die Live-Schriftvorschau!")
	var dlg_panel: Control = load("res://src/editors/dialog/dialog_editor_panel.tscn").instantiate()
	root.add_child(dlg_panel)
	dlg_panel.refresh_from_project()
	_assert(dlg_panel.line_font_option != null and dlg_panel.line_font_option.item_count > 2,
		"Dialogeditor besitzt Schrift-Auswahl direkt neben dem Dialogtextfeld")
	var dlg_horror_idx := -1
	for i in range(dlg_panel.line_font_option.item_count):
		if str(dlg_panel.line_font_option.get_item_metadata(i)) == "creepster":
			dlg_horror_idx = i
			break
	FontLivePreviewHelper.simulate_hover_or_arrow_focus(dlg_panel.line_font_option, dlg_horror_idx)
	_assert(dlg_panel.line_text_edit.get_theme_font("font") == expected_horror_f,
		"Dialogeditor Textfeld zeigt Schrift SOFORT live bei Hover/Pfeiltaste")
	_assert(dlg_panel.preview_text_label.get_theme_font("font") == expected_horror_f,
		"Dialogeditor Vorschau-Label zeigt Schrift SOFORT live bei Hover/Pfeiltaste")
	# Jetzt verbindlich auswählen -> muss gespeichert und im DialogRunner durchgereicht werden!
	dlg_panel.line_font_option.select(dlg_horror_idx)
	dlg_panel.line_font_option.item_selected.emit(dlg_horror_idx)
	_assert(str(dlg["nodes"][0].get("font_id_override", "")) == "creepster",
		"Dialogzeile speichert gewählte Schriftart 'creepster'")
	var runner := DialogRunner.new()
	runner.start_dialog(bundle, session.save_data, str(dlg["id"]))
	_assert(str(runner.current_line_info.get("font_id_override", "")) == "creepster",
		"DialogRunner reicht 'font_id_override' sauber an den Player weiter")

	# 4c) CharacterEditorPanel (Live-Vorschau direkt unter char_dialog_font_option)
	var char_panel: Control = load("res://src/editors/character/character_editor_panel.tscn").instantiate()
	root.add_child(char_panel)
	char_panel.refresh_from_project()
	_assert(char_panel.char_dialog_font_preview_label != null,
		"Figuren-Editor besitzt Live-Schriftvorschau-Label direkt unter der Schriftauswahl")
	var ch_horror_idx := -1
	for i in range(char_panel.char_dialog_font_option.item_count):
		if str(char_panel.char_dialog_font_option.get_item_metadata(i)) == "creepster":
			ch_horror_idx = i
			break
	FontLivePreviewHelper.simulate_hover_or_arrow_focus(char_panel.char_dialog_font_option, ch_horror_idx)
	_assert(char_panel.char_dialog_font_preview_label.get_theme_font("font") == expected_horror_f,
		"Figuren-Editor Live-Vorschau aktualisiert sich SOFORT bei Hover/Pfeiltaste")

	# 4d) UiStyleEditorPanel (Dialog-Stil, Figuren-Namen-Modus + Live-Schriftvorschau)
	var ui_panel: Control = load("res://src/editors/ui_style/ui_style_editor_panel.tscn").instantiate()
	root.add_child(ui_panel)
	ui_panel.refresh_from_project()
	_assert(ui_panel.dialog_box_style_option != null and ui_panel.dialog_box_style_option.item_count == 4,
		"Spiel-Design bietet alle 4 Dialog-Stile zur Auswahl")
	_assert(ui_panel.char_name_mode_option != null and ui_panel.char_name_mode_option.item_count == 3,
		"Spiel-Design bietet alle 3 Figuren-Namen-Modi (Tooltip Standard / Über Figur / Ausblenden)")
	var ui_horror_idx := -1
	for i in range(ui_panel.dialog_font_option.item_count):
		if str(ui_panel.dialog_font_option.get_item_metadata(i)) == "creepster":
			ui_horror_idx = i
			break
	FontLivePreviewHelper.simulate_hover_or_arrow_focus(ui_panel.dialog_font_option, ui_horror_idx)
	_assert(ui_panel.dialog_font_preview_label.get_theme_font("font") == expected_horror_f,
		"Spiel-Design Dialog-Schriftvorschau aktualisiert sich SOFORT bei Hover/Pfeiltaste")

	# Dialog-Stil auf 'modern_accent' umstellen, speichern & neu laden (JSON-Roundtrip)
	for i in range(ui_panel.dialog_box_style_option.item_count):
		if str(ui_panel.dialog_box_style_option.get_item_metadata(i)) == "modern_accent":
			ui_panel.dialog_box_style_option.select(i)
			ui_panel.dialog_box_style_option.item_selected.emit(i)
			break
	var save_res: Dictionary = pm.save_current_project()
	_assert(bool(save_res.get("ok", false)), "Projekt erfolgreich gespeichert")
	var reloaded := ProjectRepository.load_project(proj_dir)
	_assert(bool(reloaded.get("ok", false)), "Projekt erfolgreich neu geladen")
	var rb: Dictionary = reloaded["bundle"]
	var rst := UiStyleDocument.get_active_style(rb)
	_assert(str(rst.get("dialog_box_style", "")) == "modern_accent",
		"Dialog-Stil 'modern_accent' überlebt JSON-Speichern & Neuladen verlustfrei")
	_assert(str(rst.get("character_name_display_mode", "")) == "hover_tooltip",
		"Namens-Modus 'hover_tooltip' überlebt JSON-Speichern & Neuladen verlustfrei")

	# Aufräumen
	for n in [stage_view, story_panel, dlg_panel, char_panel, ui_panel]:
		if is_instance_valid(n):
			n.queue_free()
	if lm != null:
		lm.release_lock()

	print("=== v2.1.1 Prüfung abgeschlossen: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
