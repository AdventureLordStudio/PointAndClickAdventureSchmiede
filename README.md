# Point&Click Adventure Schmiede 1.0 Release V1.5

Ein einfacher, vollständig deutschsprachiger **2D-Point-and-Click-Adventure-Maker für Windows 10 / 11+ (64-Bit)** – entwickelt für klassische 2D-Adventures im Stil von LucasArts, **komplett ohne Programmierkenntnisse**.

---

## Schnellstart & Download (Windows 10 / 11 – 64-Bit)

Du brauchst **kein Godot** und **keine Installation** (**100 % portabel**):

1. Lade unter [**Releases → v1.5**](https://github.com/AdventureLordStudio/PointAndClickAdventureSchmiede/releases) die Datei **`PointAndClickAdventureSchmiede_v1.5_Windows64.zip`** herunter.
2. Entpacke den Ordner an einen beliebigen Ort auf deinem PC oder USB-Stick (z. B. `C:\AdventureSchmiede\`).
3. Starte **`PointAndClickAdventureSchmiede.exe`** per Doppelklick.
4. Der **reine Player** `templates/windows/AdventurePlayer.exe` liegt bereits daneben (öffnet niemals den Editor!) – beim Klick auf **Exportieren** entsteht direkt dein fertiges, eigenständiges Windows-Spiel (`<DeinSpielname>.exe` + `game_data.pncpack` + optionales **Desktop-Icon**), das jeder **ohne** die Adventure Schmiede spielen kann!
5. **Tipp zum Einstieg:** Über **„Beispiel-Adventure: Flucht aus der Höhle“** (oder unter *Zusätzliche Optionen* beim Anlegen eines Projekts) erzeugst du ein komplett rechtefreies, sofort spielbares **3-Raum-Escape-Adventure** (finstere Höhle, flackerndes Feuerzeug, Wandfackel, spezielles Höhlenöl & Ausgangstor)!

> **Systemvoraussetzung:** Windows 10 oder Windows 11+ (64-Bit). *(Windows 7 wird von Godot 4.8 nicht unterstützt.)*

---

## Highlights & Funktionen (Version 1.0 Release V1.5)

Alle **14 Arbeitsbereiche** sind vollständig auf Deutsch und per Maus bedienbar:

- **Neu in Release V1.5 – Klassisches Point-and-Click-Spielgefühl & UI-Feinschliff:**
  - **Unsichtbare Aktionsflächen (Hotspots) im Spiel & Testmodus:** Aktionsflächen werden weder im `AdventurePlayer.exe` noch im Testmodus als bunte Kästchen angezeigt – nur beim Überfahren erscheint der klassische **Schwebetext (Tooltip)** über dem Mauszeiger! (Optionaler Debug-Haken *„Hotspots anzeigen (Debug)“* im Testmodus standardmäßig AUS.)
  - **Echtes Hinlaufen vor jeder Aktion & „Gehen“ auf Durchgänge:** Ob *Gehen* auf Durchgänge/Tunnel oder *Benützen / Öffnen / Nehmen* auf Objekte – die Spielfigur läuft jetzt erst klassisch zum Ziel hin und wechselt erst bei Ankunft die Szene bzw. startet den Dialog (kein Sofort-Teleport mehr!).
  - **Live-Spiel-Design & Inventar-Schablone im Testmodus:** Die unter *Spiel-Design & Schriften* gewählte Inventar-Schablone (farbige Fächer, Rahmen, `◀/▶`-Blätterpfeile, Item-Icons & gewählte Schriften) wird direkt live im Testmodus wie im fertigen Spiel angezeigt.
  - **Optionale „Öffnen“ & „Schließen“-Schaltflächen:** Pro UI-Schablone aktivierbar/deaktivierbar (wie bei klassischen LucasArts-Adventures).
  - **Konfigurierbare Dialog-Position (sicher in der Szene):** Wahlweise **Unten oberhalb des Inventars (Standard)**, **Oben** oder **Über der sprechenden Figur** – mehrzeilig umbrochen und strikt innerhalb der Szene begrenzt (niemals über dem Inventar oder links/rechts abgeschnitten).
  - **Raumeditor-Sicherheit, Einzel-Wegpunkte & Undo/Redo:** Sicherheitsabfrage vor dem Löschen von Räumen/Objekten/Laufbereichen, einzelne Wegpunkte per Maus verschieben / per Rechtsklick entfernen / per Doppelklick auf Kanten einfügen sowie **Rückgängig (`Strg+Z`) & Wiederholen (`Strg+Y`)**.
  - **Keine abgeschnittenen Seitenleisten mehr:** Alle Editoren (Testmodus, Raumeditor, Zeicheneditor, Ereigniseditor, Kapitelverwaltung & Haupt-Seitenleiste) nutzen ziehbare `HSplitContainer` mit sauber skalierten Breiten + klare Release-Anzeige **`Point&Click Adventure Schmiede 1.0 Release V1.5`** in der Fensterzeile.
  - **Höhlen-Beispiel exakt ausgerichtet:** Seitenkammer-Durchgang an der oberen Wand-/Bodenlinie ausgerichtet, pixelgenaue Hotspots & komplette *Gehen*- und *Öffnen*-Regeln.
- **42 lizenzfreie Schriften (SIL OFL 1.1 / Apache 2.0):** Fest eingebaut für **Editor**, **Player-Oberfläche**, **Titel** und **Dialoge** in allen Genres (*Editor/UI, Cartoon/Comic, Fantasy/Mittelalter, Horror/Grusel, Mystik/Piraten, Sci-Fi/Cyberpunk, Krimi/Western, Retro/Pixel* – siehe [FONTS_LICENSES.txt](FONTS_LICENSES.txt)) + 1-Klick-Import eigener `.ttf`/`.otf`-Schriften und portabler `./fonts/`-Ordner!
- **Editor-Einstellungen, Portabler Modus & Auto-Backups:** Frei einstellbare **Editor-Schriftgröße (`12–24 pt`) & Schriftart** unabhängig von Windows, automatisches Maximieren auf FullHD/2K/4K, **100 % portable Ordner** (`./Projekte/`, `./config/`, `./fonts/`), **letzte 3 Projekte direkt im Schnellstart**, zeitgesteuertes **Auto-Speichern** & **rotierende Sicherungen (`_backups/`)** gegen Stromausfall/Absturz!
- **Reiner `AdventurePlayer.exe` & Desktop-Icon-Export:** Eigener Nur-Player-Build (`standalone_player_only`), der niemals den Editor öffnet; Export in jeden Wunsch-Spieleordner mit eigenem `.ico`-Spiel-Icon, direkter **Windows-Desktop-Verknüpfung** und `Desktop_Icon_erstellen.bat`.
- **Grafik- & Zeicheneditor:** Cartoon-Pinsel & Pixel-Stift, 5 Ebenen, Transparenz/Deckkraft, Undo/Redo, Import von **BMP (`1024×768`)**, **PNG** (mit Transparenz) und **`.cur`-Mauszeigern**.
- **Szenen- & Raumeditor:** Feste Einzelbild-Kulissen, **mehrere Hintergrund-Varianten pro Raum** inkl. verzögerter Bildfolgen (z. B. `4.bmp → 4b.bmp → 4c.bmp`), **unsichtbare Kulissen-Hotspots mit Schwebetext (Tooltip)** pro Variante, frei platzierte animierte Objekte mit wählbarer Zustands-Persistenz, Tiefenlinie Y, Laufbereiche, Hindernisse & A*-Wegfindung.
- **Figuren, Inventar, Dialoge, Rätsel, Zwischensequenzen, Kapitel & Audio:** Figuren & getrennte NPCs (4 Richtungen), flexible Items (Verbrauch, Verlust/Wiederfinden, Dunkelheit & Licht), grafische Dialoge & UND/ODER-Regeln + zentrale Aktionssperre, Reihenfolge- & 7-Kristalle-Rätsel, 20-Schritte-Zwischensequenzen, mehrere Kapitel (Prolog/Epilog), 12 Spielstände, Titel-/Prolog-Musik, 3 Lautstärkeregler, Ein-Datei-Archiv `game_data.pncpack` & RAM-Vorladen.

---

## Dokumentation & Quellcode

- [BENUTZERANLEITUNG.md](BENUTZERANLEITUNG.md) – Schritt-für-Schritt-Anleitung für Einsteiger
- [ARCHITEKTUR.md](ARCHITEKTUR.md) – Technischer Aufbau & Datenmodell
- [FONTS_LICENSES.txt](FONTS_LICENSES.txt) – Übersicht & Lizenzen aller 42 eingebauten Schriften
- [PROJECT_STATUS.md](PROJECT_STATUS.md) – Ausbaustufen & Testergebnisse (**417/417 automatisierte Godot-4.8-Tests bestanden**)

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
