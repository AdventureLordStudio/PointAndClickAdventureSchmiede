# Projektstatus – Point&Click Adventure Schmiede 1.0 Release V1.5

Letzte Aktualisierung: 2026-12-25  
Aktuelle Ausbaustufe: **Version 1.0 Release V1.5 (abgeschlossen & getestet ✅)**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (Stufe 1–9 + Updates 1.1 – 1.5 ✅)
- **Stufe 1–9 (Version 1.0 komplett ✅):** Projektverwaltung, Zeichen- & Raumeditor (BMP 1024×768, PNG, `.cur`), Figuren & A*-Wegfindung, Inventar (Verbrauch, Verlust/Wiederfinden, Licht/Ladung), Dialoge & Wenn-Dann-Regeln + Aktionssperre, Rätsel (2 Säulen inkl. Konfliktwarnung & 7 Kristalle mit Raum-Isolation), Zwischensequenzen, Kapitel (Prolog/Epilog), Testmodus (Direktstart, Schnellspeichern & Auto-Save), 12 Spielstände, Audio/Text-Sync, Stimmenprofile & eigenständiger Windows-Export.
- **Updates 1.1 – 1.4 (✅):** Raum-Varianten & verzögerte Bildfolgen, Kulissen-Tooltips, frei platzierte animierte Objekte, mehrere Inventar-Schablonen, `.cur`-Mauszeiger, Titel-/Prolog-Musik & 3 Lautstärkeregler, Ein-Datei-Archiv `game_data.pncpack` + RAM-Vorladen, spielbares Escape-Beispiel, **42 lizenzfreie Schriften**, portabler Modus (`./Projekte/`, `./config/`, `./fonts/`), Auto-Save & rotierende `_backups/`, **reiner `AdventurePlayer.exe`** (`standalone_player_only`) & Desktop-Icon-Export.
- **Gameplay-, UI- & Raumeditor-Feinschliff – Release V1.5 (✅):**
  - **Unsichtbare Hotspots im Spiel & Testmodus:** Aktionsflächen (`category="hotspot"`) sind im `AdventurePlayer.exe` und standardmäßig auch im Testmodus komplett unsichtbar – beim Überfahren erscheint nur der klassische Hover-Tooltip über dem Mauszeiger. Im Testmodus gibt es optional einen deaktivierten Debug-Haken (*„Hotspots anzeigen (Debug)“*).
  - **Echtes Hinlaufen vor jeder Aktion & „Gehen“ auf Durchgänge:** `AdventureSession.walk_and_perform_verb(...)` lässt die Spielfigur vor jeder physischen Aktion (*Gehen* auf Durchgänge/Tunnel, *Benützen*, *Nehmen*, *Öffnen*, *Schließen*, *Reden*) zuerst per A*-Wegfindung zum Ziel laufen und führt Szene/Dialog erst bei Ankunft aus.
  - **Live-Inventar & aktive Spiel-Design-Schablone im Testmodus:** `TestModePanel` rendert die unter *Spiel-Design & Schriften* aktive Schablone (farbige Fächer, Rahmen, `◀/▶`-Pfeile, Item-Icons, Verb-Beschriftungen & Schriften) live wie im fertigen Spiel.
  - **Optionale „Öffnen“ & „Schließen“-Schaltflächen:** Pro UI-Schablone aktivierbar/deaktivierbar (`enable_open_close_verbs`) im Spiel-Design-Editor, Testmodus und `StandalonePlayer` + Event-Auslöser `walk`, `open`, `close`.
  - **Konfigurierbare Dialog-Position (streng innerhalb der Szene):** `dialog_position_mode` wählbar (*Unten oberhalb des Inventars*, *Oben*, *Über sprechender Figur*), mit mehrzeiligem Zeilenumbruch und hartem Clipping innerhalb von `stage_rect` (kein Überlappen mit dem Inventar, kein Abschneiden links/rechts).
  - **Raumeditor – Sicherheitsabfrage, Einzel-Wegpunkte & Undo/Redo:** Bestätigungsdialog (`ConfirmDeleteDialog`) vor dem Löschen von Räumen, Objekten oder Lauf-/Hindernisflächen; einzelne Polygon-Eckpunkte per Maus verschieben, per Rechtsklick entfernen oder per Doppelklick auf Kanten einfügen (`RoomDocument.move_polygon_vertex`, `remove_polygon_vertex`, `insert_polygon_vertex`); **40-Schritte-Undo/Redo (`Strg+Z` / `Strg+Y`)** & `Backspace` für letzten Punkt.
  - **Seitenleisten ohne Abschneiden & Release-Version im Fenstertitel:** `HSplitContainer` + erweiterte Breiten (`horizontal_scroll_mode = 0`) in Testmodus, Raumeditor, Zeicheneditor, Ereigniseditor und Kapitelverwaltung, schriftgrößen-abhängige Haupt-Seitenleiste sowie **`Point&Click Adventure Schmiede 1.0 Release V1.5`** in Fensterzeile, Startbildschirm und Export-Metadaten.
  - **Höhlen-Escape-Beispiel pixelgenau korrigiert:** Seitenkammer-Durchgang nach oben an die Wand-/Bodenlinie verschoben, alle Hotspots exakt ausgerichtet und um klassische `Gehen`- & `Öffnen`-Regeln erweitert.

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **417 von 417 Prüfungen bestanden (0 Fehler, 0 Skriptfehler) – alle 15 Pflicht-Tests + Updates 1.1 – 1.5 bestanden:**
  - Alle 374 Prüfungen aus Stufe 1–9 + Updates 1.1 – 1.4 bestanden.
  - **Release V1.5 (43 neue Prüfungen):** `AppConstants.APP_TITLE` (`Release V1.5`), unsichtbare Hotspots (`show_debug_hotspots == false`) & exakte Cave-Escape-Hotspots, echtes Hinlaufen + Szenenwechsel bei *Gehen* auf Seitenkammer-Durchgang, echtes Hinlaufen + Dialog bei *Gehen* auf Stockdunkler Tunnel, `enable_open_close_verbs` & `dialog_position_mode` inkl. Speichern/Laden, Live-Schablone (12 → 8 Fächer & Öffne/Schließe-Umschaltung) in `TestModePanel`, Einzel-Wegpunkt verschieben/löschen/einfügen, `ConfirmDeleteDialog` sowie `undo_room_edit()` / `redo_room_edit()` im Raumeditor.

---

## 3. Was fehlt noch? (Geplant für Version 2.0)
- [ ] **Version 2.0 (optionaler späterer Ausbau):** Umfangreiche vorgefertigte Geräusch- & Musikbibliothek, integrierter/angebundener Sprach-Dialog-Generator (Pinokio / lokale KI-TTS) auf Basis der JSON-Stimmenprofile sowie optionale Side-Scroll-Räume.

---

## 4. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in Version 1.0 Release V1.5.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 5. Erstellte / veränderte Dateien in Release V1.5
- **Versionierung & Haupt-Shell:** `app/project.godot`, `app/export_presets.cfg`, `app/src/core/app_constants.gd`, `app/src/ui/start_screen.tscn`, `app/src/ui/workspace_shell.tscn/.gd`
- **Spiel-Logik, Walk-then-Act, Hotspots & Dialog-Position:** `app/src/runtime/adventure_session.gd`, `app/src/runtime/adventure_stage_view.gd`, `app/src/runtime/standalone_player.tscn/.gd`, `app/src/core/cave_escape_sample_builder.gd`
- **Spiel-Design, Verben & Testmodus:** `app/src/editors/event/event_document.gd`, `app/src/editors/ui_style/ui_style_document.gd`, `ui_style_preview.gd`, `ui_style_editor_panel.tscn/.gd`, `app/src/editors/testing/test_mode_panel.tscn/.gd`
- **Raumeditor & Layout-Fixes:** `app/src/editors/room/room_document.gd`, `room_viewport.gd`, `room_editor_panel.tscn/.gd`, `app/src/editors/paint/paint_editor_panel.tscn`, `app/src/editors/event/event_editor_panel.tscn`, `app/src/editors/chapter/chapter_editor_panel.tscn`
- **Tests, CI & Doku:** `app/tests/test_update15_gameplay_ui_polish.gd`, `app/tests/run_tests.gd`, `.github/workflows/build-windows-release.yml`, `README.md`, `BENUTZERANLEITUNG.md`, `ARCHITEKTUR.md`, `PROJECT_STATUS.md`

---

## 6. Nächster Schritt
GitHub Release **`v1.5`** veröffentlichen – GitHub Actions führt alle 417 Tests aus, baut getrennt `PointAndClickAdventureSchmiede.exe` und den reinen `AdventurePlayer.exe` und hängt das fertige `PointAndClickAdventureSchmiede_v1.5_Windows64.zip` direkt an den Release an!
