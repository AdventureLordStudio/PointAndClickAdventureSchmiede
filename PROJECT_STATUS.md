# Projektstatus – Point&Click Adventure Schmiede v2.0.6

Letzte Aktualisierung: 2026-12-29  
Aktuelle Ausbaustufe: **v2.0.6 – Startraum-Bugfix („Ohne Prolog testen“), ereignisgesteuerte Kulissen-Zustände A–H mit Kopier-/Verknüpfungs-Buttons, globale Ausgangs-Vorlagen (`user://global_exit_templates.json`), neuer Typ „ObjektNPC“ (Kulisse, Prolog, Epilog, Zwischensequenz), NPC-Gestaltswechsel & allgemeine Weg-Blockade mit Flag-Auslöser sowie Einzel-Abschnitt-Test – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (Stand `v2.0.6` ✅)
- **Versionierung (`v2.0.6` ✅):**
  - Automatisch über `scripts/bump_version.py` hochgezählt (`app/version.json`: `major=2, minor=0, patch=6`). Fenstertitel ergibt exakt **`Point&Click Adventure Schmiede v2.0.6`**.
- **1. Bugfix: Startraum bei „Ohne Prolog testen“ (`v2.0.6` ✅):**
  - „Ohne Prolog testen“ startet jetzt IMMER im Startraum der Hauptfigur (inkl. dessen Startpunkt) – unabhängig davon, welcher Raum gerade im Editor angezeigt wird. Im Figuren-Editor lässt sich der Startraum der Hauptfigur direkt auswählen (und bleibt synchron mit „Diesen Raum als Startraum festlegen“).
- **2. Kulissen-Zustände A bis H (ereignisgesteuert wie VB6-Variablen) (`v2.0.6` ✅):**
  - Alle 8 Zustände `A, B, C, D, E, F, G, H` mit Flag-Bedingung (`Flag`, `Wert`, `Priorität`; Standard-Prüfreihenfolge `H → B`, sonst `A`).
  - Player lädt beim Betreten/Neuladen AUSSCHLIESSLICH die Elemente des aktiven Zustands. Jedes Ausgangs-, Objekt-, Gegenstands-Feld, jeder NPC und jeder ObjektNPC speichert Position/Größe pro Zustand und bietet die Checkboxen **`Aktiv in Zustand: [A] [B] [C] [D] [E] [F] [G] [H]`** (Standard: nur im aktuellen Zustand angehakt).
  - Übernahme-Buttons in Zuständen `B–H` (Quelle `A–H` wählbar, Kopie oder verknüpft): **„Laufbereich aus Zustand X übernehmen“** & **„Sperr-Inseln aus Zustand X übernehmen“**.
- **3. Globale, erweiterbare Ausgangs-Vorlagen (`v2.0.6` ✅):**
  - Button **`+ Eigene Ausgangs-Vorlage`** (Name, Standard-Hover-Cursor, Standard-Text) speichert projektübergreifend in `user://global_exit_templates.json` (`GlobalExitTemplates`).
- **4. Neuer Typ „ObjektNPC“ (`v2.0.6` ✅):**
  - Kinderleichter Typ für Tiere & bewegliche Objekte (fliegende Krähen, flatternde Vögel, weglaufende Hasen) – nutzbar in normalen Kulissen (inkl. `[A..H]`) sowie in Haupt- & Unterschritten von Prolog, Epilog und Zwischensequenzen.
  - Unterstützt 1+ Bilder (BMP/PNG + automatisches Zerlegen animierter GIFs in transparente PNG-Frames), Bildwechsel-Tempo, **„Auf der Stelle animieren“** ODER **„Von Startpunkt zu Zielpunkt bewegen/fliegen/weglaufen“** (frei im Raum & in der Luft ohne Walkmap), Folgezustand (`Danach ausblenden` / `Am Ziel stehen bleiben`) sowie Raum-Auslöser (`Sofort beim Betreten`, `Wenn Spieler zu nahe kommt`, `Bei Klick/Aktion`, `Wenn bestimmter Gegenstand benutzt wird`) inkl. optionalem Flag.
- **5. NPC-Gestaltswechsel & allgemeine Weg-Blockade (`v2.0.6` ✅):**
  - Normale NPCs unterstützen mehrere Bild-Gestalten (z. B. `normal` und `duester`), umschaltbar über Flags.
  - Jeder beliebige NPC, jedes Objekt-Feld und jedes Ausgangs-Feld kann einen Weg/Ausgang blockieren (inkl. optionaler Flag-Regeln und Freigabe-Flag). Bei „Gehe“ spricht die Hauptfigur den (auch mehrzeiligen) Weigerungstext, setzt das optionale Flag (z. B. `exit_door_tried = true`) und läuft automatisch zum Startpunkt der Kulisse zurück.
- **6. Einzel-Abschnitt testen in Prolog, Epilog & Zwischensequenzen (`v2.0.6` ✅):**
  - Zwei klar benannte Test-Buttons in allen drei Editoren:
    1. **„▶ Ganzen Prolog testen“** / **„▶ Ganzen Epilog testen“** / **„▶ Ganze Zwischensequenz testen“**
    2. **„▶ Nur gewählten Abschnitt testen“** (spielt ausschließlich den aktuell markierten Haupt- oder Unterschritt ab und kehrt sofort sauber in den Editor zurück).
- **Alle vorherigen v2.0.1–v2.0.5-Funktionen vollständig erhalten ✅.**

---

## 2. Was wurde getestet?
- **Eigenständiges v2.0.6 Headless-Testscript (`godot --headless --path app -s res://tests/test_v2_0_6.gd`):** **47 von 47 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)**.
- **Komplette Regressions-Suite (`godot --headless --path app --script res://tests/run_tests.gd`):** **734 von 734 Prüfungen bestanden (0 Fehler, 0 Skriptfehler)** über alle Stufen `[1]–[45]`.
- **Copyright-Check:** 100 % sauber (`COPYRIGHT_CLEAN`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.6`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 4. Nächster Schritt
GitHub Release **`v2.0.6`** veröffentlichen und die automatischen Windows-64-Bit-Builds (`PointAndClickAdventureSchmiede.exe`, reiner `AdventurePlayer.exe` & `PointAndClickAdventureSchmiede_v2.0.6_Windows64.zip`) verifizieren.
