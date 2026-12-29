# Projektstatus – Point&Click Adventure Schmiede v2.0.7

Letzte Aktualisierung: 2026-12-29  
Aktuelle Ausbaustufe: **v2.0.7 – Universelle Ausgangs-Option „🎬 Epilog starten (Ende dieses Kapitels)“ & Ereignis-Aktion `trigger_epilog`, verbesserte NPC-Klick-/Sprechblasen-Erkennung für Comic-Figuren sowie separates voll durchgespieltes Test-Adventure „Horror im Alten Geisterhaus“ (`test_adventure_geisterhaus_v2_0_6/`) – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu in `v2.0.7`? ✅
- **Versionierung (`v2.0.7` ✅):**
  - Automatisch über `scripts/bump_version.py` hochgezählt (`app/version.json`: `major=2, minor=0, patch=7`). Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.0.7`**.
- **Universelle Epilog-Verknüpfung für Ausgänge & Ereignisse (`v2.0.7` ✅):**
  - Jedes Ausgangs-Feld bietet im Ziel-Dropdown jetzt die allgemeine Option **„🎬 Epilog starten (Ende dieses Kapitels)“** (`target_room_id = "__epilog__"`). Sobald die Figur durch diesen Ausgang geht (und keine Weg-Blockade aktiv ist), blendet die Szene sauber ab und startet automatisch den Epilog des Kapitels.
  - Zusätzlich steht im Ereignis-Editor die allgemeine Aktion **`Kapitel-Epilog starten`** (`trigger_epilog`) zur Verfügung.
- **Laufzeit-Feinschliff für v2.0-NPCs (`v2.0.7` ✅):**
  - `AdventureSession` und `AdventureStageView` berücksichtigen aktive v2.0-Raum-NPCs (`RoomDocument.get_npcs`) jetzt durchgängig bei Ziel-Laufpunkten, Dialog-Blickrichtungen, Sprechblasen-Positionen und sprite-genauen Klick-Flächen.
- **Strikte Trennung Maker vs. Spiel (`v2.0.7` ✅):**
  - Der Maker-Code enthält keinerlei feste Spielinhalte. Das separate Test-Adventure **„Horror im Alten Geisterhaus“** liegt komplett eigenständig unter `test_adventure_geisterhaus_v2_0_6/` und nutzt ausschließlich die regulären Maker-Funktionen.
- **Alle vorherigen `v2.0.1`–`v2.0.6`-Funktionen vollständig erhalten ✅.**

---

## 2. Was wurde getestet?
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** Prolog (5 Comic-Bilder, `Black.bmp`-Blenden, 3 fliegende Krähen-ObjektNPCs, stumm) → alle 7 Rätsel- & Blockade-Schritte (inkl. beider Keller-Weigerungstexte vor/nach `exit_door_tried`, Blauer Geist normal→düster, 1. Stock Variante 1 bis `* sssschluck *` / `Muahahahaha`, Keller-Freigabe erst nach Anschauen der Blauen Taschenlampe, Weiße Hexe Variante A, Wohnzimmer A→B, Befreiung + Verschwinden der Hexe in Keller-Zustand B, Vertreiben beider Geister) → Ausgangstür startet Epilog (flatternde Krähe am Geländer, Herbert rennt in den Wald, 4 exakte Schlusszeilen) + `game_data.pncpack`-Packtest – **100 % bestanden**.
- **Eigenständiges v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.7`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
