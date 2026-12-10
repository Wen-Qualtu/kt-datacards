"""Publish the shared tools (KT UI Extender board, Command Node + its loader,
Kill Team Spawner, KT Move / KT Targeting nodes, card tools) and their saved
objects into output/_generic-tts-objects, with links to the branch they're
built for: acc on any branch but main (KT_DATACARDS_URL_BRANCH overrides).

Use it instead of a full generate_tts run when only the shared tools changed
(generate_tts hashes every tts-script file, so it would re-run all teams).
Objects for acc are named "(acc)". main is never built: it only changes by
promoting acc (tools/promote.py, the "Promote acc to main" workflow)."""

from __future__ import annotations

import argparse
from pathlib import Path

from pipeline.steps.tts_impl import (write_command_node_loader, write_generic_saved_objects,
                                     write_ktui_extender_static, write_ktui_model_scripts)
from pipeline.utils.url_branch import MAIN, localize_links, url_branch

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter).parse_args()
    branch = url_branch()
    if branch == MAIN:
        raise SystemExit("main only changes by promoting acc (python -m tools.promote): "
                         "build the shared tools on acc or a branch merging into it.")
    config, output = ROOT / "config", ROOT / "output"
    print(f"Wrote {write_ktui_extender_static(config, output, branch)}")
    print(f"Wrote {write_command_node_loader(config, output)}")
    print(f"Wrote {write_ktui_model_scripts(config, output)}")
    for path in write_generic_saved_objects(config, output, branch):
        print(f"Wrote {path.relative_to(ROOT).as_posix()}")
    changed = localize_links(output, branch)
    print(f"Links point at {branch} ({len(changed)} file(s) updated). Push, then copy the "
          "\"(acc)\" objects from output/_generic-tts-objects to Saved Objects\\ACC.")


if __name__ == "__main__":
    main()
