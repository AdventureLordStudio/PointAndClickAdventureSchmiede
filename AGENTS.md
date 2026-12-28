# Projektregeln – Point&Click Adventure Schmiede

## Automatische Versionsnummer (Pflichtregel bei jedem Build/Update)
- Die zentrale Versionsnummer liegt in `app/version.json` (`major`, `minor`, `patch`).
- Der Fenstertitel der Anwendung lautet immer automatisch:
  `Point&Click Adventure Schmiede v<major>.<minor>.<patch>`
  (ausgelesen über `AppConstants.get_app_title()` aus `res://version.json`).
- **Verbindliche Regel für jeden neuen Build / Änderungsdurchlauf:**
  Vor jedem neuen Build oder Release muss `patch` automatisch um `+1` hochgezählt werden (`v2.0.5` → `v2.0.6` → `v2.0.7` usw.).
  Dafür steht das Hilfsskript `scripts/bump_version.py` bereit:
  ```bash
  python3 scripts/bump_version.py
  ```
  Es erhöht `patch` in `app/version.json` um `+1` und synchronisiert automatisch `app/project.godot`, `app/src/core/app_constants.gd` sowie den Standard-Tag in `.github/workflows/build-windows-release.yml`.

## Weitere Grundregeln
- Alle Texte in der Benutzeroberfläche bleiben in einfachem, klarem Alltagsdeutsch.
- Bestehende funktionierende Werkzeuge, Layouts und Tests müssen erhalten bleiben.
- Keine urheberrechtlich geschützten Marken-, Figuren- oder Schriftartnamen im Code, in Beispielprojekten oder Tests verwenden.
