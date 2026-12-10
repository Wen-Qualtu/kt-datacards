"""Shared movement / targeting tools: the KT Move node and KT Targeting node,
and the model script parts our extender board stamps when operatives use them.

Shared mode moves Move/Dash/Charge, Sprint/Turn/Leap and the targeting lines off the
operatives: each operative carries only the small KT_TOOLS connector, which calls the
one KT Move node / KT Targeting node on the table and asks the Move node which actions
the model has (MOUNTED: Sprint/Turn/Leap). The Move node's Sprint session is
built from the per-model sprint-movement-tool.lua (compose_sprint_session).

With SHARED_TOOLS_PUBLISHED on, the board's published parts (scripts/ktui-extender)
carry these shared parts: our UI Extender board only goes on tables together with
both nodes. COMMAND_NODE_SHARED_TOOLS does the same for the Command Node's loader;
it stays off, because every Command Node (in any mod) downloads that loader from
main. CARD_SHARED_TOOLS makes the card boxes stamp the clean model base + the
KT_TOOLS connector too (tables need both nodes); cards download what they stamp
from scripts/card-tools, so switching it needs no new boxes. The saved board always embeds the
shared parts as its fallback, used only when the manifest can't be read.
"""
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

from .ktui_model_script import (EXTENDER_BASE_TAG, MODEL_FACING_TAG, compose_action_buttons,
                                compose_model_scripts_bundle, tagged_block)
from .lua_minify import read_lua, strip_lua_comments

TOOLS_TAG = "KT_TOOLS"
SHARED_TOOLS_PUBLISHED = True
COMMAND_NODE_SHARED_TOOLS = True
CARD_SHARED_TOOLS = True
NODE_ROLES = ("move", "targeting")
NODE_TAGS = {"move": "KTMoveNode", "targeting": "KTTargetingNode"}
NODE_NAMES = {"move": "KT Move Node", "targeting": "KT Targeting Node"}
NODE_GUIDS = {"move": "c0de02", "targeting": "c0de03"}
NODE_SCHEMA = 1


def node_static_dir(role: str) -> Path:
    return Path("_generic-tts-objects") / "scripts" / f"{role}-node"


# Icons of the MOUNTED movement actions: published next to the node scripts and
# handed to the operatives by the Move node (sharedMoveModes), so a new icon only
# needs the node to update, never the models. ?v= is the file's hash: TTS caches
# images by URL.
MODE_ICONS = {"Sprint": "sprint.png", "Turn": "turn.png", "Leap": "leap.png"}
MODE_ICONS_STATIC_DIR = Path("_generic-tts-objects") / "icons"
GENERIC_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/output/_generic-tts-objects/"


def published_url(branch: str) -> str:
    """Base URL of a published folder (scripts/, icons/, meshes/, the loader):
    prod output/_generic-tts-objects on main, else acc/_generic-tts-objects on
    that branch (ACC test copies; see acc/README.md)."""
    if branch == "main":
        return GENERIC_URL
    return f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/{branch}/acc/_generic-tts-objects/"
# The Targeting node's cone (tools/generate_target_cone.py), published the same way.
TARGET_CONE_FILES = {"mesh": "target-cone.obj", "collider": "target-cone-collider.obj", "diffuse": "target-cone.png"}
MESHES_STATIC_DIR = Path("_generic-tts-objects") / "meshes"


def _hash(path: Path) -> str:
    return hashlib.sha1(path.read_bytes()).hexdigest()[:8]


def mode_icon_files(config_dir: Path) -> dict[str, Path]:
    return {name: config_dir / "defaults" / "action-icons" / file for name, file in MODE_ICONS.items()}


def mode_icons_lua(config_dir: Path, base_url: str = GENERIC_URL) -> str:
    entries = "".join(f'  {name} = "{base_url}icons/{path.name}?v={_hash(path)}",\n'
                      for name, path in mode_icon_files(config_dir).items())
    return "KT_MODE_ICONS = {\n" + entries + "}\n"


def target_cone_files(config_dir: Path) -> dict[str, Path]:
    return {key: config_dir / "defaults" / "meshes" / file for key, file in TARGET_CONE_FILES.items()}


def target_cone_lua(config_dir: Path, base_url: str = GENERIC_URL) -> str:
    entries = "".join(f'  {key} = "{base_url}meshes/{path.name}?v={_hash(path)}",\n'
                      for key, path in target_cone_files(config_dir).items())
    return "KT_TARGET_CONE_ASSETS = {\n" + entries + "}\n"


def published_assets(config_dir: Path) -> dict[Path, Path]:
    """Binary files the nodes link to: {path under output/: source}."""
    files = {MODE_ICONS_STATIC_DIR / p.name: p for p in mode_icon_files(config_dir).values()}
    files.update({MESHES_STATIC_DIR / p.name: p for p in target_cone_files(config_dir).values()})
    return files


def _version(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


def _long_string(text: str) -> str:
    equals = ""
    while "]" + equals + "]" in text:
        equals += "="
    return f"[{equals}[\n{text}\n]{equals}]"



def _connector(config_dir: Path) -> str:
    return tagged_block(TOOLS_TAG, read_lua(config_dir / "defaults" / "tts-script" / "kt-tools-connector.lua"))


def compose_shared_model_parts(config_dir: Path) -> dict[str, str]:
    """{model, move, sprint} in the board's manifest format: our clean model base
    (kt-model-base.lua) + action buttons; move = sprint = the KT_TOOLS connector,
    the same on every model: it asks the Move node for the model's actions
    (MOUNTED: Sprint / Turn / Leap). Model facing is not stamped:
    the Command Node / cards add KT_MODEL_FACING with the front they set, and the
    board keeps it. The Command Node keeps the vendored extender script until it
    uses the nodes."""
    tdir = config_dir / "defaults" / "tts-script"
    model = "\n\n".join([tagged_block(EXTENDER_BASE_TAG, read_lua(tdir / "kt-model-base.lua")),
                         compose_action_buttons(config_dir)]) + "\n"
    model = f'KT_MODELSCRIPT_VERSION = "{_version(model)}"\n\n' + model
    tools = _connector(config_dir)
    return {"model": model, "move": tools, "sprint": tools}


CARD_TOOLS_STATIC_DIR = Path("_generic-tts-objects") / "scripts" / "card-tools"
# Card boxes always point here (prod); an ACC spawner rewrites it to its own folder.
CARD_TOOLS_URL = GENERIC_URL + "scripts/card-tools/"


def compose_card_tools(config_dir: Path) -> dict[str, str]:
    """Files in output/_generic-tts-objects/scripts/card-tools: model.lua, move.lua,
    sprint.lua -- what a card's Load stats / Add Move Action stamps. Cards download
    them on first use instead of embedding ~150 KB each (the table must stay under
    the Workshop upload limit). The own tools, or with CARD_SHARED_TOOLS the shared parts."""
    if not CARD_SHARED_TOOLS:
        bundle = compose_model_scripts_bundle(config_dir)
        return {"model.lua": bundle["model"], "move.lua": bundle["move"], "sprint.lua": bundle["sprint"]}
    model, tools = compose_card_shared_parts(config_dir)
    model = f'KT_MODELSCRIPT_VERSION = "{_version(model)}"\n\n' + model
    return {"model.lua": model, "move.lua": tools, "sprint.lua": tools}


def compose_card_shared_parts(config_dir: Path) -> tuple[str, str]:
    """(model script, movement block) the card boxes embed with CARD_SHARED_TOOLS:
    the clean model base + KT_MODEL_FACING (cards set the front) + action buttons,
    and the KT_TOOLS connector. The model script has no version line: the card
    embedding adds it."""
    tdir = config_dir / "defaults" / "tts-script"
    model = "\n\n".join([tagged_block(EXTENDER_BASE_TAG, read_lua(tdir / "kt-model-base.lua")),
                         tagged_block(MODEL_FACING_TAG, read_lua(tdir / "model-facing.lua")),
                         compose_action_buttons(config_dir)]) + "\n"
    return model, _connector(config_dir)


def _replace(text: str, old: str, new: str, count: int = 1) -> str:
    if text.count(old) != count:
        raise RuntimeError(f"Sprint session anchor changed ({text.count(old)}x, expected {count}): {old!r}")
    return text.replace(old, new)


def compose_sprint_session(config_dir: Path) -> str:
    """The Move node's Sprint / Turn / Leap session, built from the per-model tool
    (sprint-movement-tool.lua) so both share one set of rules: its core (everything
    before the wiring section) inside ktNewSprintSession(self = model, bridge).
    Lines and catcher clicks go through the node, and ending the action releases
    the session. Fails loudly when an anchor drifts."""
    src = (config_dir / "defaults" / "tts-script" / "sprint-movement-tool.lua").read_text(encoding="utf-8")
    src = src.replace("\r\n", "\n")
    wiring = "-- ----------------------------------------------------------------- wiring ----"
    if src.count(wiring) != 1:
        raise RuntimeError("Sprint tool wiring section marker changed")
    core = src[:src.index(wiring)]
    core = _replace(core, "Global.setVectorLines(lines)", "bridge.lines(lines)")
    core = _replace(core, "Global.setVectorLines({})", "bridge.lines({})")
    core = _replace(core, 'click_function = "sprintCatcherClick",', 'click_function = "KTSharedMoveCatcherClick",')
    core = _replace(core, "function_owner = self,", "function_owner = bridge.host,")
    core = _replace(core, 'b.click_function == "sprintCatcherClick"', 'b.click_function == "KTSharedMoveCatcherClick"',
                    count=2)
    # The catch area's helper / UI clicks belong to the node, like its own Move session.
    core = _replace(core, 'local CATCHER = { tag = "KTSprintCatcher", owner = nil, click = "sprintCatcherUIClick", '
                          'id = "ktSprintCatcher_", pending = nil }',
                    'local CATCHER = { tag = "KTSharedMoveCatcher", owner = bridge.host, click = "KTSharedMoveUIClick", '
                    'id = "ktShared_" .. bridge.token .. "_", pending = bridge.pending }')
    core = _replace(core, "KT_SPRINT_NOTICE", "bridge.notice", count=core.count("KT_SPRINT_NOTICE") or 1)
    # Ending the sprint (finish, cancel, abort) frees the session on the node.
    core = _replace(core, "local function setActiveSprint(pc, on)\n\tif not pc then return end\n",
                    "local function setActiveSprint(pc, on)\n\tif not on then bridge.release() end\n"
                    "\tif not pc then return end\n")
    session = r'''
local function abortSession()
	if phase ~= PHASE_IDLE then
		stopLoop()
		clearPreview()
		removeCatcher()
		destroyDistText()
		phase = PHASE_IDLE
		setActiveSprint(controlColor, false)
		controlColor = nil
		history = {}
	end
	bridge.release()
end

local function driving(pc)
	return phase ~= PHASE_IDLE and (not controlColor or pc == controlColor)
end

return {
	start = function(color, action)
		if action == "turn" then beginTurn(color)
		elseif action == "leap" then beginLeap(color)
		else beginSprint(color) end
	end,
	click = function(pc, alt)
		if not driving(pc) then return end
		if alt then stepBack(pc) else advance(pc) end
	end,
	digit = function(pc, number)
		if not driving(pc) then return false end
		return handleDigit(pc, number) ~= false
	end,
	abort = abortSession,
	cancel = function(pc) if driving(pc) then cancelSprint(pc) end end,
	finish = function(pc) if driving(pc) then handleDigit(pc, 9) end end,
}
'''
    return ("function ktNewSprintSession(self, bridge)\n" + strip_lua_comments(core).strip("\n")
            + "\n" + session + "end\n")


def compose_node_logic(config_dir: Path, role: str, base_url: str = GENERIC_URL) -> str:
    """A node's published logic: role marker + node Lua + the self-updater."""
    tdir = config_dir / "defaults" / "tts-script"
    if role == "move":
        body = (mode_icons_lua(config_dir, base_url) + read_lua(tdir / "kt-hud.lua") + "\n"
                + compose_sprint_session(config_dir) + "\n" + read_lua(tdir / "shared-move-node.lua"))
    elif role == "targeting":
        # The cone gets the HUD helper too, for the same callout layout.
        body = ("SHARED_TARGET_CONE_CODE = " + _long_string(read_lua(tdir / "kt-hud.lua") + "\n"
                                                         + read_lua(tdir / "ktui-target-cone.lua"))
                + "\n" + target_cone_lua(config_dir, base_url) + read_lua(tdir / "kt-hud.lua") + "\n"
                + read_lua(tdir / "shared-targeting-node.lua"))
    else:
        raise ValueError(f"unknown node role: {role}")
    updater = (tdir / "shared-node-updater.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
    return f"-- KT_SHARED_ROLE {role} --\n" + body + "\n\n" + updater


def compose_node_static(config_dir: Path, role: str, base_url: str = GENERIC_URL) -> dict[str, str]:
    """Files in <published folder>/scripts/<role>-node; base_url is that folder's URL."""
    logic = compose_node_logic(config_dir, role, base_url)
    manifest = {"schema": NODE_SCHEMA, role: {"file": f"{role}.lua", "version": _version(logic)}}
    return {"manifest.json": json.dumps(manifest, indent=1) + "\n", f"{role}.lua": logic}


def node_header(manifest_url: str, role: str, version: str) -> str:
    """The three lines a saved node keeps in front of its logic (the updater
    writes the same lines when it updates the node)."""
    return (f"KT_SHARED_MANIFEST_URL = {json.dumps(manifest_url)}\n"
            f"KT_SHARED_ROLE = {json.dumps(role)}\nKT_SHARED_VERSION = {json.dumps(version)}\n")


def extender_fallback(config_dir: Path) -> str:
    """Lua the saved board keeps between its header and its logic: the shared
    parts it stamps when the manifest can't be read."""
    parts = compose_shared_model_parts(config_dir)
    return "KT_EXTENDER_FALLBACK = {\n" + "".join(
        f"  {key} = {_long_string(parts[key])},\n" for key in ("model", "move", "sprint")) + "}\n\n"
