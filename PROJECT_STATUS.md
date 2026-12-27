# Projektstatus – Point&Click Adventure Schmiede v2.0 Relaise 001

Letzte Aktualisierung: 2026-12-27  
Aktuelle Ausbaustufe: **v2.0 Relaise 001 (`v2.0.3` – Workflow-Komfort, Batch-Import, 4 Kulissen-Zustände, Objekt-Ebenen & Figuren-Fix) – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (v2.0 Relaise 001 – Stand `v2.0.3` ✅)
- **Workflow-Komfort & Praxis-Update (`v2.0.3` ✅):**
  - **Mehrere Kulissen auf einmal importieren (`Mehrere Kulissen …`):** Beliebig viele BMP/PNG/GIF-Kulissen (z. B. 80+ Bilder) per Mehrfachauswahl importieren – mit natürlicher Zahlen-Sortierung (`Raum 1.bmp, Raum 2.bmp, ..., Raum 10.bmp, ..., Raum 80.bmp`).
  - **Kapitel-Limit & `− Kapitel`:** Standardmäßig 1 Kapitel beim Start, konfigurierbares Limit (**Standard: max. 3**, rechts unter *Max. Kapitel* anpassbar) und `− Kapitel`-Button mit Bestätigung zum Verringern.
  - **Sicherer Reset bei *„Neues Projekt“*:** Bestätigungsabfrage bei geöffnetem Projekt und vollständiges Zurücksetzen aller Kapitel, Räume, Zustände, Popups und des Undo-Verlaufs (keine alten Kapitel bleiben mehr übrig).
  - **NPC- & Gegenstand-Schutz:** Kein endloses Platzieren mehr; ohne angelegten NPC erscheint eine klare Meldung (*„Kein NPC vorhanden“*). Nach dem Platzieren eines NPCs oder Objekt-Felds wird automatisch auf *Auswählen* zurückgeschaltet.
  - **`Objekt-Feld` (frei verschiebbar, 4-Ecken-Größenänderung & flexible Ebenen):** Umbenannt von *Grauschleier-Feld* zu *Objekt-Feld*, an allen 4 Ecken skalierbar, mit frei konfigurierbaren Objekt-Ebenen (Standard **5**, einstellbar **3–10**).
  - **Walkmap-Komfort + `Sperr-Insel (Kreis)`:** Ganze Laufbereiche (Grün) und Sperr-Inseln (Rot: Rechteck, Polygon & neu **Kreis**) sind im Modus *Auswählen* komplett verschiebbar; per **Doppelklick** (oder `Alt+Klick`) auf jede Linie lassen sich nachträglich Zwischenpunkte einfügen.
  - **4 Kulissen-Zustände (`A`, `B`, `C`, `D`):** Jeder Raum unterstützt bis zu 4 eigene Kulissen-Bilder + eigene Walkmaps/Sperr-Inseln (z. B. Schrank geschlossen → halb offen → offen → leer).
  - **Raum-Nummerierung ab `Raum 1`, manueller Startraum & Info-Leiste:** Räume beginnen bei *Raum 1*, jeder Raum kann per **`★ Als Startraum festlegen`** als Startbild gewählt werden; Editor-Fußzeile und Testmodus zeigen dauerhaft Startraum, Kulissen-Dateinamen und aktiven Zustand.
  - **Zentriertes Figuren-Fenster + 4 Sprech-Animationen:** *Werkzeuge → Figuren* ist ohne Abschneiden links/rechts zentriert (`HFlowContainer`, geclampte Popup-Größe) und bietet alle 4 Sprech-Richtungen (**Sprechen – Vorne, Hinten, Links, Rechts**).
- **Layout- & Skalierungs-Fix (`v2.0.2` ✅):**
  - Normalisierte Skalierung (FullHD / 2K / 4K), maximierter Start, schlanke 2-Reihen-Kopfzeile (`68 px ≤ 76 px`), 3-Spalten-Hauptlayout (`200 px` / `≥ 65 %` Bühne / `250 px`).
- **Ein-Fenster-Baukasten, Popups & Eigenständiger Player (`v2.0.1` ✅):**
  - Exakter Fenstertitel **`Point&Click Adventure Schmiede v2.0 Relaise 001`**, getrennte Kapitelordner `chapters/kapitel_XX/`, 10 rotierende Backups `backup_01..10`, 60-Schritte-Undo/Redo, Grafik-Editor mit 36 Grundfarben/Ebenen/Live-Vorschau/24-Bit-BMP, GIF→PNG, Cursor ≤ 128 px, 11 Ausgangs-Vorlagen + Schwarzblende, 8 feste Aktionen mit automatischer 7-Button-Sperre bei aktivem *„Weiter“*, 42 lizenzfreie Schriften, Prolog/Epilog/einzeln testbare Zwischensequenzen (`cutscenes/*.json`), 3 Direkt-Testbuttons, datengetriebenes Player-Startmenü (`startmenu.json`), 5 klassische 90er-Inventar-Schablonen, Audio-Browser (16 Kategorien + `pitch_scale`) und speicherbare Rätsel-Profile (`profiles/*.json`).

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **591 von 591 Prüfungen bestanden (0 Fehler, 0 Skriptfehler, 0 Speicherlecks):**
  - `[1]–[41]`: Alle bisherigen Stufen-, Update- und v2.0-Teil-1/2-Prüfungen bestanden.
  - `[42]` (**`v2.0.3`**): Natürlicher Batch-Import (`Raum 1, 2, 10`), manueller Startraum + Info-Leiste mit Dateiname, Kapitel-Limit (Standard 3) & `− Kapitel`, *Neues Projekt*-Bestätigung + vollständiger Reset, NPC-/Gegenstand-Schutz, `Objekt-Feld` + konfigurierbare Objekt-Ebenen (Standard 5, 3–10), Walkmap-Verschieben + Zwischenpunkt + `Sperr-Insel (Kreis)`, 4 Raum-Zustände (`A–D`) in Editor & `AdventureSession`, 4 Sprech-Animationen (`talk_front/back/left/right`) und zentriertes `CharacterEditorPanel` ohne horizontales Abschneiden (`926 px ≤ 940 px`).

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.3`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 4. Nächster Schritt
GitHub Release **`v2.0.3`** veröffentlichen und die automatischen Windows-64-Bit-Builds (`PointAndClickAdventureSchmiede.exe`, reiner `AdventurePlayer.exe` & `PointAndClickAdventureSchmiede_v2.0.3_Windows64.zip`) verifizieren.
