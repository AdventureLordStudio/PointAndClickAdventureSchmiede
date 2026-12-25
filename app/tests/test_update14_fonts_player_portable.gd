class_name TestUpdate14FontsPlayerPortable
extends RefCounted

## Automatisierte Tests für Update 1.4:
## [36] 42 lizenzfreie Schriften (Editor, Player-UI & alle Adventure-Genres) + Projekt-Font in .pncpack
## [37] Portabel gespeicherte Editor-Einstellungen, Schriftgröße/Theme & rotierende Auto-Backups
## [38] Reiner AdventurePlayer (Launcher-Modus), Spiel-Schriften & Windows Desktop-Icon-Export


static func run(assert_cb: Callable, tmp_base: String, tree_root: Node) -> void:
	_test_42_fonts_and_pncpack_font(assert_cb, tmp_base)
	_test_editor_settings_and_rotating_backups(assert_cb, tmp_base)
	_test_pure_player_launcher_and_desktop_shortcut_export(assert_cb, tmp_base, tree_root)


static func _test_42_fonts_and_pncpack_font(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[36] Update 1.4 – 42 lizenzfreie Schriften & Projekt-Schriften in .pncpack")
	var all_fonts := FontManager.get_all_fonts()
	assert_cb.call(all_fonts.size() >= 42, "Mindestens 42 lizenzfreie Schriften im Katalog (%d)" % all_fonts.size())

	var cats := FontManager.get_categories()
	assert_cb.call(cats.size() >= 8, "Mindestens 8 Schrift-Kategorien (Editor/Player + alle Adventure-Genres) vorhanden (%d)" % cats.size())

	# Alle 42 integrierten Schriften quer durch alle 8 Kategorien laden
	var loaded_ok := 0
	for entry in all_fonts:
		var fid := str(entry.get("id", ""))
		var f := FontManager.load_font(fid)
		if f != null:
			loaded_ok += 1
	assert_cb.call(loaded_ok == all_fonts.size(), "Alle %d integrierten lizenzfreien Schriften laden fehlerfrei in Godot 4.8" % all_fonts.size())

	# Eigene Projekt-Schrift importieren und aus gepackter .pncpack laden
	var proj_dir := tmp_base.path_join("u14_font_proj")
	var res := ProjectRepository.create_new_project(proj_dir, "Schriften-Test", "Tester", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, false)
	assert_cb.call(res["ok"], "Testprojekt für Schriften angelegt")
	var bundle: Dictionary = res["bundle"]

	var src_ttf := ProjectSettings.globalize_path("res://assets/fonts/cinzel.ttf")
	var imp := FontManager.import_project_font(bundle, src_ttf)
	assert_cb.call(bool(imp.get("ok", false)), "Eigene .ttf-Schrift erfolgreich ins Projekt importiert")
	assert_cb.call(FileAccess.file_exists(proj_dir.path_join(str(imp["rel_path"]))), "Importierte Schrift liegt in assets/fonts/")

	# In .pncpack packen und Font direkt aus dem Pack laden
	var pack_path := tmp_base.path_join("u14_font_test.pncpack")
	var pack_res := GamePackage.pack_directory_to_file(proj_dir, pack_path, true, true)
	assert_cb.call(bool(pack_res.get("ok", false)), "Projekt inkl. eigener Schrift in game_data.pncpack gepackt")

	var pkg := GamePackage.new()
	assert_cb.call(pkg.open_pack(pack_path), "game_data.pncpack lässt sich öffnen")
	assert_cb.call(pkg.has_file(str(imp["rel_path"])), "Importierte Projekt-Schrift ist im .pncpack-Archiv enthalten")
	var packed_bundle := {"project_dir": "", "package_reader": pkg}
	var font_from_pack := FontManager.load_font(str(imp["font_id"]), packed_bundle)
	assert_cb.call(font_from_pack != null, "Eigene Projekt-Schrift wird direkt aus game_data.pncpack geladen")
	pkg.close_pack()


static func _test_editor_settings_and_rotating_backups(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[37] Update 1.4 – Portabel gespeicherte Editor-Einstellungen & rotierende Auto-Backups")
	var cfg_path := tmp_base.path_join("portable_config/editor_settings.json")
	var save_res := MakerSettings.save_settings({
		"editor_font_id": "comic_neue",
		"editor_font_size": 19,
		"autosave_interval_minutes": 5,
		"max_project_backups": 3,
		"start_maximized": true,
	}, cfg_path)
	assert_cb.call(bool(save_res.get("ok", false)), "Editor-Einstellungen portabel gespeichert")
	var loaded := MakerSettings.load_settings(cfg_path)
	assert_cb.call(str(loaded["editor_font_id"]) == "comic_neue", "Gespeicherte Editor-Schriftart korrekt geladen")
	assert_cb.call(int(loaded["editor_font_size"]) == 19, "Gespeicherte Editor-Schriftgröße (19 pt) korrekt geladen")
	assert_cb.call(int(loaded["autosave_interval_minutes"]) == 5, "Auto-Save-Intervall (5 Min.) korrekt geladen")
	assert_cb.call(int(loaded["max_project_backups"]) == 3, "Max. Projekt-Backups (3) korrekt geladen")

	var ed_theme := MakerSettings.build_editor_theme(loaded)
	assert_cb.call(ed_theme != null and ed_theme.default_font_size == 19, "Editor-Theme übernimmt eingestellte Schriftgröße 19 pt")
	assert_cb.call(ed_theme.default_font != null, "Editor-Theme übernimmt gewählte lizenzfreie Schriftart")

	# Rotierende Projekt-Backups prüfen
	var proj_dir := tmp_base.path_join("u14_backup_proj")
	var cres := ProjectRepository.create_new_project(proj_dir, "Backup-Test", "Tester", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, false)
	var bundle: Dictionary = cres["bundle"]
	for i in range(5):
		var bres := ProjectRepository.create_project_backup(bundle, 3)
		assert_cb.call(bool(bres.get("ok", false)), "Rotierendes Projekt-Backup #%d erstellt" % (i + 1))
	var backups := ProjectRepository.list_project_backups(proj_dir)
	assert_cb.call(backups.size() == 3, "Alte Backups werden sauber rotiert – genau 3 bleiben erhalten (aktuell %d)" % backups.size())

	# _backups/ darf beim Packen in .pncpack NICHT mit ins Spiel gelangen
	var pack_path := tmp_base.path_join("u14_no_backups.pncpack")
	GamePackage.pack_directory_to_file(proj_dir, pack_path, true, true)
	var pkg := GamePackage.new()
	pkg.open_pack(pack_path)
	var has_backup_inside := false
	for rel in pkg.list_files_in_dir(""):
		if rel.begins_with("_backups/"):
			has_backup_inside = true
	pkg.close_pack()
	assert_cb.call(not has_backup_inside, "Projekt-Backups (_backups/) werden sauber aus game_data.pncpack ausgeschlossen")


static func _test_pure_player_launcher_and_desktop_shortcut_export(assert_cb: Callable, tmp_base: String, tree_root: Node) -> void:
	print("\n[38] Update 1.4 – Reiner AdventurePlayer (Launcher), Spiel-Schriften & Desktop-Icon-Export")
	# 1. EditorSettingsDialog instanziieren
	var dlg_packed: PackedScene = load("res://src/ui/editor_settings_dialog.tscn")
	assert_cb.call(dlg_packed != null, "editor_settings_dialog.tscn geladen")
	if dlg_packed != null:
		var dlg := dlg_packed.instantiate()
		tree_root.add_child(dlg)
		assert_cb.call(dlg.get_node_or_null("%EditorFontOption") != null, "EditorSettingsDialog enthält Schriftauswahl & Größenregler")
		dlg.queue_free()

	# 2. StandalonePlayer Launcher-Modus (wenn AdventurePlayer.exe ohne Spiel gestartet wird)
	var player_packed: PackedScene = load("res://src/runtime/standalone_player.tscn")
	assert_cb.call(player_packed != null, "standalone_player.tscn geladen")
	if player_packed != null:
		var player := player_packed.instantiate()
		tree_root.add_child(player)
		player.enter_launcher_mode()
		var open_btn: Button = player.get_node("%OpenPackButton")
		var new_btn: Button = player.get_node("%NewGameButton")
		assert_cb.call(open_btn.visible and not new_btn.visible, "Reiner AdventurePlayer zeigt im Launcher-Modus 'Adventure-Spiel öffnen' (niemals den Editor!)")

		# 3. Spiel-Schriften in UiStyleDocument + Export mit .ico & Desktop_Icon_erstellen.bat
		var proj_dir := tmp_base.path_join("u14_player_fonts_proj")
		var cres := ProjectRepository.create_new_project(proj_dir, "Drachenruine", "Autor", Vector2i(1920, 1080), "keep_with_bars", "cartoon", false, true)
		var bundle: Dictionary = cres["bundle"]
		var active_style := UiStyleDocument.get_active_style(bundle)
		active_style["title_font_id"] = "creepster"
		active_style["dialog_font_id"] = "patrick_hand"
		active_style["dialog_font_size"] = 24
		active_style["ui_font_id"] = "orbitron"
		active_style["ui_font_size"] = 16
		ProjectRepository.save_project(bundle)

		var reloaded := ProjectRepository.load_project(proj_dir)
		var r_style := UiStyleDocument.get_active_style(reloaded["bundle"])
		assert_cb.call(str(r_style.get("title_font_id", "")) == "creepster", "Titel-Schrift (creepster) im Projekt gespeichert & geladen")
		assert_cb.call(str(r_style.get("ui_font_id", "")) == "orbitron" and int(r_style.get("ui_font_size", 0)) == 16, "Player-UI-Schrift (orbitron, 16 px) gespeichert & geladen")

		# Dummy .ico anlegen und Export mit Desktop-Icon-Helfer prüfen
		var dummy_ico := tmp_base.path_join("spiel_symbol.ico")
		var fi := FileAccess.open(dummy_ico, FileAccess.WRITE)
		fi.store_buffer(PackedByteArray([0, 0, 1, 0, 1, 0]))
		fi.close()

		var export_dir := tmp_base.path_join("export_drachenruine")
		var exp_res := ExportManager.export_standalone_game(reloaded["bundle"], export_dir, {
			"platform": "windows_x86_64",
			"pack_single_file": true,
			"icon_path": dummy_ico,
			"create_desktop_shortcut": false,
		})
		assert_cb.call(bool(exp_res.get("ok", false)), "Windows-Export mit eigenem Icon & Desktop-Icon-Helfer erfolgreich")
		assert_cb.call(FileAccess.file_exists(export_dir.path_join("game_icon.ico")), "Eigenes Spiel-Icon (game_icon.ico) wurde in den Exportordner kopiert")
		assert_cb.call(FileAccess.file_exists(export_dir.path_join("Desktop_Icon_erstellen.bat")), "Desktop_Icon_erstellen.bat wurde im Exportordner erzeugt")
		var bat_txt := FileAccess.get_file_as_string(export_dir.path_join("Desktop_Icon_erstellen.bat"))
		assert_cb.call(bat_txt.contains("Drachenruine.exe") and bat_txt.contains("game_icon.ico"), "Desktop_Icon_erstellen.bat verknüpft Spiel-EXE und eigenes Icon korrekt")

		# StandalonePlayer aus Export starten & prüfen, dass Player-UI-Theme mit Schrift gesetzt wird
		var boot_res: Dictionary = player.boot_from_game_dir(export_dir, tmp_base.path_join("u14_player_saves"))
		assert_cb.call(bool(boot_res.get("ok", false)), "StandalonePlayer bootet gepacktes Spiel mit eigenen Spiel-Schriften fehlerfrei")
		assert_cb.call(player.theme != null and player.theme.default_font != null and player.theme.default_font_size == 16, "StandalonePlayer wendet gewählte Player-UI-Schrift & Schriftgröße (16 px) live an")
		player.queue_free()
