"""Write the shared saved objects (KT UI Extender board, Command Node, Kill Team
Spawner, KT Move / KT Targeting nodes) to output/_generic-tts-objects. They are thin
objects that download their logic, so this is only needed when the objects themselves
change (buttons, image, URLs)."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

from pipeline.steps.tts_impl import write_generic_saved_objects

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--branch", default="main")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9._/-]+", args.branch):
        parser.error("branch must contain only letters, numbers, '.', '_', '-' or '/'")
    for path in write_generic_saved_objects(ROOT / "config", ROOT / "output", args.branch):
        print(f"Wrote {path}")


if __name__ == "__main__":
    main()
