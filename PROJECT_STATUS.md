# Projektstatus – Point&Click Adventure Schmiede 1.0 (Update 1.3)

Letzte Aktualisierung: 2026-12-25  
Aktuelle Ausbaustufe: **Version 1.0 + Updates 1.1, 1.2 & 1.3 (abgeschlossen & getestet ✅)**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (Stufe 1–9 + Updates 1.1 – 1.3 ✅)
- **Stufe 1–9 (Version 1.0 komplett ✅):** Projektverwaltung, Zeichen- & Raumeditor (BMP 1024×768, PNG, `.cur`), Figuren & A*-Wegfindung, Inventar (Verbrauch, Verlust/Wiederfinden, Licht/Ladung), Dialoge & Wenn-Dann-Regeln + Aktionssperre, Rätsel (2 Säulen inkl. Konfliktwarnung & 7 Kristalle mit Raum-Isolation), Zwischensequenzen, Kapitel (Prolog/Epilog), Testmodus (Direktstart, Schnellspeichern & Auto-Save), 12 Spielstände, Audio/Text-Sync, Stimmenprofile & eigenständiger Windows-Export.
- **Komfort-Update 1.1 (✅):** Raum-Hintergrund-Varianten & verzögerte Bildfolgen (`4.bmp → 4b.bmp → 4c.bmp`) für jeden Raum, fixe Kulissen-Hotspots mit Hover-Tooltips pro Variante, frei platzierte animierte Objekte mit wählbarer Persistenz, mehrere Inventar-Schablonen (inkl. *„Klassisch Warm (Retro-Stil)“*, 6–16 Fächer + `◀/▶`-Pfeile), eigene `.cur`-Mauszeiger, Titelmusik vor Prolog, Prolog-Musik & 3 Lautstärkeregler.
- **Paket- & Performance-Update 1.2 (✅):** Ein-Datei-Spielarchiv (`game_data.pncpack`) beim Export + automatisches RAM-Vorladen von Figuren-Gehanimationen, Gegenständen & Mauszeigern beim Spielstart.
- **Windows-Feinschliff & Escape-Beispiel – Update 1.3 (✅):**
  - **Projekt-Assistent (`NewProjectDialog`):** Umbau auf eigenes `Window` mit `ScrollContainer` und fest verankerter Fußzeile (**„✓ Adventure anlegen“** & **„Abbrechen“** bleiben bei jeder Bildschirm- & Fenstergröße sichtbar!) + eigener Abschnitt **„Zusätzliche Optionen“**.
  - **100 % rechtefreie Oberfläche:** Alle geschützten Beispielnamen aus UI, Vorlagen und Datenkatalogen entfernt.
  - **Spielbares Escape-Raum-Beispiel („Flucht aus der finsteren Höhle“, `CaveEscapeSampleBuilder`):** 3 verbundene Räume mit automatisch generierten Grafiken (Höhlenkammer dunkel/hell/leer, Verborgene Seitenkammer, Stockdunkler Tunnel geschlossen/Tageslicht), Spielfigur **Lukas**, flackerndes Feuerzeug im Start-Inventar, trockene Wandfackel, verstecktes spezielles Höhlenöl, brennende Fackel (Lichtstärke 3), Felshebel & Ausgangstor – sofort spielbar und editierbar!
  - **Laufzeit-Fix (`AdventureSession`):** Start-Inventargegenstände (`initial_state: "in_inventory"`) werden beim Spielstart jetzt automatisch initialisiert.

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **338 von 338 Prüfungen bestanden (0 Fehler, 0 Skriptfehler) – alle 15 Pflicht-Tests + Updates 1.1, 1.2 & 1.3 bestanden:**
  - Alle 315 Prüfungen aus Stufe 1–9 + Updates 1.1 & 1.2 bestanden.
  - **Update 1.3 (23 neue Prüfungen):** Fest verankerte Dialog-Schaltflächen & „Zusätzliche Optionen“, rechtefreie Beispiel-Titel, automatische Beispiel-Grafiken sowie **vollständiger End-to-End-Durchlauf von „Flucht aus der finsteren Höhle“** (Feuerzeug-Ausfall → gesperrte unbeleuchtete Fackel → gesperrter dunkler Tunnel → Seitenkammer & Höhlenöl → Wandfackel tränken & entzünden → brennende Fackel mit Lichtstärke 3 nehmen → Nordtunnel & Felshebel → Tor öffnet sich → Flucht geglückt!).

---

## 3. Was fehlt noch? (Geplant für Version 2.0)
- [ ] **Version 2.0 (optionaler späterer Ausbau):** Umfangreiche vorgefertigte Geräusch- & Musikbibliothek, integrierter/angebundener Sprach-Dialog-Generator (Pinokio / lokale KI-TTS) auf Basis der JSON-Stimmenprofile sowie optionale Side-Scroll-Räume.

---

## 4. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in Version 1.0 + Updates 1.1, 1.2 & 1.3.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 5. Erstellte / veränderte Dateien in Update 1.3
- `app/src/core/cave_escape_sample_builder.gd` (neu: spielbares 3-Raum-Höhlen-Escape-Beispiel inkl. PNG-Generator)
- `app/src/ui/new_project_dialog.tscn`, `new_project_dialog.gd`, `start_screen.tscn`, `start_screen.gd`
- `app/src/core/project_repository.gd`, `app/src/runtime/adventure_session.gd`, `app/src/editors/event/event_document.gd`
- Rechtefreie UI-/Textbereinigung: `ui_style_document.gd`, `cutscene_document.gd`, `cutscene_editor_panel.gd`, `chapter_document.gd`, `chapter_editor_panel.tscn`, `event_editor_panel.tscn`, `dialog_editor_panel.tscn`, `dialog_runner.gd`, `character_document.gd`, `default_profiles.json`
- `app/tests/run_tests.gd`, `test_stage8_chapters_saves_and_testmode.gd`, `test_stage9_audio_and_export.gd`, `test_update11_comfort_features.gd`
- `.github/workflows/build-windows-release.yml`, `README.md`, `BENUTZERANLEITUNG.md`, `PROJECT_STATUS.md`

---

## 6. Nächster Schritt
GitHub Release **`v1.3`** veröffentlichen – GitHub Actions baut und testet automatisch das neue Windows-64-Bit-ZIP!
