"""Promote acc to main (players' tables), or rewrite generated links by hand.

    python -m tools.promote [--push]                  # acc -> main
    python -m tools.promote rewrite --from main --to acc

Promote: on main, a merge commit of origin/acc whose files are exactly acc's,
with acc's links in output/ rewritten to main and the shared saved objects'
"(acc)" names dropped. So main is always "acc + the
link rewrite": no merge conflicts, and the history shows every promotion.
Run it in a clean checkout (the "Promote acc to main" workflow does). It
checks out main; --push pushes it to a promote/<acc sha> branch and opens a DRAFT
pull request into main. It is never merged automatically: a mistake reaches
every player's table, so a person reviews it, marks it ready and merges it. Stdlib, git and
the GitHub CLI (gh) only.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from pipeline.utils.url_branch import ACC, MAIN, rewrite_links, strip_acc_names  # noqa: E402


def _gh(root: Path, *args: str) -> None:
    subprocess.run(["gh", *args], cwd=root, check=True)


def promote(push: bool, remote: str = "origin", root: Path = ROOT) -> str:
    def git(*args: str, capture: bool = False) -> str:
        result = subprocess.run(["git", "-C", str(root), *args], check=True, text=True, capture_output=capture)
        return result.stdout.strip() if capture else ""

    if git("status", "--porcelain", "--untracked-files=no", capture=True):
        raise SystemExit("The checkout has uncommitted changes: promote from a clean checkout.")
    git("fetch", remote, ACC, MAIN)
    source = git("rev-parse", f"{remote}/{ACC}", capture=True)
    git("checkout", "-B", MAIN, f"{remote}/{MAIN}")
    # Record acc as a parent, then make the files exactly acc's.
    git("merge", "--no-ff", "--no-commit", "-s", "ours", source)
    git("read-tree", "-u", "--reset", source)
    changed = rewrite_links(root, ACC, MAIN)
    changed += strip_acc_names(root)
    # -u, not -A: untracked local files (drafts, scratch) must never reach main.
    git("add", "-u")
    title = f"Promote acc {source[:9]} to main"
    body = f"main = acc {source} with its links rewritten to main ({len(changed)} files)."
    git("commit", "-m", title, "-m", body)
    if push:
        branch = f"promote/{source[:9]}"
        git("push", "-f", remote, f"HEAD:refs/heads/{branch}")
        _gh(root, "pr", "create", "--draft", "--base", MAIN, "--head", branch, "--title", title,
            "--body", body + "\n\nReview before merging: this reaches every player's table.")
    return source


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command")
    rewrite = sub.add_parser("rewrite", help="rewrite generated links in output/ (e.g. when seeding acc)")
    rewrite.add_argument("--from", dest="src", required=True)
    rewrite.add_argument("--to", dest="dst", required=True)
    parser.add_argument("--push", action="store_true", help="open the promotion as a draft pull request into main (never merged automatically)")
    args = parser.parse_args()
    if args.command == "rewrite":
        changed = rewrite_links(ROOT, args.src, args.dst)
        print(f"Rewrote {args.src} -> {args.dst} links in {len(changed)} files")
        return
    source = promote(args.push)
    print(f"Promoted acc {source[:9]} to main" + (" and pushed" if args.push else " (not pushed)"))


if __name__ == "__main__":
    main()
