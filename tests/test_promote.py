"""acc -> main: generated links follow the branch, and promoting rewrites them."""

import subprocess

from pipeline.utils.url_branch import localize_links, rewrite_links, rewrite_text
from tools.promote import promote

RAW = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/"


def test_rewrite_only_touches_our_repo_links():
    text = (f'"{RAW}acc/output/x.png?v=1" "{RAW}refs/heads/acc/output/_generic-tts-objects/a.lua" '
            '"https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/acc/x.png" '
            f'"{RAW}accent/output/y.png" "branch acc/ stays" '
            # A base URL ending at the branch (the spawner's SPAWNER_REPO_BASE_URL, JSON-escaped in Lua).
            f'SPAWNER_REPO_BASE_URL = \\"{RAW}refs/heads/acc\\" "{RAW}acc-old/x"')
    out = rewrite_text(text, "acc", "main")
    assert f"{RAW}main/output/x.png?v=1" in out and f"{RAW}refs/heads/main/output/_generic-tts-objects/a.lua" in out
    assert "xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/acc/" in out, "other repos untouched"
    assert f"{RAW}accent/" in out and "branch acc/ stays" in out and f"{RAW}acc-old/" in out
    assert f'\\"{RAW}refs/heads/main\\"' in out, "a link ending at the branch is rewritten too"
    assert rewrite_text(out, "main", "acc") == text


def test_localize_points_main_links_at_the_branch(tmp_path):
    (tmp_path / "output" / "t").mkdir(parents=True)
    box = tmp_path / "output" / "t" / "Box.json"
    box.write_bytes(f'{{"a": "{RAW}main/output/t/x.png"}}\r\n'.encode("utf-8"))
    (tmp_path / "output" / "t" / "x.png").write_bytes(b"\x89PNG main/")
    assert localize_links(tmp_path / "output", "main") == []
    assert localize_links(tmp_path / "output", "acc") == [box]
    assert box.read_bytes() == f'{{"a": "{RAW}acc/output/t/x.png"}}\r\n'.encode("utf-8"), "line endings kept"
    assert rewrite_links(tmp_path, "main", "acc") == []


def _git(cwd, *args):
    return subprocess.run(["git", "-C", str(cwd), *args], check=True, capture_output=True, text=True).stdout.strip()


def test_promote_makes_main_exactly_acc_with_main_links(tmp_path, monkeypatch):
    origin, work = tmp_path / "origin.git", tmp_path / "work"
    _git(tmp_path, "init", "-q", "--bare", str(origin))
    _git(tmp_path, "clone", "-q", str(origin), str(work))
    _git(work, "config", "user.email", "t@t")
    _git(work, "config", "user.name", "t")
    (work / "output").mkdir()
    (work / "output" / "box.json").write_text(f'"{RAW}main/output/old.png"\n', encoding="utf-8")
    (work / "gone.txt").write_text("only on main\n", encoding="utf-8")
    _git(work, "add", "-A")
    _git(work, "commit", "-qm", "main")
    _git(work, "branch", "-M", "main")
    _git(work, "push", "-q", "origin", "main")
    _git(work, "checkout", "-qb", "acc")
    _git(work, "rm", "-q", "gone.txt")
    (work / "output" / "box.json").write_text(f'"{RAW}acc/output/new.png"\n', encoding="utf-8")
    (work / "tool.lua").write_text("new tool\n", encoding="utf-8")
    (work / "output" / "_generic-tts-objects").mkdir()
    node = {"Nickname": "Kill Team Command Node (acc)",
            "LuaScript": 'self.setName("Kill Team Command Node" .. (onMain and "" or " (acc)"))'}
    import json as _json
    (work / "output" / "_generic-tts-objects" / "Kill Team Command Node.json").write_text(
        _json.dumps(node), encoding="utf-8")
    _git(work, "add", "-A")
    _git(work, "commit", "-qm", "acc work")
    _git(work, "push", "-q", "origin", "acc")
    acc = _git(work, "rev-parse", "HEAD")
    # main moved on by itself (a conflicting edit): acc still wins, without conflicts.
    _git(work, "checkout", "-q", "main")
    (work / "output" / "box.json").write_text("conflicting\n", encoding="utf-8")
    _git(work, "commit", "-qam", "hotfix on main")
    _git(work, "push", "-q", "origin", "main")
    _git(work, "checkout", "-q", "acc")

    # main only takes pull requests: the promotion goes to promote/<acc sha> and gh
    # opens a DRAFT PR; nothing is merged (a person reviews and merges it).
    from tools import promote as promote_module
    calls = []

    def fake_gh(root, *args):
        calls.append(args)
        if args[:2] == ("pr", "merge"):
            _git(work, "fetch", "-q", "origin", args[2])
            _git(work, "push", "-q", "origin", f"origin/{args[2]}:refs/heads/main")
            _git(work, "push", "-q", "origin", "--delete", args[2])

    monkeypatch.setattr(promote_module, "_gh", fake_gh)
    (work / "local-draft.md").write_text("untracked local work\n", encoding="utf-8")
    assert promote(push=True, root=work) == acc
    branch = f"promote/{acc[:9]}"
    assert calls[0][:7] == ("pr", "create", "--draft", "--base", "main", "--head", branch)
    assert len(calls) == 1 and not any(c[:2] == ("pr", "merge") for c in calls), "never merged automatically"
    _git(work, "fetch", "-q", "origin")
    assert "promote" in _git(work, "branch", "-r") and _git(work, "rev-parse", "origin/main") != _git(work, "rev-parse", "origin/" + branch), "main untouched"
    head = "origin/" + branch
    assert _git(work, "show", f"{head}:output/box.json") == f'"{RAW}main/output/new.png"'
    assert _git(work, "show", f"{head}:tool.lua") == "new tool"
    promoted = _json.loads(_git(work, "show", f"{head}:output/_generic-tts-objects/Kill Team Command Node.json"))
    assert promoted == {"Nickname": "Kill Team Command Node", "LuaScript": node["LuaScript"]}, promoted
    assert "gone.txt" not in _git(work, "ls-tree", "-r", "--name-only", head)
    assert "local-draft.md" not in _git(work, "ls-tree", "-r", "--name-only", head), "untracked files stay local"
    assert _git(work, "merge-base", "--is-ancestor", acc, head) == "", "acc is a parent: next promote merges cleanly"
    assert _git(work, "diff", "--stat", acc, head, "--", ".", ":!output") == "", "only output/ differs from acc"
