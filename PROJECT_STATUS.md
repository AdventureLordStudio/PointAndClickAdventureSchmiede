# Projektstatus – Point&Click Adventure Schmiede v2.1.1

Letzte Aktualisierung: 2026-12-31  
Aktuelle Ausbaustufe: **v2.1.1 – Kopfsichere Dialog-Positionierung (über echter Sprite-Oberkante & strikt innerhalb von 1024×768), 4 wählbare Dialog-Stile (Standard: weicher Schatten-Hintergrund + 3 Alternativen), Figuren-/NPC-Namen standardmäßig als Maus-Tooltip über dem Mauspfeil (in Kulisse, Prolog, Epilog & Zwischensequenzen) sowie sofortige Live-Schriftvorschau beim Maus-Drüberfahren & Pfeiltasten (↑/↓) direkt bei allen Dialog- und Erzähler-Textfeldern – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu in `v2.1.1`? ✅
- **Versionierung (`v2.1.1` ✅):**
  - `app/version.json` (`major=2, minor=1, patch=1`), `project.godot`, `export_presets.cfg` & `AppConstants` aktualisiert. Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.1.1`**.
- **Kopfsichere Dialog-Positionierung & strikte 1024×768-Begrenzung (`v2.1.1` ✅):**
  - Schwebende Dialoge in **Prolog, Epilog, Zwischensequenzen** und in **Spiel-Kulissen** messen jetzt die **echte gezeichnete Oberkante der Figur/des NPCs** (statt eines festen Pixel-Abstands), sodass auch große Figuren niemals im Gesicht/Kopf verdeckt werden.
  - Alle Dialogboxen bleiben per `compute_floating_dialog_rect()` strikt **innerhalb des 1024×768-Bildes** (links, rechts, oben & unten); steht eine Figur sehr weit oben am Bildrand, weicht der Dialog automatisch sauber seitlich neben den Kopf aus.
  - Standardmäßig wird über dem Kopf kein doppeltes `Herbert: ` mehr vorangestellt (optional im Spiel-Design wieder aktivierbar).
- **4 wählbare Dialog-Stile im Spiel-Design (`v2.1.1` ✅):**
  1. **Schatten-Hintergrund (Standard):** Weicher, leicht transparenter dunkler Schatten-Hintergrund ohne harten Rahmen mit klar umrandetem Text.
  2. **Nur schwebender Text (Umrandet):** Reiner schwebender Text mit starker dunkler Umrandung ohne Kasten.
  3. **Moderne Box mit Farbbalken:** Dunkle abgerundete Box mit vertikalem Farbbalken & Diamant-Akzent links.
  4. **Klassische Sprechblase mit Rahmen:** Abgerundete Sprechblase mit farbigem Rahmen und kleinem Sprecher-Zeiger.
- **Figuren- & NPC-Namen standardmäßig als Tooltip über dem Mauspfeil (`v2.1.1` ✅):**
  - Neue Option im Spiel-Design unter **„Figuren-Namen:“** (gültig für **Kulissen**, **Prolog**, **Epilog** und **Zwischensequenzen**):
    - **Als Tooltip über dem Mauspfeil (Standard):** Kein permanenter Name über dem Kopf; beim Überfahren von Figuren/NPCs erscheint der Name sauber direkt über dem Mauszeiger.
    - **Dauerhaft über der Figur anzeigen:** Klassisches Namensschild über dem Kopf (Dialoge rücken automatisch noch höher darüber).
    - **Figuren-Namen ausblenden.**
- **Sofortige Live-Schriftvorschau (Maus-Hover & Pfeiltasten `↑`/`↓`) direkt beim Dialog (`v2.1.1` ✅):**
  - Neuer gemeinsamer `FontLivePreviewHelper` in **allen** Editoren:
    - **Prolog / Epilog / Zwischensequenzen:** Erzähler-Schrift (`step_font_option`) aktualisiert live das Erzähler-Textfeld UND die 1024×768-Vorschau; zusätzlich sitzt ein eigenes **„Schrift:“-Dropdown direkt über dem Textfeld** im Wegpunkt-/Startpunkt-Dialog-Editor (für Figuren, NPCs & ObjektNPCs).
    - **Dialogeditor:** Eigenes **„Schriftart (Live-Vorschau):“-Dropdown direkt über dem Dialogtextfeld** aktualisiert live das Textfeld und die Dialog-Vorschau (inkl. Speicherung pro Dialogzeile).
    - **Figuren- & Animationseditor** sowie **Raum-Inspector (NPCs):** Live-Vorschau-Label direkt unter der Schrift-Auswahl.
    - **Spiel-Design:** Live-Vorschau auf Titel-, Dialog- und Oberflächen-Schriften.
  - Schließt man das Menü ohne Klick (z. B. mit `Esc`), wird die vorherige Schrift automatisch wiederhergestellt.

---

## 2. Was wurde getestet?
- **Neues v2.1.1-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_1.gd`):** **48 von 48 Prüfungen bestanden**.
- **v2.1.0-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_0.gd`):** **54 von 54 Prüfungen bestanden**.
- **v2.0.9-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_9.gd`):** **27 von 27 Prüfungen bestanden**.
- **v2.0.8-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_8.gd`):** **32 von 32 Prüfungen bestanden**.
- **v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** **116 von 116 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Gesamt:** **1.058 von 1.058 Prüfungen bestanden**, **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.1.1`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
