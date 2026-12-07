import shutil
import subprocess
from pathlib import Path

import pytest

from pipeline.utils.lua_minify import read_lua, strip_lua_comments

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "config" / "defaults" / "tts-script"


def test_strips_comments_but_keeps_strings_and_long_brackets():
    src = (
        "--[==[ header\n]] still comment ]==]\n"
        "local a = \"-- not a comment\" -- gone\n"
        "local b = 'it\\'s -- kept'\n"
        "local c = [[\n-- kept\n\n  kept  \n]]\n"
        "\n\n"
        "local d = 1--[[x]]+2\n"
    )
    assert strip_lua_comments(src) == (
        "local a = \"-- not a comment\"\n"
        "local b = 'it\\'s -- kept'\n"
        "local c = [[\n-- kept\n\n  kept  \n]]\n"
        "local d = 1 +2\n"
    )


def test_compacts_code_indentation_without_changing_literals():
    src = (
        '    local a = "  keep  "\n'
        "    local b = [[\n"
        "  keep\n"
        "]]\n"
        "    return a .. b\n"
    )
    assert strip_lua_comments(src, compact_indentation=True) == (
        'local a = "  keep  "\n'
        "local b = [[\n"
        "  keep\n"
        "]]\n"
        "return a .. b\n"
    )


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required to compile Lua")
def test_stripped_production_scripts_still_compile():
    names = ["move-tool.lua", "sprint-movement-tool.lua", "ktui-target-cone.lua", "datacard-load-stats.lua"]
    checks = []
    for name in names:
        code = read_lua(SCRIPTS / name).replace("!=", "~=")
        level = "=" * 8
        checks.append(f"assert(load([{level}[{code}]{level}], {name!r}))")
    script = "\n".join(checks) + '\nprint("compiled")\n'
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
    )
    assert result.stdout.strip() == "compiled", result.stderr
