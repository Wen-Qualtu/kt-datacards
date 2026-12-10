"""Publish the shared tools (KT UI Extender board, Command Node + its loader,
Kill Team Spawner, KT Move / KT Targeting nodes, card tools) and their saved objects.

Default (ACC): build from the current sources for the active git branch (or
--branch X) into acc/:
  acc/_generic-tts-objects/   scripts, loader, icons and meshes the objects download
  acc/objects/                "(acc)" saved objects pointing at that folder on the branch
Push the branch first: the objects download their logic from it. Nothing in
output/ is touched, so live tables never see these files, even after a merge.

--promote (the big release only, on main): write the same build to prod,
output/_generic-tts-objects, with objects pointing at main. Every table's
self-updating objects pick it up on their next load / first use.

Card boxes are left to generate_tts; they always point at prod's card tools
(the ACC spawner points the boxes it spawns at acc/)."""

from __future__ import annotations

import argparse
import re
import subprocess
from pathlib import Path

from pipeline.steps.tts_impl import (write_command_node_loader, write_generic_saved_objects,
                                     write_ktui_extender_static, write_ktui_model_scripts)

ROOT = Path(__file__).resolve().parents[1]


def current_branch() -> str:
    return subprocess.check_output(["git", "-C", str(ROOT), "rev-parse", "--abbrev-ref", "HEAD"], text=True).strip()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--branch", help="branch the ACC objects point at (default: the active branch)")
    parser.add_argument("--promote", action="store_true", help="write prod (output/) for main: the big release")
    args = parser.parse_args()
    config = ROOT / "config"
    if args.promote:
        if args.branch not in (None, "main") or current_branch() != "main":
            parser.error("--promote publishes prod for main: run it on main, without --branch")
        output = ROOT / "output"
        print(f"Wrote {write_ktui_extender_static(config, output, 'main', promote=True)}")
        print(f"Wrote {write_command_node_loader(config, output, promote=True)}")
        print(f"Wrote {write_ktui_model_scripts(config, output, promote=True)}")
        for path in write_generic_saved_objects(config, output, "main", promote=True):
            print(f"Wrote {path.relative_to(ROOT).as_posix()}")
        return
    branch = args.branch or current_branch()
    if branch in ("main", "HEAD") or not re.fullmatch(r"[A-Za-z0-9._/-]+", branch):
        parser.error(f"ACC objects need a pushed branch other than main (got {branch!r}); "
                     "use --promote to publish prod")
    acc = ROOT / "acc"
    print(f"Wrote {write_ktui_extender_static(config, acc, branch)}")
    print(f"Wrote {write_command_node_loader(config, acc)}")
    for path in write_generic_saved_objects(config, acc, branch, acc / "objects"):
        print(f"Wrote {path.relative_to(ROOT).as_posix()}")
    print(f"ACC objects point at {branch}: push it, then copy acc/objects/ to Saved Objects\\ACC.")


if __name__ == "__main__":
    main()
