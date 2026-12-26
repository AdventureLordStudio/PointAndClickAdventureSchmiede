# Point&Click Adventure Schmiede v2.0 Relaise 001

Ein extrem einfach bedienbarer, vollständig deutschsprachiger **Ein-Fenster-Baukasten für klassische 2D-Point-and-Click-Adventures (Windows 10 / 11+, 64-Bit)** – **komplett ohne Programmierkenntnisse**, inkl. eigenständigem **`AdventurePlayer.exe`**.

> Die frühere Version `1.0 Release V1.5` bleibt dauerhaft im Archiv-Branch **`archiv/v1.5`** und unter Release **`v1.5`** erhalten.

---

## Schnellstart & Download (Windows 10 / 11 – 64-Bit)

Du brauchst **kein Godot** und **keine Installation** (**100 % portabel**):

1. Lade unter [**Releases → v2.0.1**](https://github.com/AdventureLordStudio/PointAndClickAdventureSchmiede/releases) die Datei **`PointAndClickAdventureSchmiede_v2.0.1_Windows64.zip`** herunter.
2. Entpacke den Ordner an einen beliebigen Ort auf deinem PC oder USB-Stick (z. B. `C:\AdventureSchmiede\`).
3. Starte **`PointAndClickAdventureSchmiede.exe`** per Doppelklick – der Maker öffnet **sofort die leere 1024×768-Ein-Fenster-Raumansicht** (kein Spiel-Startmenü).
4. Der **reine Player** `templates/windows/AdventurePlayer.exe` liegt bereits daneben (öffnet niemals den Editor!) – er lädt beliebige Projektordner oder gepackte `game_data.pncpack`-Archive und startet direkt mit deinem in `startmenu.json` gestalteten Spiel-Startmenü!

> **Systemvoraussetzung:** Windows 10 oder Windows 11+ (64-Bit). *(Windows 7 wird von Godot 4.8 nicht unterstützt.)*

---

## Neu in v2.0 Relaise 001 (Kompletter Ein-Fenster-Baukasten)

- **Ein-Fenster-Aufbau & FullHD / 2K / 4K Auto-Skalierung:**
  - Schmale Kopfzeile mit allen Hauptaktionen, **globalem Undo/Redo (60 Schritte, `Strg+Z` / `Strg+Y`)**, Kapitel- & Raumwechsel (`chapters/kapitel_XX/`), automatischen **rotierenden Sicherungen (`backup_01` bis `backup_10` unter `<projekt>/backups/`)** und den **3 Direkt-Testbuttons** (*„Mit Prolog testen“*, *„Ohne Prolog testen“*, *„Nur Epilog testen“*).
  - Mitte: `1024×768`-Kulisse sauber ohne Abschneiden eingepasst. Rechts: übersichtliche kontextbezogene Werkzeug-Ablage (mind. 15 px Grundschrift, hoher Kontrast).
- **Verbesserter Grafik-Editor (Ebenen, echte Live-Vorschau, 36 Grundfarben):**
  - 18 Zeichenwerkzeuge (Stift, Pinsel, Radierer, Fülleimer, Pipette, Linie, Pfeil, Rechteck, abgerundetes Rechteck, Ellipse, perfekter Kreis + `Shift` bei Ellipse, Dreieck, Stern, Polygon, Auswahl, Text, Ebene verschieben) mit **echter Live-Form-Vorschau beim Ziehen**, 36 direkt anklickbaren Grundfarben, Ebenen-Verwaltung, 60-Schritte-Undo/Redo sowie Export als **transparentes PNG** oder **24-Bit-BMP (`1024×768`)**.
- **BMP, PNG, GIF & Cursor, Grauschleier-Felder, Startpunkt, NPCs & Zustand A/B:**
  - 24-Bit-BMP (`1024×768`) & PNG direkt laden; **GIF-Dateien** automatisch verlustfrei als transparentes PNG unter `<projekt>/assets/` speichern; Cursor (`.cur`, `.ico`, `.png`) bis max. `128×128 px` inkl. Hotspot.
  - Grauschleier-Objektfelder (im Player unsichtbar), kleiner Startpunkt-Marker für die Hauptfigur, NPCs mit Sichtbarkeits-Bedingung & ziehbarem Bewegungsbereich, Ebenen (`Hinten / Mitte / Vorne`) + *„Blockiert darunterliegende Objekte“* sowie dauerhafte **Raum-Zustände A & B** (eigenes Bild + eigene Walkmap).
- **11 Ausgangs-Vorlagen, PaC-DK-Walkmap & strikter Lösch-Schutz:**
  - 11 Vorlagen (*Norden, Süden, Osten, Westen, Tür, Tor, Durchgang, Tunnel, Schlucht, Waldweg, Finsternis*) mit Hover-Cursor, Zielpunkt & kurzer schwarzer `1024×768`-Blende beim Raumwechsel.
  - Walkmap direkt auf der Kulisse: **Laufbereich (Grün)** + **Sperr-Inseln (Rot · Rechteck & Polygon)**, Rechtsklick auf Punkt löscht genau diesen Punkt.
  - **Strikter Lösch-Schutz:** `Entf` und *„Ausgewähltes Feld löschen“* löschen ausschließlich das markierte Feld/den Punkt – niemals den Raum!
- **Genau 8 feste Aktionen & automatische 7-Button-Sperre:**
  - Feste Aktionsleiste: **Gehe, Nimm, Benutzen, Öffne, Rede, Schaue, Schließe, Weiter**. Sobald ein Dialog, eine Interaktion oder eine Zwischensequenz läuft, werden die 7 Aktions-Buttons automatisch ausgegraut – **nur „Weiter“** bleibt anklickbar!
- **42 lizenzfreie Schriften + eigene `.ttf`/`.otf` & Pro-Zeile-/Pro-Figur-Styling:**
  - 42 eingebaute OFL-/Apache-Schriften + Button *„Schriftdatei hinzufügen“* (`<projekt>/assets/fonts/`). Jede Prolog-/Epilog-/Zwischensequenz-Zeile sowie jede Spielfigur & jeder NPC unterstützt eigene Schriftart, Größe, Textfarbe, Umrandungsfarbe & Umrandungsstärke (`outline_size`). Dialog-Anzeige umschaltbar zwischen Box über dem Kopf (`clamp()` in 1024 px) und fester Leiste oberhalb des Inventars.
- **Prolog, Epilog, einzeln testbare Zwischensequenzen (`<projekt>/cutscenes/<name>.json`) & Startmenü (`startmenu.json`):**
  - Einheitliche, kinderleichte Schritt-Listen-Popups für Prolog, Epilog und benannte Zwischensequenzen inkl. **„Diese Zwischensequenz testen“** sowie **„Verknüpfte Sequenz testen“** direkt an jedem Grauschleier-Feld & Ausgang.
  - Datengetriebenes **Player-Startmenü** (`startmenu.json`) mit Hintergrund, eigenen Button-Texten/-Farben/-Positionen, **Laufgeschwindigkeit (`Langsam / Mittel / Schnell`)** und dynamischer Liste von `0` bis `N` Kapiteln.
- **5 klassische 90er-Inventar-Schablonen, 16 Audio-Ordner & speicherbare Rätsel-Profile (`<projekt>/profiles/*.json`):**
  - 10–12 Inventar-Slots + 5 sofort wählbare 90er-Schablonen (*Ocker-Stein, Dunkelblau-Metall, Holz-Pergament, Fantasy, Horror*).
  - Audio-Browser mit 16 Kategorie-Ordnern (`assets/audio/stimmen/...`, `wetter/`, `tiere/`, `effekte/`) und Tonhöhe-/Tempo-Regler (`pitch_scale`).
  - Speicherbare Rätsel-Profile per Dropdown auf jedes Feld: Typ **Reihenfolge** (inkl. 15-Schritte-Vorlage `L,L,L,R,R,L,R,R,R,R,L,L,L,R,R`, Notiz-Schalter, Fehlversuch-Limit, Sperr-/Entsperrtext) und Typ **Slot-Einsetzen** (inkl. 7-Kristalle-Vorlage: 2× Groß, 5× Klein, Reihenfolge-Prüfung, Text/Ton & Ausgangs-Freischaltung).

---

## Dokumentation & Tests

- [BENUTZERANLEITUNG.md](BENUTZERANLEITUNG.md) – Schritt-für-Schritt-Anleitung für Einsteiger
- [ARCHITEKTUR.md](ARCHITEKTUR.md) – Technischer Aufbau & Datenmodell
- [FONTS_LICENSES.txt](FONTS_LICENSES.txt) – Übersicht & Lizenzen aller 42 eingebauten Schriften
- [PROJECT_STATUS.md](PROJECT_STATUS.md) – Ausbaustufen & Testergebnisse (**548/548 automatisierte Godot-4.8-Tests bestanden**)

### Selbst aus dem Quellcode starten (Godot 4.8)
```bash
godot --headless --path app --script res://tests/run_tests.gd
```

---

## Lizenz

Dieses Projekt steht unter der **MIT-Lizenz** – siehe [LICENSE](LICENSE).  
Alle 42 eingebundenen Schriften stehen unter der **SIL Open Font License 1.1** bzw. **Apache License 2.0** – siehe [FONTS_LICENSES.txt](FONTS_LICENSES.txt).
