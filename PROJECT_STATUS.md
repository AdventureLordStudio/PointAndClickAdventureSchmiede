# Projektstatus – Point&Click Adventure Schmiede v2.1.0

Letzte Aktualisierung: 2026-12-30  
Aktuelle Ausbaustufe: **v2.1.0 – Wegpunkt- & Startpunkt-Dialoge (mit Blickwechsel, Sprechzeit, Sprachausgabe & Anhalten/Weiterfliegen für Figuren, NPCs UND ObjektNPCs), strikte Unterschritt-Isolation mit Endpositions-Vererbung (`1.1 → 1.2`, `2.1 → 2.4`), durchlaufende ObjektNPCs über Unterschritte (z. B. Schneeflocken) sowie realistisches Hinein- und Herauslaufen über alle 4 Bildschirmränder in Prolog, Epilog & Zwischensequenzen – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu in `v2.1.0`? ✅
- **Versionierung (`v2.1.0` ✅):**
  - `app/version.json` (`major=2, minor=1, patch=0`), `project.godot`, `export_presets.cfg` & `AppConstants` aktualisiert. Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.1.0`**.
- **Wegpunkt- & Startpunkt-Dialoge pro Figur, NPC UND ObjektNPC (`v2.1.0` ✅):**
  - Direkt an **`Start`**, jedem einzelnen Wegpunkt (**`P1`, `P2`, `P3`, …**) und **`Ziel`** lassen sich beliebig viele Dialogzeilen in einem übersichtlichen Feld definieren (Auswahl per Dropdown oder Direktklick auf den Punkt in der 1024×768-Vorschau, inkl. `💬`-Anzeige auf der Bühne).
  - Pro Zeile einstellbar: **Blickrichtung** (`Vorne / Hinten / Links / Rechts`, pro Zeile frei wechselbar), **Dialogtext**, **Sprechzeit (Sek.)**, **Sprachausgabe-Datei (MP3/OGG/WAV)** und **Anhalten / Am Punkt schweben** (`pause_movement`: an = Figur bleibt stehen bzw. ObjektNPC schwebt & animiert weiter wie ein Sandwirbelwind; aus = spricht während des Fliegens/Laufens weiter wie ein fliegender Zauberstab!).
  - Nach dem Dialog schlägt eine gehende Figur automatisch wieder ihre normale Laufrichtung ein; der nächste Unterschritt/Hauptschritt startet erst, wenn **alle** Aktionen & Wegpunkt-Dialoge abgeschlossen sind (und „Weiter“ schaltet aktive Zeilen sauber weiter).
- **Unabhängige Unterschritte mit Endpositions-Vererbung (`v2.1.0` ✅):**
  - Jeder neue Unterschritt (`1.2`, `2.2`, `2.3`, `2.4`, …) erbt automatisch die Endpositionen & Blickrichtungen des vorherigen Unterschritts.
  - Verschieben, Hinzufügen oder Entfernen einer Figur/eines NPCs in Unterschritt `1.2` wirkt sich **ausschließlich ab `1.2`** aus – Unterschritt `1.1` bleibt 100 % unverändert!
  - Optionale **Start-Verzögerung (Sek.)** pro Figur & ObjektNPC sowie **`In weiteren Unterschritten weiterlaufen`** (`persist_across_substeps`, z. B. Schneeflocken ab `2.3` laufen nahtlos in `2.4` weiter – auch beim direkten Einzel-Abschnitt-Test!).
- **Realistisches Hinein- & Herauslaufen über alle 4 Bildschirmränder (`v2.1.0` ✅):**
  - Startpunkte lassen sich per Schnell-Auswahl oder Maus/Koordinaten außerhalb des 1024×768-Bildes setzen (`Links / Rechts / Oben / Unten`), sodass NPCs, Hauptfiguren und ObjektNPCs natürlich ins Bild hineinlaufen/-fliegen.
  - Vier neue Ziel-Optionen unter **„Am Ziel:“**: `Aus dem Bildschirmrand laufen (Links / Rechts / Unten / Oben)` – Figuren & ObjektNPCs laufen sauber über den Rand hinaus, werden an der exakten 1024×768-Kante maskiert und erst ausgeblendet, wenn sie vollständig verschwunden sind.
- **Einheitlich in Prolog, Epilog & Zwischensequenzen verfügbar (`v2.1.0` ✅).**

---

## 2. Was wurde getestet?
- **Neues v2.1.0-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_0.gd`):** **54 von 54 Prüfungen bestanden**.
- **v2.0.9-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_9.gd`):** **27 von 27 Prüfungen bestanden**.
- **v2.0.8-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_8.gd`):** **32 von 32 Prüfungen bestanden**.
- **v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** **116 von 116 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Gesamt:** **1.010 von 1.010 Prüfungen bestanden**, **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.1.0`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
