# Benutzeranleitung – Point&Click Adventure Schmiede v2.0 Relaise 001

Willkommen bei der **Point&Click Adventure Schmiede v2.0 Relaise 001**!  
Dieser Ein-Fenster-Baukasten ist so aufgebaut, dass du klassische 2D-Point-and-Click-Adventures ganz einfach mit der Maus erstellst – **komplett ohne Programmierkenntnisse**.

---

## 1. Sofort loslegen (Windows 10 / 11 – 64-Bit, 100 % portabel)

1. Entpacke **`PointAndClickAdventureSchmiede_v2.0.1_Windows64.zip`** in einen beliebigen Ordner (z. B. `C:\AdventureSchmiede\` oder auf einen USB-Stick).
2. Starte **`PointAndClickAdventureSchmiede.exe`** per Doppelklick – du landest direkt in der leeren `1024×768`-Ein-Fenster-Raumansicht (kein Spiel-Startmenü!).
3. Die Oberfläche skaliert automatisch sauber auf **FullHD, 2K und 4K** (Grundschrift mind. 15 px).

---

## 2. Arbeiten im Ein-Fenster-Baukasten

- **Kopfzeile oben (Reihe 1):**
  - *Neues Projekt*, *Projekt öffnen*, *Speichern* (legt automatisch rotierende Sicherungen `backup_01` bis `backup_10` unter `<projekt>/backups/` an), *Rückgängig (`Strg+Z`)*, *Wiederherstellen (`Strg+Y`)*, Kapitel-Auswahl (`chapters/kapitel_XX/`), `Raum ◀ / ▶`, `+ Raum`, getrennt *Aktuellen Raum löschen* (immer mit Bestätigung!) sowie die **3 Direkt-Testbuttons**:
    1. **▶ Mit Prolog testen**
    2. **▶ Ohne Prolog testen**
    3. **▶ Nur Epilog testen** *(kehrt nach dem Epilog sauber in den Editor zurück)*
- **Popup-Werkzeuge (Reihe 2):**
  - **Grafik-Editor:** 18 Paint-Werkzeuge mit echter Live-Form-Vorschau beim Ziehen, **36 Grundfarben**, mehreren Ebenen + Verschiebe-Werkzeug, eigenem 60-Schritte-Undo/Redo sowie PNG- und 24-Bit-BMP-Export (`1024×768`).
  - **Prolog / Zwischensequenzen / Epilog:** Einfache Schritt-Listen mit Bild (`1024×768`), Text, eigener Schrift/Größe/Farbe/Umrandung je Zeile, Musik/Audio, Weiter per Klick oder Zeit. Jede Zwischensequenz wird einzeln unter `<projekt>/cutscenes/<name>.json` gespeichert und lässt sich direkt mit **„Diese Zwischensequenz testen“** abspielen.
  - **Startmenü (nur für den Player):** Gestaltet `<projekt>/startmenu.json` (Hintergrundbild/-farbe, Button-Texte/-Farben/-Positionen, Laufgeschwindigkeit *Langsam / Mittel / Schnell*, 0–N Kapitel).
  - **Schriften & Inventar-Stile:** 42 lizenzfreie Schriften + **„Schriftdatei hinzufügen“** (`<projekt>/assets/fonts/`), 10–12 Inventar-Slots & 5 sofort wählbare 90er-Schablonen (*Ocker-Stein, Dunkelblau-Metall, Holz-Pergament, Fantasy, Horror*).
  - **Audio:** Audio-Browser mit 16 vorgefertigten Kategorie-Ordnern (`assets/audio/stimmen/...`, `wetter/`, `tiere/`, `effekte/`) und Tonhöhe-/Tempo-Regler (`pitch_scale`).
  - **Rätsel-Profile:** Speicherbare Profile unter `<projekt>/profiles/*.json` für **Reihenfolge-Rätsel** (inkl. 15-Schritte-2-Säulen-Vorlage) und **Slot-Einsetzen** (inkl. 7-Kristalle-Vorlage), die du rechts im Raum per Dropdown direkt auf jedes Grauschleier-Feld legen kannst.
- **Mitte (1024×768-Kulisse) & Rechte Werkzeug-Ablage:**
  - **Grauschleier-Felder:** Über fest gezeichnete Kulissen-Dinge ziehen (im Player unsichtbar!); rechts direkt verknüpfbar mit einer **Zwischensequenz** (inkl. Button *„Verknüpfte Sequenz testen“*) und einem **Rätsel-Profil**.
  - **Startpunkt & NPCs:** Nur ein kleiner Startpunkt-Marker für die Spielfigur; NPCs direkt platzierbar inkl. Sichtbarkeits-Bedingung, ziehbarem Bewegungsbereich und eigener Dialog-Schrift/Farbe/Umrandung.
  - **11 Ausgangs-Vorlagen & Walkmap:** 11 Standard-Ausgänge (*Norden* bis *Finsternis*) mit Zielpunkt & kurzer Schwarzblende; grüner Laufbereich (Rechtsklick auf Punkt löscht genau diesen Punkt) & rote Sperr-Inseln; Raum-Zustand A & B.
  - **Strikter Lösch-Schutz:** `Entf` und *„Ausgewähltes Feld löschen“* löschen immer nur das markierte Feld bzw. den markierten Wegpunkt – niemals den Raum!

---

## 3. Spielen im eigenständigen `AdventurePlayer.exe`

- Im Spiel stehen immer **genau 8 feste Aktions-Buttons** bereit: **Gehe, Nimm, Benutzen, Öffne, Rede, Schaue, Schließe, Weiter**.
- **Automatische Aktionssperre:** Sobald ein Dialog, eine Interaktion oder eine Zwischensequenz läuft, werden die 7 Aktions-Buttons automatisch ausgegraut – nur **„Weiter“** bleibt aktiv, um Zeilen schneller weiterzuschalten.
- Beim Start zeigt der `AdventurePlayer.exe` dein konfiguriertes **Startmenü (`startmenu.json`)** mit Kapitelauswahl, Laufgeschwindigkeit und **12 Spielständen** (Speichern & Laden).
