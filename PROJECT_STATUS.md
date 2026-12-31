# Projektstatus – Point&Click Adventure Schmiede v2.1.2

Letzte Aktualisierung: 2026-12-31  
Aktuelle Ausbaustufe: **v2.1.2 – Live-Dialogvorschau direkt auf der 1024×768-Kulisse im Prolog-/Epilog-/Zwischensequenzen-Editor (inkl. individueller Schriftgröße, freiem Maus-Verschieben & „↺ Über Kopf“-Reset pro Dialogzeile), zuverlässige Maus-Hover-Schriftvorschau im geöffneten Schriften-Dropdown unter Windows & Linux, Teils-Vollbild-Umschalter im Sequenz-Editor (ohne „☰ Werkzeuge“ zu verdecken), Vollbild-Wiedergabe beim Testen von Prolog/Epilog/Zwischensequenzen sowie Bugfix der Sprech- und Geh-Animationen – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu in `v2.1.2`? ✅
- **Versionierung (`v2.1.2` ✅):**
  - `app/version.json` (`major=2, minor=1, patch=2`), `project.godot`, `export_presets.cfg` & `AppConstants` aktualisiert. Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.1.2`**.
- **Live-Dialogvorschau direkt auf der 1024×768-Kulisse + Schriftgröße + freies Verschieben (`v2.1.2` ✅):**
  - Sobald im Prolog-, Epilog- oder Zwischensequenzen-Editor eine Figur, ein NPC oder ein ObjektNPC sowie eine Dialogzeile (Startpunkt, P1, P2, …, Ziel) gewählt wird, erscheint dieser Dialog **sofort live auf der 1024×768-Kulisse** im aktiven Dialog-Stil.
  - Jede einzelne Dialogzeile unterstützt jetzt eine eigene **Schriftgröße (`10–56 px`, `0 = Standard der Figur`)** und lässt sich direkt in der 1024×768-Kulisse **frei mit der Maus verschieben** (plus Pfeiltasten-Feinjustierung und Button **„↺ Über Kopf“** zum Zurücksetzen auf Automatik).
- **Zuverlässige Maus-Hover-Live-Schriftvorschau im geöffneten Dropdown (`v2.1.2` ✅):**
  - `FontLivePreviewHelper` verfolgt jetzt auch das echte `PopupMenu.get_focused_item()` beim Maus-Drüberfahren im geöffneten Menü (nicht nur Pfeiltasten!), sodass das Bewegen der Maus über die Schriftenliste **sofort live** die Dialogtext-Zeile **UND** das Live-Dialogfeld über dem Charakter in der 1024×768-Kulisse aktualisiert.
  - Leeres `()` hinter den Schrift-Namen behoben (`[Kategorie] Schriftname`).
- **Teils-Vollbildmodus im Prolog-/Epilog-/Zwischensequenzen-Editor (`v2.1.2` ✅):**
  - Neuer Umschalt-Button **`⛶ Teils-Vollbild` / `❐ Zentriert`** in der Kopfzeile des Sequenz-Editors: startet zentriert und vergrößert das Fenster auf Wunsch auf das Maximum der Arbeitsfläche, während oben Reihe 1 und **`☰ Werkzeuge ▾`** unterhalb von „Neues Projekt“ immer frei sichtbar bleiben und im Editor nichts abgeschnitten wird.
- **Vollbild-Wiedergabe beim Testen von Prolog, Epilog & Zwischensequenzen (`v2.1.2` ✅):**
  - Beim Testen von Prolog, Epilog oder Zwischensequenzen startet das Testfenster im echten Vollbildmodus ohne linke Debug-Leiste (beendbar per **`Esc`** oder Button **`✕ Vollbild beenden (Esc)`**).
- **Bugfix Sprech- & Geh-Animationen in Prolog, Epilog & Zwischensequenzen (`v2.1.2` ✅):**
  - Ursache behoben: `AdventureStageView` nutzte zuvor die in Sequenzen stillstehende `session.mover.anim_elapsed_sec` (`0.0`), wodurch beim Sprechen der Mund auf Bild 0 offen stehen blieb und beim Gehen keine Geh-Frames wechselten.
  - Eigene laufende Animationsuhr in `AdventureSession` (`anim_elapsed_sec` pro Figur) und `AdventureStageView` (`_anim_clock_sec`) sowie automatischer Mund-zu-Wechsel selbst bei 1-Bild-Sprechanimationen eingebaut.

---

## 2. Was wurde getestet?
- **Neues v2.1.2-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_2.gd`):** **31 von 31 Prüfungen bestanden**.
- **v2.1.1-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_1.gd`):** **48 von 48 Prüfungen bestanden**.
- **v2.1.0-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_0.gd`):** **54 von 54 Prüfungen bestanden**.
- **v2.0.9-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_9.gd`):** **27 von 27 Prüfungen bestanden**.
- **v2.0.8-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_8.gd`):** **32 von 32 Prüfungen bestanden**.
- **v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** **116 von 116 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Gesamt:** **1.089 von 1.089 Prüfungen bestanden**, **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.1.2`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
