# Technische Architektur – Point&Click Adventure Schmiede v2.0 Relaise 001

Stand: **v2.0 Relaise 001 (`v2.0.1`)** – Ein-Fenster-Baukasten (`SingleWindowShell`), Popup-Werkzeuge (`StorySequenceEditorPanel`, `StartMenuEditorPanel`, `PuzzleProfilePanel`, `AudioBrowserPanel`), 8-Aktions-Sperre & reiner `AdventurePlayer.exe`  
Engine: **Godot 4.8 (stable)**, Compatibility-Renderer (OpenGL 3.3 / Direct3D-kompatibel), GDScript  
Zielplattform (Priorität): **Windows 10 / Windows 11+ (64-Bit)** *(Archivstand v1.5 auf Branch `archiv/v1.5`)*

---

## 1. Architektur-Überblick (Zwei-Schichten-Prinzip)

**Point&Click Adventure Schmiede v2.0 Relaise 001** ist ein datenorientierter Ein-Fenster-Baukasten. Programmlogik (Editor + Spiel-Laufzeit) und die Inhalte einzelner Adventures sind strikt voneinander getrennt:

```text
┌─────────────────────────────────────────────────────────────────────────┐
│        Point&Click Adventure Schmiede v2.0 Relaise 001 (Godot 4.8)      │
├───────────────────────────────────┬─────────────────────────────────────┤
│  Ein-Fenster-Maker (Editor, DE)   │  Spiel-Laufzeit (Runtime / Player)  │
│  - SingleWindowShell (1024×768)   │  - Lädt beliebigen Ordner / .pncpack│
│  - Grafik-Editor (36 Farben,      │  - Startmenü aus startmenu.json     │
│    Live-Vorschau, 18 Werkzeuge)   │  - Genau 8 feste Aktions-Buttons +  │
│  - Popups: Prolog, Epilog,        │    strikte 7-Button-Sperre (Weiter) │
│    Zwischensequenzen, Startmenü,  │  - Raum-Zustand A/B, 11 Ausgänge +  │
│    Schriften, 5 90er-Stile,       │    Schwarzblende, A*-Walkmap        │
│    Audio (16 Ordner), Rätsel-Prof.│  - 12 Spielstände + Testmodus       │
│  - 60-Schritte-Undo/Redo          │  - Eigener Build `AdventurePlayer`  │
├───────────────────────────────────┴─────────────────────────────────────┤
│                 Gemeinsame Kern-Schicht (src/core/)                     │
│  - chapters/kapitel_XX/, cutscenes/<name>.json, profiles/<name>.json    │
│  - startmenu.json, rotierende Sicherungen backups/backup_01..backup_10  │
│  - GifAndBmpCodec (GIF→PNG, 24-Bit-BMP, .cur ≤ 128×128 + Hotspot)       │
│  - FontManager (42 OFL/Apache-Schriften + <projekt>/assets/fonts/)      │
└─────────────────────────────────────────────────────────────────────────┘
```

### Eigenständiges Starten fertiger Adventures (ohne Maker)
Die **Spiel-Laufzeit (`src/runtime/`)** hängt nicht von den Editor-Modulen (`src/editors/`, `src/ui/`) ab.  
Über das eigene Export-Preset **`Windows AdventurePlayer (64-Bit, Nur Player)`** (`custom_features="standalone_player_only"`) entsteht eine streng getrennte **`AdventurePlayer.exe`**, die über `RuntimeBootstrap.is_player_only_binary()` **niemals den Editor öffnet** (ohne Spiel startet sie im sauberen Player-Launcher).  
Beim Windows-Export wird ein eigenständiger Spiel-Ordner erzeugt:
- `<Spielname>.exe` (reine `AdventurePlayer.exe`)
- `game_data.pncpack` (komplettes Adventure inkl. JSON-Daten, Bildern, Audio & eigenen Schriften in 1 Archivdatei)
- `Desktop_Icon_erstellen.bat` + optional direktes Windows-Desktop-Icon (`.lnk`) mit eigenem `.ico`

Spieler starten das fertige Adventure per Doppelklick auf `<Spielname>.exe` oder ihr Desktop-Icon, ohne die Adventure Schmiede zu besitzen oder zu installieren.

---

## 2. Projekt- und Ordnerstruktur

### A) Entwicklungs-Repository (`PointAndClickAdventureSchmiede/`)
```text
PointAndClickAdventureSchmiede/
├── ARCHITEKTUR.md                   # Diese Datei (Architektur, Datenmodell, Risiken)
├── BENUTZERANLEITUNG.md             # Einfache deutschsprachige Anleitung für Anwender
├── PROJECT_STATUS.md                # Fortschritt, Tests, offene Aufgaben, bekannte Fehler
├── FONTS_LICENSES.txt               # Lizenzübersicht der 42 integrierten Schriften (SIL OFL / Apache 2.0)
├── app/                             # Godot-4.8-Projekt
│   ├── project.godot                # Projektkonfiguration (Compatibility, Deutsch)
│   ├── export_presets.cfg           # Export-Presets für Maker + reinen AdventurePlayer
│   ├── assets/fonts/                # 42 fest eingebundene, lizenzfreie TrueType-Schriften
│   ├── data/                        # Ohne Neukompilieren erweiterbare Vorlagen & Bibliotheken
│   │   ├── fonts_catalog.json       # Katalog & Genre-Zuordnung der 42 Schriften
│   │   ├── audio_categories.json    # Kategorien für Geräusche, Umgebung, Musik, Rätsel
│   │   └── voice_profiles/
│   │       └── default_profiles.json # Erweiterbare Stimmenprofile (v1.0 Katalog / v2.0 Generator)
│   ├── src/
│   │   ├── core/                    # Datenmodelle, Projekt-I/O, Schriften, Settings, Backups
│   │   │   ├── app_constants.gd     # Portable Pfade (./Projekte/, ./config/, ./fonts/)
│   │   │   ├── font_manager.gd      # 42 Schriften + eigene .ttf/.otf + .pncpack-Loader
│   │   │   ├── editor_settings.gd   # Portabel: Schriftgröße, Schrift, Auto-Save, Backups, Maximiert
│   │   │   ├── game_package.gd      # Ein-Datei-Archiv (game_data.pncpack)
│   │   │   ├── cave_escape_sample_builder.gd # 3-Raum-Escape-Beispiel inkl. PNG-Generator
│   │   │   ├── id_generator.gd
│   │   │   ├── project_schema.gd
│   │   │   ├── project_repository.gd # Projekt-I/O + rotierende Backups (_backups/)
│   │   │   ├── recent_projects.gd   # Portabel: letzte Projekte für Schnellstart
│   │   │   ├── project_manager.gd   # Autoload-Singleton
│   │   │   └── state_schema.gd
│   │   ├── audio/                   # Erweiterbare Audio- & Stimmenprofil-Verwaltung
│   │   │   ├── audio_catalog_schema.gd
│   │   │   └── audio_asset_manager.gd      # WAV/OGG/MP3-Loader, Text-Sync, Basis-SFX & Stimmenprofile
│   │   ├── runtime/                 # Eigenständige Spiel-Laufzeit & Aktionssperre
│   │   │   ├── action_lock_manager.gd
│   │   │   ├── runtime_bootstrap.gd        # Strikte Trennung Maker vs. reiner AdventurePlayer
│   │   │   ├── display_settings_helper.gd  # 1024×768 bis 4K, Vollbild/Fenster & 4:3-Schutz
│   │   │   ├── adventure_session.gd        # Vollständige Spielsitzung (Kapitel, Testmodus, Saves)
│   │   │   ├── adventure_stage_view.gd     # Wiederverwendbare spielbare 2D-Adventure-Bühne
│   │   │   ├── standalone_player.gd/.tscn  # Eigenständiger Player für exportierte Spiele (ohne Maker)
│   │   │   ├── navigation/
│   │   │   │   ├── room_navigation.gd      # A*-Wegfindung (AStarGrid2D) auf logischer Raumgröße
│   │   │   │   └── character_mover.gd      # Flüssige Bewegung, 4 Richtungen & Tiefen-Sortierung
│   │   │   ├── inventory/
│   │   │   │   └── inventory_service.gd    # Inventar, Verbrauch, Verlust/Wiederfinden, Licht & Kombinieren
│   │   │   ├── logic/
│   │   │   │   ├── condition_evaluator.gd  # UND/ODER-Bedingungen auf Global- & Raumzuständen
│   │   │   │   ├── dialog_runner.gd        # Dialogausführung, Farben, Blickrichtungen & Sperre
│   │   │   │   └── interaction_engine.gd   # Zentrale Aktionen, Wenn-Dann-Regeln & verzögerte Aktionen
│   │   │   ├── puzzle/
│   │   │   │   └── puzzle_engine.gd        # Reihenfolge- & Sockel-/Kristallrätsel (streng raumisoliert)
│   │   │   ├── cutscene/
│   │   │   │   └── cutscene_runner.gd      # Zeitleisten-Ausführung, Trigger & Spielerkontroll-Sperre
│   │   │   └── save/
│   │   │       └── save_manager.gd         # 12 Spielstände, sichere Speicher-Regel & Test-Snapshots/Auto-Save
│   │   ├── ui/                      # Deutsche Benutzeroberfläche (Startbildschirm & Hauptfenster)
│   │   │   ├── main_shell.gd / .tscn
│   │   │   ├── start_screen.gd / .tscn
│   │   │   ├── new_project_dialog.gd / .tscn
│   │   │   ├── workspace_shell.gd / .tscn
│   │   │   ├── project_overview_panel.gd / .tscn
│   │   │   └── stage_placeholder_panel.gd / .tscn
│   │   ├── editors/                 # Modulare Editoren (Ausbaustufen 2 bis 9 – alle aktiv)
│   │   │   ├── graphics/
│   │   │   │   └── image_asset_loader.gd   # BMP (1024x768), PNG-Alpha & Windows-.cur-Importer
│   │   │   ├── paint/
│   │   │   │   ├── paint_bitmap_font.gd    # Eingebauter Bitmap-Font inkl. Umlaute
│   │   │   │   ├── paint_document.gd       # Ebenen, Transparenz, Werkzeuge, Undo/Redo
│   │   │   │   ├── paint_canvas.gd         # Interaktive Zeichenfläche (Zoom/Pan/Vorschau)
│   │   │   │   └── paint_editor_panel.gd/.tscn
│   │   │   ├── room/
│   │   │   │   ├── room_document.gd        # Raumdaten, logical_size, Z-/Tiefensortierung, Laufbereiche
│   │   │   │   ├── room_viewport.gd        # Interaktive 2D-Raumbühne (Drag/Scale/Hotspots/A*-Testlauf)
│   │   │   │   └── room_editor_panel.gd/.tscn
│   │   │   ├── character/
│   │   │   │   ├── character_document.gd   # Spielfiguren, NPCs, 4-Richtungs- & Aktions-Animationen
│   │   │   │   ├── character_preview.gd    # Flüssige Live-Animationsvorschau
│   │   │   │   └── character_editor_panel.gd/.tscn
│   │   │   ├── item/
│   │   │   │   ├── item_document.gd        # Gegenstände, Verbrauchs-, Licht- & Kombinationsregeln
│   │   │   │   └── item_editor_panel.gd/.tscn
│   │   │   ├── dialog/
│   │   │   │   ├── dialog_document.gd      # Dialogzeilen, Farben, Blickrichtungen, Wiederholungsmodus
│   │   │   │   └── dialog_editor_panel.gd/.tscn
│   │   │   ├── event/
│   │   │   │   ├── event_document.gd       # Grafische Wenn-Dann-Regeln (UND/ODER)
│   │   │   │   └── event_editor_panel.gd/.tscn
│   │   │   ├── puzzle/
│   │   │   │   ├── puzzle_document.gd      # Reihenfolge- & Sockel-Rätsel + Konfliktprüfung
│   │   │   │   └── puzzle_editor_panel.gd/.tscn
│   │   │   ├── cutscene/
│   │   │   │   ├── cutscene_document.gd    # 20 Schritt-Typen, 7 Auslöser & Schlüsselverlust-Vorlage
│   │   │   │   └── cutscene_editor_panel.gd/.tscn
│   │   │   ├── chapter/
│   │   │   │   ├── chapter_document.gd     # Mehrere Kapitel (je Prolog, Räume, Epilog, Folgekapitel)
│   │   │   │   └── chapter_editor_panel.gd/.tscn
│   │   │   ├── testing/
│   │   │   │   └── test_mode_panel.gd/.tscn # Live-Testmodus, Direktstart, Auto-Saves & 12 Spielstände
│   │   │   ├── ui_style/
│   │   │   │   ├── ui_style_document.gd    # Mehrere Inventar-/Aktionsleisten-Schablonen & .cur-Mauszeiger
│   │   │   │   ├── ui_style_preview.gd     # Live-Vorschau der Schablone (Fächer, Rahmen, Tooltip)
│   │   │   │   └── ui_style_editor_panel.gd/.tscn
│   │   │   ├── audio/
│   │   │   │   └── audio_editor_panel.gd/.tscn # WAV/OGG/MP3, Titel-/Prolog-Musik, 3 Lautstärken & Profile
│   │   │   └── export/
│   │   │       ├── export_manager.gd       # Eigenständiger Windows-10/11-Export (game_data + .exe)
│   │   │       └── export_panel.gd/.tscn   # Darstellung (bis 4K/Vollbild) & Export-Assistent
│   ├── export_presets.cfg           # Godot-4.8-Export-Vorgaben (Windows 64-Bit & Linux optional)
│   └── tests/                       # Automatisierte Headless-Tests (Godot 4.8)
│       ├── run_tests.gd
│       ├── test_stage2_graphics_and_rooms.gd
│       ├── test_stage3_characters_and_navigation.gd
│       ├── test_stage4_items_and_inventory.gd
│       ├── test_stage5_dialogs_and_events.gd
│       ├── test_stage6_puzzles.gd
│       ├── test_stage7_cutscenes.gd
│       ├── test_stage8_chapters_saves_and_testmode.gd
│       ├── test_stage9_audio_and_export.gd
│       └── test_update11_comfort_features.gd
└── templates/                       # (Ab Stufe 9) Export-Vorlagen für eigenständige Windows-Spiele
```

### B) Gespeichertes Benutzer-Adventure (Datenformat auf Festplatte)
Jedes erstellte Adventure liegt in einem eigenen, klar lesbaren Ordner:
```text
<AdventureOrdner>/
├── project.pnc.json                 # Zentrale Projektdatei (Metadaten, Einstellungen, Schema-Version)
├── chapters/chapters.json           # Kapitel mit eigenem Prolog, Raumliste und Epilog
├── rooms/                           # Ein JSON pro Raum (z. B. room_hoehlenkammer.json)
├── items/items.json                 # Alle Gegenstände inkl. Verbrauchs-, Verlust- & Lichtregeln
├── characters/characters.json       # Spielfiguren, NPCs, Textfarben, Richtungs-Animationen
├── dialogs/dialogs.json             # Grafische Dialogbäume/-zeilen inkl. Blickrichtung & Audio-Link
├── events/events.json               # Zentrale Wenn-Dann-Ereignisse & Regelsets
├── puzzles/puzzles.json             # Reihenfolge-Rätsel, Sockel-/Kristallrätsel usw.
├── cutscenes/cutscenes.json         # Zeitleisten-Zwischensequenzen
├── variables/variables.json         # Zentrale Definition globaler & raumbezogener Zustände
├── audio/
│   ├── audio_library.json           # Projekt-Katalog (SFX, Umgebung, Musik, Sprachdateien)
│   ├── voice_profiles.json          # Projektspezifische & angepasste Stimmenprofile
│   ├── sfx/                         # Geräusche (Schritte, Rascheln, Türen, Gewitter, ...)
│   ├── ambience/                    # Umgebungsgeräusche (Wind, Wasser, ...)
│   ├── music/                       # Titelmusik, Prolog-, Kapitel- & Zwischensequenzmusik
│   └── voice/                       # Nachträglich ergänzbare Sprachdateien (WAV/OGG/MP3)
├── assets/
│   ├── backgrounds/                 # Raum-Hintergründe (BMP 1024x768, PNG, ...)
│   ├── objects/                     # Möbel, Gegenstände, transparente Vordergründe
│   ├── characters/                  # Einzelbilder für Figurenanimationen
│   ├── cursors/                     # Benutzerdefinierte Cursor (z. B. Schaue.cur / PNG)
│   └── ui/                          # Inventar-Symbole & Oberflächengrafiken
└── saves/
    ├── slots/                       # 12 reguläre Spieler-Speicherplätze (slot_01.json ... slot_12.json)
    └── test_snapshots/              # Beliebige Testmodus-Schnellspeicherpunkte & Auto-Saves
```

---

## 3. Modulübersicht und Aufgaben

| Modul | Pfad | Aufgabe | Ausbaustufe |
| :--- | :--- | :--- | :--- |
| **Core / Schema** | `src/core/project_schema.gd` | Definiert und validiert alle versionierten Datenstrukturen (Projekt, Kapitel, Raum, Item, Figur, Dialog, Rätsel, Sequenz, Audio, Test-Konfig). | Stufe 1 |
| **Core / Repository** | `src/core/project_repository.gd` | Erstellt, lädt, speichert und sichert komplette Maker-Projekte auf der Festplatte (inkl. atomarem Schreiben & Backup-Schutz). | Stufe 1 |
| **Core / ProjectManager** | `src/core/project_manager.gd` | Zentraler Autoload-Dienst: hält das geöffnete Projekt, verwaltet Änderungsstatus (`is_dirty`) und sendet UI-Signale. | Stufe 1 |
| **Core / StateSchema** | `src/core/state_schema.gd` | Streng getrennte Datenstruktur für `global_state` und `room_states[room_id]`, 12 Spielstände und Testmodus-Snapshots/Auto-Saves. | Stufe 1 (Fundament) / Stufe 8 |
| **Audio- & Stimmenkatalog** | `src/audio/audio_catalog_schema.gd`, `data/` | Erweiterbare JSON-Kataloge für Geräusche, Musik und Stimmenprofile (ohne Neukompilieren erweiterbar; Schnittstelle für v2.0 Sprach-Generator). | Stufe 1 (Fundament) / Stufe 9 / v2.0 |
| **Runtime / Aktionssperre** | `src/runtime/action_lock_manager.gd` | Verhindert Doppelaktionen während Dialogen, Sequenzen, Animationen oder Raumwechseln – mit sicherem Notfall-Reset bei Fehlern. | Stufe 1 (Fundament) / Stufe 5 |
| **UI-Shell (Deutsch)** | `src/ui/` | Startbildschirm, Neuer-Projekt-Assistent, 12-Bereiche-Navigation und Projekt-Übersicht in einfacher deutscher Sprache. | Stufe 1 |
| **Grafik- & Zeicheneditor** | `src/editors/paint/` | Ebenen-Zeicheneditor (Stift, Pinsel, Radierer, Füllen, Formen, Pipette, Text, Zoom, Undo/Redo, Transparenz) + BMP/PNG-Import. | Stufe 2 |
| **Szenen- & Raumeditor** | `src/editors/room/` | Hintergründe, Möbel, Vordergründe, Z-Sortierung, Hotspots, Laufbereiche, Hindernisse. | Stufe 2 & 3 |
| **Figuren & Wegfindung** | `src/editors/character/`, `src/runtime/navigation/` | Einzelbild-Animationen (4+ Richtungen), A*-Wegfindung, flüssige Bewegung, Vordergrundverdeckung. | Stufe 3 |
| **Gegenstände & Inventar** | `src/editors/item/`, `src/runtime/inventory/` | Verbrauchsregeln, Verlieren & Wiederfinden, Licht-/Ladungseigenschaften, Kombinieren & Übergeben. | Stufe 4 |
| **Dialoge & Bedingungen** | `src/editors/dialog/`, `src/editors/event/` | Visueller Dialogeditor (Farben, Blickrichtung, Audio-Sync) & Wenn-Dann-Bedingungseditor (UND/ODER). | Stufe 5 |
| **Rätselsystem** | `src/editors/puzzle/`, `src/runtime/puzzle/` | Reihenfolge-Rätsel (inkl. Regelkonflikt-Warnung) & Sockel-/Kristallrätsel (Größe vs. Position, Fixierung). | Stufe 6 |
| **Zwischensequenzen** | `src/editors/cutscene/`, `src/runtime/cutscene/` | Einfache Schritt-Zeitleiste (Laufen, Sprechen, Ein-/Ausblenden, Verlust, Ton, Szenenwechsel). | Stufe 7 |
| **Kapitel, Testmodus & Saves** | `src/editors/chapter/`, `src/runtime/save/` | Kapitel (Prolog → Adventure → Epilog), Teststartpunkte, Direkt- & Auto-Snapshots im Testmodus, 12 Spielstände. | Stufe 8 |
| **Audio & Windows-Export** | `src/editors/audio/`, `src/editors/export/` | Sprachdateien (WAV/OGG/MP3), SFX-/Musik-Bibliothek, Vollbild/Skalierung, eigenständiger Windows-Export (`game_data.pncpack` oder `game_data/`). | Stufe 9 / Update 1.2 |
| **Core / GamePackage** | `src/core/game_package.gd` | Packt exportierte Adventures in eine einzige `game_data.pncpack`-Datei (`ZIPPacker`/`ZIPReader`) und lädt Figuren-Gehanimationen, Gegenstände & Mauszeiger beim Spielstart einmalig in den RAM-Cache. | Update 1.2 |

---

## 4. Datenmodell (Schema Version 1)

Alle Dateien tragen `"schema_version": 1`, damit spätere Versionen (z. B. 2.0) ältere Projekte automatisch migrieren können.

### 4.1 Projekt (`project.pnc.json`)
```json
{
  "schema_version": 1,
  "maker_version": "1.0.0",
  "project_id": "proj_...",
  "title": "Mein Adventure",
  "author": "",
  "description": "",
  "language": "de",
  "art_style": "cartoon",
  "display": {
    "resolution": [1920, 1080],
    "fullscreen": false,
    "aspect_mode": "keep_with_bars",
    "support_legacy_4_3": true
  },
  "audio_settings": {
    "voice_enabled": false,
    "default_text_duration_sec": 3.5,
    "sync_text_to_voice": true,
    "title_music_id": ""
  },
  "test_mode_settings": {
    "auto_save_on_room_change": true,
    "auto_save_on_major_event": true,
    "max_auto_snapshots": 50
  },
  "save_slot_count": 12,
  "start_chapter_id": "chap_01"
}
```

### 4.2 Raum (`rooms/<room_id>.json`)
```json
{
  "id": "room_hoehlenkammer",
  "chapter_id": "chap_02",
  "name": "Höhlenkammer",
  "background_image": "assets/backgrounds/hoehlenkammer.png",
  "default_ambience_id": "",
  "default_music_id": "",
  "is_dark": false,
  "required_light_level": 0,
  "layers": [
    { "id": "layer_bg", "name": "Hintergrund", "z_index": 0, "opacity": 1.0, "visible": true },
    { "id": "layer_mid", "name": "Möbel & Objekte", "z_index": 10, "opacity": 1.0, "visible": true },
    { "id": "layer_fg", "name": "Vordergrund", "z_index": 20, "opacity": 1.0, "visible": true }
  ],
  "objects": [
    {
      "id": "obj_muellhaufen",
      "name": "Müllhaufen",
      "image": "assets/objects/muellhaufen.png",
      "position": [420, 510],
      "scale": [1.0, 1.0],
      "z_index": 15,
      "opacity": 0.75,
      "visible_by_default": true,
      "interaction_polygon": [],
      "examine_mode": "two_step",
      "auto_reveal_delay_sec": 1.5,
      "default_state": 0
    }
  ],
  "walkable_polygons": [],
  "obstacle_polygons": [],
  "exits": [],
  "spawn_points": { "default": [640, 540] }
}
```

### 4.3 Gegenstand (`items/items.json`)
```json
{
  "id": "item_schluessel",
  "name": "Alter Schlüssel",
  "icon": "assets/ui/item_schluessel.png",
  "scene_image": "assets/objects/item_schluessel.png",
  "description": "Ein schwerer Messingschlüssel.",
  "initial_location": { "type": "room", "room_id": "room_eingang", "position": [300, 480] },
  "initial_state": "in_room",
  "hidden_by_default": false,
  "reveal_requirements": { "min_light_level": 0, "required_flag": "" },
  "reusable": true,
  "consume_on_use": false,
  "keep_in_inventory": true,
  "can_combine": true,
  "can_give_to_npc": true,
  "can_be_lost": true,
  "recoverable_after_loss": true,
  "properties": {
    "emits_light": false,
    "light_strength": 0,
    "charge": 0,
    "max_charge": 0,
    "rechargeable": false,
    "recharge_condition_id": ""
  }
}
```

### 4.4 Figur / NPC (`characters/characters.json`)
```json
{
  "id": "char_trollwaechter_1",
  "name": "Trollwächter 1",
  "is_playable": false,
  "text_color": "#88E070",
  "voice_profile_id": "voice_fantasy_troll_tief",
  "default_facing": "front",
  "animations": {
    "idle_front": { "frames": [], "fps": 6.0, "loop": true },
    "walk_left": { "frames": [], "fps": 8.0, "loop": true },
    "walk_right": { "frames": [], "fps": 8.0, "loop": true },
    "walk_front": { "frames": [], "fps": 8.0, "loop": true },
    "walk_back": { "frames": [], "fps": 8.0, "loop": true },
    "talk": { "frames": [], "fps": 8.0, "loop": true }
  }
}
```
*Wichtig:* Jeder NPC besitzt eine eigene eindeutige ID (z. B. `char_trollwaechter_1` strikt getrennt von `char_troll_2`).

### 4.5 Dialog (`dialogs/dialogs.json`)
```json
{
  "id": "dlg_orakel_troll",
  "title": "Gespräch über Trollwächter 1",
  "repeat_mode": "sequence",
  "nodes": [
    {
      "id": "node_01",
      "speaker_id": "char_lukas",
      "text": "Im Gewölbe blockiert ein Trollwächter den Weg!",
      "text_color_override": "",
      "display_mode": "speech_bubble",
      "label_position": [640, 120],
      "duration_sec": 3.5,
      "voice_audio_file": "",
      "voice_profile_override": "",
      "speaker_facing": "look_at_target",
      "facing_target_id": "char_orakel",
      "other_facings": [
        { "character_id": "char_orakel", "facing": "look_at_target", "target_id": "char_lukas" }
      ],
      "animation": "talk",
      "sfx_id": "",
      "conditions": [],
      "actions": []
    }
  ]
}
```

### 4.6 Rätsel (`puzzles/puzzles.json`)
- **Typ `sequence` (Säulen-Rätsel):** `target_sequence` (z. B. `L,L,L,R,R,L,R,R,R,R,L,L,L,R,R`), `required_clue_flags`, optionale Regelprüfung (`max_consecutive_same_side: 3` zeigt im Editor eine deutliche **Regelkonflikt-Warnung**, ohne die Sequenz ungefragt zu verändern!), gestaffelte Fehlermeldungen.
- **Typ `socket_match` (Kristall-Sockel-Rätsel):** Getrennte Listen für `items` (mit `size`: `large`/`small`) und `sockets` (mit `accepted_size` und `expected_item_id`), `lock_on_correct: true`, `allow_remove_on_wrong: true`, getrennte Rückmeldungen (`wrong_size`, `wrong_socket` → „Dummp“, `correct_socket` → „Klick“, `all_solved` → „RUMMMMS“ + Fade + Tor-Zustand dauerhaft speichern).

### 4.7 Spielstand & Test-Snapshot (`saves/slots/slot_XX.json` & `saves/test_snapshots/...`)
**Kernprinzip (Schutz gegen den alten VB6-Fehler):** Die Anzeige ist niemals die Wahrheitsquelle. Beim Laden wird immer zuerst der Raum anhand `current_room_id` komplett neu aufgebaut und **ausschließlich** `room_states[current_room_id]` angewendet.

```json
{
  "schema_version": 1,
  "save_type": "player_slot",
  "slot_number": 1,
  "label": "Kapitel 2 – Höhlenkammer",
  "timestamp_utc": "2026-12-25T13:30:00Z",
  "current_chapter_id": "chap_02",
  "current_room_id": "room_hoehlenkammer",
  "player": {
    "character_id": "char_lukas",
    "position": [640, 540],
    "facing": "front",
    "inventory_item_ids": ["item_muenze"]
  },
  "global_state": {
    "flags": { "met_trollwaechter_1": true },
    "item_states": {
      "item_schluessel": {
        "status": "lost_in_room",
        "room_id": "room_finsterer_raum",
        "position": [410, 590],
        "hidden": true,
        "charge": 0
      }
    },
    "npc_states": {
      "char_trollwaechter_1": { "visible": false, "room_id": "room_gewoelbe" },
      "char_troll_2": { "visible": true, "room_id": "room_orakel_vorraum" }
    },
    "dialog_progress": {},
    "played_cutscenes": []
  },
  "room_states": {
    "room_kristallhalle": {
      "object_states": { "obj_tor": { "state": "open", "visible": true } },
      "puzzle_states": {
        "puzzle_kristalle": {
          "solved": true,
          "sockets": { "sock_1": { "item_id": "item_kristall_g1", "locked": true } }
        }
      }
    }
  }
}
```

### 4.8 Erweiterbare Stimmenprofile & Sound-Bibliothek (v1.0 & v2.0)
- `data/voice_profiles/*.json` und `<Projekt>/audio/voice_profiles.json` werden zur Laufzeit eingelesen. Neue Profile (männlich, weiblich, außerirdisch, Horror, Fantasy, Zauberer, Hexe, extrem tief, sehr hoch oder eigene Profile) können einfach im JSON ergänzt oder im Editor angelegt werden – **ohne Neukompilieren**.
- Jedes Profil enthält `id`, `name`, `category`, `pitch_shift`, `speed`, `effects` (z. B. Hall, Verzerrung, Roboter/Alien) und ein `generator_backend`-Feld für den geplanten Sprach-Dialog-Generator in Version 2.0 (oder externe KI-Tools wie Pinokio).

---

## 5. Entwicklungsplan (Ausbaustufen 1 bis 9 + Ausblick 2.0)

1. **Stufe 1 – Technisches Grundgerüst (aktuell in Arbeit):** Godot-4.8-Projekt, deutsche Oberfläche, Startbildschirm, Projekt anlegen/öffnen/speichern/laden, zuletzt geöffnete Projekte, Datenmodell, Grundgerüst für Zustände, Aktionssperre & Audio-/Stimmenkatalog, automatisierte Tests.
2. **Stufe 2 – Grafik- & Raumeditor:** BMP/PNG-Import (inkl. 1024×768), einfacher Paint-Zeicheneditor (Ebenen, Transparenz, Werkzeuge, Undo/Redo), Raumeditor (Objekte platzieren, verschieben, skalieren, Z-Ebenen).
3. **Stufe 3 – Figuren & Bewegung:** Animationseditor (4+ Richtungen), Laufbereiche & Hindernisse mit Maus zeichnen, A*-Wegfindung, flüssige Bewegung, Vordergrundüberdeckung.
4. **Stufe 4 – Gegenstände & Inventar:** Gegenstandseditor, Verbrauchs- & Kombinationsregeln, Verlieren & Wiederfinden, Dunkelheit & aufladbare Lichtquellen.
5. **Stufe 5 – Dialoge, Ereignisse & Aktionssperre:** Grafischer Dialogeditor (Farben, Blickrichtungen, Wiederholungsmodi), Wenn-Dann-Bedingungseditor (UND/ODER), harte zentrale Aktionssperre, Testfall Müllhaufen/Münze (Variante 1 & 2).
6. **Stufe 6 – Rätselsystem:** Reihenfolge-Rätsel (inkl. Konfliktwarnung bei 4× Rechts vs. max. 3×) & 7-Kristalle-/Sockel-Rätsel mit Fixierung und dauerhaftem Tor-Zustand.
7. **Stufe 7 – Zwischensequenzen:** Schritt-Zeitleiste (Laufen, Sprechen, Ausblenden, Gegenstand verlieren, Musik/SFX), Spielerkontrolle sperren/freigeben.
8. **Stufe 8 – Kapitel, Testmodus & Speicherverwaltung:** Kapitel (Prolog → Adventure → Epilog), Testmodus mit Direktstart, **Schnellspeichern an jeder Stelle & Auto-Save pro Szene**, 12 Spielstände, vollständige Raum-/Global-Trennung.
9. **Stufe 9 – Audio, Darstellung & Windows-Export:** Sprachdateien (WAV/OGG/MP3) + Text-Synchronisierung, Geräusch-/Musik-Zuweisung (Prolog, Sequenzen, Aktionen), 720p–4K + 4:3-Skalierung, Vollbild, **eigenständiger Windows-Export (`Spielname.exe`)**.
10. **Ausblick Version 2.0:** Umfangreiche eingebaute Sound-Effekt-Bibliothek (erweiterbar) und integrierter/ankoppelbarer Sprach-Dialog-Generator mit Stimmenprofilen.

---

## 6. Technische Risiken und ehrliche Einschränkungen

1. **Windows 7 wird von Godot 4.8 nicht unterstützt:** Fokus liegt bewusst auf **Windows 10 und Windows 11+** (64-Bit). Kompatibilität zu Windows 7 wird ausdrücklich nicht behauptet.
2. **Alte `.cur`-Dateien in Godot:** Godot lädt PNG/BMP/TGA nativ, klassische Windows-`.cur`-Dateien enthalten jedoch einen speziellen ICO/CUR-Header mit Hotspot-Koordinaten. Lösung: Ab Stufe 2 integrieren wir einen kleinen, sauberen `.cur`-Importer in GDScript, der BMP/PNG-Daten plus Hotspot-Koordinaten direkt aus `.cur`-Dateien (wie `Schaue.cur`) ausliest und für Godot als Mauszeiger verwendbar macht.
3. **MP3/OGG/WAV-Laufzeit-Import:** Godot 4 kann externe `.wav`, `.ogg` und `.mp3`-Dateien zur Laufzeit direkt aus dem Benutzer-Projektordner laden (`AudioStreamWAV` / `AudioStreamOggVorbis.load_from_file` / `AudioStreamMP3`), wobei WAV und OGG am robustesten sind; MP3 wird in Stufe 9 sauber mitgetestet.
4. **Integrierter Zeicheneditor vs. Profi-Grafikprogramm:** Der eingebaute Paint-Editor deckt alle geforderten Grundwerkzeuge mit Ebenen und Transparenz stabil ab; für sehr große 4K-Leinwände optimieren wir das Pixel-Zeichnen über `Image`/`ImageTexture` mit begrenztem Undo-Stack, damit der Arbeitsspeicher moderat bleibt.
5. **Windows-Export aus Linux-Umgebung:** Für den späteren Export einer fertigen `.exe` (Stufe 9) werden die offiziellen Godot-4.8-Export-Templates benötigt. Solange diese geladen sind, kann der Export direkt automatisiert werden; ansonsten kann das Projekt jederzeit 1:1 in Godot 4.8 unter Windows geöffnet und exportiert werden.
