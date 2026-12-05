"""Shared movement / targeting tools: the KT Move node and KT Targeting node,
and the model script parts our extender board stamps when operatives use them.

Shared mode moves Move/Dash/Charge and the targeting lines off the operatives:
each operative carries only the small KT_TOOLS connector, which calls the one
KT Move node / KT Targeting node on the table. MOUNTED operatives still carry
their own Sprint/Turn/Leap block (there is no shared Sprint yet).

With SHARED_TOOLS_PUBLISHED on, the board's published parts (scripts/ktui-extender)
carry these shared parts: our UI Extender board only goes on tables together with
both nodes. COMMAND_NODE_SHARED_TOOLS does the same for the Command Node's loader;
it stays off, because every Command Node (in any mod) downloads that loader from
main. Card boxes stamp the operatives' own tools. The saved board always embeds the
shared parts as its fallback, used only when the manifest can't be read.
"""
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

from .ktui_model_script import (ACTION_BUTTONS_TAG, EXTENDER_BASE_TAG, MODEL_FACING_TAG,
                                compose_ktui_model_script, compose_model_scripts_bundle, tagged_block)
from .lua_minify import read_lua

TOOLS_TAG = "KT_TOOLS"
SHARED_TOOLS_PUBLISHED = True
COMMAND_NODE_SHARED_TOOLS = False
NODE_ROLES = ("move", "targeting")
NODE_TAGS = {"move": "KTMoveNode", "targeting": "KTTargetingNode"}
NODE_NAMES = {"move": "KT Move Node", "targeting": "KT Targeting Node"}
NODE_GUIDS = {"move": "c0de02", "targeting": "c0de03"}
NODE_SCHEMA = 1


def node_static_dir(role: str) -> Path:
    return Path("_generic-tts-objects") / "scripts" / f"{role}-node"


def _version(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


def _long_string(text: str) -> str:
    equals = ""
    while "]" + equals + "]" in text:
        equals += "="
    return f"[{equals}[\n{text}\n]{equals}]"


def _block(composed: str, tag: str) -> str:
    match = re.search(rf"^-- START {tag} --\n(.*?)\n-- END {tag} --$", composed, re.M | re.S)
    if not match:
        raise RuntimeError(f"{tag} block missing from the composed model script")
    return match.group(1)


def compose_shared_model_parts(config_dir: Path) -> dict[str, str]:
    """{model, move, sprint} in the board's manifest format: the extender base
    without its targeting item + model facing; move = the KT_TOOLS connector;
    sprint = the connector + the model's own Sprint/Turn/Leap block."""
    tdir = config_dir / "defaults" / "tts-script"
    composed = compose_ktui_model_script(config_dir)
    base = _block(composed, EXTENDER_BASE_TAG)
    item = 'self.addContextMenuItem("Targeting lines", function(pc)  agregaCono() end)\n'
    if base.count(item) != 1:
        raise RuntimeError("KTUI base targeting item changed; update the shared model parts")
    base = base.replace(item, "")
    model = "\n\n".join([tagged_block(EXTENDER_BASE_TAG, base),
                         tagged_block(MODEL_FACING_TAG, _block(composed, MODEL_FACING_TAG)),
                         tagged_block(ACTION_BUTTONS_TAG, _block(composed, ACTION_BUTTONS_TAG))]) + "\n"
    model = f'KT_MODELSCRIPT_VERSION = "{_version(model)}"\n\n' + model
    tools = tagged_block(TOOLS_TAG, read_lua(tdir / "kt-tools-connector.lua"))
    sprint = compose_model_scripts_bundle(config_dir)["sprint"]
    return {"model": model, "move": tools, "sprint": tools + "\n\n" + sprint}


def compose_node_logic(config_dir: Path, role: str) -> str:
    """A node's published logic: role marker + node Lua + the self-updater."""
    tdir = config_dir / "defaults" / "tts-script"
    if role == "move":
        body = read_lua(tdir / "shared-move-node.lua")
    elif role == "targeting":
        body = ("SHARED_TARGET_CONE_CODE = " + _long_string(read_lua(tdir / "ktui-target-cone.lua"))
                + "\n" + read_lua(tdir / "kt-hud.lua") + "\n" + read_lua(tdir / "shared-targeting-node.lua"))
    else:
        raise ValueError(f"unknown node role: {role}")
    updater = (tdir / "shared-node-updater.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
    return f"-- KT_SHARED_ROLE {role} --\n" + body + "\n\n" + updater


def compose_node_static(config_dir: Path, role: str) -> dict[str, str]:
    """Files in output/_generic-tts-objects/scripts/<role>-node."""
    logic = compose_node_logic(config_dir, role)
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
