# Projektstatus – Point&Click Adventure Schmiede v2.0 Relaise 001

Letzte Aktualisierung: 2026-12-26  
Aktuelle Ausbaustufe: **v2.0 Relaise 001 (`v2.0.2` – Layout- & Skalierungs-Fix) – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (v2.0 Relaise 001 – inkl. Layout- & Skalierungs-Fix `v2.0.2` ✅)
- **Layout- & Skalierungs-Fix (`v2.0.2` ✅):**
  - **Normalisierte Skalierung (FullHD / 2K / 4K):** Basis `1920×1080` (`canvas_items`/`expand`), `content_scale_factor = 1.0` (sanft geclampt `1.0–1.25`), maximierter Start (`DisplayServer.WINDOW_MODE_MAXIMIZED`), kompakte 13-px-Grundschrift & 8×4-Button-Abstände – keine doppelte Vergrößerung mehr.
  - **Schlanke 2-Reihen-Kopfzeile (`68 px ≤ 76 px`):** Reihe 1 (Datei, Undo/Redo, Kapitel & Raum), Reihe 2 (`☰ Werkzeuge ▾`-Dropdown mit allen 13 Popup-Werkzeugen + 3 Direkt-Testbuttons + *Spiel exportieren*).
  - **3-Spalten-Hauptlayout (`HBoxContainer`):** Links `200 px` kompakte Raum-Werkzeuge, Mitte `SIZE_EXPAND_FILL` für die große `1024×768`-Kulisse (**68,9 % der Fensterfläche**, mehrzeilig umbrochener Platzhaltertext), Rechts `250 px` Eigenschaften.
- **Teil 1 von 2 – Ein-Fenster-Baukasten & Kernwerkzeuge (✅):**
  - Exakter Fenstertitel **`Point&Click Adventure Schmiede v2.0 Relaise 001`**, Direktstart in die leere `1024×768`-Ein-Fenster-Raumansicht (`SingleWindowShell`, kein Spiel-Startmenü im Maker), automatische Skalierung für FullHD (`1920×1080`), 2K (`2560×1440`) und 4K (`3840×2160`) (`canvas_items`/`expand`, Grundschrift ≥ 15 px).
  - Kapitel getrennt unter `<projekt>/chapters/kapitel_XX/`, automatisch rotierende Sicherungen **`backup_01` bis `backup_10`** unter `<projekt>/backups/` (sauber aus `.pncpack` ausgeschlossen), globales **60-Schritte-Undo/Redo** (`Strg+Z` / `Strg+Y`).
  - Verbesserter **Grafik-Editor**: 18 Werkzeuge (inkl. Pfeil, abgerundetes Rechteck, perfekter Kreis + Shift bei Ellipse, Dreieck, Stern, Polygon, Ebene verschieben), echte Live-Form-Vorschau beim Ziehen, **36 direkt anklickbare Grundfarben**, Ebenen-Verwaltung, 60-Schritte-Undo/Redo, Export als transparentes PNG und **24-Bit-BMP (`1024×768`)**.
  - **GIF→PNG** (reiner GDScript GIF87a/89a-Decoder mit Transparenz), Cursor-Import bis max. `128×128 px` + Hotspot, Grauschleier-Objektfelder (im Player unsichtbar), kleiner Startpunkt-Marker, NPCs mit Sichtbarkeits-Bedingung & Bewegungsbereich, Ebenen (`Hinten/Mitte/Vorne`) + *„Blockiert darunterliegende Objekte“*, dauerhafte **Raum-Zustände A & B**, **11 Ausgangs-Vorlagen** mit Schwarzblende (`1024×768`), PaC-DK-Walkmap (grüner Laufbereich + rote Sperr-Inseln) und **strikter Lösch-Schutz**.
- **Teil 2 von 2 – Popups, 8-Aktions-Sperre, Schriften, Startmenü, Rätsel-Profile & Player (✅):**
  - **Genau 8 feste Aktionen + strikte 7-Button-Sperre:** `Gehe`, `Nimm`, `Benutzen`, `Öffne`, `Rede`, `Schaue`, `Schließe`, `Weiter`. Bei Dialog, Interaktion oder Zwischensequenz werden die 7 Aktions-Buttons automatisch ausgegraut; **nur „Weiter“** bleibt aktiv.
  - **42 lizenzfreie Schriften + `Schriftdatei hinzufügen` (`<projekt>/assets/fonts/`)**: Pro-Zeile-Schrift/Größe/Farbe/Umrandung in Prolog, Epilog & Zwischensequenzen; globale Dialog-Schrift + Pro-Charakter-/Pro-NPC-Schrift, Größe, Farbe & Umrandung; Dialogbox über dem Kopf (`clamp()` in 1024 px) oder feste Leiste oberhalb des Inventars.
  - **Prolog, Epilog & einzeln gespeicherte Zwischensequenzen (`<projekt>/cutscenes/<name>.json`):** Einfache Schritt-Listen-Popups mit *„Diese Zwischensequenz testen“*, Feld-/Ausgangs-Dropdown + *„Verknüpfte Sequenz testen“* sowie **3 Direkt-Testbuttons** in der Kopfzeile (*„Mit Prolog testen“*, *„Ohne Prolog testen“*, *„Nur Epilog testen“* mit sauberer Rückkehr in den Editor).
  - **Player-Startmenü (`<projekt>/startmenu.json`):** Rein datengetrieben (nur für den Player!), Hintergrundbild/-farbe, Button-Texte/-Farben/-Positionen, **Laufgeschwindigkeit (`Langsam / Mittel / Schnell`)** und dynamische Liste von `0..N` Kapiteln.
  - **5 klassische 90er-Inventar-Schablonen (10–12 Slots):** *Ocker-Stein, Dunkelblau-Metall, Holz-Pergament, Fantasy, Horror* – sofort wählbar, anpassbar & speicherbar.
  - **Audio-Browser (16 Kategorie-Ordner) & `pitch_scale`:** Automatisch angelegte Ordner unter `assets/audio/stimmen/` (13 Unterkategorien), `wetter/`, `tiere/`, `effekte/` + Tonhöhe-/Tempo-Regler.
  - **Speicherbare Rätsel-Profile (`<projekt>/profiles/*.json`):** Per Dropdown auf jedes Grauschleier-Feld legbar – Typ **Reihenfolge** (inkl. 15-Schritte-Vorlage `L,L,L,R,R,L,R,R,R,R,L,L,L,R,R`, Notiz-Schalter, Fehlversuch-Limit, Sperr-/Entsperrtext) & Typ **Slot-Einsetzen** (inkl. 7-Kristalle-Vorlage: 2× Groß, 5× Klein, Reihenfolge-Prüfung, Text/Ton & Ausgangs-Freischaltung).

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **548 von 548 Prüfungen bestanden (0 Fehler, 0 Skriptfehler, 0 Speicherlecks):**
  - `[1]–[39]`: Alle Grundlagen-, Stufen-1–9- & Update-1.1–1.5-Prüfungen bestanden.
  - `[40]` (**Teil 1**): Fenstertitel, Skalierung (1080p/2K/4K), `chapters/kapitel_XX/`, `backup_01..10`, Grafik-Editor (36 Farben, 60-Step-Undo, Ebenen-Verschieben, 24-Bit-BMP), GIF→PNG, Cursor ≤ 128 px, 11 Ausgänge + Schwarzblende, Zustand A/B, Sperr-Inseln, Verdecken, NPC-Sichtbarkeit & strikter Lösch-Schutz.
  - `[41]` (**Teil 2**): 16 Audio-Ordner, 5 90er-Inventar-Schablonen (10–12 Slots), Prolog/Epilog/einzelne `<projekt>/cutscenes/<name>.json` + Pro-Zeile-Styling, `startmenu.json` + Player-Startmenü & Laufgeschwindigkeit, Reihenfolge-Rätsel (15 Schritte + Sperr-/Entsperrtext), Slot-Rätsel (7 Kristalle), 8 feste Aktionen + automatische 7-Button-Sperre bei aktivem *„Weiter“*, *„Nur Epilog testen“* (saubere Rückkehr), 3 Direkt-Testbuttons & alle 4 neuen Popup-Szenen.

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0 Relaise 001`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 4. Nächster Schritt
GitHub Release **`v2.0.1`** (*Point&Click Adventure Schmiede v2.0 Relaise 001*) veröffentlichen und den automatischen Windows-64-Bit-Build (`PointAndClickAdventureSchmiede.exe`, reiner `AdventurePlayer.exe` & `PointAndClickAdventureSchmiede_v2.0.1_Windows64.zip`) verifizieren.
