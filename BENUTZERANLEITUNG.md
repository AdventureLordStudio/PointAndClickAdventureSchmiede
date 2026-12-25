# Benutzeranleitung – Point&Click Adventure Schmiede 1.0

Willkommen bei der **Point&Click Adventure Schmiede 1.0**!  
Dieses Programm ist dafür gemacht, klassische 2D-Point-and-Click-Adventures ganz einfach mit der Maus zu bauen – **komplett ohne Programmierkenntnisse**.

---

## Aktueller Stand: Version 1.0 + Updates 1.1 & 1.2 (alle 14 Arbeitsbereiche aktiv ✅)

Alle 14 Arbeitsbereiche der **Point&Click Adventure Schmiede 1.0 (inkl. Updates 1.1 & 1.2)** sind fertig und vollständig auf Deutsch bedienbar:
- **Stufe 1 – Projektverwaltung:** Projekte anlegen, öffnen, speichern (`Strg+S`), Auflösung (`1024×768` bis `4K`), 4:3-Schutz, Testmodus-Auto-Speichern und optionale Sprachausgabe einstellen. Alle Projekt-Unterordner (`assets/backgrounds`, `objects`, `characters`, `cursors`, `audio/sfx`, `music`, `voice` usw.) werden pro Projekt **automatisch angelegt** – eine komplizierte Windows-Installation ist nicht nötig!
- **Stufe 2 – Grafik- & Zeicheneditor:** Zeichnen (Cartoon-Pinsel & Pixel-Stift) mit 5 Ebenen, Deckkraft/Transparenz, Undo/Redo sowie BMP- (`1024×768`), PNG- und `.cur`-Import (`Schaue.cur`).
- **Stufe 2, 3 & Update 1.1 – Szenen- & Raumeditor:** Feste Einzelbild-Räume mit eigener logischer Raumgröße, **Hintergrund-Varianten** (z. B. `Raum 4.bmp → 4b.bmp → 4c.bmp` mit Verzögerung oder `Raum 5.bmp / 5b.bmp`), **unsichtbaren Kulissen-Hotspots mit Schwebetext (Tooltip)** pro Variante, frei platzierten animierten Objekten (`state_images`) mit wählbarer Zustands-Persistenz, Tiefenlinie Y, Laufbereichen, Hindernissen und Live-A*-Wegfindung.
- **Stufe 3 – Figuren- & Animationseditor:** Spielfiguren & getrennte NPCs mit Einzelbild-Animationen für alle 4 Richtungen, Textfarben und Stimmenprofilen.
- **Stufe 4 – Gegenstände & Inventar:** Verbrauchbare vs. wiederverwendbare Gegenstände, NPC-Übergabe, Verlieren & Wiederfinden, Dunkelheit & aufladbare Lichtquellen sowie Kombinationsrezepte.
- **Stufe 5 – Dialogeditor & Ereignis-/Bedingungseditor:** Grafische Dialoge (Farben, Blickrichtungen, Sprechblase/Label, Wiederholung) & Wenn-Dann-Regeln (UND/ODER) inkl. verzögerter Hintergrund-/Objekt-Bildfolgen und harter zentraler Aktionssperre.
- **Stufe 6 – Rätselleditor:** Reihenfolge-Rätsel (inkl. 2-Säulen-Vorlage & automatischer Konfliktwarnung ohne Eigenänderung) und Sockel-/Kristallrätsel (inkl. 7-Kristalle-Vorlage, Fixierung & Raum-Isolation).
- **Stufe 7 – Zwischensequenzeditor:** Einfache Schritt-Zeitleiste (20 Handlungsschritte, 7 Auslöser, Schlüsselverlust-Vorlage) mit harter Spielerkontroll-Sperre.
- **Stufe 8 – Kapitelverwaltung, Testmodus & 12 Spielstände:** Mehrere Kapitel (je Prolog → Adventure → Epilog → nächstes Kapitel), Direktstart in jedes Kapitel/jeden Raum, **Schnellspeichern an jeder Stelle & Auto-Save pro Szene** sowie 12 getrennte Spieler-Speicherplätze.
- **Update 1.1 – Spiel-Design & Inventar-Schablonen:** Beliebig viele eigene **Inventar- & Aktionsleisten-Schablonen** (inkl. *„Klassisch Warm (Retro-Stil)“*, 6–16 sichtbare Fächer + `◀ / ▶`-Pfeile, Farben, Rahmenbreiten, eigene Button-Texte, Tooltip-Farben) und eigene **`.cur`-Mauszeiger** pro Aktion (`Schaue.cur` usw.).
- **Update 1.3 – Spielbares Escape-Beispiel („Flucht aus der finsteren Höhle“):** Komplett rechtefreies 3-Raum-Beispiel-Adventure direkt über *Zusätzliche Optionen* im Projekt-Assistenten (mit generierten Grafiken, Spielfigur Lukas, flackerndem Feuerzeug, Wandfackel, speziellem Höhlenöl, brennender Fackel, Felshebel & Ausgangstor).
- **Stufe 9 & Updates 1.1 / 1.2 – Audio, Ein-Datei-Archiv (`game_data.pncpack`), RAM-Vorladen & Windows-Export:**
  - **Audio & Stimmen:** WAV/OGG/MP3-Import, **Titelmusik vor dem Prolog**, **Prolog-Musik während des Prologs**, **3 getrennte Lautstärkeregler (Musik, Dialoge/Sprache, Geräusche)** im Editor & direkt im fertigen Spiel, 1-Klick-Basis-Geräuschpaket, automatische Audio-Text-Synchronisierung sowie erweiterbare Stimmenprofile ohne Neukompilieren.
  - **Einstellungen & Export:** Zielauflösung (`1024×768` bis `4K`), Vollbild/Fenster (`F11` / `Alt+Enter`), 4:3-Schutz und **Export als eigenständiges Windows-10/11-Spiel** (`<Spielname>.exe` + **eine einzige gepackte Datei `game_data.pncpack`**), komplett ohne Adventure Schmiede spielbar! Figuren-Gehanimationen, Gegenstände & Mauszeiger werden beim Spielstart einmalig in den Arbeitsspeicher (RAM) vorgeladen.

---

## So startest du die Adventure Schmiede auf deinem Windows-PC (Portabel – ohne Installer!)

1. **Mit dem fertigen Windows-Paket (`PointAndClickAdventureSchmiede_v1.3_Windows64.zip`):**
   - Entpacke die ZIP-Datei in einen beliebigen Ordner (z. B. `C:\AdventureSchmiede\`).
   - Starte **`PointAndClickAdventureSchmiede.exe`** per Doppelklick – kein Godot und keine Installation nötig!
   - Der Unterordner `templates/windows/AdventurePlayer.exe` liegt bereits daneben, sodass dein Export sofort fertige, eigenständige `.exe`-Spiele erzeugt.
2. **Oder direkt im kostenlosen Godot 4.8 (Quellcode jederzeit anpassbar):**
   - Lade **Godot 4.8 (Standard-Version für Windows 64-Bit)** von `https://godotengine.org` herunter (entpacken genügt).
   - Starte Godot → **„Importieren“** → wähle `PointAndClickAdventureSchmiede/app/project.godot`.
   - Klicke auf **Play (F5)** zum Starten oder unter **Projekt → Exportieren → Windows Desktop (64-Bit)**, um die `.exe` jederzeit selbst neu zu erzeugen (`export_presets.cfg` liegt bereits im Projekt!).

---

## Eigenständiges Adventure exportieren (ohne Maker spielbar)

1. Öffne in der Adventure Schmiede links **„Einstellungen & Export“**.
2. Wähle Auflösung (z. B. `1920 × 1080` oder `3840 × 2160`), Vollbild/Fenster und den 4:3-Schutz.
3. Lasse **„Alle Spieldaten in eine einzige Archivdatei (`game_data.pncpack`) packen“** aktiviert (Standard).
4. Wähle einen Zielordner und klicke auf **„🚀 Als eigenständiges Spiel exportieren“**.
5. Im Zielordner findest du das fertige Spiel: **`<Spielname>.exe`** + **`game_data.pncpack`** + `LIESMICH_SPIELEN.txt`. Test-Snapshots und `.bak`-Sicherungen werden automatisch ausgeschlossen. Im Maker selbst bleiben deine Originalbilder jederzeit offen bearbeitbar!

---

## Geplanter Ausblick: Point&Click Adventure Schmiede 2.0

- Große eingebaute, jederzeit erweiterbare Geräusch- & Musikbibliothek (Schritte, Wetter, Tiere, Rascheln, Türen, Prolog-/Titelmusik)
- Integrierter / angebundener Sprach-Dialog-Generator auf Basis der bereits vorbereiteten JSON-Stimmenprofile
- Optionale Side-Scroll-Räume zusätzlich zu festen Einzelbild-Räumen
