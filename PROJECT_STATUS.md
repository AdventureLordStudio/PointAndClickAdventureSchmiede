# Projektstatus – Point&Click Adventure Schmiede v2.0.9

Letzte Aktualisierung: 2026-12-30  
Aktuelle Ausbaustufe: **v2.0.9 – Korrigierter Fokus-Wechsel zwischen Figuren/NPCs & ObjektNPCs inkl. Abwahl bei Klick auf leere Fläche, komplett eigene Strich-Linien/Zielpunkte/Wegpunkte pro Spielfigur & NPC (auch bei mehreren Figuren gleichzeitig im Epilog/Prolog/Zwischensequenz), sofortige Startpunkt-Aktualisierung für verschobene ObjektNPCs & Figuren sowie Einbindung aller 4 Geisterhaus-ObjektNPCs in `Werkzeuge → ObjektNPC` – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu / behoben in `v2.0.9`? ✅
- **Versionierung (`v2.0.9` ✅):**
  - Automatisch über `scripts/bump_version.py` hochgezählt (`app/version.json`: `major=2, minor=0, patch=9`). Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.0.9`**.
- **Sauberer, gegenseitig exklusiver Fokus in Prolog, Zwischensequenz & Epilog (`v2.0.9` ✅):**
  - Beim Hinzufügen oder Anklicken einer **Spielfigur oder eines NPCs** wechselt der Fokus sofort sauber auf diese Figur (goldener Rahmen auf der 1024×768-Kulisse, ObjektNPC-Fokus wird aufgehoben).
  - Beim Klick auf **`+ Neuer ObjektNPC`** oder einen ObjektNPC wechselt der Fokus sauber auf diesen ObjektNPC.
  - **Klick in eine leere Fläche** der Szene hebt jeden Fokus vollständig auf (weder Figur/NPC noch ObjektNPC bleibt markiert).
- **Eigene Strich-Linie, eigener Zielpunkt & eigene Wegpunkte für JEDE Spielfigur und JEDEN NPC (`v2.0.9` ✅):**
  - Spielfiguren und NPCs teilen sich im Epilog, Prolog oder in Zwischensequenzen **niemals** mehr dieselbe Strich-Linie oder denselben Zielpunkt.
  - Jede Figur besitzt über `actor_motions[character_id]` ihre komplett eigene Aktion (`Stehen & blicken` / `Gehen bis Zielpunkt`), eigene Start- & Zielkoordinaten, eigenes Weg-Profil, eigene ziehbare Kurven-Wegpunkte, eigenes Tempo und eigenes Zielverhalten (`Am Ziel ausblenden` / `Danach sanft ausblenden` / `Am Ziel stehen bleiben`) – direkt bearbeitbar unter *„★ Ausgewählte Figur“* (sowohl auf Hauptschritt- als auch auf Unterschritt-Ebene!).
  - In der Laufzeit laufen mehrere Figuren (z. B. Herbert und die Weiße Hexe im Epilog) sauber gleichzeitig auf ihren jeweils eigenen Bahnen!
- **Startpunkt-Aktualisierung für verschobene ObjektNPCs & Figuren behoben (`v2.0.9` ✅):**
  - Ursache behoben: `ObjectNpcDocument.create_runtime_state()` hatte in Story-Sequenzen zuvor veraltete Werte aus `state_transforms["A"]` übernommen statt der aktuellen verschobenen `start_pos` / `target_pos`. Jetzt starten verschobene ObjektNPCs **und** verschobene Spielfiguren/NPCs in Prolog, Zwischensequenzen und Epilog immer exakt an der aktuell gesetzten Startposition und bewegen sich exakt zum aktuell gesetzten Zielpunkt.
- **Test-Adventure „Horror im Alten Geisterhaus“ → alle ObjektNPCs unter `Werkzeuge → ObjektNPC` (`v2.0.9` ✅):**
  - Alle 4 ObjektNPCs (`Krähe 1`, `Krähe 2`, `Krähe 3`, `Furchterregende Krähe`) sind fest in `test_adventure_geisterhaus_v2_0_6/characters/object_npcs.json` eingebunden.
  - Zusätzlich synchronisiert `ObjectNpcDocument.sync_library_from_bundle()` beim Laden auch älterer Projekte automatisch alle dort platzierten ObjektNPCs in `Werkzeuge → ObjektNPC`.

---

## 2. Was wurde getestet?
- **Neues v2.0.9-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_9.gd`):** **27 von 27 Prüfungen bestanden**.
- **v2.0.8-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_8.gd`):** **32 von 32 Prüfungen bestanden**.
- **v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** **116 von 116 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.9`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
