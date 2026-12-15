"""Compose the KTUI model-load script embedded into datacards.

    composed = patch( vendored real extender ) + targeting lines + model facing

The composed script turns a plain model into the real KTUI mini (dynamic health
bar, order tokens, table Save/Load + Ready hooks) on "Load stats". Composed at
build time from tracked sources so re-vendoring the extender (via
tools/extract_ktui_extender.py) stays a clean, one-file swap. Datacards, the UI
extender board and the command node all stamp this same script.

Patch layer (deterministic, anchor-based, each verified -- raises on drift):
  1. heal getWoundPanelWidth (bare `if` -> `elseif`)  -- append-safety, bar-neutral
  2. remove the "Movement" context item                -- we load our own movement
  3. guard the unguarded game-log call                 -- bare-table safety
  4. targeting cone uses our embedded oval-aware script (ktui-target-cone.lua)
  5. UI parts hook (KT_UI_PARTS) so counters stay separate tagged blocks

Owner assignment is card-side (baked into script_state in datacard-load-stats.lua).
"""
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

import yaml

from .lua_minify import read_lua

_EXTENDER = "ktui-extender-modelscript.lua"
_MODEL_FACING = "model-facing.lua"
_TARGET_CONE = "ktui-target-cone.lua"
_ACTION_BUTTONS = "ktui-action-buttons.lua"
_HUD = "kt-hud.lua"

# Block tags in a stamped model script, in order (KTUI_ = the KT Command Node UI
# Extender's script, KT_ = ours). The loaders append one movement block,
# MOVE_TOOL_TAG or SPRINT_TOOL_TAG, after these. Format: see tagged_block().
EXTENDER_BASE_TAG = "KTUI_EXTENDER_BASE"
TARGETING_TAG = "KT_TARGETING_LINES"
MODEL_FACING_TAG = "KT_MODEL_FACING"
ACTION_BUTTONS_TAG = "KT_ACTION_BUTTONS"
MOVE_TOOL_TAG = "KT_MOVE_TOOL"
SPRINT_TOOL_TAG = "KT_SPRINT_TOOL"

# Registry other blocks (operative counters) use to add to the extender's UI:
# {xml = function(xml) return xml end, assets = {{name=, url=}, ...}}.
_UI_PARTS_LUA = '''KT_UI_PARTS = {}

function ktUiXml(xml)
    for _, part in ipairs(KT_UI_PARTS) do
        if part.xml then
            local ok, changed = pcall(part.xml, xml)
            if ok and type(changed) == "string" then xml = changed end
        end
    end
    return xml
end

function ktUiAssets(bundle)
    for _, part in ipairs(KT_UI_PARTS) do
        for _, asset in ipairs(part.assets or {}) do table.insert(bundle, asset) end
    end
    return bundle
end

'''


def _strip_header(text: str) -> str:
    lines = text.splitlines()
    i = 0
    while i < len(lines) and lines[i].startswith("--"):
        i += 1
    while i < len(lines) and lines[i].strip() == "":
        i += 1
    return "\n".join(lines[i:])


def _sub_once(text: str, name: str, pattern: str, repl: str) -> str:
    new, n = re.subn(pattern, repl, text)
    if n != 1:
        raise RuntimeError(
            f"KTUI composer patch [{name}] applied {n} times (expected 1); "
            "upstream extender shape changed -- re-check the anchors."
        )
    return new


def compose_ktui_model_script(config_dir: Path) -> str:
    """Return the composed KTUI model script, or "" if the extender source is absent."""
    tdir = config_dir / "defaults" / "tts-script"
    extender_path = tdir / _EXTENDER
    if not extender_path.exists():
        return ""

    base = _strip_header(extender_path.read_text(encoding="utf-8")).replace("\r\n", "\n")

    # 1) heal getWoundPanelWidth (two bare `if` after a `return N`).
    base = _sub_once(base, "heal-getWoundPanelWidth-60",
                     r"(return\s+60\s*\n\s*)if(\s+wounds\s*<=\s*10\s+then)", r"\1elseif\2")
    base = _sub_once(base, "heal-getWoundPanelWidth-80",
                     r"(return\s+80\s*\n\s*)if(\s+wounds\s*<=\s*14\s+then)", r"\1elseif\2")
    # 2) remove the Movement context item (we load our own movement tools).
    base = _sub_once(
        base, "remove-Movement-context-item",
        r'[ \t]*self\.addContextMenuItem\(\s*"Movement"\s*,\s*function\(pc\)\s*agregaRuta\(\)\s*end\)\s*\n',
        "-- [KT] Movement context item removed (we load our own movement).\n")
    # 3) guard the unguarded game-log call.
    base = _sub_once(
        base, "guard-gameLogAppendOperativeChangedState",
        r'getObjectFromGUID\(gamelogGuid\)\.call\("gameLogAppendOperativeChangedState",\s*event\)',
        'local _kt_gl = getObjectFromGUID(gamelogGuid)\n'
        '    if _kt_gl then _kt_gl.call("gameLogAppendOperativeChangedState", event) end')

    # 4) install our oval-aware targeting cone with its origin available onLoad.
    base = _sub_once(
        base, "local-target-cone-script",
        r'WebRequest\.get\("https://raw\.githubusercontent\.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/'
        r'refs/heads/main/KTMT%20Target%20Cone\.lua",\s*function\(req\)',
        "ktLocalScript(KT_TARGET_CONE_CODE, function(req)")
    base = _sub_once(
        base, "target-cone-origin-before-load",
        r'(ktLocalScript\(KT_TARGET_CONE_CODE, function\(req\)\s*local script = )req\.text',
        r"""\g<1>'GUIDModel = "' .. self.getGUID() .. '"\\n' .. req.text""")
    cone = read_lua(tdir / _HUD) + "\n" + read_lua(tdir / _TARGET_CONE)
    equals = "="
    while "]" + equals + "]" in cone:
        equals += "="
    targeting = (
        f"KT_TARGET_CONE_CODE = [{equals}[\n{cone}]{equals}]\n\n"
        "function ktLocalScript(code, callback)\n"
        "    Wait.frames(function() callback({text = code}) end, 1)\n"
        "end\n\n"
        "-- The Attack button (KT_ACTION_BUTTONS) starts the model's own cone.\n"
        "KT_ATTACK_START = function(color)\n"
        "    agregaCono()\n"
        '    if ktHudNotice then ktHudNotice(color, "Hover the cone and press 1, then pick up the target", 6) end\n'
        "end"
    )

    # 5) UI parts: blocks appended after this script (operative counters) add
    #    their panel XML and image assets through KT_UI_PARTS instead of being
    #    written into this script, so they stay separate tagged blocks.
    base = _sub_once(base, "ui-parts-xml", r"self\.UI\.setXml\(xmlTable\)", "self.UI.setXml(ktUiXml(xmlTable))")
    base = _sub_once(base, "ui-parts-assets", r"self\.UI\.setCustomAssets\(baseBundle\)",
                     "self.UI.setCustomAssets(ktUiAssets(baseBundle))")
    base = _UI_PARTS_LUA + base

    # Clear the context menu first: TTS keeps runtime-added items across a script
    # swap/reload, so a re-stamp would otherwise leave stale items (e.g. an old
    # proof button) behind. Runs before the extender re-adds its own items.
    base = "self.clearContextMenu()\n\n" + base

    # Every part sits in its own START/END block so each can be found and
    # replaced in place later (movement blocks are appended by the loaders).
    facing = (tdir / _MODEL_FACING).read_text(encoding="utf-8")
    if f"-- START {MODEL_FACING_TAG} --" not in facing or f"-- END {MODEL_FACING_TAG} --" not in facing:
        raise RuntimeError(f"{_MODEL_FACING} must wrap its code in the {MODEL_FACING_TAG} tags")
    # Comment-stripped like the other embedded scripts (that drops the tags too).
    parts = [tagged_block(EXTENDER_BASE_TAG, base), tagged_block(TARGETING_TAG, targeting),
             tagged_block(MODEL_FACING_TAG, read_lua(tdir / _MODEL_FACING)),
             compose_action_buttons(config_dir)]
    return "\n\n".join(parts) + "\n"


def compose_action_buttons(config_dir: Path) -> str:
    """The operative UI's Move / Attack buttons (with the HUD helper they use)."""
    tdir = config_dir / "defaults" / "tts-script"
    return tagged_block(ACTION_BUTTONS_TAG, read_lua(tdir / _HUD) + "\n" + read_lua(tdir / _ACTION_BUTTONS))


def tagged_block(tag: str, body: str, version: str | None = None) -> str:
    """A block loaders can find and replace in place:

        -- START NAME --
        -- VERSION x --      (optional; card loaders skip an identical version)
        ...code...
        -- END NAME --

    Older builds wrote NAME_V1; the readers still accept it."""
    head = f"-- START {tag} --\n" + (f"-- VERSION {version} --\n" if version else "")
    return f"{head}{body.strip(chr(10))}\n-- END {tag} --"


def compose_model_scripts_bundle(config_dir: Path) -> dict:
    """Scripts our KTUI extender stamps onto models: the versioned model script
    (same version as the cards' KTUI_MODELSCRIPT) plus one tagged movement block
    per kind, chosen per model by the MOUNTED keyword."""
    model = compose_ktui_model_script(config_dir)
    if not model:
        raise ValueError("KTUI model script is not available")
    version = hashlib.sha1(model.encode("utf-8")).hexdigest()[:12]
    tdir = config_dir / "defaults" / "tts-script"
    return {
        "version": version,
        "model": f'KT_MODELSCRIPT_VERSION = "{version}"\n\n' + model,
        "move": tagged_block(MOVE_TOOL_TAG, read_lua(tdir / "move-tool.lua")),
        "sprint": tagged_block(SPRINT_TOOL_TAG, read_lua(tdir / "sprint-movement-tool.lua")),
    }


EXTENDER_STATIC_DIR = Path("_generic-tts-objects") / "scripts" / "ktui-extender"
EXTENDER_MANIFEST_SCHEMA = 1


def _long_string(name: str, text: str) -> str:
    equals = ""
    while "]" + equals + "]" in text:
        equals += "="
    return f"{name} = [{equals}[{text}]{equals}]\n\n"


def _short_version(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


# Team features that live on the model as their own tagged block, installed by
# card Load stats / the Command Node (wrapped diffAndApply, _FEATURES_INSTALLER)
# on the operatives that need them: a weapon with the rule (weaponRule) or the
# keyword (keyword). Links point at main; a build for acc rewrites them
# (localize_links).
_MODEL_FEATURES = (
    # (block tag, match kind, match, script, ((URL variable, picture), ...))
    ("KT_BURN", "weaponRule", "Burn", "burn-action.lua",
     (("KT_BURN_TOKEN_URL", "output/nobz-mob/tokens/nobz-mob-burn.png"),)),
    ("KT_SKILL_AT_ARMS", "keyword", "KASRKIN", "kasrkin-skill-at-arms.lua",
     (("KT_SAA_STRIKE_URL", "config/teams/kasrkin/ui-icons/kasrkin-strike-fast.png"),
      ("KT_SAA_LIGHT_URL", "config/teams/kasrkin/ui-icons/kasrkin-light-em-up.png"),
      ("KT_SAA_CADIA_URL", "config/teams/kasrkin/ui-icons/kasrkin-for-cadia.png"),
      ("KT_SAA_ICE_URL", "config/teams/kasrkin/ui-icons/kasrkin-ice-in-your-veins.png"))),
    ("KT_PYROMORTIS", "keyword", "LEGION OF THE DAMNED", "pyromortis-effects.lua", ()),
    # Drakesteed Agility (asked by the Move node's Sprint) and Draconic Cavalry
    # Tactics (asked by the targeting cone about its target).
    ("KT_EXODITE_MOUNTED", "keyword", "MOUNTED", "exodite-mounted-rules.lua", ()),
)
_RAW_MAIN = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/"


def card_feature_matches(weapon_rules_text: str, keywords) -> set[str]:
    """The feature matches a card's operative needs (for compose_model_features)."""
    upper = {str(k).upper() for k in (keywords or [])}
    out = set()
    for _, kind, match, _, _ in _MODEL_FEATURES:
        if (kind == "weaponRule" and match in weapon_rules_text) or (kind == "keyword" and match in upper):
            out.add(match)
    return out


# Appended AFTER the card loader (datacard-load-stats.lua) on the cards that need
# a feature and in the Command Node loader: wraps diffAndApply so the feature's
# block is installed with the model script. The generic loader on every other
# card stays untouched.
_FEATURES_INSTALLER = '''
local ktFeatureBaseApply = diffAndApply
local function ktFeatureBlocks(data)
    local out = {}
    local weapons = type(data) == "table" and type(data.weapons) == "table" and data.weapons or {}
    local keywords = type(data) == "table" and type(data.keywords) == "table" and data.keywords or {}
    for _, feature in ipairs(KT_MODEL_FEATURES) do
        local needed = false
        if feature.weaponRule then
            for _, weapon in ipairs(weapons) do
                local rules = type(weapon) == "table" and type(weapon.stats) == "table" and weapon.stats.WR
                if type(rules) == "string" and rules:find(feature.weaponRule, 1, true) then needed = true end
            end
        end
        if feature.keyword then
            for _, keyword in ipairs(keywords) do
                if tostring(keyword):upper() == feature.keyword then needed = true end
            end
        end
        if needed then out[#out + 1] = feature.block end
    end
    return out
end
-- Installs (or updates) the blocks an operative needs; re-stamps keep them.
function diffAndApply(model, data, playerColor, replaceScript, modelScript)
    local blocks = ktFeatureBlocks(data)
    local script = modelScript
    if not script and type(KTUI_MODELSCRIPT) == "string" and withMovementBlock then
        script = withMovementBlock(KTUI_MODELSCRIPT)
    end
    local current = ""
    pcall(function() current = model.getLuaScript() or "" end)
    local missing = false
    for _, block in ipairs(blocks) do
        if not current:find(block, 1, true) then missing = true end
    end
    if #blocks == 0 or not script or (not missing and not replaceScript) then
        return ktFeatureBaseApply(model, data, playerColor, replaceScript, modelScript)
    end
    for _, block in ipairs(blocks) do script = script .. "\\n\\n" .. block end
    return ktFeatureBaseApply(model, data, playerColor, true, script)
end
'''


def features_lua(entries: list[tuple[str, str, str]]) -> str:
    """`KT_MODEL_FEATURES` + the installer for (match kind, match, tagged block)."""
    lines = []
    for kind, match, block in entries:
        equals = "="
        while "]" + equals + "]" in block:
            equals += "="
        lines.append(f'    {{{kind} = "{match}", block = [{equals}[{block}]{equals}]}},')
    return "KT_MODEL_FEATURES = {\n" + "\n".join(lines) + "\n}\n" + _FEATURES_INSTALLER


def compose_model_features(config_dir: Path, matches: set[str] | None = None) -> str:
    """Code appended after the card loader; `matches` limits it to the features a
    card needs (card_feature_matches; None = all, the Command Node loader)."""
    entries = []
    for tag, kind, match, script, pictures in _MODEL_FEATURES:
        if matches is not None and match not in matches:
            continue
        body = read_lua(config_dir / "defaults" / "tts-script" / script)
        for url_var, picture in reversed(pictures):
            body = f'{url_var} = "{_RAW_MAIN}{picture}"\n' + body
        entries.append((kind, match, tagged_block(tag, body, _short_version(body))))
    return features_lua(entries) if entries else ""


def compose_extender_board_logic(config_dir: Path) -> str:
    """The extender board's logic as published: its button XML + its Lua."""
    defaults = config_dir / "defaults"
    xml = json.loads((defaults / "ktui-extender-board.json").read_text(encoding="utf-8"))["XmlUI"]
    lua = (defaults / "tts-script" / "ktui-extender-board.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
    return _long_string("KT_EXTENDER_XML", xml) + lua + "\n" + model_script_writer(config_dir)


def model_script_writer(config_dir: Path) -> str:
    """ktWriteModelScript: appended to the objects players place (the board, the
    Command Node), which write model scripts for the datacards and the Command
    Node's helper (TTS 2.0 stops spawned / installed code that writes scripts)."""
    return read_lua(config_dir / "defaults" / "tts-script" / "model-script-writer.lua")


def extender_board_header(manifest_url: str, version: str) -> str:
    """The two lines a saved board keeps in front of its logic; the board's Lua
    writes the same header when it updates itself."""
    return f'KT_EXTENDER_MANIFEST_URL = "{manifest_url}"\nKT_EXTENDER_BOARD_VERSION = "{version}"\n\n'


def compose_extender_static(config_dir: Path) -> dict[str, str]:
    """Files published in output/_generic-tts-objects/scripts/ktui-extender (stable
    paths the board reads): manifest.json, board.lua and the model script parts
    model.lua, move.lua, sprint.lua (plain text: TTS decodes large JSON slowly).
    model-scripts.json is still listed for boards from before the split."""
    board = compose_extender_board_logic(config_dir)
    bundle = compose_model_scripts_bundle(config_dir)
    scripts = json.dumps(bundle, ensure_ascii=False, indent=1) + "\n"
    files = {"board.lua": board, "model-scripts.json": scripts}
    manifest = {
        "schema": EXTENDER_MANIFEST_SCHEMA,
        "board": {"file": "board.lua", "version": _short_version(board)},
        "scripts": {"file": "model-scripts.json", "version": _short_version(scripts)},
    }
    # The parts the board stamps: the operatives' own tools, or (once switched
    # on) the KT_TOOLS connector that calls the shared Move / Targeting nodes.
    from .shared_tools import SHARED_TOOLS_PUBLISHED, compose_shared_model_parts
    parts = compose_shared_model_parts(config_dir) if SHARED_TOOLS_PUBLISHED else bundle
    for key in ("model", "move", "sprint"):
        files[f"{key}.lua"] = parts[key]
        manifest[key] = {"file": f"{key}.lua", "version": _short_version(parts[key])}
    return {"manifest.json": json.dumps(manifest, indent=1) + "\n", **files}


def compose_command_node_loader(config_dir: Path) -> str:
    from ..steps.tts_impl import (
        _apply_generated_counter_states, _build_operative_counter_lua, _build_operative_counters_lua,
    )

    model_script = compose_ktui_model_script(config_dir)
    if not model_script:
        raise ValueError("KTUI model script is not available")
    version = hashlib.sha1(model_script.encode("utf-8")).hexdigest()[:12]
    model_script = f'KT_MODELSCRIPT_VERSION = "{version}"\n\n' + model_script
    script_dir = config_dir / "defaults" / "tts-script"
    scripts = {
        "KTUI_MODELSCRIPT": model_script,
        "MOVE_TOOL_CODE": read_lua(script_dir / "move-tool.lua"),
        "SPRINT_TOOL_CODE": read_lua(script_dir / "sprint-movement-tool.lua"),
    }
    # Shared tools: the node stamps the same parts as the cards: the clean model
    # base + KT_MODEL_FACING (the node sets kt_front, the facing block turns the
    # base ring and UI with it) + action buttons, and the KT_TOOLS connector.
    from .shared_tools import COMMAND_NODE_SHARED_TOOLS, _version, compose_card_shared_parts
    if COMMAND_NODE_SHARED_TOOLS:
        model, tools = compose_card_shared_parts(config_dir)
        model = f'KT_MODELSCRIPT_VERSION = "{_version(model)}"\n\n' + model
        scripts.update({"KT_NODE_MODEL": model, "KT_NODE_MOVE": tools, "KT_NODE_SPRINT": tools})
        # The vendored extender script writes scripts itself (its spawners): TTS
        # 2.0 stops the helper installing it. The node stamps the clean base.
        scripts["KTUI_MODELSCRIPT"] = model
        version = _version(model)
    parts = [f'KTUI_MODELSCRIPT_VERSION = "{version}"\n\n']
    for name, script in scripts.items():
        equals = ""
        while "]" + equals + "]" in script:
            equals += "="
        parts.append(f"{name} = [{equals}[{script}]{equals}]\n\n")
    parts.append(read_lua(script_dir / "datacard-load-stats.lua"))
    config = yaml.safe_load((config_dir / "team-config.yaml").read_text(encoding="utf-8"))
    counters = {
        team: info["operative_counter"] for team, info in config.get("teams", {}).items()
        if info.get("operative_counter")
    }
    setups = {team: {"name": counter["name"], "kind": "counter"} for team, counter in counters.items()}
    multi_counters = {
        team: info for team, info in config.get("teams", {}).items() if info.get("operative_counters")
    }
    for team, info in multi_counters.items():
        label = info.get("operative_counters_menu", "Add Counters").removeprefix("Add ")
        setups[team] = {"name": label, "kind": "counter"}
    for team, info in config.get("teams", {}).items():
        rule = info.get("faction_rule")
        if team not in setups and rule and rule.get("options"):
            setups[team] = {**rule, "kind": "choice"}
    metadata = json.dumps(setups)
    parts.append("\n" + compose_model_features(config_dir))
    parts.append(f"\nNODE_COUNTER_SETUP = [====[{metadata}]====]\n")
    parts.append("\nfunction ktCommandNodeAddCounters(params)\n"
                 "    local findModelOnCard = function() return params.model end\n")
    for team, counter in counters.items():
        parts.append(f"    if params.team == {json.dumps(team)} then\n")
        parts.append(_build_operative_counter_lua(team, counter, "main"))
        parts.append("\n        addOperativeCounterToModel(params.playerColor)\n"
                     "        return true\n    end\n")
    for team, info in multi_counters.items():
        parts.append(f"    if params.team == {json.dumps(team)} then\n")
        prepared = [_apply_generated_counter_states(counter) for counter in info["operative_counters"]]
        parts.append(_build_operative_counters_lua(
            team, prepared, "main", info.get("operative_counters_menu", "Add Counters"), filter_keywords=True,
        ))
        parts.append("\n        addOperativeCountersToModel(params.playerColor)\n"
                     "        return true\n    end\n")
    parts.append("    return false\nend\n")
    return "".join(parts)
