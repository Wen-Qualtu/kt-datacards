"""Package the command node Lua as a Tabletop Simulator saved object.

`generate_tts` writes the main build to output/_generic-tts-objects; use this
for dev/branch builds."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

from pipeline.utils.tts_saved_objects import build_command_node_save, build_save, dump_save  # noqa: F401

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "config" / "defaults" / "tts-script" / "command-node.lua"
DEFAULT_OUTPUT = ROOT / "acc" / "objects" / "command-node.json"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--overwrite", action="store_true")
    parser.add_argument("--branch", default="main")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9._/-]+", args.branch):
        parser.error("branch must contain only letters, numbers, '.', '_', '-' or '/'")
    save = build_command_node_save(ROOT / "config", args.branch)
    with args.output.open("w" if args.overwrite else "x", encoding="utf-8") as output:
        output.write(dump_save(save))
    print(f"Created {args.output}")


if __name__ == "__main__":
    main()