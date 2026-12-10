"""Package our KTUI extender board (a copy of the base table's "UI Extender + Tools"
board running our script) as a Tabletop Simulator saved object.

The saved board points at the extender manifest on the chosen branch and updates
itself from it (see docs/ktui-extender.md). `generate_tts` writes the main build
to output/_generic-tts-objects; use this for branch builds."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

from pipeline.utils.tts_saved_objects import build_extender_board, build_extender_save, dump_save

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / "config"
DEFAULT_OUTPUT = ROOT / "acc" / "objects" / "ktui-extender.json"


def build_board(branch: str) -> dict:
    return build_extender_board(CONFIG, branch)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--branch", default="main")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9._/-]+", args.branch):
        parser.error("branch must contain only letters, numbers, '.', '_', '-' or '/'")
    save = build_extender_save(CONFIG, args.branch)
    args.output.write_text(dump_save(save), encoding="utf-8")
    print(f"Created {args.output} ({save['SaveName']})")


if __name__ == "__main__":
    main()
