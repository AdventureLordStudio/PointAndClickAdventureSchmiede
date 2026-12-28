# Projektstatus – Point&Click Adventure Schmiede v2.0.5

Letzte Aktualisierung: 2026-12-28  
Aktuelle Ausbaustufe: **v2.0.5 – Automatische Versionsnummer (`res://version.json`), einheitlicher 1024×768-Baukasten für Prolog, Epilog & Zwischensequenzen (Haupt-/Unterschritte, `Black.bmp`-Blende, freie Textpositionen, Walkmap-freie Figuren, 3 unabhängige Hintergrund-Audiospuren + Sprachausgabe & „Ab gewähltem Schritt testen“) – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (Stand `v2.0.5` ✅)
- **A. Automatische Versionsnummer in der Titelleiste (`v2.0.5` ✅):**
  - Zentraler Fenstertitel **`Point&Click Adventure Schmiede v2.0.5`**, automatisch aus [`app/version.json`](app/version.json) (`major=2, minor=0, patch=5`) über `AppConstants.get_app_title()` gelesen.
  - Verbindliche Projektregel in [`AGENTS.md`](AGENTS.md) plus Hilfsskript [`scripts/bump_version.py`](scripts/bump_version.py), das `patch` bei jedem weiteren Build um `+1` erhöht (`v2.0.6`, `v2.0.7` …) und `version.json`, `project.godot`, `app_constants.gd` sowie den Windows-Release-Workflow synchron hält.
- **B. Gemeinsamer 1024×768-Baukasten für Prolog, Epilog & Zwischensequenzen (`v2.0.5` ✅):**
  - **Hauptschritte & Unterschritte:** Hauptschritt = `1024×768`-Szenenbild (BMP/PNG) inkl. **`+ Hauptschritt`**, hoch, runter, löschen sowie Checkbox **„Vor nächstem Szenenbild mit Black.bmp ausblenden“** (nutzt `Black.bmp` aus dem Projekt oder automatisch eine schwarze 1024×768-Fläche). Unterschritte = beliebig viele Ereignisse auf demselben Szenenbild (`+ Unterschritt`, hoch, runter, löschen).
  - **Freie Textplatzierung auf 1024×768:** Jeder Unterschritt kann per Maus direkt im `1024×768`-Vorschaufenster (`StoryStagePreview`) frei positioniert werden – unabhängig von allen anderen Texten, inkl. eigener Schriftart, Schriftgröße, Textfarbe, Umrandungsfarbe, Umrandungsstärke und optionalem Hintergrundbalken.
  - **Charaktere & NPCs ohne Walkmap:** Figuren einfach per Klick (`X/Y`) + Start-Blickrichtung in die Szene setzen (keine Walkmap erforderlich). Pro Unterschritt wählbar: **„Stehen & blicken“** (4 Richtungen + optionaler Text) oder **„Gehen bis Zielpunkt“** (Ziel `X/Y` per Klick + Gehgeschwindigkeit + optionaler gesprochener Text während des Gehens).
  - **3 unabhängige Hintergrund-Audiospuren + Sprachausgabe (MP3/OGG/WAV):** `StoryAudioMixer` mit 3 parallelen Spuren + Lautstärkeregler (`volume_db`, Standard: **Musik 65 %**, **Umgebung 45 %**, **Tier/Natur 45 %**) und den 3 simplen Zuständen (*Unverändert weiterlaufen lassen*, *Neue Datei starten (Endlosschleife / 1x)*, *Spur stoppen*) sowie **Sprachausgabe (100 % Vordergrund)** pro Unterschritt – identisch im Testmodus und im `AdventurePlayer.exe`.
  - **Testen ab gewähltem Schritt:** Bestehender Button **„▶ Prolog testen“** (sowie Epilog/Zwischensequenz) oben bleibt unverändert; direkt unterhalb von *Schritte-Reihenfolge* sitzt in allen drei Editoren der neue Button **„▶ Ab gewähltem Schritt testen“**, der automatisch die Figuren-Positionen und alle bis dahin aktiven Audio-Spuren (Musik, Umgebung, Tier/Natur) aus den vorherigen Schritten übernimmt.
- **Alle vorherigen v2.0.1–v2.0.4-Funktionen vollständig erhalten ✅:**
  - Kompakte 3-Spalten-Hauptansicht, FullHD/2K/4K-Lesbarkeit, Undo/Redo, Batch-Import, 4 Raum-Zustände (`A–D`), Walkmap + Kreis-Sperr-Insel, `Objekt-Feld` & `Gegenstand-Feld` (3–10 Ebenen), Kapitel-Sperre (`🔒`/`🔓`), Figuren-Schutz + Figuren-Bibliothek + 6 Untätigkeiten, 99 Speicherplätze + Vorschaubilder, NPC-Bewegungspolygon, Raum-Dropdown, Grafik-Editor, Inventar-Schablonen, Rätsel-Profile und eigenständiger `AdventurePlayer.exe`.

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **687 von 687 Prüfungen bestanden (0 Fehler, 0 Skriptfehler, 0 Speicherlecks):**
  - `[1]–[43]`: Alle bisherigen Stufen- und v2.0.1–v2.0.4-Prüfungen bestanden.
  - `[44]` (**`v2.0.5`**): Dynamischer Fenstertitel aus `res://version.json` (`v2.0.5` + Test auf `+1` → `v2.0.6`), `AGENTS.md` & `scripts/bump_version.py`, Haupt- & Unterschritte, `Black.bmp`-Erkennung + Fallback + weiche Aus-/Einblendung, unabhängige freie 1024×768-Textpositionen, Walkmap-freies Stehen/Blicken & Gehen bis Zielpunkt, `StoryAudioMixer` mit 3 unabhängigen Spuren (`65 % / 45 % / 45 %`) + Sprachausgabe (`100 %`), einheitlicher Editor für Prolog/Epilog/Zwischensequenzen, Erhalt von „Prolog testen“ oben sowie „Ab gewähltem Schritt testen“ inkl. Übernahme aller Figuren- und Audio-Zustände.

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.5`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 4. Nächster Schritt
GitHub Release **`v2.0.5`** veröffentlichen und die automatischen Windows-64-Bit-Builds (`PointAndClickAdventureSchmiede.exe`, reiner `AdventurePlayer.exe` & `PointAndClickAdventureSchmiede_v2.0.5_Windows64.zip`) verifizieren.
