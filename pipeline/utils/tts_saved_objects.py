"""Saved TTS objects for the shared tools (KT UI Extender board, Command Node,
Kill Team Spawner, KT Move node, KT Targeting node).

Prod objects (output/_generic-tts-objects) point at main and are only written by
`build_generic_objects --promote`. Builds for any other branch are ACC test
objects pointing at that branch's acc/_generic-tts-objects (see acc/README.md).
The objects are thin: their logic is downloaded from the published folder
(`shared_tools.published_url(branch)`) when they run.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from .ktui_model_script import EXTENDER_STATIC_DIR, compose_extender_static, extender_board_header
from . import shared_tools
from .lua_minify import read_lua

EXTENDER_NAME = "UI Extender + Tools (KT Datacards)"
EXTENDER_FILE = "KT UI Extender.json"
COMMAND_NODE_FILE = "Kill Team Command Node.json"
SPAWNER_FILE = "Kill Team Spawner.json"
NODE_STATIC_DIR = Path("_generic-tts-objects") / "scripts" / "command-node"
SPAWNER_STATIC_DIR = Path("_generic-tts-objects") / "scripts" / "team-spawner"
SHARED_NODE_FILES = {role: f"{shared_tools.NODE_NAMES[role]}.json" for role in shared_tools.NODE_ROLES}


def acc_name(name: str, branch: str) -> str:
    """Objects built for a test branch (ACC) carry "(acc)" so they stand out."""
    return name if branch == "main" else f"{name} (acc)"


def repo_base_url(branch: str) -> str:
    return f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/{branch}"


def build_save(script: str) -> dict:
    """A TTS saved-object file holding the Command Node tile running `script`."""
    return {
        "SaveName": "Kill Team Command Node",
        "Date": "",
        "VersionNumber": "",
        "GameMode": "",
        "GameType": "",
        "GameComplexity": "",
        "Tags": [],
        "Gravity": 0.5,
        "PlayArea": 0.5,
        "Table": "",
        "Sky": "",
        "Note": "",
        "Rules": "",
        "XmlUI": "",
        "CustomUIAssets": [],
        "LuaScript": "",
        "LuaScriptState": "",
        "ObjectStates": [{
            "GUID": "c0de01",
            "Name": "Custom_Tile",
            "Transform": {
                "posX": 0.0, "posY": 1.0, "posZ": 0.0,
                "rotX": 0.0, "rotY": 0.0, "rotZ": 0.0,
                "scaleX": 1.0, "scaleY": 1.0, "scaleZ": 1.0,
            },
            "Nickname": "Kill Team Command Node",
            "Description": "Select operatives and apply their stats and loadouts to models.",
            "GMNotes": "",
            "ColorDiffuse": {"r": 0.2, "g": 0.2, "b": 0.2},
            "Tags": ["Command Node"],
            "CustomImage": {
                "ImageURL": "https://steamusercontent-a.akamaihd.net/ugc/1681518722987693624/C19BB145DB4C70E131F1184AC1C81EC5EC446D31/",
                "ImageSecondaryURL": "",
                "ImageScalar": 1.0,
                "WidthScale": 0.0,
                "CustomTile": {
                    "Type": 1,
                    "Thickness": 0.2,
                    "Stackable": False,
                    "Stretch": True,
                },
            },
            "Locked": False,
            "LuaScript": script,
            "LuaScriptState": "",
            "XmlUI": "",
        }],
        "TabStates": {},
        "Lighting": {},
        "Hands": {},
        "ComponentTags": {},
        "Turns": {},
        "Grid": {},
        "CameraStates": [],
        "DecalPallet": [],
        "VectorLines": [],
    }


def _published_file(branch: str, static_dir: Path) -> str:
    """URL of a file under a *_STATIC_DIR ("_generic-tts-objects/...") in the
    folder the branch publishes to (prod on main, acc/ elsewhere)."""
    relative = static_dir.relative_to("_generic-tts-objects").as_posix()
    return shared_tools.published_url(branch) + relative


def command_node_header(branch: str, version: str) -> str:
    """The three lines a saved node keeps in front of its logic; the node's Lua
    writes the same lines when it updates itself."""
    base = repo_base_url(branch)
    manifest = _published_file(branch, NODE_STATIC_DIR) + "/manifest.json"
    return (f'NODE_REPO_BASE_URL = "{base}"\nKT_NODE_MANIFEST_URL = "{manifest}"\n'
            f'KT_NODE_VERSION = "{version}"\n\n')


def compose_command_node_static(config_dir: Path) -> dict[str, str]:
    """Files published in output/_generic-tts-objects/scripts/command-node:
    manifest.json and node.lua (the node's logic)."""
    script_dir = config_dir / "defaults" / "tts-script"
    node = read_lua(script_dir / "command-node.lua", compact_indentation=True)
    # TTS has no load(), so the custom-team builder ships inside node.lua as a function.
    builder = read_lua(script_dir / "command-node-custom.lua", compact_indentation=True)
    node = ('local NODE_LOGIC_MARKER = "KT_NODE_LOGIC"\n'
            f"function KT_CUSTOM_TEAM_BUILDER()\n{builder}end\n" + node)
    manifest = {"schema": 1, "node": {"file": "node.lua", "version": hashlib.sha1(node.encode("utf-8")).hexdigest()[:12]}}
    return {"manifest.json": json.dumps(manifest, indent=1) + "\n", "node.lua": node}


def build_command_node_save(config_dir: Path, branch: str) -> dict:
    static = compose_command_node_static(config_dir)
    version = json.loads(static["manifest.json"])["node"]["version"]
    save = build_save(command_node_header(branch, version) + static["node.lua"])
    save["SaveName"] = save["ObjectStates"][0]["Nickname"] = acc_name("Kill Team Command Node", branch)
    return save


def compose_spawner_static(config_dir: Path) -> dict[str, str]:
    """Files published in output/_generic-tts-objects/scripts/team-spawner:
    manifest.json and spawner.lua (the spawner's logic)."""
    logic = (config_dir / "defaults" / "tts-script" / "team-spawner-clean-script.lua").read_text(encoding="utf-8")
    logic = logic.replace("\r\n", "\n")
    version = hashlib.sha1(logic.encode("utf-8")).hexdigest()[:12]
    manifest = {"schema": 1, "spawner": {"file": "spawner.lua", "version": version}}
    return {"manifest.json": json.dumps(manifest, indent=1) + "\n", "spawner.lua": logic}


def spawner_header(branch: str, version: str) -> str:
    """The three lines a saved spawner keeps in front of its logic; the spawner's
    Lua writes the same lines when it updates itself."""
    base = repo_base_url(branch)
    manifest = _published_file(branch, SPAWNER_STATIC_DIR) + "/manifest.json"
    return (f'SPAWNER_REPO_BASE_URL = "{base}"\nKT_SPAWNER_MANIFEST_URL = "{manifest}"\n'
            f'KT_SPAWNER_VERSION = "{version}"\n\n')


def build_spawner_save(config_dir: Path, branch: str) -> dict:
    """The Kill Team Spawner tile: picks and spawns one team's card box, and
    updates its logic from scripts/team-spawner when first clicked."""
    static = compose_spawner_static(config_dir)
    version = json.loads(static["manifest.json"])["spawner"]["version"]
    save = build_save(spawner_header(branch, version) + static["spawner.lua"])
    obj = save["ObjectStates"][0]
    obj.update({
        "GUID": "spawnc",
        "Nickname": acc_name("Kill Team Spawner", branch),
        "Description": "Click Spawn Team to pick or search a Kill Team card box.",
        "Tags": [],
    })
    obj["CustomImage"]["ImageURL"] = shared_tools.published_url(branch) + "team-spawner-icon.png"
    save["SaveName"] = obj["Nickname"]
    return save


def build_extender_board(config_dir: Path, branch: str) -> dict:
    """Our extender board: the manifest URL + the current logic, which it
    replaces from the manifest when a newer one is published. Between them it
    keeps the shared-tools model parts (KT_EXTENDER_FALLBACK), stamped when the
    manifest can't be read; an update drops them with the old logic."""
    url = _published_file(branch, EXTENDER_STATIC_DIR) + "/manifest.json"
    static = compose_extender_static(config_dir)
    version = json.loads(static["manifest.json"])["board"]["version"]
    board = json.loads((config_dir / "defaults" / "ktui-extender-board.json").read_text(encoding="utf-8"))
    board.update({
        "GUID": "e7e7d0",
        "Nickname": acc_name(EXTENDER_NAME, branch),
        "Description": (
            '- Place scripted miniatures on this board and press "Extend KT UI"\n'
            "- Access movement (Move/Dash or Sprint/Turn/Leap) and targeting lines through "
            "the context menu by right-clicking the extended miniatures\n"
            "- Updates itself from the KT Datacards repo when the table loads"
        ),
        "LuaScript": (extender_board_header(url, version) + shared_tools.extender_fallback(config_dir)
                      + static["board.lua"]),
        "LuaScriptState": "",
    })
    return board


def build_extender_save(config_dir: Path, branch: str) -> dict:
    save = build_save("")
    board = build_extender_board(config_dir, branch)
    save["SaveName"] = board["Nickname"]
    save["ObjectStates"] = [board]
    return save


def build_shared_node_save(config_dir: Path, branch: str, role: str) -> dict:
    """The KT Move node or KT Targeting node: an orange tile running the node's
    logic, which it replaces from scripts/<role>-node when a newer one is
    published. Operatives with the KT_TOOLS connector find it by its tag."""
    static = shared_tools.compose_node_static(config_dir, role, shared_tools.published_url(branch))
    version = json.loads(static["manifest.json"])[role]["version"]
    url = _published_file(branch, shared_tools.node_static_dir(role)) + "/manifest.json"
    name = shared_tools.NODE_NAMES[role]
    save = build_save(shared_tools.node_header(url, role, version) + static[f"{role}.lua"])
    obj = save["ObjectStates"][0]
    obj.update({
        "GUID": shared_tools.NODE_GUIDS[role],
        "Nickname": acc_name(name, branch),
        "Description": (
            ("Shared Move / Dash / Charge" if role == "move" else "Shared targeting lines")
            + " for operatives extended with the KT Tools connector. Keep exactly one on the table. "
            "Checks the KT Datacards repo for an update on its first use after the table loads (right-click: Refresh)."
        ),
        "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
        "Tags": [shared_tools.NODE_TAGS[role]],
        "Locked": False,
    })
    # Same tile as the base table's "Datasheet HUD module": square, thin, ~0.7 scale.
    obj["Transform"].update({"scaleX": 0.7, "scaleY": 1.0, "scaleZ": 0.7})
    obj["CustomImage"]["CustomTile"].update({"Type": 0, "Thickness": 0.1})
    icon = f"{role}-node-icon.png"
    icon_path = Path(__file__).resolve().parents[2] / "output" / "_generic-tts-objects" / icon
    icon_version = hashlib.sha1(icon_path.read_bytes()).hexdigest()[:12] if icon_path.exists() else "1"
    obj["CustomImage"]["ImageURL"] = f"{shared_tools.published_url(branch)}{icon}?v={icon_version}"
    save["SaveName"] = obj["Nickname"]
    return save


def dump_save(save: dict) -> str:
    return json.dumps(save, ensure_ascii=False, indent=2) + "\n"
