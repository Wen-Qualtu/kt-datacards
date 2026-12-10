"""Which branch the generated links point at, and rewriting them between branches.

Two permanent branches: `acc` (where everything lands and is tested on the
table) and `main` (what players' tables download). Every link the pipeline
writes into output/ (card boxes, team-urls.json, object URLs, the shared tools'
saved objects and published scripts) points at the branch it was generated
on: `main` on main, `acc` on any other branch (feature branches merge into acc).
`KT_DATACARDS_URL_BRANCH` overrides it.

`tools.promote` moves acc to main: main gets acc's files with the acc links
rewritten to main (`rewrite_links`). Stdlib only: the promote workflow runs it
without the pipeline's dependencies.
"""
from __future__ import annotations

import os
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPO_RAW = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/"
ACC, MAIN = "acc", "main"
# Generated files that carry links (binary assets are skipped).
LINK_DIRS = ("output",)
_TEXT_SUFFIXES = {".json", ".lua", ".txt", ".md", ".xml", ".yaml", ".yml", ".obj"}


def current_git_branch(root: Path = ROOT) -> str:
    try:
        return subprocess.check_output(["git", "-C", str(root), "rev-parse", "--abbrev-ref", "HEAD"],
                                       text=True, stderr=subprocess.DEVNULL).strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def url_branch(root: Path = ROOT) -> str:
    """The branch generated links point at: main on main, acc everywhere else."""
    override = os.environ.get("KT_DATACARDS_URL_BRANCH")
    if override:
        return override
    return MAIN if current_git_branch(root) == MAIN else ACC


def _link_pattern(branch: str) -> re.Pattern:
    # Both forms the pipeline writes: .../kt-datacards/<branch>/... and .../refs/heads/<branch>/...,
    # and a base URL that ends at the branch (SPAWNER_REPO_BASE_URL = ".../refs/heads/<branch>").
    return re.compile(re.escape(REPO_RAW) + r"((?:refs/heads/)?)" + re.escape(branch) + r"(?![\w.\-])")


def rewrite_text(text: str, src: str, dst: str) -> str:
    """Point our repo's raw links at dst instead of src (other repos are untouched)."""
    return _link_pattern(src).sub(lambda m: REPO_RAW + m.group(1) + dst, text)


def rewrite_links(root: Path, src: str, dst: str, dirs: tuple[str, ...] = LINK_DIRS) -> list[Path]:
    """Rewrite src links to dst in the generated text files under root/dirs.
    Returns the files that changed. Keeps each file's line endings and bytes
    otherwise identical."""
    pattern = _link_pattern(src)
    changed = []
    for folder in dirs:
        base = root / folder
        if not base.is_dir():
            continue
        for path in base.rglob("*"):
            if not path.is_file() or path.suffix.lower() not in _TEXT_SUFFIXES:
                continue
            data = path.read_bytes()
            try:
                text = data.decode("utf-8")
            except UnicodeDecodeError:
                continue
            if not pattern.search(text):
                continue
            path.write_bytes(rewrite_text(text, src, dst).encode("utf-8"))
            changed.append(path)
    return changed


# The shared saved objects are named "... (acc)" on acc (tts_saved_objects.acc_name).
ACC_NAME = ' (acc)"'
SAVED_OBJECTS_DIR = Path("output") / "_generic-tts-objects"


def strip_acc_names(root: Path) -> list[Path]:
    """Promote: the shared saved objects' names lose their " (acc)" suffix. Only
    plain JSON strings end in ' (acc)"'; the same text inside their (JSON-escaped)
    Lua reads ' (acc)\\"', so the scripts are untouched."""
    changed = []
    for path in sorted((root / SAVED_OBJECTS_DIR).glob("*.json")):
        text = path.read_bytes().decode("utf-8")
        if ACC_NAME in text:
            path.write_bytes(text.replace(ACC_NAME, '"').encode("utf-8"))
            changed.append(path)
    return changed


def localize_links(output_dir: Path, branch: str) -> list[Path]:
    """After generating for a branch other than main: point the links in output_dir
    that are still hardcoded to main in our scripts (fallbacks, the card box
    manager's bag URL, ...) at that branch too, so a branch's output only links to itself."""
    output_dir = Path(output_dir)
    return [] if branch == MAIN else rewrite_links(output_dir.parent, MAIN, branch, (output_dir.name,))
