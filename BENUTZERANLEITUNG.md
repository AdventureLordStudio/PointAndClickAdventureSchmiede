# Benutzeranleitung – Point&Click Adventure Schmiede 1.0 Release V1.5

Willkommen bei der **Point&Click Adventure Schmiede 1.0 Release V1.5**!  
Dieses Programm ist dafür gemacht, klassische 2D-Point-and-Click-Adventures ganz einfach mit der Maus zu bauen – **komplett ohne Programmierkenntnisse**.

---

## Aktueller Stand: Version 1.0 Release V1.5 (alle 14 Arbeitsbereiche aktiv ✅)

Alle 14 Arbeitsbereiche der **Point&Click Adventure Schmiede 1.0 Release V1.5** sind fertig und vollständig auf Deutsch bedienbar:
- **Neu in Release V1.5 – Klassisches Spielgefühl & Komfort-Verbesserungen:**
  - **Unsichtbare Aktionsflächen:** Hotspots sind im Testmodus und im `AdventurePlayer.exe` komplett unsichtbar – beim Überfahren erscheint nur der klassische **Schwebetext (Tooltip)** über der Maus! (Im Testmodus optional über *„Hotspots anzeigen (Debug)“* kurz einblendbar.)
  - **Echtes Hinlaufen & „Gehen“:** Bei *Gehen* auf einen Durchgang oder Tunnel (und ebenso bei *Benützen*, *Öffnen*, *Nehmen* usw.) läuft die Figur zuerst an die Stelle hin und startet erst bei Ankunft den Raumwechsel oder Dialog.
  - **Live-Inventar im Testmodus:** Deine unter *Spiel-Design & Schriften* gewählte Inventar-Schablone wird im Testmodus sofort 1:1 angezeigt.
  - **Optionale „Öffnen“ & „Schließen“-Schaltflächen:** Unter *Spiel-Design & Schriften* pro Schablone ein- oder ausschaltbar.
  - **Dialog-Position wählbar:** Unter *Spiel-Design & Schriften* frei wählbar zwischen **Unten oberhalb des Inventars (Standard)**, **Oben** und **Über der sprechenden Figur** – immer automatisch umbrochen und sicher innerhalb der Szene.
  - **Raumeditor – Sicherheitsabfrage, Einzel-Wegpunkte & Undo/Redo:** Vor dem Löschen von Räumen, Objekten oder Laufbereichen erscheint immer eine Bestätigung; einzelne Wegpunkte können per Maus verschoben, per **Rechtsklick** gelöscht und per **Doppelklick** auf eine Kante eingefügt werden; mit **Rückgängig (`Strg+Z`) / Wiederholen (`Strg+Y`)** lassen sich Raumänderungen jederzeit zurücknehmen.
  - **Kein Abschneiden mehr:** Alle linken/rechten Seitenleisten sind sauber dimensioniert und per Ziehbalken flexibel verstellbar.
- **Projektverwaltung, Portabler Modus & Auto-Backups:** Projekte anlegen, öffnen, speichern (`Strg+S`), Auflösung (`1024×768` bis `4K`), 4:3-Schutz, Testmodus-Auto-Speichern und optionale Sprachausgabe einstellen. Alle Projekt-Unterordner werden pro Projekt **automatisch angelegt** – keine Installation nötig!
  - **100 % portabel:** Neue Projekte liegen in `./Projekte/` neben der `.exe`, Einstellungen in `./config/`.
  - **Schnellstart:** Die letzten **3 geöffneten Projekte** erscheinen direkt auf dem Startbildschirm.
  - **Automatisches Speichern & rotierende Sicherungen:** Schützt vor Stromausfall oder PC-Absturz (`_backups/`).
  - **Editor-Schriftgröße & Schriftart:** Unabhängig von Windows frei einstellbar (`12–24 pt` + lizenzfreie Schriften) über **„⚙ Schrift & Optionen“**.
- **Grafik- & Zeicheneditor:** Zeichnen (Cartoon-Pinsel & Pixel-Stift) mit 5 Ebenen, Deckkraft/Transparenz, Undo/Redo sowie BMP- (`1024×768`), PNG- und `.cur`-Import (`Schaue.cur`).
- **Szenen- & Raumeditor:** Feste Einzelbild-Räume, **Hintergrund-Varianten** (`Raum 4.bmp → 4b.bmp → 4c.bmp` mit Verzögerung oder `Raum 5.bmp / 5b.bmp`), **unsichtbare Kulissen-Hotspots mit Tooltip**, frei platzierte animierte Objekte mit wählbarer Persistenz, Tiefenlinie Y, bearbeitbare Laufbereiche/Hindernisse & A*-Wegfindung.
- **Figuren, Gegenstände, Dialoge, Rätsel, Zwischensequenzen & Kapitel:** 4-Richtungen-Animationen, verbrauchbare/wiederverwendbare/verlierbare Items & Lichtquellen, grafische Dialoge & UND/ODER-Regeln + zentrale Aktionssperre, Reihenfolge- & 7-Kristalle-Rätsel, 20-Schritte-Zwischensequenzen, mehrere Kapitel (Prolog/Epilog), Testmodus (Schnellspeichern & Auto-Save) & 12 Spielstände.
- **Spiel-Design, 42 lizenzfreie Schriften & Inventar-Schablonen:** 42 eingebaute SIL OFL / Apache 2.0 Schriften (siehe `FONTS_LICENSES.txt`) + eigener `.ttf`/`.otf`-Import, beliebig viele Inventar-Schablonen (6–16 Fächer + `◀/▶`), eigene `.cur`-Mauszeiger.
- **Spielbares Escape-Beispiel („Flucht aus der finsteren Höhle“):** Komplett rechtefreies 3-Raum-Beispiel-Adventure direkt über *Zusätzliche Optionen* im Projekt-Assistenten.
- **Audio, Ein-Datei-Archiv (`game_data.pncpack`), reiner `AdventurePlayer.exe` & Desktop-Icon-Export:** WAV/OGG/MP3, Titelmusik vor Prolog, Prolog-Musik, 3 Lautstärkeregler, Audio-Text-Sync, erweiterbare Stimmenprofile, eigener Nur-Player-Build & direkter Desktop-Icon-Export.

---

## So startest du die Adventure Schmiede auf deinem Windows-PC (Portabel – ohne Installer!)

1. **Mit dem fertigen Windows-Paket (`PointAndClickAdventureSchmiede_v1.5_Windows64.zip`):**
   - Entpacke die ZIP-Datei in einen beliebigen Ordner (z. B. `C:\AdventureSchmiede\` oder auf einen USB-Stick).
   - Starte **`PointAndClickAdventureSchmiede.exe`** per Doppelklick – kein Godot und keine Installation nötig!
   - Der reine Player `templates/windows/AdventurePlayer.exe` liegt bereits daneben, sodass dein Export sofort fertige, eigenständige `.exe`-Spiele erzeugt.
2. **Oder direkt im kostenlosen Godot 4.8 (Quellcode jederzeit anpassbar):**
   - Lade **Godot 4.8 (Standard-Version für Windows 64-Bit)** von `https://godotengine.org` herunter (entpacken genügt).
   - Starte Godot → **„Importieren“** → wähle `PointAndClickAdventureSchmiede/app/project.godot`.
   - Klicke auf **Play (F5)** zum Starten oder unter **Projekt → Exportieren** (Vorlagen für Maker und reinen AdventurePlayer liegen bereits in `export_presets.cfg`!).

---

## Eigenständiges Adventure exportieren (inkl. Desktop-Icon)

1. Öffne in der Adventure Schmiede links **„Einstellungen & Export“**.
2. Wähle Auflösung (z. B. `1920 × 1080` oder `3840 × 2160`), Vollbild/Fenster und den 4:3-Schutz.
3. Wähle deinen gewünschten **Zielordner** (z. B. `C:\Spiele\MeinAdventure`) und optional dein eigenes **Spiel-Icon (`.ico`)**.
4. Lasse **„Desktop-Icon (Verknüpfung) für das fertige Windows-Spiel erstellen“** und **`game_data.pncpack`** aktiviert und klicke auf **„🚀 Als eigenständiges Spiel exportieren“**.
5. Im Zielordner findest du **`<Spielname>.exe`**, **`game_data.pncpack`**, **`Desktop_Icon_erstellen.bat`** und `LIESMICH_SPIELEN.txt` – und dein Desktop-Icon ist sofort einsatzbereit! Test-Snapshots, `_backups/` und `.bak`-Sicherungen werden automatisch ausgeschlossen.

---

## Geplanter Ausblick: Point&Click Adventure Schmiede 2.0

- Große eingebaute, jederzeit erweiterbare Geräusch- & Musikbibliothek (Schritte, Wetter, Tiere, Rascheln, Türen, Prolog-/Titelmusik)
- Integrierter / angebundener Sprach-Dialog-Generator auf Basis der bereits vorbereiteten JSON-Stimmenprofile
- Optionale Side-Scroll-Räume zusätzlich zu festen Einzelbild-Räumen
