"""Write the shared saved objects (KT UI Extender board, Command Node, Kill Team
Spawner, KT Move / KT Targeting nodes) plus the scripts, icons and meshes they
download (output/_generic-tts-objects/scripts/, icons/, meshes/). Use this
instead of a full generate_tts run when only the shared tools changed:
generate_tts hashes every tts-script file, so it would re-run all teams. Also writes the Command Node's command-node-loader.lua.
Card boxes and ktui-model-scripts.json are left to generate_tts.

--branch main (default) writes the prod objects to output/_generic-tts-objects.
Any other branch writes ACC test objects, pointing at that branch, to
acc/<branch>/ (never into output/, which is prod). Push the branch first: the
objects download their logic from it."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

from pipeline.steps.tts_impl import write_command_node_loader, write_generic_saved_objects, write_ktui_extender_static

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--branch", default="main")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9._/-]+", args.branch):
        parser.error("branch must contain only letters, numbers, '.', '_', '-' or '/'")
    config, output = ROOT / "config", ROOT / "output"
    print(f"Wrote {write_ktui_extender_static(config, output)}")
    print(f"Wrote {write_command_node_loader(config, output)}")
    target = None if args.branch == "main" else ROOT / "acc" / args.branch.replace("/", "-")
    for path in write_generic_saved_objects(config, output, args.branch, target):
        print(f"Wrote {path.relative_to(ROOT).as_posix()}")


if __name__ == "__main__":
    main()
