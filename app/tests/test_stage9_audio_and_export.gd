class_name TestStage9AudioAndExport
extends RefCounted

## Automatisierte Tests für Stufe 9 (Finale Version 1.0):
## - Audio-Import (echtes WAV erzeugen, importieren, laden & Dauer exakt auslesen)
## - Basis-Geräuschpaket (Klick, Dummp, RUMMMMS, Rascheln, Tür, Schritte)
## - Audio-Text-Synchronisierung (automatisch an Sprachdatei-Länge vs. Text-only / manuell)
## - Erweiterbare Stimmenprofile ohne Neukompilieren
## - Darstellungs-Plan (1024×768 bis 4K, Vollbild, 4:3-Schutz)
## - Eigenständiger Windows-Export (sauberes game_data/, Ausschluss von Test-Snapshots & .bak,
##   Manifest, Player-Template-Bündelung & StandalonePlayer-Start ohne Maker!)


static func run(assert_cb: Callable, tmp_base: String, tree_root: Node) -> void:
	_test_audio_import_sync_and_voices(assert_cb, tmp_base)
	_test_display_settings_and_windows_export(assert_cb, tmp_base, tree_root)


static func _test_audio_import_sync_and_voices(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[30] Audio-Import (WAV), Basis-Geräuschpaket, Audio-Text-Sync & Stimmenprofile")
	var proj_dir := tmp_base.path_join("stage9_audio")
	var bundle: Dictionary = ProjectRepository.create_new_project(
		proj_dir, "Audio-Test-Adventure", "Tester", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, true
	)["bundle"]

	# 1. Basis-Geräuschpaket erzeugen (6 echte abspielbare WAV-Dateien)
	var pack := AudioAssetManager.generate_starter_sfx_pack(bundle)
	assert_cb.call(pack.size() == 6, "Basis-Geräuschpaket erzeugt alle 6 WAV-Geräusche (Klick, Dummp, RUMMMMS, Rascheln, Tür, Schritte)")
	var klick_abs := proj_dir.path_join("audio/sfx/sfx_klick.wav")
	var klick_stream := AudioAssetManager.load_audio_stream(klick_abs)
	assert_cb.call(klick_stream["ok"] and float(klick_stream["duration_sec"]) > 0.1, "Erzeugte WAV-Datei wird von Godot 4.8 fehlerfrei als AudioStream geladen")

	# 2. Externe Sprachdatei (2.0 Sek. WAV) importieren
	var ext_wav := tmp_base.path_join("lukas_zeile1.wav")
	assert_cb.call(AudioAssetManager.generate_wav_tone_file(ext_wav, 330.0, 2.0), "Test-Sprachdatei (2,0 Sek. WAV) erstellt")
	var imp := AudioAssetManager.import_audio_file(bundle, ext_wav, "voice", "Lukas Begrüßung")
	assert_cb.call(imp["ok"] and str(imp["entry"]["file"]).begins_with("audio/voice/"), "Sprachdatei sauber nach audio/voice/ importiert")
	assert_cb.call(absf(float(imp["entry"]["duration_sec"]) - 2.0) < 0.1, "Audiodauer korrekt mit ~2,00 Sek. erkannt (%.2f)" % float(imp["entry"]["duration_sec"]))

	# 3. Audio-Text-Synchronisierung: aus im Text-Only-Modus, automatisch aktiv mit Sprachausgabe
	var line_info := {"text": "Hallo Wüste!", "duration_sec": 4.0, "voice_audio_file": str(imp["entry"]["file"])}
	var sync_off := AudioAssetManager.compute_dialog_display_duration(line_info, proj_dir, {"voice_enabled": false, "sync_text_to_voice": true, "default_text_duration_sec": 3.5})
	assert_cb.call(not bool(sync_off["synced_to_audio"]) and absf(float(sync_off["duration_sec"]) - 4.0) < 0.05, "Ohne Sprachausgabe nutzt Dialog sauber die manuelle Textdauer (4,0 Sek.)")

	var sync_on := AudioAssetManager.compute_dialog_display_duration(line_info, proj_dir, {"voice_enabled": true, "sync_text_to_voice": true, "default_text_duration_sec": 3.5})
	assert_cb.call(bool(sync_on["synced_to_audio"]) and absf(float(sync_on["duration_sec"]) - 2.35) < 0.15, "Mit Sprachausgabe & Auto-Sync passt sich Textdauer automatisch der Audiodauer an (%.2f Sek.)" % float(sync_on["duration_sec"]))

	var sync_manual := AudioAssetManager.compute_dialog_display_duration(line_info, proj_dir, {"voice_enabled": true, "sync_text_to_voice": false, "default_text_duration_sec": 3.5})
	assert_cb.call(not bool(sync_manual["synced_to_audio"]) and sync_manual["stream"] != null and absf(float(sync_manual["duration_sec"]) - 4.0) < 0.05, "Manuelle Anzeigedauer bleibt trotz geladener Sprachdatei wählbar")

	# 4. Erweiterbares Stimmenprofil speichern & ohne Neukompilieren neu laden
	var prof := AudioAssetManager.add_custom_voice_profile(bundle, "Uralter Wüstenzauberer", "wizard", -6.5, 0.85, "Tiefe Zaubererstimme für Pinokio")
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Projekt mit Audio-Bibliothek & neuem Stimmenprofil gespeichert")
	var merged := AudioCatalogSchema.load_merged_voice_profiles(proj_dir)
	var found_wizard := false
	for p in merged:
		if str(p.get("id", "")) == str(prof["id"]):
			found_wizard = true
			break
	assert_cb.call(found_wizard, "Neues Stimmenprofil wird sofort aus Projekt-JSON geladen (ohne Neukompilieren)")


static func _test_display_settings_and_windows_export(assert_cb: Callable, tmp_base: String, tree_root: Node) -> void:
	print("\n[31] Darstellung (4K/Vollbild/4:3) & Eigenständiger Windows-Export ohne Maker")
	var plan_4k := DisplaySettingsHelper.resolve_display_plan({
		"resolution": [3840, 2160],
		"fullscreen": true,
		"aspect_mode": "keep_with_bars",
		"support_legacy_4_3": true,
	})
	assert_cb.call(int(plan_4k["width"]) == 3840 and int(plan_4k["height"]) == 2160 and bool(plan_4k["fullscreen"]), "4K-Vollbild-Darstellungsplan korrekt aufgelöst")
	assert_cb.call(int(plan_4k["stretch_aspect"]) == Window.CONTENT_SCALE_ASPECT_KEEP, "4:3-Schutz aktiviert verzerrungsfreies CONTENT_SCALE_ASPECT_KEEP")

	var proj_dir := tmp_base.path_join("stage9_export_src")
	var bundle: Dictionary = ProjectRepository.create_new_project(
		proj_dir, "Flucht aus der Höhle", "Tester", Vector2i(2560, 1440), "keep_with_bars", "cartoon", false, true
	)["bundle"]

	# Test-Snapshot & .bak-Datei anlegen -> dürfen beim Export NICHT ins fertige Spiel gelangen!
	var dummy_save := StateSchema.create_empty_save("test_manual", "chap_01", "room_hoehlenkammer", "DevSnapshot", 0)
	SaveManager.save_test_snapshot(proj_dir, dummy_save, "Interner Test", false)
	ProjectRepository.save_project(bundle) # erzeugt .bak

	# Simulierte Windows-Player-Vorlage prüfen
	var fake_tpl := tmp_base.path_join("AdventurePlayer.exe")
	var tf := FileAccess.open(fake_tpl, FileAccess.WRITE)
	tf.store_string("MZ_GODOT_PLAYER_PLACEHOLDER")
	tf.close()

	var export_dir := tmp_base.path_join("stage9_export_out")
	var exp_res := ExportManager.export_standalone_game(bundle, export_dir, {
		"platform": "windows_x86_64",
		"exclude_test_snapshots": true,
		"exclude_player_saves": true,
		"pack_single_file": false,
		"template_binary_path": fake_tpl,
	})
	assert_cb.call(exp_res["ok"], "Eigenständiger Windows-Export (entpackter Modus) erfolgreich durchgeführt")
	assert_cb.call(bool(exp_res["executable_bundled"]), "Windows-Programmdatei (.exe) wurde automatisch gebündelt")
	assert_cb.call(FileAccess.file_exists(export_dir.path_join("Flucht_aus_der_Hoehle.exe")), "Sauberer Windows-Dateiname ohne Umlaut-Probleme erzeugt (Flucht_aus_der_Hoehle.exe)")
	assert_cb.call(FileAccess.file_exists(export_dir.path_join("game_data/project.pnc.json")), "Vollständiger game_data/-Ordner im Export enthalten")
	assert_cb.call(not FileAccess.file_exists(export_dir.path_join("game_data/project.pnc.json.bak")), "Maker-Backups (.bak) wurden sauber vom Export ausgeschlossen")
	assert_cb.call(not DirAccess.dir_exists_absolute(export_dir.path_join("game_data/saves/test_snapshots")), "Interne Testmodus-Snapshots wurden sauber vom Export ausgeschlossen")
	assert_cb.call(FileAccess.file_exists(export_dir.path_join("LIESMICH_SPIELEN.txt")) and FileAccess.file_exists(export_dir.path_join("export_manifest.json")), "LIESMICH_SPIELEN.txt & export_manifest.json wurden erzeugt")

	# Eigenständigen Player-Modus (ohne Maker-Oberfläche) direkt gegen das exportierte game_data/ testen!
	assert_cb.call(RuntimeBootstrap.is_standalone_player_mode(PackedStringArray(["--player-mode", "--game-dir=" + export_dir.path_join("game_data")])), "RuntimeBootstrap erkennt eigenständigen Player-Modus zuverlässig")

	var player_scene: PackedScene = load("res://src/runtime/standalone_player.tscn")
	assert_cb.call(player_scene != null, "StandalonePlayer-Szene (ohne Maker-UI) erfolgreich geladen")
	if player_scene != null:
		var player_node := player_scene.instantiate()
		tree_root.add_child(player_node)
		var boot_res: Dictionary = player_node.boot_from_game_dir(export_dir.path_join("game_data"), tmp_base.path_join("standalone_saves"))
		assert_cb.call(boot_res["ok"] and str(boot_res["title"]) == "Flucht aus der Höhle", "StandalonePlayer startet das exportierte Adventure komplett ohne Maker!")
		player_node._on_new_game()
		assert_cb.call(player_node.session.is_active and str(player_node.session.save_data["current_room_id"]) == "room_hoehlenkammer", "Exportiertes Spiel startet sauber im Startraum (Höhlenkammer)")
		player_node.queue_free()

	_test_single_file_pncpack_and_ram_preload(assert_cb, tmp_base, tree_root, fake_tpl)


static func _test_single_file_pncpack_and_ram_preload(
	assert_cb: Callable,
	tmp_base: String,
	tree_root: Node,
	fake_tpl: String
) -> void:
	print("\n[32] Update 1.2: Ein-Datei-Spielarchiv (game_data.pncpack) & RAM-Vorladen")
	var proj_dir := tmp_base.path_join("update12_pack_src")
	var bundle: Dictionary = ProjectRepository.create_new_project(
		proj_dir, "Hoehle Kompakt", "Tester", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, true
	)["bundle"]

	# 1. Echte Grafiken erzeugen: 2 Geh-Frames, 1 Gegenstand-Icon, 1 Raum-Hintergrund & 1 Cursor
	var walk1_rel := "assets/characters/hero_walk_1.png"
	var walk2_rel := "assets/characters/hero_walk_2.png"
	var item_rel := "assets/items/muenze.png"
	var bg_rel := "assets/rooms/kammer_bg.png"
	var cur_rel := "assets/ui/schaue.png"

	for rel_p in [walk1_rel, walk2_rel, item_rel, bg_rel, cur_rel]:
		var abs_p := proj_dir.path_join(rel_p)
		DirAccess.make_dir_recursive_absolute(abs_p.get_base_dir())
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.85, 0.55, 0.25, 1.0))
		img.save_png(abs_p)

	# Cursor-Hotspot-Metadaten schreiben
	var hf := FileAccess.open(proj_dir.path_join(cur_rel + ".cursor.json"), FileAccess.WRITE)
	hf.store_string(JSON.stringify({"hotspot_x": 7, "hotspot_y": 9}))
	hf.close()

	# Gehanimation an Hauptfigur anhängen
	var chars := CharacterDocument.get_characters(bundle)
	assert_cb.call(not chars.is_empty(), "Hauptfigur für RAM-Vorladetest vorhanden")
	if not chars.is_empty():
		var hero: Dictionary = chars[0]
		if not hero.has("animations") or typeof(hero["animations"]) != TYPE_DICTIONARY:
			hero["animations"] = {}
		hero["animations"]["walk_right"] = {"fps": 8.0, "frames": [walk1_rel, walk2_rel]}

	# Gegenstand mit Bild anlegen
	var coin := ItemDocument.create_item_in_bundle(bundle, "Goldmünze", "Glitzert hell.")
	coin["icon"] = item_rel
	coin["scene_image"] = item_rel

	# Hintergrund im Startraum setzen
	var start_room: Dictionary = bundle["rooms"].get("room_hoehlenkammer", {})
	start_room["background_image"] = bg_rel

	# Cursor in aktiver UI-Schablone setzen
	var st := UiStyleDocument.get_active_style(bundle)
	st["cursors"]["look"] = cur_rel

	# Titelmusik & Sprachdatei erzeugen und ins Projekt importieren
	var mus_wav := tmp_base.path_join("u12_title.wav")
	AudioAssetManager.generate_wav_tone_file(mus_wav, 260.0, 0.8)
	var imp_mus := AudioAssetManager.import_audio_file(bundle, mus_wav, "title_music", "Titelmelodie")
	bundle["config"]["audio_settings"]["title_music_id"] = str(imp_mus["entry"]["id"])

	var voice_wav := tmp_base.path_join("u12_voice.wav")
	AudioAssetManager.generate_wav_tone_file(voice_wav, 380.0, 1.2)
	var imp_voice := AudioAssetManager.import_audio_file(bundle, voice_wav, "voice", "Lukas Satz")

	# Test-Snapshot & .bak anlegen (dürfen NICHT in game_data.pncpack landen!)
	var snap := StateSchema.create_empty_save("test_manual", "chap_01", "room_hoehlenkammer", "DevSnap", 0)
	SaveManager.save_test_snapshot(proj_dir, snap, "DevSnap", false)
	ProjectRepository.save_project(bundle)

	# 2. Als Ein-Datei-Archiv (Standard: pack_single_file = true) exportieren!
	var pack_export_dir := tmp_base.path_join("update12_pack_out")
	var pack_res := ExportManager.export_standalone_game(bundle, pack_export_dir, {
		"platform": "windows_x86_64",
		"exclude_test_snapshots": true,
		"exclude_player_saves": true,
		"pack_single_file": true,
		"template_binary_path": fake_tpl,
	})
	var expected_pack := pack_export_dir.path_join(GamePackage.PACK_FILENAME)
	assert_cb.call(pack_res["ok"] and bool(pack_res["packed_single_file"]), "Update 1.2 Ein-Datei-Export (game_data.pncpack) erfolgreich")
	assert_cb.call(FileAccess.file_exists(expected_pack), "Einzeldatei game_data.pncpack direkt neben .exe erzeugt")
	assert_cb.call(not DirAccess.dir_exists_absolute(pack_export_dir.path_join("game_data")), "Kein loser game_data/-Ordner im Ein-Datei-Export vorhanden")
	assert_cb.call(FileAccess.file_exists(pack_export_dir.path_join("Hoehle_Kompakt.exe")), "Eigenständige Windows-EXE (Hoehle_Kompakt.exe) neben game_data.pncpack erzeugt")

	# Prüfen, dass keine .bak- oder test_snapshots-Dateien im Archiv sind
	var inspect_pkg := GamePackage.new()
	assert_cb.call(inspect_pkg.open_pack(expected_pack), "game_data.pncpack lässt sich sauber per ZIPReader öffnen")
	assert_cb.call(inspect_pkg.has_file("project.pnc.json") and inspect_pkg.has_file(walk1_rel), "project.pnc.json & Gehanimation liegen sicher im Archiv")
	assert_cb.call(not inspect_pkg.has_file("project.pnc.json.bak"), ".bak-Dateien wurden aus game_data.pncpack ausgeschlossen")
	assert_cb.call(inspect_pkg.list_files_in_dir("saves/test_snapshots").is_empty(), "Test-Snapshots wurden aus game_data.pncpack ausgeschlossen")
	inspect_pkg.close_pack()

	# RuntimeBootstrap erkennt --game-pack
	assert_cb.call(RuntimeBootstrap.is_standalone_player_mode(PackedStringArray(["--game-pack=" + expected_pack])), "RuntimeBootstrap erkennt --game-pack= im Player-Modus")

	# 3. StandalonePlayer direkt aus game_data.pncpack starten + RAM-Vorladen prüfen!
	var player_scene: PackedScene = load("res://src/runtime/standalone_player.tscn")
	if player_scene != null:
		var pnode := player_scene.instantiate()
		tree_root.add_child(pnode)
		var bres: Dictionary = pnode.boot_from_game_dir(expected_pack, tmp_base.path_join("u12_saves"))
		assert_cb.call(bres["ok"] and str(bres["title"]) == "Hoehle Kompakt", "StandalonePlayer bootet direkt aus einer einzelnen game_data.pncpack-Datei")

		var pstats: Dictionary = bres.get("preload_stats", {})
		assert_cb.call(int(pstats.get("character_frames_preloaded", 0)) >= 2, "Figuren-Gehanimationen beim Start in den RAM vorgeladen (%d Frames)" % int(pstats.get("character_frames_preloaded", 0)))
		assert_cb.call(int(pstats.get("item_textures_preloaded", 0)) >= 1, "Gegenstands-Bilder beim Start in den RAM vorgeladen")
		assert_cb.call(int(pstats.get("cursor_textures_preloaded", 0)) >= 1, "Mauszeiger-Grafiken beim Start in den RAM vorgeladen")
		assert_cb.call(int(pstats.get("total_textures_in_ram", 0)) >= 4, "RAM-Textur-Cache enthält alle vorgeladenen Assets (%d Texturen)" % int(pstats.get("total_textures_in_ram", 0)))

		# Cursor + Hotspot, Hintergrundbild & Sprachdatei direkt aus dem .pncpack laden
		var cur_loaded := UiStyleDocument.load_cursor_from_bundle(pnode.loaded_bundle, cur_rel)
		assert_cb.call(cur_loaded["ok"] and cur_loaded["hotspot"] == Vector2(7, 9), "Eigener Mauszeiger + Hotspot (7,9) sauber aus .pncpack geladen")

		var bg_tex := GamePackage.load_texture_from_bundle(pnode.loaded_bundle, bg_rel)
		assert_cb.call(bg_tex != null and bg_tex.get_width() == 32, "Raum-Hintergrund direkt aus .pncpack geladen & im RAM gecacht")

		var voice_sync := AudioAssetManager.compute_dialog_display_duration(
			{"text": "Test aus Archiv", "duration_sec": 3.0, "voice_audio_file": str(imp_voice["entry"]["file"])},
			"",
			{"voice_enabled": true, "sync_text_to_voice": true, "default_text_duration_sec": 3.5},
			pnode.loaded_bundle
		)
		assert_cb.call(bool(voice_sync["synced_to_audio"]) and voice_sync["stream"] != null, "Sprachdatei & Audio-Text-Sync funktionieren direkt aus game_data.pncpack")
		assert_cb.call(pnode.current_music_id == str(imp_mus["entry"]["id"]), "Titelmusik direkt aus game_data.pncpack geladen")

		pnode._on_new_game()
		assert_cb.call(pnode.session.is_active and str(pnode.session.save_data["current_room_id"]) == "room_hoehlenkammer", "Spielstart aus game_data.pncpack startet fehlerfrei im Startraum")
		pnode.queue_free()
