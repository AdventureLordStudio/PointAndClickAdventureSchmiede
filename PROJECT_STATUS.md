# Projektstatus – Point&Click Adventure Schmiede v2.1.3

Letzte Aktualisierung: 2027-01-01  
Aktuelle Ausbaustufe: **v2.1.3 – Gemeinsame manuelle Fenster-Profile (`*X3`: Standard v2.1.1 + Profil 1–3, Rückbau Teils-Vollbild & Zwangs-Vollbild-Test), bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder pro Unterschritt (mit eigener Position, Schrift+Hover-Live, Größe, Farben, Hintergrund & Timing), dauerhafte Wetter-/Animations-ObjektNPCs mit Gruppensteuerung (Weiter / Ausblenden / Neu starten) & Boden-Ebene (Figuren laufen drüber) sowie Bugfix der Live-Blickrichtung im Sequenz-Editor – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu in `v2.1.3`? ✅
- **Versionierung (`v2.1.3` ✅):**
  - `app/version.json` (`major=2, minor=1, patch=3`), `project.godot`, `export_presets.cfg` & `AppConstants` aktualisiert. Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.1.3`**.
- **Fenster-Rückbau + Gemeinsame manuelle Fenster-Profile (`*X3`, `v2.1.3` ✅):**
  - Der fehlerhafte Teils-Vollbildmodus aus `v2.1.2` und der erzwungene Vollbildmodus beim Testen wurden komplett entfernt (zurück auf das saubere `v2.1.1`-Standardfenster ohne Abschneiden und ohne Doppel-Skalierung).
  - Neu in der Kopfzeile des Prolog-, Epilog- & Zwischensequenzen-Editors: Auswahl **`Standard (v2.1.1)`**, **`Profil 1`**, **`Profil 2`**, **`Profil 3`** + Button **`📌 Pos. fixieren`** – gemeinsam gültig für alle drei Editoren, dauerhaft gespeichert unter `config/story_window_profiles.json` mit sicherer Bildschirm-Einpassung.
- **Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder pro Unterschritt (`v2.1.3` ✅):**
  - Unabhängig von sichtbaren Figuren/NPCs lassen sich pro Unterschritt bis zu **5 eigene Textfelder** anlegen (ideal für Situations-/Geräusch-Texte wie `* * DOING * *`, gleichzeitige Geräusche wie `*Dong..Dong*` an mehreren Stellen oder Antworten aus dem Off).
  - Jedes Feld besitzt eigene Position (frei mit Maus & Pfeiltasten auf 1024×768 ziehbar), Schriftart (inkl. Live-Hover-Vorschau im Textfeld & direkt auf der Kulisse), Schriftgröße, Textfarbe, Umrandungsfarbe & -stärke, optionale Hintergrundfarbe + Deckkraft sowie Start-Verzögerung & Anzeigedauer.
- **Dauerhafte Wetter-/Animations-ObjektNPCs, Gruppensteuerung & Boden-Ebene (`v2.1.3` ✅):**
  - Jeder ObjektNPC unterstützt jetzt einen optionalen **Gruppennamen** (z. B. `Schneeflocken`) sowie die **Ebene** **`Hinter Figuren (Boden / Schnee – Figuren laufen drüber)`** vs. **`Vor Figuren (Luft / Wolken / Vordergrund)`**.
  - Im neuen Bereich **`⚙ Steuerung laufender ObjektNPCs in diesem Unterschritt`** lassen sich bestehende ObjektNPCs oder ganze Gruppen per Dropdown (sofort oder zeitverzögert) **weiterlaufen/liegen lassen**, **ausblenden/entfernen** oder **neu starten** (fallen erneut von oben mit erhaltener Wellen-Verzögerung und bleiben wieder am Boden liegen, während Figuren sichtbar darüberlaufen!).
- **Bugfix Live-Blickrichtung im Prolog-/Epilog-/Zwischensequenzen-Editor (`v2.1.3` ✅):**
  - Beim Anklicken einer Punkt-Dialogzeile oder Ändern des **`Blick:`**-Dropdowns (`Vorne / Hinten / Links / Rechts`) dreht sich die Figur bzw. der NPC jetzt **sofort live** in der 1024×768-Vorschau (passendes Richtungs-Sprite & Richtungspfeil).

---

## 2. Was wurde getestet?
- **Neues v2.1.3-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_3.gd`):** **36 von 36 Prüfungen bestanden**.
- **v2.1.2-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_2.gd`):** **27 von 27 Prüfungen bestanden**.
- **v2.1.1-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_1.gd`):** **48 von 48 Prüfungen bestanden**.
- **v2.1.0-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_1_0.gd`):** **54 von 54 Prüfungen bestanden**.
- **v2.0.9-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_9.gd`):** **27 von 27 Prüfungen bestanden**.
- **v2.0.8-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_8.gd`):** **32 von 32 Prüfungen bestanden**.
- **v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** **116 von 116 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Gesamt:** **1.121 von 1.121 Prüfungen bestanden**, **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.1.3`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
