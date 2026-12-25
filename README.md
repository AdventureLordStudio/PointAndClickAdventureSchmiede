# Point&Click Adventure Schmiede 1.0 (Update 1.4)

Ein einfacher, vollständig deutschsprachiger **2D-Point-and-Click-Adventure-Maker für Windows 10 / 11+ (64-Bit)** – entwickelt für klassische 2D-Adventures im Stil von LucasArts, **komplett ohne Programmierkenntnisse**.

---

## Schnellstart & Download (Windows 10 / 11 – 64-Bit)

Du brauchst **kein Godot** und **keine Installation** (**100 % portabel**):

1. Lade unter [**Releases → v1.4**](https://github.com/AdventureLordStudio/PointAndClickAdventureSchmiede/releases) die Datei **`PointAndClickAdventureSchmiede_v1.4_Windows64.zip`** herunter.
2. Entpacke den Ordner an einen beliebigen Ort auf deinem PC oder USB-Stick (z. B. `C:\AdventureSchmiede\`).
3. Starte **`PointAndClickAdventureSchmiede.exe`** per Doppelklick.
4. Der **reine Player** `templates/windows/AdventurePlayer.exe` liegt bereits daneben (öffnet niemals den Editor!) – beim Klick auf **Exportieren** entsteht direkt dein fertiges, eigenständiges Windows-Spiel (`<DeinSpielname>.exe` + `game_data.pncpack` + optionales **Desktop-Icon**), das jeder **ohne** die Adventure Schmiede spielen kann!
5. **Tipp zum Einstieg:** Über **„Beispiel-Adventure: Flucht aus der Höhle“** (oder unter *Zusätzliche Optionen* beim Anlegen eines Projekts) erzeugst du ein komplett rechtefreies, sofort spielbares **3-Raum-Escape-Adventure** (finstere Höhle, flackerndes Feuerzeug, Wandfackel, spezielles Höhlenöl & Ausgangstor)!

> **Systemvoraussetzung:** Windows 10 oder Windows 11+ (64-Bit). *(Windows 7 wird von Godot 4.8 nicht unterstützt.)*

---

## Highlights & Funktionen (Version 1.0 + Updates 1.1 – 1.4)

Alle **14 Arbeitsbereiche** sind vollständig auf Deutsch und per Maus bedienbar:

- **Neu in Update 1.4 – 42 lizenzfreie Schriften (SIL OFL 1.1 / Apache 2.0):** Fest eingebaut für **Editor**, **Player-Oberfläche**, **Titel** und **Dialoge** in allen Genres (*Editor/UI, Cartoon/Comic, Fantasy/Mittelalter, Horror/Grusel, Mystik/Piraten, Sci-Fi/Cyberpunk, Krimi/Western, Retro/Pixel* – siehe [FONTS_LICENSES.txt](FONTS_LICENSES.txt)) + 1-Klick-Import eigener `.ttf`/`.otf`-Schriften und portabler `./fonts/`-Ordner!
- **Neu in Update 1.4 – Editor-Einstellungen, Portabler Modus & Auto-Backups:** Frei einstellbare **Editor-Schriftgröße (`12–24 pt`) & Schriftart** unabhängig von Windows, automatisches Maximieren auf FullHD/2K/4K, **100 % portable Ordner** (`./Projekte/`, `./config/`, `./fonts/`), **letzte 3 Projekte direkt im Schnellstart**, zeitgesteuertes **Auto-Speichern** & **rotierende Sicherungen (`_backups/`)** gegen Stromausfall/Absturz!
- **Neu in Update 1.4 – Reiner `AdventurePlayer.exe` & Desktop-Icon-Export:** Eigener Nur-Player-Build (`standalone_player_only`), der niemals den Editor öffnet; Export in jeden Wunsch-Spieleordner mit eigenem `.ico`-Spiel-Icon, direkter **Windows-Desktop-Verknüpfung** und `Desktop_Icon_erstellen.bat`.
- **Projektverwaltung & Escape-Beispiel:** Projekte anlegen, öffnen, sichern; Auflösungen von `1024×768` über `HD`, `Full HD`, `2K` bis `4K` ohne Neukompilieren + 4:3-Schutz; integriertes spielbares 3-Raum-Escape-Beispiel (**„Flucht aus der finsteren Höhle“**) direkt unter *Zusätzliche Optionen*.
- **Grafik- & Zeicheneditor:** Cartoon-Pinsel & Pixel-Stift, 5 Ebenen, Transparenz/Deckkraft, Undo/Redo, Import von **BMP (`1024×768`)**, **PNG** (mit Transparenz) und **`.cur`-Mauszeigern**.
- **Szenen- & Raumeditor:** Feste Einzelbild-Kulissen, **mehrere Hintergrund-Varianten pro Raum** inkl. verzögerter Bildfolgen (z. B. `4.bmp → 4b.bmp → 4c.bmp`), **unsichtbare Kulissen-Hotspots mit Schwebetext (Tooltip)** pro Variante, frei platzierte animierte Objekte mit wählbarer Zustands-Persistenz, Tiefenlinie Y, Laufbereiche, Hindernisse & A*-Wegfindung.
- **Figuren & Animationen:** Spielfiguren & getrennte NPCs mit Einzelbild-Gehanimationen (4 Richtungen), eigenen Textfarben & Stimmenprofilen.
- **Inventar & Gegenstände:** Verbrauchbare & wiederverwendbare Items, NPC-Übergabe, Verlieren & Wiederfinden, Dunkelheit & aufladbare Lichtquellen, Kombinationsrezepte.
- **Dialoge & Wenn-Dann-Regeln:** Grafischer Dialogeditor (Farben, Blickrichtungen, Sprechblase/Label, Wiederholung), UND/ODER-Bedingungen und zentrale Aktionssperre.
- **Rätselsystem:** Reihenfolge-Rätsel (inkl. 2-Säulen-Vorlage & Regelkonflikt-Warnung) und Sockel-/Kristallrätsel (inkl. 7-Kristalle-Vorlage, Fixierung & strikter Raum-Isolation).
- **Zwischensequenzen:** Einfache Schritt-Zeitleiste (20 Schritte, 7 Auslöser) mit sicherer Spielerkontroll-Sperre.
- **Kapitel, Testmodus & 12 Spielstände:** Mehrere Kapitel (Prolog → Adventure → Epilog → nächstes Kapitel), Direktstart in jeden Raum, **Schnellspeichern an jeder Stelle & Auto-Save** im Testmodus sowie 12 getrennte Spieler-Speicherplätze.
- **Spiel-Design, Schriften & Inventar-Schablonen:** Beliebig viele eigene UI-Schablonen (Titel-, Dialog- & Player-UI-Schrift, 6–16 farbige Inventarfächer + `◀/▶`-Blätterpfeile, Rahmen, Button-Texte, Tooltip-Farben) und eigene `.cur`-Mauszeiger pro Aktion.
- **Audio & Sprachausgabe:** WAV/OGG/MP3-Import, **Titelmusik vor dem Prolog**, **Prolog-Musik**, **3 getrennte Lautstärkeregler** (Musik, Dialoge/Sprache, Geräusche), Basis-Geräuschpaket, Audio-Text-Synchronisierung & erweiterbare Stimmenprofile.
- **Ein-Datei-Export (`game_data.pncpack`) & RAM-Vorladen:** Packt fertige Spiele in eine einzige Archivdatei neben `<Spielname>.exe` und lädt Figuren-Gehanimationen, Gegenstände & Mauszeiger beim Spielstart einmalig in den Arbeitsspeicher.

---

## Dokumentation & Quellcode

- [BENUTZERANLEITUNG.md](BENUTZERANLEITUNG.md) – Schritt-für-Schritt-Anleitung für Einsteiger
- [ARCHITEKTUR.md](ARCHITEKTUR.md) – Technischer Aufbau & Datenmodell
- [FONTS_LICENSES.txt](FONTS_LICENSES.txt) – Übersicht & Lizenzen aller 42 eingebauten Schriften
- [PROJECT_STATUS.md](PROJECT_STATUS.md) – Ausbaustufen & Testergebnisse (**374/374 automatisierte Godot-4.8-Tests bestanden**)

### Selbst aus dem Quellcode starten (Godot 4.8)
1. Lade **Godot 4.8 (Standard-Version)** von [godotengine.org](https://godotengine.org) herunter.
2. Importiere `app/project.godot` in Godot und starte mit **F5**.
3. Automatisierte Tests ausführen:
   ```bash
   godot --headless --path app --script res://tests/run_tests.gd
   ```

---

## Lizenz

Dieses Projekt steht unter der **MIT-Lizenz** – siehe [LICENSE](LICENSE).  
Alle 42 eingebundenen Schriften stehen unter der **SIL Open Font License 1.1** bzw. **Apache License 2.0** – siehe [FONTS_LICENSES.txt](FONTS_LICENSES.txt).  
Erstellt mit der **Godot Engine** ([godotengine.org/license](https://godotengine.org/license), MIT-Lizenz). Alle mit diesem Maker erstellten eigenen Adventures gehören allein ihren jeweiligen Urhebern und können frei geteilt oder verkauft werden (sofern keine fremden Urheber- oder Markenrechte verletzt werden).
