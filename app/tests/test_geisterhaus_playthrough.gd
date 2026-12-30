extends SceneTree

## Vollständiger automatisierter Headless-Durchspiel-Test für „Horror im Alten Geisterhaus“
## Ausführung: godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd

var PROJECT_DIR: String = ProjectSettings.globalize_path("res://..").simplify_path().path_join("test_adventure_geisterhaus_v2_0_6")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [OK] " + label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("  [FEHLER] " + label)


func _tick(session: AdventureSession, total_sec: float, step: float = 0.05) -> void:
	var t := 0.0
	while t < total_sec:
		session.advance(step)
		t += step


func _finish_walk_and_fade(session: AdventureSession) -> void:
	for _i in range(260):
		session.advance(0.05)
		if not session.mover.is_moving and session._fade_state.is_empty():
			break


func _read_all_dialog_lines(session: AdventureSession) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var safety := 0
	while session.dialog_runner.is_active and safety < 30:
		safety += 1
		var info := session.dialog_runner.current_line_info.duplicate(true)
		lines.append({
			"speaker_id": str(info.get("speaker_id", "")),
			"speaker_name": str(info.get("speaker_name", "")),
			"text": str(info.get("text", "")),
		})
		session.advance_dialog()
	return lines


func _find_room_id_by_name(bundle: Dictionary, room_name: String) -> String:
	for rid in bundle.get("rooms", {}).keys():
		var r: Dictionary = bundle["rooms"][rid]
		if str(r.get("name", "")) == room_name:
			return str(rid)
	return ""


func _find_exit_by_name(room: Dictionary, name_sub: String) -> Dictionary:
	for ex in RoomDocument.get_exits(room):
		if str(ex.get("name", "")).findn(name_sub) >= 0:
			return ex
	return {}


func _find_npc_by_name(room: Dictionary, name_sub: String) -> Dictionary:
	for n in RoomDocument.get_npcs(room):
		if str(n.get("name", "")).findn(name_sub) >= 0:
			return n
	return {}


func _find_obj_by_name(room: Dictionary, name_sub: String) -> Dictionary:
	for o in room.get("objects", []):
		if str(o.get("name", "")).findn(name_sub) >= 0:
			return o
	return {}


func _find_item_by_name(bundle: Dictionary, name_sub: String) -> Dictionary:
	for it in ItemDocument.get_items(bundle):
		if str(it.get("name", "")).findn(name_sub) >= 0:
			return it
	return {}


func _run() -> void:
	print("=== Vollständiger Selbsttest: Horror im Alten Geisterhaus (v2.0.7) ===")

	# ------------------------------------------------------------------
	# 0. Projekt laden & Grundanforderungen prüfen
	# ------------------------------------------------------------------
	var loaded := ProjectRepository.load_project(PROJECT_DIR)
	_assert(bool(loaded.get("ok", false)), "0. Projekt test_adventure_geisterhaus_v2_0_6/ erfolgreich geladen")
	if not bool(loaded.get("ok", false)):
		quit(1)
		return
	var bundle: Dictionary = loaded["bundle"]

	var ver_info := AppConstants.load_version_info()
	var exp_title := "Point&Click Adventure Schmiede v%d.%d.%d" % [int(ver_info["major"]), int(ver_info["minor"]), int(ver_info["patch"])]
	_assert(
		AppConstants.get_app_title() == exp_title and (int(ver_info["minor"]) > 0 or int(ver_info["patch"]) >= 7),
		"0. Maker-Version & Fenstertitel sind exakt „%s“" % exp_title
	)
	_assert(bundle["rooms"].size() == 4, "0. Projekt hat exakt 4 Räume (Wohnzimmer, Flur, 1. Stock, Keller)")
	_assert(StorySequenceDocument.get_named_cutscenes(bundle).is_empty(), "0. Keine Zwischensequenzen im Projekt angelegt")
	_assert(FileAccess.file_exists(PROJECT_DIR.path_join("assets/Black.bmp")), "0. Black.bmp (1024×768) vorhanden")

	var active_style := UiStyleDocument.get_active_style(bundle)
	_assert(str(active_style.get("dialog_font_id", "")) == "jolly_lodger", "0. Integrierte Horror-Schrift (jolly_lodger) als Spielschrift aktiv")

	var hero := CharacterDocument.find_main_hero(bundle)
	_assert(str(hero.get("name", "")) == "Herbert", "0. Hauptfigur heißt exakt „Herbert“")
	_assert(str(hero.get("font_id", "")) == "jolly_lodger", "0. Herbert nutzt Horror-Schrift jolly_lodger")

	var id_wohn := _find_room_id_by_name(bundle, "Wohnzimmer")
	var id_flur := _find_room_id_by_name(bundle, "Flur")
	var id_og := _find_room_id_by_name(bundle, "1. Stock")
	var id_keller := _find_room_id_by_name(bundle, "Keller")
	_assert(not id_wohn.is_empty() and not id_flur.is_empty() and not id_og.is_empty() and not id_keller.is_empty(), "0. Alle 4 Räume gefunden")
	_assert(CharacterDocument.get_hero_start_room_id(bundle) == id_wohn, "0. Startraum der Hauptfigur ist Wohnzimmer")

	# Alle Comic-Assets auf gültige Existenz & Auflösung prüfen
	for bg_rel in ["assets/bg_wohnzimmer_a.bmp", "assets/bg_wohnzimmer_b.bmp", "assets/bg_flur_a.bmp", "assets/bg_obergeschoss_a.bmp", "assets/bg_keller_a.bmp", "assets/bg_keller_b.bmp", "assets/prolog_01_wald.png", "assets/epilog_01_nacht_aussen.png"]:
		var img := Image.load_from_file(PROJECT_DIR.path_join(bg_rel))
		_assert(img != null and img.get_width() == 1024 and img.get_height() == 768, "0. Kulissenbild %s ist sauber 1024×768" % bg_rel)

	var lock_mgr := root.get_node_or_null("ActionLockManager")
	var session := AdventureSession.new()

	# ------------------------------------------------------------------
	# 1. PROLOG (OHNE Audio, 5 Comic-Bilder, Black.bmp-Blenden, fliegende Krähen-ObjektNPCs)
	# ------------------------------------------------------------------
	var start_res := session.start_normal_game(bundle, lock_mgr, "", {})
	_assert(bool(start_res.get("ok", false)) and session.phase == "prolog", "1. Normaler Spielstart beginnt im Prolog")
	_assert(session.is_action_bar_locked() and session.can_advance_weiter(), "1. Während Prolog sind 7 Aktionen gesperrt und nur „Weiter“ aktiv")

	var p_step0 := session.get_current_story_step()
	_assert(str(p_step0.get("image", "")) == "assets/prolog_01_wald.png", "1. Prolog-Szene 1 zeigt den düsteren Wald aus der Ferne")
	_assert(session.story_object_npcs.size() == 3, "1. Prolog-Szene 1 enthält 3 fliegende Krähen als ObjektNPCs")

	# Audio-Stille im Prolog prüfen
	var p_tracks: Dictionary = p_step0.get("audio_tracks", {})
	var prolog_silent := true
	for tk in p_tracks.keys():
		if not str(p_tracks[tk].get("file", "")).is_empty():
			prolog_silent = false
	_assert(prolog_silent and str(p_step0.get("voice_file", "")).is_empty(), "1. Prolog läuft komplett ohne Audio")

	# Krähen-Flug & Flügelschlag-Animation in Szene 1 prüfen
	var crow0_start_x: float = (session.story_object_npcs[0]["pos"] as Vector2).x
	var crow0_frame0: int = int(session.story_object_npcs[0]["frame_index"])
	_tick(session, 0.45, 0.05)
	var crow0_moved_x: float = (session.story_object_npcs[0]["pos"] as Vector2).x
	var crow0_frame1: int = int(session.story_object_npcs[0]["frame_index"])
	_assert(crow0_moved_x > crow0_start_x + 40.0, "1. Fliegende Krähen bewegen sich frei über den Himmel (x: %.1f -> %.1f)" % [crow0_start_x, crow0_moved_x])
	_assert(crow0_frame1 != crow0_frame0, "1. Fliegende Krähen wechseln ihre Flügelschlag-Bilder sichtbar")

	# Alle 5 Prolog-Bilder inkl. Black.bmp-Ausblendung durchlaufen
	var prolog_images: Array[String] = [str(p_step0.get("image", ""))]
	var saw_black_fade := false
	for _s in range(4):
		session.advance_story_sequence()
		if session.story_black_fade_state == "out":
			saw_black_fade = true
			# Black.bmp-Blende sauber ablaufen lassen
			_tick(session, 0.85, 0.05)
		prolog_images.append(str(session.get_current_story_step().get("image", "")))
	_assert(saw_black_fade, "1. Black.bmp-Ausblendung zwischen Prolog-Szenenbildern greift sauber")
	_assert(prolog_images.size() == 5 and prolog_images[4] == "assets/prolog_05_eingang.png", "1. Alle 5 Prolog-Comicbilder nacheinander abgespielt")

	# Letzten Prolog-Schritt abschließen -> Gameplay startet in Wohnzimmer!
	session.advance_story_sequence()
	_assert(session.phase == "gameplay", "1. Nach Prolog beginnt das Gameplay")
	_assert(str(session.save_data.get("current_room_id", "")) == id_wohn, "1. Herbert startet im Wohnzimmer (Erdgeschoss)")
	_assert(session.get_active_room_state_key() == "A", "1. Wohnzimmer startet in Zustand A (Schlüssel hoch an der Wand)")

	# ------------------------------------------------------------------
	# SCHRITT 1: Vom Wohnzimmer in den Flur gehen
	# ------------------------------------------------------------------
	var r_wohn: Dictionary = bundle["rooms"][id_wohn]
	var ex_wohn_flur := _find_exit_by_name(r_wohn, "Flur")
	var obj_key_wall := _find_obj_by_name(r_wohn, "hoch an der Wand")
	var obj_key_floor := _find_obj_by_name(r_wohn, "am Boden")
	_assert(RoomDocument.is_active_in_room_state(obj_key_wall, "A"), "Schritt 1: Wand-Schlüssel-Feld in Zustand A aktiv")
	_assert(not RoomDocument.is_active_in_room_state(obj_key_floor, "A"), "Schritt 1: Boden-Schlüssel in Zustand A noch NICHT aktiv")

	session.walk_to_exit_and_transition(str(ex_wohn_flur["id"]))
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_flur, "Schritt 1: Herbert betritt den Flur")

	var r_flur: Dictionary = bundle["rooms"][id_flur]
	var npc_blue := _find_npc_by_name(r_flur, "Blauer Geist")
	var ch_blue := CharacterDocument.find_character(bundle, str(npc_blue["character_id"]))
	_assert(
		CharacterDocument.resolve_visual_state_id(ch_blue, session.save_data["global_state"]["flags"]) == "normal",
		"Schritt 1: Blauer Geist startet in Gestalt „normal“"
	)

	# ------------------------------------------------------------------
	# SCHRITT 2: Frühe Blockaden VOR exit_door_tried (Keller 4-Zeiler + 1. Stock)
	# ------------------------------------------------------------------
	var ex_keller := _find_exit_by_name(r_flur, "Keller")
	var ex_og := _find_exit_by_name(r_flur, "1. Stock")
	var ex_haustuer := _find_exit_by_name(r_flur, "Ausgangstür")

	var blk_keller1 := session.walk_to_exit_and_transition(str(ex_keller["id"]))
	_assert(bool(blk_keller1.get("blocked", false)), "Schritt 2: Keller vor exit_door_tried blockiert")
	var keller1_lines := _read_all_dialog_lines(session)
	var expected_keller1 := [
		"ich will nicht in den keller",
		"ich will nur raus hier",
		"wenn es hier schon so grußelig ist,",
		"will ich nicht wissen wie es im keller ist …",
	]
	_assert(keller1_lines.size() == 4, "Schritt 2: Keller-Weigerung vor exit_door_tried hat exakt 4 Zeilen")
	for i in range(mini(4, keller1_lines.size())):
		_assert(str(keller1_lines[i]["text"]) == expected_keller1[i], "Schritt 2: Keller-Zeile %d exakt: „%s“" % [i + 1, expected_keller1[i]])
	_finish_walk_and_fade(session)

	var blk_og1 := session.walk_to_exit_and_transition(str(ex_og["id"]))
	_assert(bool(blk_og1.get("blocked", false)), "Schritt 2: 1. Stock vor exit_door_tried blockiert")
	var og1_lines := _read_all_dialog_lines(session)
	_assert(
		og1_lines.size() == 1 and str(og1_lines[0]["text"]) == "warum soll ich das furchterregende haus erkunden",
		"Schritt 2: 1.-Stock-Weigerung exakt: „warum soll ich das furchterregende haus erkunden“"
	)
	_finish_walk_and_fade(session)

	# ------------------------------------------------------------------
	# SCHRITT 3: Blauer Geist im Flur (wechselt in düstere Gestalt + exakter 4-Zeiler)
	# ------------------------------------------------------------------
	var bg_res := session.perform_verb("talk", str(npc_blue["id"]))
	_assert(bool(bg_res.get("ok", false)) and session.dialog_runner.is_active, "Schritt 3: Gespräch mit Blauem Geist gestartet")
	_assert(session.is_action_bar_locked() and session.can_advance_weiter(), "Schritt 3: 7 Aktionen während Dialog gesperrt, nur „Weiter“ aktiv")
	_assert(
		CharacterDocument.resolve_visual_state_id(ch_blue, session.save_data["global_state"]["flags"]) == "duester",
		"Schritt 3: Blauer Geist wechselt in Gestalt „duester“"
	)
	var bg_lines := _read_all_dialog_lines(session)
	var expected_bg := [
		["Blauer Geist", "du kommt hier nicht mehr heraus"],
		["Blauer Geist", "wir werden deine seele verzehren"],
		["Blauer Geist", "Ha HA HA HA …"],
		["Herbert", "ohh mein Gott wie soll ich den nur vertreiben ???"],
	]
	_assert(bg_lines.size() == 4, "Schritt 3: Blauer-Geist-Dialog hat exakt 4 Zeilen")
	for i in range(mini(4, bg_lines.size())):
		_assert(
			str(bg_lines[i]["speaker_name"]) == expected_bg[i][0] and str(bg_lines[i]["text"]) == expected_bg[i][1],
			"Schritt 3: Zeile %d (%s): „%s“" % [i + 1, expected_bg[i][0], expected_bg[i][1]]
		)
	_assert(not session.is_action_bar_locked(), "Schritt 3: Nach Dialog sind die 7 Aktionen wieder freigegeben")

	# ------------------------------------------------------------------
	# SCHRITT 4: Fluchtversuch an der Haustür -> exit_door_tried = true -> Keller-Text 2 + 1. Stock frei!
	# ------------------------------------------------------------------
	var blk_door := session.walk_to_exit_and_transition(str(ex_haustuer["id"]))
	_assert(bool(blk_door.get("blocked", false)), "Schritt 4: Blauer Geist blockiert die Ausgangstür")
	_assert(bool(session.save_data["global_state"]["flags"].get("exit_door_tried", false)) == true, "Schritt 4: Flag exit_door_tried = true gesetzt")
	_read_all_dialog_lines(session)
	_finish_walk_and_fade(session)
	_assert(session.mover.position.distance_to(Vector2(215.0, 635.0)) < 25.0, "Schritt 4: Herbert läuft nach Blockade zurück zum Startpunkt")

	# Keller erneut versuchen (mit exit_door_tried = true, aber Keller noch nicht frei!)
	var blk_keller2 := session.walk_to_exit_and_transition(str(ex_keller["id"]))
	_assert(bool(blk_keller2.get("blocked", false)), "Schritt 4: Keller bleibt nach exit_door_tried noch gesperrt")
	var keller2_lines := _read_all_dialog_lines(session)
	_assert(
		keller2_lines.size() == 1 and str(keller2_lines[0]["text"]) == "nein in den Keller bringen mich keine zehn Geister Pferde",
		"Schritt 4: Keller-Weigerung nach exit_door_tried exakt: „nein in den Keller bringen mich keine zehn Geister Pferde“"
	)
	_finish_walk_and_fade(session)

	# 1. Stock ist jetzt freigegeben!
	var go_og := session.walk_to_exit_and_transition(str(ex_og["id"]))
	_assert(not bool(go_og.get("blocked", false)), "Schritt 4: 1. Stock ab exit_door_tried = true freigegeben")
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_og, "Schritt 4: Herbert erreicht den 1. Stock")

	# ------------------------------------------------------------------
	# SCHRITT 5: 1. Stock – Weißer Geist (Variante 1) + Blaue Taschenlampe anschauen -> Keller frei!
	# ------------------------------------------------------------------
	var r_og: Dictionary = bundle["rooms"][id_og]
	var npc_white := _find_npc_by_name(r_og, "Weißer Geist")
	var obj_blue_lamp := _find_obj_by_name(r_og, "Blaue Taschenlampe")
	var ex_og_flur := _find_exit_by_name(r_og, "Flur")

	# Vor Dialog: Blaue Lampe anschauen schaltet Keller noch NICHT frei
	session.perform_verb("look", str(obj_blue_lamp["id"]))
	_read_all_dialog_lines(session)
	_assert(not bool(session.save_data["global_state"]["flags"].get("cellar_unlocked", false)), "Schritt 5: Keller vor Weißer-Geist-Dialog noch NICHT frei")

	# Gespräch mit Weißem Geist (Variante 1 – EXAKT 6 Zeilen!)
	session.perform_verb("talk", str(npc_white["id"]))
	var wg_lines := _read_all_dialog_lines(session)
	var expected_wg := [
		["Weißer Geist", "Wer wagt es, den Staub auf dieser Treppe zu wecken?"],
		["Weißer Geist", "Seit hundert Jahren hat kein Lebender diese Schwelle überquert …"],
		["Herbert", "Ich … ich will doch nur kurz nachsehen und bin gleich wieder weg!"],
		["Weißer Geist", "Die blaue Lampe hinter mir lockt dich, nicht wahr? Viele griffen nach ihr – ihre Schatten kleben noch immer an den Dielen."],
		["Herbert", "Ähm … plötzlich finde ich den Keller gar nicht mehr so schlimm … * sssschluck *"],
		["Weißer Geist", "Muahahahaha"],
	]
	_assert(wg_lines.size() == 6, "Schritt 5: Weißer-Geist-Dialog Variante 1 hat exakt 6 Zeilen")
	for i in range(mini(6, wg_lines.size())):
		_assert(
			str(wg_lines[i]["speaker_name"]) == expected_wg[i][0] and str(wg_lines[i]["text"]) == expected_wg[i][1],
			"Schritt 5: Variante 1 Zeile %d (%s) exakt" % [i + 1, expected_wg[i][0]]
		)
	_assert(not bool(session.save_data["global_state"]["flags"].get("cellar_unlocked", false)), "Schritt 5: Keller erst NACH Anschauen der Blauen Taschenlampe frei")

	# Jetzt Blaue Taschenlampe anschauen -> Keller freigegeben!
	session.perform_verb("look", str(obj_blue_lamp["id"]))
	_read_all_dialog_lines(session)
	_assert(bool(session.save_data["global_state"]["flags"].get("cellar_unlocked", false)) == true, "Schritt 5: Nach Anschauen der Blauen Taschenlampe ist der Keller freigegeben")

	# Zurück in Flur -> in den Keller!
	session.walk_to_exit_and_transition(str(ex_og_flur["id"]))
	_finish_walk_and_fade(session)
	var go_keller := session.walk_to_exit_and_transition(str(ex_keller["id"]))
	_assert(not bool(go_keller.get("blocked", false)), "Schritt 5: Kellertür jetzt freigegeben")
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_keller, "Schritt 5: Herbert betritt den Keller")
	_assert(session.get_active_room_state_key() == "A", "Schritt 6: Keller ist in Zustand A (Gitter geschlossen)")

	# ------------------------------------------------------------------
	# SCHRITT 6: Keller – Erstgespräch mit der Weißen Hexe (Variante A) -> Wohnzimmer A -> B!
	# ------------------------------------------------------------------
	var r_keller: Dictionary = bundle["rooms"][id_keller]
	var npc_witch := _find_npc_by_name(r_keller, "Weiße Hexe")
	var obj_lock := _find_obj_by_name(r_keller, "Zellenschloss")
	var ex_keller_flur := _find_exit_by_name(r_keller, "oben")
	_assert(RoomDocument.is_active_in_room_state(npc_witch, "A"), "Schritt 6: Weiße Hexe ist in Keller-Zustand A aktiv")

	session.perform_verb("talk", str(npc_witch["id"]))
	var witch_lines := _read_all_dialog_lines(session)
	var expected_witch := [
		["Weiße Hexe", "Endlich eine lebende Seele … und keine kalte Nebelgestalt."],
		["Herbert", "Wer … wer sind Sie? Und warum sitzen Sie hier hinter Gittern?"],
		["Weiße Hexe", "Man nennt mich die Weiße Hexe. Die beiden Geister oben haben mich hier weggesperrt, weil mein weißes Licht ihre Schatten bricht."],
		["Herbert", "Weißes Licht? Genau so etwas brauche ich, um hier lebend rauszukommen!"],
		["Weiße Hexe", "Dann hilf mir hinaus: Dieses Schloss lässt sich nur mit einem magischen Schlüssel öffnen – such ihn im Haus und bring ihn mir!"],
	]
	_assert(witch_lines.size() == 5, "Schritt 6: Erstgespräch Weiße Hexe Variante A hat exakt 5 Zeilen")
	for i in range(mini(5, witch_lines.size())):
		_assert(
			str(witch_lines[i]["speaker_name"]) == expected_witch[i][0] and str(witch_lines[i]["text"]) == expected_witch[i][1],
			"Schritt 6: Hexe Variante A Zeile %d (%s) exakt" % [i + 1, expected_witch[i][0]]
		)
	_assert(bool(session.save_data["global_state"]["flags"].get("witch_talked", false)) == true, "Schritt 6: Nach Hexen-Dialog ist witch_talked = true")

	# Zurück ins Wohnzimmer -> muss jetzt automatisch in Zustand B sein!
	var ex_flur_wohn := _find_exit_by_name(r_flur, "Wohnzimmer")
	session.walk_to_exit_and_transition(str(ex_keller_flur["id"]))
	_finish_walk_and_fade(session)
	session.walk_to_exit_and_transition(str(ex_flur_wohn["id"]))
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_wohn, "Schritt 6: Zurück im Wohnzimmer")
	_assert(session.get_active_room_state_key() == "B", "Schritt 6: Wohnzimmer hat automatisch auf Zustand B umgeschaltet (Schlüssel am Boden!)")
	_assert(RoomDocument.is_active_in_room_state(obj_key_floor, "B") and not RoomDocument.is_active_in_room_state(obj_key_wall, "B"), "Schritt 6: In Wohnzimmer-Zustand B liegt der magische Schlüssel aufnehmbar am Boden")

	# ------------------------------------------------------------------
	# SCHRITT 7: Schlüssel nehmen, Weiße Hexe befreien, Verschwinden in Zustand B, Geister vertreiben & Finale!
	# ------------------------------------------------------------------
	var it_key := _find_item_by_name(bundle, "Magischer Schlüssel")
	var it_white_lamp := _find_item_by_name(bundle, "Weiße Taschenlampe")
	var it_blue_lamp := _find_item_by_name(bundle, "Blaue Taschenlampe")

	session.perform_verb("take", str(obj_key_floor["id"]))
	_read_all_dialog_lines(session)
	_assert(session.save_data["player"]["inventory_item_ids"].has(str(it_key["id"])), "Schritt 7: Magischer Schlüssel im Inventar")

	# Zurück in den Keller -> Magischen Schlüssel auf Schloss anwenden
	session.walk_to_exit_and_transition(str(ex_wohn_flur["id"]))
	_finish_walk_and_fade(session)
	session.walk_to_exit_and_transition(str(ex_keller["id"]))
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_keller, "Schritt 7: Zurück im Keller bei der Weißen Hexe")

	session.perform_verb("use_item_on_object", str(obj_lock["id"]), str(it_key["id"]))
	var free_lines := _read_all_dialog_lines(session)
	var expected_free := [
		["Weiße Hexe", "Du hast ihn wirklich gefunden … das Schloss gibt nach!"],
		["Weiße Hexe", "Nimm meine Weiße Taschenlampe. Ihr Licht vertreibt den weißen Geist im ersten Stock."],
		["Herbert", "Danke! Und wohin gehen Sie jetzt?"],
		["Weiße Hexe", "Fort aus diesen kalten Mauern. Viel Glück!"],
	]
	_assert(free_lines.size() == 4, "Schritt 7: Befreiungs-Dialog hat exakt 4 Zeilen")
	for i in range(mini(4, free_lines.size())):
		_assert(
			str(free_lines[i]["speaker_name"]) == expected_free[i][0] and str(free_lines[i]["text"]) == expected_free[i][1],
			"Schritt 7: Befreiung Zeile %d (%s) exakt" % [i + 1, expected_free[i][0]]
		)

	_assert(not session.save_data["player"]["inventory_item_ids"].has(str(it_key["id"])), "Schritt 7: Magischer Schlüssel wurde verbraucht")
	_assert(session.save_data["player"]["inventory_item_ids"].has(str(it_white_lamp["id"])), "Schritt 7: Weiße Taschenlampe direkt nach letztem Satz im Inventar")
	_assert(bool(session.save_data["global_state"]["flags"].get("witch_freed", false)) == true, "Schritt 7: Flag witch_freed = true gesetzt")
	_assert(session.get_active_room_state_key() == "B", "Schritt 7: Keller wechselt sofort in Zustand B (Gitter offen)")
	_assert(not RoomDocument.is_active_in_room_state(npc_witch, "B"), "Schritt 7: Weiße Hexe ist in Keller-Zustand B nicht mehr angehakt und sauber verschwunden!")

	# In den 1. Stock -> Weißen Geist mit Weißer Taschenlampe vertreiben -> Blaue Taschenlampe nehmen
	session.walk_to_exit_and_transition(str(ex_keller_flur["id"]))
	_finish_walk_and_fade(session)
	session.walk_to_exit_and_transition(str(ex_og["id"]))
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_og, "Schritt 7: Zurück im 1. Stock")

	session.perform_verb("use_item_on_npc", str(npc_white["id"]), str(it_white_lamp["id"]))
	_read_all_dialog_lines(session)
	_assert(bool(session.save_data["global_state"]["flags"].get("white_ghost_banished", false)) == true, "Schritt 7: Weißer Geist mit Weißer Taschenlampe vertrieben")

	session.perform_verb("take", str(obj_blue_lamp["id"]))
	_read_all_dialog_lines(session)
	_assert(session.save_data["player"]["inventory_item_ids"].has(str(it_blue_lamp["id"])), "Schritt 7: Blaue Taschenlampe im Inventar")

	# In den Flur -> Blauen Geist mit Blauer Taschenlampe vertreiben -> Durch Ausgangstür ins Freie (Epilog!)
	session.walk_to_exit_and_transition(str(ex_og_flur["id"]))
	_finish_walk_and_fade(session)
	_assert(str(session.save_data.get("current_room_id", "")) == id_flur, "Schritt 7: Zurück im Flur")

	session.perform_verb("use_item_on_npc", str(npc_blue["id"]), str(it_blue_lamp["id"]))
	_read_all_dialog_lines(session)
	_assert(bool(session.save_data["global_state"]["flags"].get("blue_ghost_banished", false)) == true, "Schritt 7: Blauer Geist mit Blauer Taschenlampe vertrieben")

	var go_exit := session.walk_to_exit_and_transition(str(ex_haustuer["id"]))
	_assert(not bool(go_exit.get("blocked", false)), "Schritt 7: Ausgangstür ins Freie ist jetzt unblocked")
	_finish_walk_and_fade(session)
	_assert(session.phase == "epilog" and session.is_story_sequence_active(), "Schritt 7: Ausgangstür ins Freie startet automatisch den Epilog!")

	# ------------------------------------------------------------------
	# 8. EPILOG (Krähe auf Geländer flattert + Herbert rennt in den Wald + 4 exakte Schlusszeilen + OHNE Audio)
	# ------------------------------------------------------------------
	var ep0 := session.get_current_story_step()
	_assert(str(ep0.get("image", "")) == "assets/epilog_01_nacht_aussen.png", "8. Epilog zeigt die Nacht-Außenansicht im Comic-Stil")
	_assert(session.story_object_npcs.size() == 1 and str(session.story_object_npcs[0].get("behavior", "")) == "animate_in_place", "8. Furchterregende Krähe sitzt als ObjektNPC auf dem Geländer")

	var hero_ep_x0: float = (session.story_characters[str(hero["id"])]["pos"] as Vector2).x
	var ep_crow_f0: int = int(session.story_object_npcs[0]["frame_index"])
	_tick(session, 1.2, 0.05)
	var hero_ep_x1: float = (session.story_characters[str(hero["id"])]["pos"] as Vector2).x
	var ep_crow_f1: int = int(session.story_object_npcs[0]["frame_index"])
	_assert(hero_ep_x1 > hero_ep_x0 + 250.0, "8. Herbert rennt im Epilog schnell den Weg entlang in den dunklen Wald (x: %.1f -> %.1f)" % [hero_ep_x0, hero_ep_x1])
	_assert(ep_crow_f1 != ep_crow_f0, "8. Krähe auf dem Geländer flattert sichtbar mit den Flügeln auf der Stelle")

	# Die 4 exakten Schlusszeilen nacheinander prüfen
	var expected_epilog := [
		"Das war das text advneture",
		"Horror im Alten Geisterhaus",
		"ich hoffe es hat ihnen gut gefallen",
		"Muahahahaahahahahahaaaaaaaaaaaaaaaaaa",
	]
	for i in range(expected_epilog.size()):
		session.advance_story_sequence()
		var st := session.get_current_story_step()
		_assert(str(st.get("text", "")) == expected_epilog[i], "8. Epilog-Schlusszeile %d exakt: „%s“" % [i + 1, expected_epilog[i]])
		_assert(str(st.get("font_id", "")) == "jolly_lodger", "8. Epilog-Schlusszeile %d nutzt Horror-Schrift jolly_lodger" % (i + 1))

	# Epilog beenden -> Spiel vollständig abgeschlossen!
	var completed_flag := [false]
	session.game_completed.connect(func() -> void: completed_flag[0] = true)
	session.advance_story_sequence()
	_assert(session.phase == "game_completed" and completed_flag[0], "8. Nach letzter Epilog-Zeile ist das Adventure sauber abgeschlossen!")

	# ------------------------------------------------------------------
	# 9. ZUSATZPRÜFUNG: game_data.pncpack für AdventurePlayer.exe packen & laden
	# ------------------------------------------------------------------
	var tmp_pack := "/tmp/geisterhaus_test_%d.pncpack" % int(Time.get_unix_time_from_system())
	var pack_res := GamePackage.pack_directory_to_file(PROJECT_DIR, tmp_pack)
	_assert(bool(pack_res.get("ok", false)), "9. Projekt lässt sich fehlerfrei als game_data.pncpack für AdventurePlayer.exe packen")
	var unpack_res := GamePackage.load_bundle_from_pack(tmp_pack)
	_assert(bool(unpack_res.get("ok", false)) and str(unpack_res["bundle"]["config"]["title"]) == "Horror im Alten Geisterhaus", "9. AdventurePlayer.exe lädt game_data.pncpack sauber")
	DirAccess.remove_absolute(tmp_pack)

	print("\n=== Geisterhaus-Selbsttest Ergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FEHLER: " + f)
		quit(1)
	else:
		print("HORROR IM ALTEN GEISTERHAUS – 100% DURCHSPIELBAR & ALLE PRÜFUNGEN BESTANDEN!")
		quit(0)
