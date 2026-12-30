# Projektstatus – Point&Click Adventure Schmiede v2.0.8

Letzte Aktualisierung: 2026-12-30  
Aktuelle Ausbaustufe: **v2.0.8 – Eigenes Werkzeug „ObjektNPC (Tiere, Wetter & Effekte)“, direktes Maus-Ziehen + Pfeiltasten + gekrümmte Wegpunkt-Profile für ObjektNPCs & Figuren in Prolog/Epilog/Zwischensequenzen, Zielverhalten „Am Ziel ausblenden“ für ObjektNPCs & alle Figuren sowie Sicherheitsabfrage („Sind Sie sicher?“) beim Entfernen – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist neu in `v2.0.8`? ✅
- **Versionierung (`v2.0.8` ✅):**
  - Automatisch über `scripts/bump_version.py` hochgezählt (`app/version.json`: `major=2, minor=0, patch=8`). Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.0.8`**.
- **Neuer Eintrag unter `Werkzeuge` → `ObjektNPC (Tiere, Wetter & Effekte)` (`v2.0.8` ✅):**
  - Eigenes Editor-Fenster (wie bei `Figuren & Animationen`) zum Anlegen, Animieren (BMP, PNG & GIF-Frame-Import mit Live-Vorschau), Kategorisieren (Tiere, Wetter wie Wolken/Blitze/Schneeflocken, Effekte wie Meteore mit/ohne Schweif) und Speichern projektweiter ObjektNPC-Vorlagen in `<projekt>/characters/object_npcs.json`.
  - Jede angelegte ObjektNPC-Vorlage lässt sich in Prolog, Epilog und Zwischensequenzen direkt per Auswahlfeld + `+ Einfügen` platzieren.
- **Direktes Maus-Ziehen, Pfeiltasten & Kurven-Wegpunkt-Profile in Prolog, Epilog & Zwischensequenzen (`v2.0.8` ✅):**
  - ObjektNPC-Startpunkt, Zielpunkt und Zwischen-Wegpunkte lassen sich direkt auf der 1024×768-Kulisse mit der Maus ziehen – die gestrichelte Bewegungslinie wird immer live angezeigt (auch wenn ein Unterschritt wie `1.1` markiert ist).
  - Nach Klick auf die Vorschau funktionieren zusätzlich die Pfeiltasten (`←/→/↑/↓`, mit `Shift` in 10-Pixel-Schritten) sowie die Zahleneingabe-Pfeile.
  - Per Doppelklick (oder `Shift+Klick`) direkt auf die Flug-/Lauflinie – oder über `+ Wegpunkt` – lassen sich beliebig viele Zwischen-Wegpunkte einfügen und frei verziehen (Rechtsklick löscht einen Zwischenpunkt).
  - 8 eingebaute Wegpunkt-Profile (`Gerade`, `Bogen nach oben`, `Bogen nach unten`, `Steile Senkung`, `Viertelkreis`, `Schlangenlinie`, `Zickzack`, `Freier Wegpunkt-Pfad`) **plus** eigene speicherbare Wegpunkt-Profile (`💾 Profil` → `user://global_path_profiles.json`), die sich auf beliebige andere ObjektNPCs anwenden lassen.
- **Erweitertes Zielverhalten (`Am Ziel ausblenden`) für ObjektNPCs UND für NPCs / Hauptcharakter / Spielcharaktere (`v2.0.8` ✅):**
  - ObjektNPCs unterstützen jetzt: `Am Ziel ausblenden`, `Danach ausblenden`, `Am Ziel sanft ausblenden`, `Am Ziel stehen bleiben` und `Endlosschleife (am Start neu beginnen)`.
  - Auch für Hauptcharakter, Spielcharaktere und NPCs in Prolog, Epilog und Zwischensequenzen gibt es jetzt `Am Ziel:` (`Am Ziel stehen bleiben`, `Am Ziel ausblenden`, `Danach sanft ausblenden`) sowie gekrümmte `Weg-Profile` und ziehbare Zwischen-Wegpunkte.
- **Sicherheitsabfrage („Sind Sie sicher?“) beim Entfernen (`v2.0.8` ✅):**
  - Das Entfernen jedes ObjektNPCs, NPCs, Hauptcharakters oder Spielcharakters in Prolog, Epilog und Zwischensequenzen (sowie im ObjektNPC-Werkzeug) zeigt ab sofort immer zuerst eine Bestätigungsabfrage (`Sind Sie sicher…?`).
- **Alle vorherigen `v2.0.1`–`v2.0.7`-Funktionen vollständig erhalten ✅.**

---

## 2. Was wurde getestet?
- **Neues v2.0.8-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_8.gd`):** **32 von 32 Prüfungen bestanden** (Versionsnummer, Werkzeuge→ObjektNPC, Bibliothek-Speicherung, alle 6 Kurven-Profile + eigenes speicherbares Profil, Maus-Ziehen Start/Ziel/Wegpunkt, Pfeiltasten-Feinjustierung, „Sind Sie sicher?“-Abfragen, Kurvenflug + `Am Ziel ausblenden` + `Am Ziel sanft ausblenden` + `Endlosschleife` sowie Spielfigur-/NPC-`Am Ziel ausblenden`).
- **v2.0.6+-Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden**.
- **Vollständiger Headless-Durchspiel-Test „Horror im Alten Geisterhaus“ (`godot --headless --path app -s res://tests/test_geisterhaus_playthrough.gd`):** **116 von 116 Prüfungen bestanden**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.8`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.
