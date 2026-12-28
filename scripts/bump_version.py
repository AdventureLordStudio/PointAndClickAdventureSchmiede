#!/usr/bin/env python3
"""Erhöht patch in app/version.json automatisch um +1 und synchronisiert
project.godot, app_constants.gd und den Windows-Release-Workflow."""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION_FILE = ROOT / "app" / "version.json"
PROJECT_GODOT = ROOT / "app" / "project.godot"
APP_CONSTANTS = ROOT / "app" / "src" / "core" / "app_constants.gd"
WORKFLOW = ROOT / ".github" / "workflows" / "build-windows-release.yml"


def main() -> int:
    data = json.loads(VERSION_FILE.read_text(encoding="utf-8"))
    if "--set" in sys.argv:
        idx = sys.argv.index("--set")
        parts = [int(x) for x in sys.argv[idx + 1].lstrip("v").split(".")]
        data["major"], data["minor"], data["patch"] = parts[0], parts[1], parts[2]
    elif "--sync-only" not in sys.argv:
        data["patch"] = int(data.get("patch", 0)) + 1

    major = int(data["major"])
    minor = int(data["minor"])
    patch = int(data["patch"])
    ver_num = f"{major}.{minor}.{patch}"
    ver_tag = f"v{ver_num}"
    title = f"Point&Click Adventure Schmiede {ver_tag}"

    VERSION_FILE.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")

    # project.godot synchronisieren
    pg = PROJECT_GODOT.read_text(encoding="utf-8")
    pg = re.sub(r'config/name="[^"]*"', f'config/name="{title}"', pg)
    pg = re.sub(r'config/version="[^"]*"', f'config/version="{ver_num}"', pg)
    PROJECT_GODOT.write_text(pg, encoding="utf-8")

    # app_constants.gd Fallback-Konstanten synchronisieren
    ac = APP_CONSTANTS.read_text(encoding="utf-8")
    ac = re.sub(r'const APP_RELEASE := "[^"]*"', f'const APP_RELEASE := "{ver_tag}"', ac)
    ac = re.sub(r'const APP_VERSION := "[^"]*"', f'const APP_VERSION := "{ver_num}"', ac)
    ac = re.sub(r'const APP_TITLE := "[^"]*"', f'const APP_TITLE := "{title}"', ac)
    ac = re.sub(r'const APP_SHORT_TITLE := "[^"]*"', f'const APP_SHORT_TITLE := "Adventure Schmiede {ver_tag}"', ac)
    APP_CONSTANTS.write_text(ac, encoding="utf-8")

    # Workflow-Standardtag synchronisieren
    if WORKFLOW.exists():
        wf = WORKFLOW.read_text(encoding="utf-8")
        wf = re.sub(r'description: "Release Tag \(z\. B\. v[0-9.]+\)"', f'description: "Release Tag (z. B. {ver_tag})"', wf)
        wf = re.sub(r'default: "v[0-9.]+"', f'default: "{ver_tag}"', wf)
        WORKFLOW.write_text(wf, encoding="utf-8")

    print(f"Version aktualisiert auf {title} ({VERSION_FILE})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
