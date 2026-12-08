"""Strip comments from Lua source before it is embedded in TTS objects.

Every datacard embeds the movement tools, the targeting cone and the card
loader, so their (heavy) comments are repeated hundreds of times in the team
boxes and the manager bag (which must stay under GitHub's 100 MB file limit).
Strings and long brackets are lexed properly, so ``--`` inside them is kept
and their text is never changed. A removed comment leaves its newline; outside
string literals, trailing whitespace and blank lines are then dropped. An
optional indentation-compaction mode removes leading whitespace from code lines.
"""

from pathlib import Path
import re

_LONG_OPEN = re.compile(r"\[(=*)\[")
_TRAILING = re.compile(r"[ \t]+(?=\n)")
_BLANK_LINES = re.compile(r"\n(?:[ \t]*\n)+")


def _tidy(code: str, compact_indentation: bool = False) -> str:
    code = _BLANK_LINES.sub("\n", _TRAILING.sub("", code))
    return re.sub(r"(?m)^[ \t]+", "", code) if compact_indentation else code


def strip_lua_comments(src: str, compact_indentation: bool = False) -> str:
    src = src.replace("\r\n", "\n")
    out, code = [], []

    def literal(text: str) -> None:
        out.append(_tidy("".join(code), compact_indentation))
        code.clear()
        out.append(text)

    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "-" and src.startswith("--", i):
            m = _LONG_OPEN.match(src, i + 2)
            if m:
                close = "]" + m.group(1) + "]"
                end = src.find(close, m.end())
                i = n if end < 0 else end + len(close)
                code.append(" ")
            else:
                end = src.find("\n", i)
                i = n if end < 0 else end
            continue
        if c in "\"'":
            j = i + 1
            while j < n and src[j] != c and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            literal(src[i:j + 1])
            i = j + 1
            continue
        if c == "[":
            m = _LONG_OPEN.match(src, i)
            if m:
                close = "]" + m.group(1) + "]"
                end = src.find(close, m.end())
                end = n if end < 0 else end + len(close)
                literal(src[i:end])
                i = end
                continue
        code.append(c)
        i += 1
    out.append(_tidy("".join(code), compact_indentation))
    return "".join(out).strip("\n") + "\n"


def read_lua(path: Path, compact_indentation: bool = False) -> str:
    """Read a Lua file and strip its comments (see module docstring)."""
    return strip_lua_comments(Path(path).read_text(encoding="utf-8"), compact_indentation)
