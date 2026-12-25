# Projektstatus – Point&Click Adventure Schmiede 1.0 (Update 1.4)

Letzte Aktualisierung: 2026-12-25  
Aktuelle Ausbaustufe: **Version 1.0 + Updates 1.1, 1.2, 1.3 & 1.4 (abgeschlossen & getestet ✅)**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (Stufe 1–9 + Updates 1.1 – 1.4 ✅)
- **Stufe 1–9 (Version 1.0 komplett ✅):** Projektverwaltung, Zeichen- & Raumeditor (BMP 1024×768, PNG, `.cur`), Figuren & A*-Wegfindung, Inventar (Verbrauch, Verlust/Wiederfinden, Licht/Ladung), Dialoge & Wenn-Dann-Regeln + Aktionssperre, Rätsel (2 Säulen inkl. Konfliktwarnung & 7 Kristalle mit Raum-Isolation), Zwischensequenzen, Kapitel (Prolog/Epilog), Testmodus (Direktstart, Schnellspeichern & Auto-Save), 12 Spielstände, Audio/Text-Sync, Stimmenprofile & eigenständiger Windows-Export.
- **Komfort-Update 1.1 (✅):** Raum-Hintergrund-Varianten & verzögerte Bildfolgen (`4.bmp → 4b.bmp → 4c.bmp`) für jeden Raum, fixe Kulissen-Hotspots mit Hover-Tooltips pro Variante, frei platzierte animierte Objekte mit wählbarer Persistenz, mehrere Inventar-Schablonen (inkl. *„Klassisch Warm (Retro-Stil)“*, 6–16 Fächer + `◀/▶`-Pfeile), eigene `.cur`-Mauszeiger, Titelmusik vor Prolog, Prolog-Musik & 3 Lautstärkeregler.
- **Paket- & Performance-Update 1.2 (✅):** Ein-Datei-Spielarchiv (`game_data.pncpack`) beim Export + automatisches RAM-Vorladen von Figuren-Gehanimationen, Gegenständen & Mauszeigern beim Spielstart.
- **Windows-Feinschliff & Escape-Beispiel – Update 1.3 (✅):** Eigenes `Window` mit fest verankerten Schaltflächen im Projekt-Assistenten, 100 % rechtefreie Oberfläche & spielbares 3-Raum-Escape-Beispiel (**„Flucht aus der finsteren Höhle“**).
- **Schriften-, Portabel-, Backup- & Pure-Player-Update 1.4 (✅):**
  - **42 lizenzfreie Schriften (`FontManager`, `app/assets/fonts/`, `FONTS_LICENSES.txt`):** Fest eingebundene SIL OFL 1.1 / Apache 2.0 Schriften in 8 Kategorien (Editor & Player-UI, Cartoon/Comic, Fantasy/Mittelalter, Horror/Grusel, Mystik/Piraten, Sci-Fi/Cyberpunk, Krimi/Western, Retro/Pixel) + 1-Klick-Import eigener `.ttf`/`.otf`-Schriften ins Projekt (`assets/fonts/`, auch in `.pncpack` geladen!) + portabler `./fonts/`-Ordner.
  - **Editor-Einstellungen (`MakerSettings` + `EditorSettingsDialog`):** Frei einstellbare **Editor-Schriftgröße (`12–24 pt`) & Editor-Schriftart** unabhängig von Windows-Einstellungen, portabel gespeichert in `./config/editor_settings.json`, plus automatisches Maximieren auf FullHD / 2K / 4K.
  - **100 % Portabel + Schnellstart + Auto-Save & rotierende Backups:** Standard-Projektordner `./Projekte/` direkt neben der `.exe`, **letzte 3 Projekte direkt im Schnellstart**, zeitgesteuertes automatisches Speichern (`Aus` / 2 / 3 / 5 / 10 Min.) & rotierende Sicherungen in `_backups/` (letzte 3 / 5 / 10 Backups, automatisch vom Export ausgeschlossen).
  - **Reiner `AdventurePlayer.exe` (`standalone_player_only`):** Separates Godot-Export-Preset `[preset.2]` und `RuntimeBootstrap.is_player_only_binary()` garantieren, dass `AdventurePlayer.exe` **niemals den Editor öffnet** – ohne Spiel startet er im sauberen Player-Launcher (*„📂 Adventure-Spiel öffnen (.pncpack / Projekt) …“*).
  - **Adventure- & Player-UI-Schriften:** Titel-, Dialog- & Player-Oberflächen-Schrift + Größen direkt in `UiStyleEditorPanel` mit Live-Vorschau einstellbar und live im `StandalonePlayer` & `AdventureStageView` angewendet.
  - **Windows-Export mit eigenem Spieleordner, `.ico`-Icon & Desktop-Verknüpfung:** Optionale `.ico`-Auswahl, direkte Windows-Desktop-Verknüpfung (`.lnk`) + automatische `Desktop_Icon_erstellen.bat` im exportierten Spielordner.
  - **Layout-Optimierungen:** Kompakter 2-Spalten-Projekt-Assistent (`860×580`, komplett ohne Scrollen & ohne linkes/rechtes Abschneiden) und saubere Arbeitsbereich-Seitenleiste ohne `[Aktiv]`-Überhang & ohne horizontale Bildlaufleiste.

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **374 von 374 Prüfungen bestanden (0 Fehler, 0 Skriptfehler) – alle 15 Pflicht-Tests + Updates 1.1 – 1.4 bestanden:**
  - Alle 338 Prüfungen aus Stufe 1–9 + Updates 1.1 – 1.3 bestanden.
  - **Update 1.4 (36 neue Prüfungen):** Alle 42 integrierten lizenzfreien Schriften laden fehlerfrei in Godot 4.8; eigener `.ttf`-Import & direktes Laden aus `game_data.pncpack`; `MakerSettings` & Live-Theme (19 pt + Comic Neue); rotierende `_backups/` & Ausschluss aus `.pncpack`; `EditorSettingsDialog`; reiner `AdventurePlayer`-Launcher-Modus; Titel-/Dialog-/Player-UI-Schriften live im `StandalonePlayer`; Windows-Export mit eigenem `.ico` & `Desktop_Icon_erstellen.bat`.

---

## 3. Was fehlt noch? (Geplant für Version 2.0)
- [ ] **Version 2.0 (optionaler späterer Ausbau):** Umfangreiche vorgefertigte Geräusch- & Musikbibliothek, integrierter/angebundener Sprach-Dialog-Generator (Pinokio / lokale KI-TTS) auf Basis der JSON-Stimmenprofile sowie optionale Side-Scroll-Räume.

---

## 4. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in Version 1.0 + Updates 1.1 – 1.4.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 5. Erstellte / veränderte Dateien in Update 1.4
- **Schriften & Katalog:** `app/assets/fonts/*.ttf` (42 lizenzfreie Schriften), `app/data/fonts_catalog.json`, `FONTS_LICENSES.txt`, `app/src/core/font_manager.gd`
- **Editor-Einstellungen, Portabel & Auto-Backups:** `app/src/core/editor_settings.gd` (`MakerSettings`), `app/src/ui/editor_settings_dialog.tscn/.gd`, `app/src/core/app_constants.gd`, `app/src/core/recent_projects.gd`, `app/src/core/project_manager.gd`, `app/src/core/project_repository.gd`, `app/src/core/game_package.gd`
- **Reiner AdventurePlayer & Spiel-Schriften:** `app/export_presets.cfg`, `app/src/runtime/runtime_bootstrap.gd`, `app/src/runtime/standalone_player.tscn/.gd`, `app/src/runtime/adventure_stage_view.gd`, `app/src/editors/ui_style/ui_style_document.gd`, `ui_style_editor_panel.tscn/.gd`
- **Layout-Fixes & Desktop-Icon-Export:** `app/src/ui/app_theme.gd`, `main_shell.tscn/.gd`, `start_screen.tscn/.gd`, `new_project_dialog.tscn/.gd`, `workspace_shell.tscn/.gd`, `app/src/editors/export/export_manager.gd`, `export_panel.tscn/.gd`
- **Tests, CI & Doku:** `app/tests/test_update14_fonts_player_portable.gd`, `app/tests/run_tests.gd`, `.github/workflows/build-windows-release.yml`, `README.md`, `BENUTZERANLEITUNG.md`, `ARCHITEKTUR.md`, `PROJECT_STATUS.md`

---

## 6. Nächster Schritt
GitHub Release **`v1.4`** veröffentlichen – GitHub Actions baut getrennt sowohl `PointAndClickAdventureSchmiede.exe` als auch den reinen `AdventurePlayer.exe`, führt alle 374 Tests aus und veröffentlicht das neue Windows-64-Bit-ZIP!
