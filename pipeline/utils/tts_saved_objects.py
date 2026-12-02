"""Saved TTS objects for the shared tools (KT UI Extender board, Command Node).

`generate_tts` writes them to output/_generic-tts-objects; the tools/ builders
write branch builds to dev/. Both objects are thin: their logic is downloaded
from the repo (`repo_base_url(branch)`) when they run.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from .ktui_model_script import EXTENDER_STATIC_DIR, compose_extender_static, extender_board_header

EXTENDER_NAME = "UI Extender + Tools (KT Datacards)"
EXTENDER_FILE = "KT UI Extender.json"
COMMAND_NODE_FILE = "Kill Team Command Node.json"
NODE_STATIC_DIR = Path("_generic-tts-objects") / "scripts" / "command-node"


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


def command_node_header(branch: str, version: str) -> str:
    """The three lines a saved node keeps in front of its logic; the node's Lua
    writes the same lines when it updates itself."""
    base = repo_base_url(branch)
    manifest = f"{base}/output/{NODE_STATIC_DIR.as_posix()}/manifest.json"
    return (f'NODE_REPO_BASE_URL = "{base}"\nKT_NODE_MANIFEST_URL = "{manifest}"\n'
            f'KT_NODE_VERSION = "{version}"\n\n')


def compose_command_node_static(config_dir: Path) -> dict[str, str]:
    """Files published in output/_generic-tts-objects/scripts/command-node:
    manifest.json and node.lua (the node's logic)."""
    node = (config_dir / "defaults" / "tts-script" / "command-node.lua").read_text(encoding="utf-8")
    node = node.replace("\r\n", "\n")
    manifest = {"schema": 1, "node": {"file": "node.lua", "version": hashlib.sha1(node.encode("utf-8")).hexdigest()[:12]}}
    return {"manifest.json": json.dumps(manifest, indent=1) + "\n", "node.lua": node}


def build_command_node_save(config_dir: Path, branch: str) -> dict:
    static = compose_command_node_static(config_dir)
    version = json.loads(static["manifest.json"])["node"]["version"]
    return build_save(command_node_header(branch, version) + static["node.lua"])


def build_extender_board(config_dir: Path, branch: str) -> dict:
    """Our extender board: the manifest URL + the current logic, which it
    replaces from the manifest when a newer one is published."""
    url = f"{repo_base_url(branch)}/output/{EXTENDER_STATIC_DIR.as_posix()}/manifest.json"
    static = compose_extender_static(config_dir)
    version = json.loads(static["manifest.json"])["board"]["version"]
    board = json.loads((config_dir / "defaults" / "ktui-extender-board.json").read_text(encoding="utf-8"))
    board.update({
        "GUID": "e7e7d0",
        "Nickname": EXTENDER_NAME if branch == "main" else f"{EXTENDER_NAME} [{branch}]",
        "Description": (
            '- Place scripted miniatures on this board and press "Extend KT UI"\n'
            "- Access movement (Move/Dash or Sprint/Turn/Leap) and targeting lines through "
            "the context menu by right-clicking the extended miniatures\n"
            "- Updates itself from the KT Datacards repo when the table loads"
        ),
        "LuaScript": extender_board_header(url, version) + static["board.lua"],
        "LuaScriptState": "",
    })
    return board


def build_extender_save(config_dir: Path, branch: str) -> dict:
    save = build_save("")
    board = build_extender_board(config_dir, branch)
    save["SaveName"] = board["Nickname"]
    save["ObjectStates"] = [board]
    return save


def dump_save(save: dict) -> str:
    return json.dumps(save, ensure_ascii=False, indent=2) + "\n"
