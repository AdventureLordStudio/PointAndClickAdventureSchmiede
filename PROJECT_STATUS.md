# Projektstatus – Point&Click Adventure Schmiede v2.0 Relaise 001

Letzte Aktualisierung: 2026-12-27  
Aktuelle Ausbaustufe: **v2.0 Relaise 001 (`v2.0.4` – Kapitel-Sperre, Figuren-Bibliothek, 6 Untätigkeiten, echte Figuren-Sprites, 99 Speicherplätze + Vorschaubilder, NPC-Bewegungspolygon & Gegenstand-Feld) – komplett umgesetzt & getestet ✅**  
Archivierte Vorgängerversion: **Branch `archiv/v1.5` & Release `v1.5`**  
Engine: **Godot 4.8 (stable)**  
Zielplattform: **Windows 10 / 11+ (64-Bit)** *(Windows 7 wird von Godot 4.8 nicht unterstützt)*

---

## 1. Was ist fertig? (v2.0 Relaise 001 – Stand `v2.0.4` ✅)
- **Stabilitäts-, Figuren- & Workflow-Update (`v2.0.4` ✅):**
  - **Kapitel sperren/entsperren (`🔒`/`🔓`) & Lücken-Auffüllung:** Jedes Kapitel lässt sich sperren und wieder entsperren (Kapitel 1 ist standardmäßig gegen versehentliches Löschen geschützt, lässt sich aber z. B. für ein eigenständiges Kapitel-2-Spiel entsperren). Wird ein fehlendes Kapitel 1 entfernt und danach `+ Kapitel` gedrückt, entsteht automatisch wieder **Kapitel 1** in sauber sortierter Reihenfolge (`1, 2, 3 …`).
  - **Figuren-Schutz, max. 1 Hauptfigur & Bestätigungsdialoge:** Maximal eine Hauptfigur pro Projekt; Hauptfigur kann nicht versehentlich gelöscht werden; `− Löschen` für NPCs und `✕` für eigene Sonder-Aktionen zeigen stets eine **Ja/Nein-Sicherheitsabfrage**; `+ Hauptfigur` legt bei Bedarf wieder eine Hauptfigur an.
  - **Wiederverwendbare Figuren-Bibliothek auf Festplatte:** Fertig definierte Figuren (inkl. Stehen/Gehen/Sprechen/Untätigkeiten & Einzelbildern) werden im Ordner `Figuren_Bibliothek/<Name>/character.pncchar.json` gesichert (automatisch beim Speichern und manuell per **Figur in Bibliothek sichern**) und lassen sich per **Figur importieren …** direkt in weitere Adventures übernehmen – der Name bleibt erhalten, die Rolle (`Hauptfigur`, `NPC`, `NPC (Spielfigur)`) ist jederzeit umstellbar.
  - **6 Untätigkeiten (`Untätigkeit 1–6`) mit steuerbarem Generator:** Bis zu 6 eigene Idle-Animationen pro Figur mit wählbarem Ablauf (*Zufällig ohne Wiederholung*, *Zufällig gleichmäßig*, *Der Reihe nach 1 → 6* oder *Aus*) und Pause (Min/Max Sekunden). Unbelegte Slots werden sauber ignoriert.
  - **Echte Figuren-Sprites & zentrierter Name über dem Kopf:** Eigene Figuren- und NPC-Bilder erscheinen jetzt zuverlässig im Editor, Testmodus und `AdventurePlayer.exe` (keine Standard-Blöcke mehr), inkl. zentral über dem Kopf ausgerichtetem Namen mit anpassbarem Versatz (`Name X / Y`).
  - **Bis zu 99 Speicherplätze + optionales Vorschaubild:** Speicherplätze frei einstellbar von `1` bis `99` plus optionale Mini-Vorschau (`96×72 px`, `slot_XX.png`) in Testmodus und Player.
  - **Direkt anpassbares NPC-Bewegungsfeld (Polygon):** Klick direkt auf den NPC-Bewegungsbereich wählt ihn aus und verschiebt ihn am Stück; Eckpunkte lassen sich ziehen, Doppelklick/`Alt+Klick` auf eine Kante fügt Zwischenpunkte ein, Rechtsklick auf einen Eckpunkt entfernt ihn.
  - **„Neues Projekt“-Fix, Projekt-Anzeige & „Schließen“-Button:** Kollidierende Standard-Ordnernamen werden automatisch hochgezählt (`Mein erstes Adventure 2`), Fehler klar gemeldet, das aktuell geöffnete Projekt steht dauerhaft oben in der Kopfzeile (`📁 …`) und lässt sich per **`Schließen`** komplett zurücksetzen.
  - **Kein Hängen beim Beenden:** Sauberer Shutdown räumt aktive Testmodus-Sitzungen, Popups, Textur-Caches und Undo-Verläufe sofort beim Schließen auf.
  - **Raum-Dropdown & Kulissen-Dateiname oben:** Direkte Raumauswahl über ein Dropdown zwischen `◀` und `▶` sowie permanente Anzeige des aktuellen Kulissen-Dateinamens (`Kulisse (A): 003b.bmp`) in der Kopfzeile.
  - **Neues Werkzeug `Gegenstand-Feld`:** Angelegte Gegenstände lassen sich direkt als eigenes Feld in der Kulisse platzieren – inkl. Leer-Schutz, Artikel-Verknüpfung und wählbarer Objekt-Ebene (`1–10`).
- **Vorherige v2.0-Meilensteine (`v2.0.1` bis `v2.0.3` ✅):**
  - Batch-Import vieler BMP/PNG/GIF-Kulissen mit natürlicher Sortierung (`Raum 1, 2, 10`), 4 Raum-Zustände (`A–D`), `Objekt-Feld` (4-Ecken-Skalierung, 3–10 Ebenen), verschiebbare Walkmaps + `Sperr-Insel (Kreis)`, 4 Sprech-Animationen, normalisierte FullHD/2K/4K-Skalierung (`68 px ≤ 76 px` Kopfzeile, `≥ 65 %` Bühne), Grafik-Editor (36 Grundfarben, Ebenen, Live-Vorschau, 24-Bit-BMP), 11 Ausgangs-Vorlagen, 8 feste Aktionen mit 7-Button-Sperre, 42 Schriften, Prolog/Epilog/Zwischensequenzen, Startmenü, 5 Inventar-Schablonen, Audio-Browser, Rätsel-Profile und eigenständiger `AdventurePlayer.exe`.

---

## 2. Was wurde getestet?
Automatisierter Gesamttest in **Godot 4.8.stable** (`godot --headless --path app --script res://tests/run_tests.gd`):
- **651 von 651 Prüfungen bestanden (0 Fehler, 0 Skriptfehler, 0 Speicherlecks):**
  - `[1]–[42]`: Alle bisherigen Stufen-, Update- und v2.0.1–v2.0.3-Prüfungen bestanden (inkl. Kopfzeilenhöhe `68 px ≤ 76 px`, Bühnenfläche `68.9 % ≥ 65 %`, Figuren-Editor-Breite `913 px ≤ 940 px`).
  - `[43]` (**`v2.0.4`**): Kapitel-Sperre (`🔒`/`🔓`) & Lücken-Auffüllung (`Kapitel 1` sortiert vor `Kapitel 2`), Figuren-Schutz (max. 1 Hauptfigur, Rollenwechsel, Sonder-Aktion löschen), Figuren-Bibliothek Export/Import (`.pncchar.json` + Frames), 6 Untätigkeiten (`sequential`, `random_no_repeat`, `off`, leer = inaktiv), echte Sprite-Texturauflösung + Fallback, 99 Speicherplätze inkl. `96×72`-Vorschaubild (`slot_99.png`), NPC-Bewegungspolygon (verschieben, Eckpunkt ziehen, Zwischenpunkt einfügen & entfernen), Raum-Dropdown + Kopfzeilen-Anzeigen, `Gegenstand-Feld` (Leer-Schutz + Platzieren + Ebene), `Schließen`, `NewProjectDialog`-Auto-Ordnername und `prepare_for_shutdown()`.

---

## 3. Bekannte Fehler / Einschränkungen
- Keine offenen Fehler in **`v2.0.4`**.
- **Ehrlicher Plattform-Hinweis:** Windows 10 und Windows 11+ (64-Bit) sind vollständig unterstützt. Windows 7 wird von Godot 4.8 nicht unterstützt.

---

## 4. Nächster Schritt
GitHub Release **`v2.0.4`** veröffentlichen und die automatischen Windows-64-Bit-Builds (`PointAndClickAdventureSchmiede.exe`, reiner `AdventurePlayer.exe` & `PointAndClickAdventureSchmiede_v2.0.4_Windows64.zip`) verifizieren.
