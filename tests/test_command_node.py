import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

from pipeline.steps import extract_stats, generate_tts, tts_impl
from pipeline.utils.ktui_model_script import compose_command_node_loader, compose_ktui_model_script
from pipeline.utils import shared_tools
from pipeline.utils.lua_minify import read_lua
from tools.build_command_node import ROOT, SCRIPT, build_save
from tools.check_gmnotes_parity import BASELINE, gmnotes_manifest

CONFIG = ROOT / "config"
# kt-hud.lua (the HUD every tool writes through) + the shim that rebuilds a row's
# text from its lines for the tests' Global.UI stubs.
HUD_LUA = ((CONFIG / "defaults" / "tts-script" / "kt-hud.lua").read_text(encoding="utf-8") + "\n"
           + (ROOT / "tests" / "hud-test-shim.lua").read_text(encoding="utf-8") + "\n")


def embedded_card_data(box):
    return {
        data["name"]: data
        for card in tts_impl._find_datacards(box)
        if card.get("GMNotes") and "function diffAndApply" in card.get("LuaScript", "")
        for data in [json.loads(card["GMNotes"])]
        if data.get("name") and data.get("stats")
    }


def lua_literal(value):
    if value is None:
        return "nil"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, str):
        return '"' + "".join(f"\\{byte:03d}" for byte in value.encode("utf-8")) + '"'
    if isinstance(value, list):
        return "{" + ",".join(lua_literal(item) for item in value) + "}"
    return "{" + ",".join(f"[{lua_literal(key)}]={lua_literal(item)}" for key, item in value.items()) + "}"


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua parity")
def test_real_team_data_converts_to_existing_card_fields():
    npx = shutil.which("npx")
    assert npx, "npx is required for the optional Lua parity check"
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    cases = []
    for slug, title in [
        ("blades-of-khaine", "Blades Of Khaine"),
        ("warpcoven", "Warpcoven"),
        ("exodite-dragon-masters", "Exodite Dragon Masters"),
    ]:
        team_path = ROOT / "output" / slug / "data" / f"{slug}-team-data.json"
        box_path = ROOT / "output" / slug / "tts_objects" / f"{title}.json"
        team = extract_stats.prepare_team_data(json.loads(team_path.read_text(encoding="utf-8")), rules)
        cards = embedded_card_data(json.loads(box_path.read_text(encoding="utf-8")))
        for operative in team["datacards"]:
            if operative["name"] not in cards:
                continue
            expected = dict(cards[operative["name"]])
            expected.pop("description", None)
            cases.append({"operative": operative, "rules": {}, "expected": expected})

    lua = """
dofile("config/defaults/tts-script/command-node.lua")
local cases = CASES
local function equal(left, right)
    if type(left) ~= type(right) then return false end
    if type(left) ~= "table" then return left == right end
    for key, value in pairs(left) do if not equal(value, right[key]) then return false end end
    for key in pairs(right) do if left[key] == nil then return false end end
    return true
end
for _, case in ipairs(cases) do
    local actual, reason = commandNodeModelData(case.operative, case.rules)
    assert(actual and equal(actual, case.expected), case.operative.name .. ": " .. tostring(reason))
end
print("parity " .. #cases)
""".replace("CASES", lua_literal(cases))
    result = subprocess.run(
        [npx, "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=lua, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == f"parity {len(cases)}", result.stderr


def test_prepared_fields_reuse_card_loadouts_without_mutating_source():
    team_path = ROOT / "output" / "blades-of-khaine" / "data" / "blades-of-khaine-team-data.json"
    box_path = ROOT / "output" / "blades-of-khaine" / "tts_objects" / "Blades Of Khaine.json"
    team = json.loads(team_path.read_text(encoding="utf-8"))
    box = json.loads(box_path.read_text(encoding="utf-8"))
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    original_team = json.loads(json.dumps(team))
    enriched = extract_stats.prepare_team_data(team, rules)
    expected = embedded_card_data(box)

    assert team == original_team
    assert "node_weapon_rules" not in enriched
    assert enriched["model_data_version"] == 1
    assert all("selection" not in item for item in enriched.get("operatives_selection", []))
    for original, operative in zip(team["datacards"], enriched["datacards"]):
        assert "node" not in operative
        model = expected[original["name"]]
        assert operative.get("selection") == model.get("selection")
        assert operative["stats"] == model["stats"]
        assert [weapon["type"] for weapon in operative["weapons"]] == [
            "melee" if weapon["name"].startswith("[F4641D]M[-]") else "ranged"
            for weapon in model["weapons"]
        ]
        resolved = {}
        for weapon in operative["weapons"]:
            resolved.update(weapon["weapon_rules"])
        assert resolved == model["weapon_rules"]
        for key in ("name", "apl", "movement", "save", "wounds", "base_size"):
            assert operative.get(key) == original.get(key)


def test_canoptek_warrior_and_crawler_loadout_options_are_precomputed():
    team = json.loads((ROOT / "output/canoptek-circle/data/canoptek-circle-team-data.json").read_text(encoding="utf-8"))
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    team = extract_stats.prepare_team_data(team, rules)
    nodes = {
        operative["name"]: operative["selection"]
        for operative in team["datacards"]
        if operative["name"] in {"CANOPTEK MACROCYTE WARRIOR", "CANOPTEK TOMB CRAWLER"}
    }

    assert [option["label"] for option in nodes["CANOPTEK MACROCYTE WARRIOR"]["groups"][0]] == [
        "Gauss scalpel; claws and tail", "Tesla caster; claws and tail"
    ]
    assert [option["label"] for option in nodes["CANOPTEK TOMB CRAWLER"]["groups"][0]] == [
        "Twin gauss reapers; claws", "Transdimensional isolator; claws"
    ]


def test_all_prepared_team_data_preserves_exact_serialized_gmnotes():
    expected = json.loads(BASELINE.read_text(encoding="utf-8"))
    assert len(expected["teams"]) == 50
    assert sum(map(len, expected["teams"].values())) == 468
    assert gmnotes_manifest(prepared=True) == expected


def test_preparation_is_idempotent_and_cards_do_not_reclassify(monkeypatch):
    team = json.loads((ROOT / "output/angels-of-death/data/angels-of-death-team-data.json").read_text(encoding="utf-8"))
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    prepared = extract_stats.prepare_team_data(team, rules)
    assert extract_stats.prepare_team_data(prepared, rules) == prepared

    def unexpected(*args, **kwargs):
        pytest.fail("Prepared card serialization repeated upstream weapon or selection processing")

    monkeypatch.setattr(tts_impl, "_match_weapon_rules", unexpected)
    monkeypatch.setattr(tts_impl, "_build_selection_for_gmnotes", unexpected)
    for operative in prepared["datacards"]:
        expected = tts_impl._build_gm_notes(operative, prepared, {})
        assert expected["stats"] == operative["stats"]
        assert expected["weapon_rules"]


@pytest.mark.parametrize("team_path", sorted((ROOT / "output").glob("*/data/*-team-data.json")),
                         ids=lambda path: path.parent.parent.name)
def test_real_card_embedding_keeps_gmnotes_and_lua_exactly_unchanged(team_path, tmp_path):
    raw = json.loads(team_path.read_text(encoding="utf-8"))
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    prepared = extract_stats.prepare_team_data(raw, rules)
    slug = raw["team"]
    target = tmp_path / slug / "data" / team_path.name
    target.parent.mkdir(parents=True)
    original_cards = [{"CardID": 1000 + index, "Nickname": operative["name"]}
                      for index, operative in enumerate(raw["datacards"])]
    before = {"ContainedObjects": json.loads(json.dumps(original_cards))}
    after = {"ContainedObjects": json.loads(json.dumps(original_cards))}
    target.write_text(json.dumps(raw, ensure_ascii=False), encoding="utf-8")
    assert tts_impl.embed_datacard_stats(before, slug, tmp_path, CONFIG)
    target.write_text(json.dumps(prepared, ensure_ascii=False), encoding="utf-8")
    assert tts_impl.embed_datacard_stats(after, slug, tmp_path, CONFIG)
    expected_hashes = json.loads(BASELINE.read_text(encoding="utf-8"))["teams"][slug]
    for legacy, current in zip(before["ContainedObjects"], after["ContainedObjects"]):
        assert current["GMNotes"] == legacy["GMNotes"], (slug, current["Nickname"])
        assert current["LuaScript"] == legacy["LuaScript"], (slug, current["Nickname"])
        assert hashlib.sha256(current["GMNotes"].encode("utf-8")).hexdigest() == expected_hashes[current["Nickname"]]


def test_saved_object_embeds_current_node_script():
    script = SCRIPT.read_text(encoding="utf-8")
    save = json.loads(json.dumps(build_save(script)))

    assert save["SaveName"] == "Kill Team Command Node"
    assert len(save["ObjectStates"]) == 1
    node = save["ObjectStates"][0]
    assert node["Name"] == "Custom_Tile"
    assert node["CustomImage"]["CustomTile"] == {
        "Type": 1, "Thickness": 0.2, "Stackable": False, "Stretch": True,
    }
    assert node["CustomImage"]["ImageURL"].endswith("C19BB145DB4C70E131F1184AC1C81EC5EC446D31/")
    assert node["ColorDiffuse"] == {"r": 0.2, "g": 0.2, "b": 0.2}
    assert node["Transform"]["scaleX"] == node["Transform"]["scaleZ"] == 1
    assert save["ObjectStates"][0]["LuaScript"] == script
    assert "function commandNodeConfirm" in script
    assert "NODE_TEAM_DATA" not in script
    assert "NODE_APPLY_SCRIPT" not in script


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_custom_team_builder_saves_and_reloads_custom_operatives():
    from pipeline.utils.tts_saved_objects import compose_command_node_static

    node = compose_command_node_static(CONFIG)["node.lua"]
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    rule_types = json.loads((CONFIG / "weapon_rule_types.json").read_text(encoding="utf-8"))
    lua = r'''
load, loadstring = nil, nil -- TTS has neither
local persisted, ui = nil, ""
local loader = "function rebuildDescription() end\nKTUI_MODELSCRIPT = ''\n"
    .. "function diffAndApply(model, data, playerColor, force, replaceScript, modelScript) end"
-- Encoded values are kept by key and copied both ways, like real serialisation.
local encoded, encodedCount = {}, 0
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = copy(item) end
    return result
end
JSON = {
    decode = function(text)
        if text == "team-index" then return {test = {team_url = "unused"}} end
        if text == "weapon-rules" then return COMMAND_NODE_WEAPON_RULES end
        if text == "weapon-rule-types" then return COMMAND_NODE_WEAPON_RULE_TYPES end
        if encoded[text] then return copy(encoded[text]) end
        error("unexpected JSON payload " .. tostring(text))
    end,
    encode = function(value)
        -- A long, varied key: team codes then run LZW on real-sized input.
        encodedCount = encodedCount + 1
        local seed, bytes = encodedCount, {}
        for index = 1, 6000 do
            seed = (seed * 1103515245 + 12345) % 2147483648
            bytes[index] = string.char(index % 7 == 0 and 34 or math.floor(seed / 65536) % 256)
        end
        local key = "json-" .. encodedCount .. ":" .. table.concat(bytes) .. ("abcab"):rep(200)
        encoded[key] = copy(value)
        return key
    end,
}
local function save()
    local key = onSave()
    persisted = key == "" and {customTeams = {}} or JSON.decode(key)
    return key
end
WebRequest = {get = function(url, callback)
    if url:find("team-urls.json", 1, true) then
        callback({text = "team-index", response_code = 200})
    elseif url:find("command-node-loader.lua", 1, true) then
        callback({text = loader, response_code = 200})
    elseif url:find("weapon_rule_types.json", 1, true) then
        callback({text = "weapon-rule-types", response_code = 200})
    elseif url:find("weapon_rules.json", 1, true) then
        callback({text = "weapon-rules", response_code = 200})
    else
        error("unexpected request " .. url)
    end
end}
Wait = {frames = function(fn) fn() end}
function broadcastToColor() end
self = {
    addContextMenuItem = function() end,
    setName = function() end,
    getScale = function() return {x = 1, y = 1, z = 1} end,
    getBoundsNormalized = function() return {size = {x = 1, y = 0.2, z = 1}} end,
    setVectorLines = function() end,
    createButton = function() end,
    editButton = function() end,
    getGUID = function() return "node" end,
    UI = {setXml = function(xml) ui = xml end},
}
function getObjectsWithTag() return {} end
dofile("config/defaults/tts-script/command-node.lua")
onLoad("")
commandNodeStart(nil, "White")
commandNodeShowCustomTeams({color = "White"})
commandNodeCustomNew({color = "White"})
local function set(id, value)
    commandNodeCustomInput({color = "White"}, value, id)
end
set("custom_team_name", "My Kill Team")
set("custom_team_count", "1")
commandNodeCustomBegin({color = "White"})
set("custom_op_name", "Test operative")
set("custom_apl", "2")
set("custom_move", "6")
set("custom_save", "3")
set("custom_wounds", "8")
set("custom_base", "60x35")
set("custom_keywords", "MOUNTED, Test")
commandNodeCustomProfileNext({color = "White"})
commandNodeCustomNewWeapon({color = "White"})
set("custom_weapon_name", "Test weapon")
set("custom_weapon_range", "8")
set("custom_weapon_atk", "4")
set("custom_weapon_hit", "3")
set("custom_weapon_normal", "3")
set("custom_weapon_crit", "4")
commandNodeCustomShowRules({color = "White"})
assert(not ui:find("page_next", 1, true), "all rules fit on one page")
assert(ui:find(">Silent<", 1, true) and not ui:find(">Brutal<", 1, true), "ranged rules only")
commandNodeCustomToggleRule({color = "White"}, nil, "custom_rule_1") -- Accurate x
set("custom_rx_1", "1")
commandNodeCustomNewRule({color = "White"})
set("custom_rule_name", "Crushing")
set("custom_rule_text", "A custom weapon rule.")
commandNodeCustomAddRule({color = "White"})
assert(ui:find(">Crushing<", 1, true), "custom rule listed and back on the rules")
commandNodeCustomRulesDone({color = "White"})
commandNodeCustomSaveWeapon({color = "White"})
assert(ui:find('Range 8&quot;, Accurate 1, Crushing', 1, true), "weapon list shows the added weapon and its rules")
commandNodeCustomEditWeapon({color = "White"}, nil, "custom_wedit_1")
assert(ui:find("Edit weapon", 1, true) and ui:find("Accurate 1", 1, true), "editing loads the weapon")
assert(ui:find('id="custom_weapon_crit" onValueChanged="commandNodeCustomInput" text="4"', 1, true), "damage is split")
commandNodeCustomSaveWeapon({color = "White"})
commandNodeCustomNewWeapon({color = "White"})
commandNodeCustomWeaponType({color = "White"}, nil, "custom_wtype_melee")
commandNodeCustomShowRules({color = "White"})
assert(ui:find(">Brutal<", 1, true) and not ui:find(">Accurate<", 1, true) and not ui:find(">Silent<", 1, true), "melee rules only")
commandNodeCustomRulesDone({color = "White"})
set("custom_weapon_name", "Knife")
set("custom_weapon_atk", "3")
set("custom_weapon_hit", "4+")
set("custom_weapon_normal", "2")
set("custom_weapon_crit", "3")
commandNodeCustomSaveWeapon({color = "White"})
assert(ui:find("[M] Knife", 1, true), "melee weapon listed")
commandNodeCustomRemoveWeapon({color = "White"}, nil, "custom_wdel_2")
assert(not ui:find("Knife", 1, true), "removed weapon is gone")
assert(ui:find(">Abilities<", 1, true) and ui:find(">Unique actions<", 1, true), "one loadout page with all sections")
commandNodeCustomNewEntry({color = "White"}, nil, "custom_ability_new")
set("custom_ability_name", "Test ability")
set("custom_ability_text", "An ability.")
commandNodeCustomSaveEntry({color = "White"})
assert(ui:find("Test ability\nAn ability.", 1, true) and ui:find("[R] Test weapon", 1, true), "back on the loadout overview")
commandNodeCustomNewEntry({color = "White"}, nil, "custom_ability_new")
set("custom_ability_name", "Second ability")
set("custom_ability_text", "Another ability.")
commandNodeCustomSaveEntry({color = "White"})
commandNodeCustomNewEntry({color = "White"}, nil, "custom_action_new")
set("custom_action_name", "Fast action")
set("custom_action_ap", "0")
set("custom_action_text", "A free action.")
commandNodeCustomSaveEntry({color = "White"})
assert(ui:find("Fast action (0AP)", 1, true), "AP override becomes the (xAP) suffix")
commandNodeCustomEditEntry({color = "White"}, nil, "custom_action_edit_1")
assert(ui:find('id="custom_action_name" onValueChanged="commandNodeCustomInput" text="Fast action"', 1, true)
    and ui:find('id="custom_action_ap" onValueChanged="commandNodeCustomInput" text="0"', 1, true), "AP split out for editing")
commandNodeCustomEntryBack({color = "White"})
commandNodeCustomNewEntry({color = "White"}, nil, "custom_action_new")
set("custom_action_name", "Test action")
set("custom_action_text", "An action.")
commandNodeCustomSaveEntry({color = "White"})
for i = 1, 10 do
    commandNodeCustomNewEntry({color = "White"}, nil, "custom_ability_new")
    set("custom_ability_name", "Extra " .. i)
    set("custom_ability_text", "Filler.")
    commandNodeCustomSaveEntry({color = "White"})
end
assert(ui:find("Extra 10", 1, true) and not ui:find("page_next", 1, true), "loadout extends instead of paging")
for i = 1, 10 do commandNodeCustomRemoveEntry({color = "White"}, nil, "custom_ability_del_3") end
commandNodeCustomDraftExport({color = "White"})
assert(ui:find('id="custom_code_out" onValueChanged="commandNodeCustomInput" text="KTCT2:', 1, true), "draft exports before saving")
commandNodeCustomDraftExportBack({color = "White"})
assert(ui:find("Save custom team", 1, true), "back on the last loadout page")
commandNodeCustomFinishOperative({color = "White"})
local savedKey = save()
assert(#persisted.customTeams == 1, "saved custom team")
local saved = persisted.customTeams[1]
local operative = saved.operatives[1]
local weapon = operative.weapons[1]
assert(saved.name == "My Kill Team" and operative.stats.Base == "60x35" and operative.stats.Save == 3)
assert(#operative.weapons == 1 and weapon.type == "ranged" and weapon.stats.HIT == "3+" and weapon.stats.DMG == "3/4")
assert(weapon.stats.WR == 'Range 8", Accurate 1, Crushing', weapon.stats.WR)
assert(weapon.weapon_rules["Accurate x"] == COMMAND_NODE_WEAPON_RULES["Accurate x"])
assert(weapon.weapon_rules["Range x"] == COMMAND_NODE_WEAPON_RULES["Range x"])
assert(weapon.weapon_rules.Crushing == "A custom weapon rule.")
assert(#operative.abilities == 2 and #operative.actions == 2, "entries saved")
assert(operative.actions[1].name == "Fast action (0AP)" and operative.actions[2].name == "Test action (1AP)", "AP default is 1")
assert(ui:find("My Kill Team", 1, true), "custom roster opens after saving")
assert(not ui:find("setup_cardbox", 1, true), "no cardbox for custom teams")

dofile("config/defaults/tts-script/command-node.lua")
onLoad(savedKey)
commandNodeStart(nil, "White")
commandNodeShowCustomTeams({color = "White"})
local modelData, loadedKeywords = commandNodeModelData, nil
commandNodeModelData = function(operative, rules)
    loadedKeywords = operative.keywords
    return modelData(operative, rules)
end
commandNodeChooseSavedCustom({color = "White"}, nil, "saved_custom_1")
commandNodeModelData = modelData
assert(ui:find("My Kill Team", 1, true), "saved custom team can be selected after reload")
assert(loadedKeywords[1] == "MY KILL TEAM" and loadedKeywords[2] == "MOUNTED", "team name is the first keyword")
save()
assert(#persisted.customTeams == 1, "custom team remains saved")

-- Export, delete, import the code again.
commandNodeCancel({color = "White"})
commandNodeStart(nil, "White")
commandNodeShowCustomTeams({color = "White"})
commandNodeCustomExport({color = "White"}, nil, "custom_export_1")
local code = ui:match('id="custom_code_out" onValueChanged="commandNodeCustomInput" text="(KTCT2:[^"]+)"')
assert(code, "export shows a code")
commandNodeCustomCodeBack({color = "White"})
commandNodeCustomDelete({color = "White"}, nil, "custom_delete_1")
commandNodeCustomDeleteConfirm({color = "White"})
save()
assert(#persisted.customTeams == 0, "team deleted")
commandNodeCustomImport({color = "White"})
commandNodeCustomInput({color = "White"}, "KTCT2:not-a-code", "custom_code_in")
commandNodeCustomImportCode({color = "White"})
save()
assert(#persisted.customTeams == 0, "a damaged code is refused")
commandNodeCustomInput({color = "White"}, "  " .. code .. "\n", "custom_code_in")
commandNodeCustomImportCode({color = "White"})
save()
assert(#persisted.customTeams == 1, "code imported")
local imported = persisted.customTeams[1].operatives[1].weapons[1]
assert(persisted.customTeams[1].name == "My Kill Team")
assert(imported.weapon_rules["Accurate x"] == COMMAND_NODE_WEAPON_RULES["Accurate x"], "known rule text restored")
assert(imported.weapon_rules.Crushing == "A custom weapon rule.", "custom rule text kept")
assert(imported.stats.WR == 'Range 8", Accurate 1, Crushing' and imported.stats.DMG == "3/4", "weapon rebuilt")
assert(imported.builder.rules["Accurate x"] == 1 and imported.builder.range == 8, "editor state rebuilt")
assert(#persisted.customTeams[1].operatives[1].abilities == 2, "abilities imported")
commandNodeCustomImport({color = "White"})
commandNodeCustomInput({color = "White"}, code, "custom_code_in")
commandNodeCustomImportCode({color = "White"})
save()
assert(persisted.customTeams[2].name == "My Kill Team (2)", "an import with a taken name is renamed")
print("custom team save passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input="COMMAND_NODE_WEAPON_RULES = " + lua_literal(rules) + "\n"
            + "COMMAND_NODE_WEAPON_RULE_TYPES = " + lua_literal(rule_types) + "\n" + node + "\n" + lua,
        cwd=ROOT, capture_output=True, text=True,
        encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "custom team save passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_edit_model_reads_and_reapplies_an_operative():
    from pipeline.utils.tts_saved_objects import compose_command_node_static

    node = compose_command_node_static(CONFIG)["node.lua"]
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    rule_types = json.loads((CONFIG / "weapon_rule_types.json").read_text(encoding="utf-8"))
    lua = r'''
load, loadstring = nil, nil -- TTS has neither
local ui = ""
local loader = "function rebuildDescription() end\nKTUI_MODELSCRIPT = ''\n"
    .. "function diffAndApply(model, data, playerColor, force, replaceScript, modelScript) end"
local encoded, encodedCount = {}, 0
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = copy(item) end
    return result
end
JSON = {
    decode = function(text)
        if text == "team-index" then return {test = {team_url = "unused"}} end
        if text == "weapon-rules" then return COMMAND_NODE_WEAPON_RULES end
        if text == "weapon-rule-types" then return COMMAND_NODE_WEAPON_RULE_TYPES end
        if encoded[text] then return copy(encoded[text]) end
        error("unexpected JSON payload " .. tostring(text))
    end,
    encode = function(value)
        encodedCount = encodedCount + 1
        local key = "json-" .. encodedCount
        encoded[key] = copy(value)
        return key
    end,
}
WebRequest = {get = function(url, callback)
    if url:find("team-urls.json", 1, true) then
        callback({text = "team-index", response_code = 200})
    elseif url:find("command-node-loader.lua", 1, true) then
        callback({text = loader, response_code = 200})
    elseif url:find("weapon_rule_types.json", 1, true) then
        callback({text = "weapon-rule-types", response_code = 200})
    elseif url:find("weapon_rules.json", 1, true) then
        callback({text = "weapon-rules", response_code = 200})
    else
        error("unexpected request " .. url)
    end
end}
local vector = {}
vector.__index = vector
vector.__add = function(a, b) return setmetatable({x = a.x + (b.x or b[1]), y = a.y + (b.y or b[2]), z = a.z + (b.z or b[3])}, vector) end
function Vector(x, y, z) return setmetatable({x = x, y = y, z = z}, vector) end
local objects, guidCount, applied, destroyed = {}, 0, nil, {}
local function object(fields)
    guidCount = guidCount + 1
    local obj = {guid = "obj" .. guidCount, script_state = "", type = "BlockSquare"}
    for key, value in pairs(fields or {}) do obj[key] = value end
    obj.getGUID = function() return obj.guid end
    obj.getPosition = function() return Vector(0, 0, 0) end
    obj.getRotation = function() return obj.rotation or {x = 0, y = 0, z = 0} end
    obj.getScale = function() return {x = 1, y = 1, z = 1} end
    obj.getBoundsNormalized = function() return {size = {x = 1, y = 0.1, z = 1}} end
    for _, name in ipairs({"setScale", "setLock", "setName", "setColorTint", "addTag", "createButton",
        "setInvisibleTo", "setGMNotes", "setLuaScript", "reload"}) do obj[name] = function() end end
    obj.destruct = function() destroyed[obj.guid] = true; objects[obj.guid] = nil end
    obj.getVar = function(name) return name == "KT_NODE_HELPER_READY" or nil end
    obj.call = function(name, params)
        if name == "ktCommandNodeApply" then applied = params; return {applied = true, changes = 0} end
    end
    objects[obj.guid] = obj
    return obj
end
function getObjectFromGUID(guid) return objects[guid] end
function spawnObject(params)
    local spawned = object()
    params.callback_function(spawned)
    return spawned
end
local model = object({type = "Custom_Model", rotation = {x = 0, y = 10, z = 0}})
encoded["model-state"] = {kt_front = 90,
    stats = {APL = 2, Move = 6, Save = 3, Wounds = 12, Base = "32"},
    info = {name = "Intercessor", categories = {"Operative", "ANGELS OF DEATH", "LEADER"},
        weapons = {
            {name = "[1E87FF]R[-] Bolt rifle", plain_name = "Bolt rifle",
                stats = {ATK = "4", HIT = "3+", DMG = "3/4", WR = "Range 8\226\128\179, Piercing 1, Heavy (Dash only)"}},
            {name = "[F4641D]M[-] Fists", plain_name = "Fists", stats = {ATK = "3", HIT = "3+", DMG = "3/4", WR = ""}},
            {name = "(M) Gun butt", stats = {ATK = "3", HIT = "4+", DMG = "2/3", WR = ""}},
            {name = "[1E87FF]R[-] (R) Plasma", plain_name = "(R) Plasma", stats = {ATK = "4", HIT = "3+", DMG = "4/6", WR = ""}},
        },
        rules = {["Range x"] = "range text", ["Piercing x"] = "piercing text", Heavy = "heavy text"},
        abilities = {{name = "Ability", text = "Ability text"}}, actions = {}}}
model.script_state = "model-state"
Physics = {cast = function() return {{hit_object = model}} end}
Wait = {frames = function(fn) fn() end, condition = function(fn) fn() end, time = function(fn) fn() end}
function broadcastToColor() end
self = {
    addContextMenuItem = function() end,
    setName = function() end,
    getScale = function() return {x = 1, y = 1, z = 1} end,
    getBoundsNormalized = function() return {size = {x = 1, y = 0.2, z = 1}} end,
    getRotation = function() return {x = 0, y = 0, z = 0} end,
    getPosition = function() return Vector(0, 0, 0) end,
    positionToWorld = function(position) return position end,
    setVectorLines = function() end,
    createButton = function() end,
    editButton = function() end,
    getGUID = function() return "node" end,
    UI = {setXml = function(xml) ui = xml end},
}
function getObjectsWithTag() return {} end
dofile("config/defaults/tts-script/command-node.lua")
onLoad("")
commandNodeStart(nil, "White")
commandNodeEditModel({color = "White"})
assert(ui:find("Read model", 1, true), "edit tile screen")
commandNodeCustomEditRead({color = "White"})
assert(ui:find("Edit model: profile", 1, true) and ui:find('text="Intercessor"', 1, true), "profile read")
assert(ui:find('text="ANGELS OF DEATH, LEADER"', 1, true), "keywords read without Operative")
commandNodeCustomInput({color = "White"}, "14", "custom_wounds")
commandNodeCustomProfileNext({color = "White"})
assert(ui:find("Range 8\226\128\179, Piercing 1, Heavy (Dash only)", 1, true), "unedited weapon kept as read")
commandNodeCustomEditWeapon({color = "White"}, nil, "custom_wedit_1")
assert(ui:find('id="custom_weapon_range" onValueChanged="commandNodeCustomInput" text="8"', 1, true), "range read")
commandNodeCustomSaveWeapon({color = "White"})
commandNodeCustomEditEntry({color = "White"}, nil, "custom_ability_edit_1")
assert(ui:find('id="custom_ability_text" onValueChanged="commandNodeCustomInput" text="', 1, true)
    and ui:find("Edit ability", 1, true), "ability loaded for editing")
commandNodeCustomInput({color = "White"}, "Reworded text.", "custom_ability_text")
commandNodeCustomSaveEntry({color = "White"})
assert(ui:find("Ability\nReworded text.", 1, true) and ui:find("+ Add ability", 1, true), "ability edited in place")
assert(ui:find("Apply to model", 1, true), "apply button")
commandNodeCustomFinishOperative({color = "White"})
assert(applied and applied.model == model, "applied to the read model")
local data = applied.data
assert(data.stats.Wounds == 14 and data.stats.Save == 3 and data.stats.Base == "32", "stats")
assert(data.keywords[1] == "Operative" and data.keywords[2] == "ANGELS OF DEATH", "keywords")
assert(data.weapons[1].stats.WR == 'Range 8", Heavy (Dash only), Piercing 1', data.weapons[1].stats.WR)
assert(data.weapon_rules["Heavy (Dash only)"] == "heavy text" and data.weapon_rules["Piercing x"], "rule texts")
assert(data.weapons[2].name == "[F4641D]M[-] Fists" and data.weapons[2].stats.WR == "", "melee weapon kept")
assert(data.weapons[3].name == "[F4641D]M[-] Gun butt" and data.weapons[3].plain_name == "Gun butt", data.weapons[3].name)
assert(data.weapons[4].name == "[1E87FF]R[-] Plasma" and data.weapons[4].plain_name == "Plasma", data.weapons[4].name)
assert(#data.abilities == 1 and data.abilities[1].name == "Ability"
    and data.abilities[1].text == "Reworded text.", "ability edited, not duplicated")
assert(applied.heading == 100, "facing kept: " .. tostring(applied.heading))
local tiles = 0
for _, obj in pairs(objects) do if obj ~= model then tiles = tiles + 1 end end
assert(tiles == 0, "tile and helper removed")
print("edit model passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input="COMMAND_NODE_WEAPON_RULES = " + lua_literal(rules) + "\n"
            + "COMMAND_NODE_WEAPON_RULE_TYPES = " + lua_literal(rule_types) + "\n" + node + "\n" + lua,
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "edit model passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
@pytest.mark.parametrize("shared", [False, True], ids=["full-script", "shared-nodes"])
def test_custom_operatives_apply_in_both_stamping_modes(shared):
    source = (CONFIG / "defaults" / "tts-script" / "command-node.lua").read_text(encoding="utf-8")
    adapter = re.search(r"local APPLY_ADAPTER = \[\[\n(.*?)\n\]\]", source, re.S).group(1)
    loader = ("KTUI_MODELSCRIPT = 'FULL_BASE'\nMOVE_TOOL_CODE = 'FULL_MOVE'\nSPRINT_TOOL_CODE = 'FULL_SPRINT'\n"
              + ("KT_NODE_MODEL = 'NODE_BASE'\nKT_NODE_MOVE = 'NODE_MOVE'\nKT_NODE_SPRINT = 'NODE_SPRINT'\n"
                 if shared else ""))
    lua = r'''
dofile("config/defaults/tts-script/command-node.lua")
local encoded
JSON = {decode = function() return {} end, encode = function(value) encoded = value; return "{}" end}
Player = {White = {steam_id = "white-steam"}}
function rebuildDescription() return "" end
local stamped = {}
function diffAndApply(model, data, color, force, modelScript) stamped[data.name] = modelScript; return {} end
assert(load(LOADER))()
assert(load(ADAPTER))()
local function model()
    return {getRotation = function() return {y = 0} end, clearButtons = function() end,
        clearInputs = function() end, UI = {setXml = function() end}}
end
for _, operative in ipairs({
    {name = "Rider", keywords = {"Custom", "MOUNTED"}},
    {name = "Trooper", keywords = {"Custom"}},
}) do
    operative.stats = {APL = 2, Move = 6, Save = 4, Wounds = 8, Base = "32"}
    operative.weapons = {{name = "Gun", type = "ranged", stats = {ATK = 4, HIT = "3+", DMG = "3/4", WR = "-"},
        weapon_rules = {}}}
    operative.abilities, operative.actions = {}, {}
    local data = assert(commandNodeModelData(operative))
    assert(ktCommandNodeApply({model = model(), data = data, playerColor = "White", heading = 0}).applied)
    -- The player setting up the team owns the models (team-wide rules find "your" operatives).
    assert(encoded.owner == "white-steam", tostring(encoded.owner))
end
print(stamped.Rider .. "|" .. stamped.Trooper)
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=f"LOADER = {lua_literal(loader)}\nADAPTER = {lua_literal(adapter)}\n{lua}",
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    rider, trooper = result.stdout.strip().split("|")
    if shared:
        assert (rider, trooper) == ("NODE_BASE\n\nNODE_SPRINT", "NODE_BASE\n\nNODE_MOVE")
    else:
        assert rider.startswith("FULL_BASE") and "KT_SPRINT_TOOL" in rider and "FULL_SPRINT" in rider
        assert trooper.startswith("FULL_BASE") and "KT_MOVE_TOOL" in trooper and "FULL_MOVE" in trooper


def test_existing_card_loadouts_are_preserved():
    path = ROOT / "output" / "angels-of-death" / "tts_objects" / "Angels Of Death.json"
    box = json.loads(path.read_text(encoding="utf-8"))
    cards = embedded_card_data(box)
    sergeant = cards["ASSAULT INTERCESSOR SERGEANT"]

    assert len(cards) == 9
    assert sergeant["selection"]["exclusive_sets"] == [[0, 1], [2]]
    assert "script" not in sergeant
    assert len(json.dumps(cards, ensure_ascii=False)) < path.stat().st_size / 10


def test_embedded_card_data_matches_warpcoven_datacards():
    path = ROOT / "output" / "warpcoven" / "tts_objects" / "Warpcoven.json"
    box = json.loads(path.read_text(encoding="utf-8"))

    cards = embedded_card_data(box)
    deck = next(item for item in box["ContainedObjects"] if item["Nickname"] == "Datacards")
    expected = sorted(
        (json.loads(card["GMNotes"]) for card in deck["ContainedObjects"]),
        key=lambda card: card["name"].lower(),
    )
    assert sorted(cards.values(), key=lambda card: card["name"].lower()) == expected


def test_pipeline_writes_combined_stable_team_data(tmp_path):
    path = ROOT / "output" / "warpcoven" / "data" / "warpcoven-team-data.json"
    team = json.loads(path.read_text(encoding="utf-8"))
    rules = json.loads((CONFIG / "weapon_rules.json").read_text(encoding="utf-8"))
    enriched = extract_stats.prepare_team_data(team, rules)
    target = tmp_path / "warpcoven-team-data.json"
    assert extract_stats._save_stable(enriched, target)
    timestamp = target.stat().st_mtime_ns
    original_bytes = target.read_bytes()
    result = json.loads(target.read_text(encoding="utf-8"))

    assert result["team"] == "warpcoven"
    assert result["model_data_version"] == 1
    assert "node_weapon_rules" not in result
    assert all("node" not in card and "stats" in card for card in result["datacards"])
    assert extract_stats._save_stable(enriched, target)
    assert target.read_bytes() == original_bytes
    assert abs(target.stat().st_mtime_ns - timestamp) < 1_000


def test_legacy_node_cleanup_preserves_other_files_and_state(tmp_path):
    data = tmp_path / "data"
    data.mkdir()
    legacy = data / "test-team-node-data.json"
    legacy.write_text("old", encoding="utf-8")
    team_data = data / "test-team-team-data.json"
    team_data.write_text("current", encoding="utf-8")

    class FakeState:
        state = {"steps": {"generate_tts": {"outputs": {
            "data/test-team-node-data.json": {"path": "old"},
            "tts_objects/Test Team.json": {"path": "box"},
        }}}}

    state = FakeState()
    extract_stats.remove_legacy_node_data("test-team", tmp_path, state)
    assert not legacy.exists()
    assert team_data.read_text(encoding="utf-8") == "current"
    assert state.state["steps"]["generate_tts"]["outputs"] == {
        "tts_objects/Test Team.json": {"path": "box"}
    }
    extract_stats.remove_legacy_node_data("test-team", tmp_path, state)


def test_stats_keeps_legacy_data_if_combined_save_fails(tmp_path, monkeypatch):
    team_dir = tmp_path / "test-team"
    data = team_dir / "data"
    data.mkdir(parents=True)
    legacy = data / "test-team-node-data.json"
    legacy.write_text("old", encoding="utf-8")
    content = tmp_path / "content.json"
    content.write_text('{"team":"test-team","datacards":[]}', encoding="utf-8")
    config = tmp_path / "config"
    config.mkdir()
    (config / "weapon_rules.json").write_text("{}", encoding="utf-8")

    class FakeState:
        def __init__(self, team):
            self.state = {"steps": {"generate_tts": {"outputs": {}}}}

        def can_skip(self, step, inputs, force):
            return True

    class FakeIndex:
        def rebuild_and_save(self):
            pass

    monkeypatch.setattr(extract_stats.paths, "team_output", lambda team: team_dir)
    monkeypatch.setattr(extract_stats.paths, "content_file", lambda team: content)
    monkeypatch.setattr(extract_stats.paths, "CONFIG", config)
    monkeypatch.setattr(extract_stats, "StateManager", FakeState)
    monkeypatch.setattr(extract_stats, "StateIndex", FakeIndex)
    monkeypatch.setattr(extract_stats, "_save_stable", lambda data, path: False)

    assert extract_stats.run(teams=["test-team"])["failed"] == 1
    assert legacy.read_text(encoding="utf-8") == "old"


def test_team_data_is_published_and_existing_box_input_is_preserved(tmp_path, monkeypatch):
    team_dir = tmp_path / "output" / "test-team"
    (team_dir / "data").mkdir(parents=True)
    (team_dir / "tts_objects").mkdir()
    team_data = team_dir / "data" / "test-team-team-data.json"
    team_data.write_text('{"team":"test-team","datacards":[]}', encoding="utf-8")
    node_data = team_dir / "data" / "test-team-node-data.json"
    node_data.write_text('{"team":"test-team","operatives":[]}', encoding="utf-8")
    (team_dir / "tts_objects" / "Test Team.json").write_text("{}", encoding="utf-8")
    scripts = tmp_path / "config" / "defaults" / "tts-script"
    scripts.mkdir(parents=True)
    node_script = scripts / "command-node.lua"
    node_script.write_text("node", encoding="utf-8")
    card_script = scripts / "datacard-load-stats.lua"
    card_script.write_text("card", encoding="utf-8")
    monkeypatch.setattr(tts_impl, "PROJECT_ROOT", tmp_path)
    monkeypatch.setattr(generate_tts.paths, "team_output", lambda team: team_dir)
    monkeypatch.setattr(generate_tts.paths, "CONFIG", tmp_path / "config")
    monkeypatch.setattr(generate_tts.paths, "DEFAULTS", tmp_path / "config" / "defaults")
    monkeypatch.setattr(generate_tts.paths, "TEAM_CONFIG", tmp_path / "config" / "team-config.yaml")

    metadata = tts_impl.generate_object_urls_json("feature/command-node")
    summary = tts_impl.generate_object_urls_summary(metadata, "feature/command-node")

    assert "/data/test-team-team-data.json?v=" in metadata["test-team"]["team_data"]["url"]
    assert "feature/command-node" in summary["test-team"]["team_url"]
    assert metadata["test-team"]["team_data"]["hash"][:12] in summary["test-team"]["team_url"]
    assert node_data not in generate_tts._inputs_for("test-team")
    assert team_data in generate_tts._inputs_for("test-team")
    assert node_script not in generate_tts._inputs_for("test-team")
    assert card_script in generate_tts._inputs_for("test-team")

    (team_dir / "test-team-object-urls.json").write_text(
        json.dumps(metadata["test-team"]), encoding="utf-8"
    )
    monkeypatch.setattr(tts_impl, "_git_unchanged_from_head", lambda path: True)
    team_data.write_text('{"team":"test-team","datacards":[{"name":"new"}]}', encoding="utf-8")
    updated = tts_impl.generate_object_urls_json("feature/command-node")
    updated_summary = tts_impl.generate_object_urls_summary(updated, "feature/command-node")
    assert updated["test-team"]["team_data"]["url"] != metadata["test-team"]["team_data"]["url"]
    assert updated_summary["test-team"]["team_url"] != summary["test-team"]["team_url"]
    assert updated_summary["test-team"]["modified"] == summary["test-team"]["modified"]


def test_card_pair_keeps_head_version_for_unchanged_side(tmp_path, monkeypatch):
    front = tmp_path / "card-front.jpg"
    back = tmp_path / "card-back.jpg"
    front.write_bytes(b"new front")
    back.write_bytes(b"same back")
    monkeypatch.setattr(tts_impl, "_git_unchanged_from_head", lambda path: path == back)
    monkeypatch.setattr(tts_impl, "_same_as_head", lambda path: path == back)
    monkeypatch.setattr(
        tts_impl, "_head_published",
        lambda path: ("111", "2026-01-01T00:00:00+00:00"),
    )
    # A previous run on this branch already bumped both sides.
    prev = {"face_url": "f?v=999", "back_url": "b?v=999", "hash": "stale", "modified": "x"}

    entry = tts_impl._reuse_or_new_pair(prev, front, back, "f", "b", "face_url", "back_url", {})

    assert entry["back_url"] == "b?v=111"
    assert entry["face_url"] == f"f?v={int(front.stat().st_mtime)}"
    assert entry["modified"] != "2026-01-01T00:00:00+00:00"

    monkeypatch.setattr(tts_impl, "_same_as_head", lambda path: True)
    monkeypatch.setattr(tts_impl, "_git_unchanged_from_head", lambda path: True)
    entry = tts_impl._reuse_or_new_pair(prev, front, back, "f", "b", "face_url", "back_url", {})

    assert (entry["face_url"], entry["back_url"]) == ("f?v=111", "b?v=111")
    assert entry["modified"] == "2026-01-01T00:00:00+00:00"


def test_missing_legacy_node_data_does_not_trigger_tts_generation(tmp_path, monkeypatch):
    team_dir = tmp_path / "test-team"
    tts_dir = team_dir / "tts_objects"
    tts_dir.mkdir(parents=True)
    (tts_dir / "Test Team.json").write_text("{}", encoding="utf-8")
    runs = []

    class FakeState:
        def __init__(self, team):
            self.team = team
            self.state = {"steps": {}}

        def can_skip(self, step, inputs, force):
            return True

        def record_output(self, step, key, path):
            pass

        def record_inputs(self, step, inputs):
            pass

        def mark_complete(self, step):
            pass

        def save(self):
            pass

    class FakeIndex:
        def rebuild_and_save(self):
            pass

    def generate(urls, config_dir, output_dir, team_filter, repo_branch):
        runs.append(team_filter)
        node_data = team_dir / "data" / "test-team-node-data.json"
        node_data.parent.mkdir(exist_ok=True)
        node_data.write_text("{}", encoding="utf-8")
        return 1

    monkeypatch.setattr(generate_tts, "StateManager", FakeState)
    monkeypatch.setattr(generate_tts, "StateIndex", FakeIndex)
    monkeypatch.setattr(generate_tts.paths, "team_output", lambda team: team_dir)
    monkeypatch.setattr(generate_tts.paths, "OUTPUT", tmp_path)
    monkeypatch.setattr(generate_tts, "_inputs_for", lambda team: [])
    monkeypatch.setattr(generate_tts, "_write_object_urls", lambda branch: None)
    monkeypatch.setattr(tts_impl, "generate_urls_json_v3", lambda branch: [])
    monkeypatch.setattr(tts_impl, "generate_all_tts_objects", generate)
    monkeypatch.setattr(tts_impl, "write_command_node_loader", lambda config_dir, output_dir: None)
    monkeypatch.setattr(tts_impl, "rebuild_kill_team_card_boxes_example", lambda output_dir: (0, None))

    assert generate_tts.run(teams=["test-team"])["skipped"] == 1
    assert generate_tts.run(teams=["test-team"])["skipped"] == 1
    assert runs == []


def test_missing_legacy_box_state_is_pruned_without_removing_current_outputs(tmp_path, monkeypatch):
    team_dir = tmp_path / "output" / "test-team"
    tts_dir = team_dir / "tts_objects"
    tts_dir.mkdir(parents=True)
    current = tts_dir / "Test Team.json"
    current.write_text("{}", encoding="utf-8")
    legacy = tts_dir / "Test Team Box.json"

    class FakeState:
        state = {"steps": {"generate_tts": {"outputs": {
            "tts_objects/Test Team Box.json": {"path": "output/test-team/tts_objects/Test Team Box.json"},
            "tts_objects/Test Team.json": {"path": "output/test-team/tts_objects/Test Team.json"},
        }}}}

    monkeypatch.setattr(generate_tts.paths, "ROOT", tmp_path)
    monkeypatch.setattr(generate_tts.paths, "team_output", lambda team: team_dir)
    state = FakeState()
    assert generate_tts._prune_missing_legacy_box(state, "test-team")
    assert "tts_objects/Test Team.json" in state.state["steps"]["generate_tts"]["outputs"]
    assert current.exists()
    assert not generate_tts._prune_missing_legacy_box(state, "test-team")
    state.state["steps"]["generate_tts"]["outputs"]["tts_objects/Test Team Box.json"] = {
        "path": "output/test-team/tts_objects/Test Team Box.json"
    }
    legacy.write_text("{}", encoding="utf-8")
    assert not generate_tts._prune_missing_legacy_box(state, "test-team")
    assert legacy.exists()


def test_tts_saves_repaired_state_even_when_team_is_skipped(tmp_path, monkeypatch):
    saved = []

    class FakeState:
        def __init__(self, team):
            self.team = team

        def can_skip(self, step, inputs, force):
            return True

        def save(self):
            saved.append(self.team)

    class FakeIndex:
        def rebuild_and_save(self):
            pass

    monkeypatch.setattr(generate_tts, "StateManager", FakeState)
    monkeypatch.setattr(generate_tts, "StateIndex", FakeIndex)
    monkeypatch.setattr(generate_tts, "_inputs_for", lambda team: [])
    monkeypatch.setattr(generate_tts, "_prune_missing_legacy_box", lambda state, team: True)
    monkeypatch.setattr(generate_tts, "_write_object_urls", lambda branch: None)
    monkeypatch.setattr(generate_tts.paths, "OUTPUT", tmp_path)
    monkeypatch.setattr(tts_impl, "write_command_node_loader", lambda config_dir, output_dir: None)
    monkeypatch.setattr(tts_impl, "rebuild_kill_team_card_boxes_example", lambda output_dir: (0, None))

    assert generate_tts.run(teams=["test-team"])["skipped"] == 1
    assert saved == ["test-team"]


def test_builder_can_target_a_feature_branch_without_embedded_data(tmp_path):
    output = tmp_path / "node.json"
    subprocess.run(
        [sys.executable, "-m", "tools.build_command_node", "--output", str(output),
         "--branch", "feature/command-node"],
        cwd=ROOT, check=True, capture_output=True, text=True,
    )
    node = json.loads(output.read_text(encoding="utf-8"))["ObjectStates"][0]["LuaScript"]

    assert "refs/heads/feature/command-node" in node
    assert "NODE_TEAM_DATA" not in node
    assert "NODE_APPLY_SCRIPT" not in node
    assert "NODE_LOADER_FALLBACK" not in node
    assert "KTUI_MODELSCRIPT =" not in node
    assert "MOVE_TOOL_CODE =" not in node
    assert "SPRINT_TOOL_CODE =" not in node
    assert "function ktCommandNodeAddCounters" not in node
    # Guards against team data being embedded again (hundreds of KB); the node logic
    # plus the custom-team builder is ~100 KB. Not a TTS limit.
    assert len(node.encode("utf-8")) < 128_000


def test_shared_helper_includes_composed_model_and_card_loader():
    helper = compose_command_node_loader(CONFIG)

    assert "KTUI_MODELSCRIPT_VERSION" in helper
    assert "function diffAndApply" in helper
    assert "function rebuildDescription" in helper
    assert "function onLoad" in helper
    assert "NODE_COUNTER_SETUP" in helper
    assert "function ktCommandNodeAddCounters" in helper
    assert "Gore Tank" in helper
    setup = json.loads(helper.split("NODE_COUNTER_SETUP = [====[", 1)[1].split("]====]", 1)[0])
    assert setup["angels-of-death"]["name"] == "Chapter Tactics"
    assert setup["angels-of-death"]["kind"] == "choice"
    assert setup["angels-of-death"]["select"] == 2
    assert len(setup["angels-of-death"]["options"]) == 8
    assert setup["goremongers"]["kind"] == "counter"
    assert setup["exodite-dragon-masters"]["kind"] == "counter"
    assert setup["exodite-dragon-masters"]["name"] == "Exodite Counters"
    assert setup["chaos-cult"]["applies_to"] == ["MUTANT", "TORMENT"]
    assert setup["chaos-cult"]["operative_select_count"] == {"MUTANT": 1, "TORMENT": 2}
    scripts = CONFIG / "defaults" / "tts-script"
    assert read_lua(scripts / "move-tool.lua") in helper
    assert read_lua(scripts / "sprint-movement-tool.lua") in helper


def test_pipeline_shared_loader_matches_existing_composition(tmp_path, monkeypatch):
    target = tts_impl.write_command_node_loader(CONFIG, tmp_path)
    assert target.read_text(encoding="utf-8") == compose_command_node_loader(CONFIG)
    timestamp = target.stat().st_mtime_ns
    assert tts_impl.write_command_node_loader(CONFIG, tmp_path).stat().st_mtime_ns == timestamp


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua counter integration")
def test_remote_exodite_counters_filter_models_and_preserve_values():
    script = compose_command_node_loader(CONFIG) + r'''
function getObjectsWithTag(tag)
    return tag == "KTScriptWriter" and {{call = function(_, p) p.model.setLuaScript(p.script) return true end}} or {}
end
Wait = {frames = function(callback) callback() end}
Color = {Green = {}, Orange = {}, Red = {}, White = {}}
function broadcastToColor() end
JSON = {decode = function(value) return value end, encode = function(value) return value end}
for _, mounted in ipairs({true, false}) do
    local installed = KTUI_MODELSCRIPT .. "\n" .. MOVE_TOOL_CODE
    local model = {script_state = {info = {categories = mounted and {"MOUNTED"} or {"DRAKOLITHE"}},
        owner = "existing-owner", kt_front = 90}, reloads = 0}
    model.getLuaScript = function() return installed end
    model.setLuaScript = function(value) installed = value end
    model.reload = function() model.reloads = model.reloads + 1 end
    local params = {team = "exodite-dragon-masters", model = model, playerColor = "White"}
    assert(ktCommandNodeAddCounters(params))
    assert(model.script_state.operative_counter_speed.current == 1)
    assert(installed:find('offsetXY="0 -10"', 1, true)
        or installed:find('offsetXY="0.0 -10"', 1, true))
    if mounted then
        assert(model.script_state.operative_counter_movement_remaining.current == 12)
        assert(model.script_state.operative_counter_remaining_actions.current == 4)
        assert(installed:find('id="ktcnid-status-oc-movement_remaining"', 1, true))
        assert(installed:find('id="ktcnid-status-oc-remaining_actions"', 1, true))
        model.script_state.operative_counter_movement_remaining.current = 7
    else
        assert(not model.script_state.operative_counter_movement_remaining)
        assert(not model.script_state.operative_counter_remaining_actions)
        assert(not installed:find('id="ktcnid-status-oc-movement_remaining"', 1, true))
        assert(not installed:find('id="ktcnid-status-oc-remaining_actions"', 1, true))
    end
    model.script_state.operative_counter_speed.current = 3
    assert(ktCommandNodeAddCounters(params))
    assert(model.script_state.operative_counter_speed.current == 3)
    if mounted then assert(model.script_state.operative_counter_movement_remaining.current == 7) end
    assert(model.script_state.owner == "existing-owner" and model.script_state.kt_front == 90)
    assert(model.reloads == 2)
    local marker = 'id="ktcnid-status-oc-speed"'
    local first = assert(installed:find(marker, 1, true))
    assert(not installed:find(marker, first + #marker, true))
    assert(load((installed:gsub("!=", "~="))))
end
print("exodite counter integration passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "exodite counter integration passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua geometry integration")
def test_model_facing_turns_the_oval_ring_with_the_front():
    script = compose_command_node_loader(CONFIG) + r'''
Color = setmetatable({}, {__call = function() return {} end})
local scale = {x = 1.7, y = 0.4, z = 2.3}
self = {
    clearContextMenu = function() end,
    addContextMenuItem = function() end,
    getScale = function() return scale end,
    getBoundsNormalized = function() return {size = {x = 1, y = 1, z = 1}} end,
}
assert(load((KTUI_MODELSCRIPT:gsub("!=", "~="))))()
for _, headings in ipairs({{0, 90}, {90, 0}, {180, 270}, {40, 170}}) do
    local target, modelHeading = headings[1], headings[2]
    state = {base = {x = 42, z = 75}, kt_front = (target - modelHeading) % 360}
    local points = getCircleVectorPoints(0, 0.2, 64)
    local point = points[17]
    local horizontal, depth = point.x * scale.x, point.z * scale.z
    local yaw = math.rad(modelHeading)
    local worldX = horizontal * math.cos(yaw) + depth * math.sin(yaw)
    local worldZ = -horizontal * math.sin(yaw) + depth * math.cos(yaw)
    assert(math.abs(worldX - (75 / 2 / 25.4) * math.sin(math.rad(target))) < 0.001)
    assert(math.abs(worldZ - (75 / 2 / 25.4) * math.cos(math.rad(target))) < 0.001)
    assert(math.abs(point.y * scale.y - 0.2) < 0.001)
end
state = {base = {x = 32, z = 32}, kt_front = 90}
local round = getCircleVectorPoints(0, 0.2, 64)
assert(math.abs(round[1].x * scale.x - 16 / 25.4) < 0.001 and round[1].z == 0)
state = {base = {x = 42, z = 75}}
local stock = getCircleVectorPoints(0, 0.2, 64)
assert(math.abs(stock[1].x * scale.x - 21 / 25.4) < 0.001 and stock[1].z == 0)
state = {base = {x = 42, z = 75}, kt_front = 90}
local radius = getCircleVectorPoints(1, 0.2, 1)
assert(math.abs(radius[1].x * scale.x - (1 + 21 / 25.4)) < 0.001, "range-sphere radius is not turned")
print("front-aware oval geometry passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "front-aware oval geometry passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_model_facing_swaps_back_bases_turned_by_the_old_rotate():
    facing = (CONFIG / "defaults" / "tts-script" / "model-facing.lua").read_text(encoding="utf-8")
    script = r'''
local saved, written, loads = nil, nil, 0
JSON = {decode = function() return saved end, encode = function(t) written = t; return "encoded" end}
self = {}
function onLoad() loads = loads + 1 end
''' + facing + r'''
for _, case in ipairs({
    {{base = {x = 75, z = 42}, kt_front = 90}, 42, 75},   -- old Rotate base 90: swapped back
    {{base = {x = 42, z = 75}, kt_front = 90}, nil},      -- already the new way
    {{base = {x = 75, z = 42}}, nil},                     -- no kt_front: never touched
}) do
    saved, written, self.script_state = case[1], nil, "state"
    onLoad()
    if case[2] then
        assert(written and written.base.x == case[2] and written.base.z == case[3], "swapped back")
        assert(self.script_state == "encoded")
    else
        assert(written == nil and self.script_state == "state", "left alone")
    end
end
assert(loads == 3, "the extender's onLoad still runs")
print("facing migration passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "facing migration passed", result.stderr
    assert not result.stderr


def test_every_loader_stamps_the_same_tagged_model_script():
    shared = compose_ktui_model_script(CONFIG)
    node_loader = compose_command_node_loader(CONFIG)
    order = [shared.index(f"-- {edge} {tag} --")
             for tag in ("KTUI_EXTENDER_BASE", "KT_TARGETING_LINES", "KT_MODEL_FACING")
             for edge in ("START", "END")]
    assert order == sorted(order)
    from pipeline.utils.shared_tools import compose_card_shared_parts
    card_model, _ = compose_card_shared_parts(CONFIG)
    assert card_model in node_loader, "the command node stamps the same model base as the cards"
    assert shared not in node_loader, "the vendored script writes scripts: TTS 2.0 stops the helper installing it"
    assert "kt_node_ui" not in node_loader


def test_targeting_cone_is_embedded_instead_of_fetched():
    shared = compose_ktui_model_script(CONFIG)
    assert "KTMT%20Target%20Cone.lua" not in shared
    assert "ktLocalScript(KT_TARGET_CONE_CODE, function(req)" in shared
    assert read_lua(CONFIG / "defaults" / "tts-script" / "ktui-target-cone.lua") in shared


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua geometry integration")
def test_targeting_lines_draw_on_selection_before_the_cone_is_moved():
    from tools.build_test_node import targeting_code

    script = "Color = function() return {} end\nmath.atan2 = math.atan2 or math.atan\n" + HUD_LUA + targeting_code() + r'''
local function model(x, z, bottom, guid)
    bottom = bottom or 1
    return {
        getGUID = function() return guid or "other" end,
        getPosition = function() return {x = x, y = bottom, z = z} end,
        getRotation = function() return {y = 0} end,
        getTable = function() return {base = {x = 32, z = 32}} end,
        getBounds = function() return {offset = {y = 0}, center = {y = bottom + 0.25}, size = {y = 0.5}} end,
    }
end
local shooter, target = model(10, 10, nil, "shooter"), model(10, 18)
local pos, lines, label = {x = 0, y = 2, z = 0}, nil, nil
local coroutineStarts = 0
getObjectFromGUID = function(guid)
    if guid == "picked" then return target end
    assert(guid == "shooter", "origin must be embedded before the cone script loads")
    return shooter
end
local env = setmetatable({}, {__index = _G})
startLuaCoroutine = function(_, name)
    coroutineStarts = coroutineStarts + 1
    local co = coroutine.create(env[name])
    local ok, err = coroutine.resume(co)
    assert(ok, err)
end
Physics = {cast = function() return {} end}
getAllObjects = function() return {} end
local hudText
Global = {UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end,
    -- Every callout starts with its type line ("Shoot"); the test checks the readout.
    setAttribute = function() end, setValue = function(_, text) hudText = (text:gsub("^Shoot\n", "")) end}}
ktHudTestShim(Global.UI)
Player = {Red = {}, White = {}}
function broadcastToColor() end
local cone = {
    setName = function() end, clearButtons = function() end,
    createButton = function() end, setTags = function() end,
    getPosition = function() return pos end,
    setPosition = function(p) pos = p end,
    setVelocity = function() end, setAngularVelocity = function() end,
    setRotation = function() end,
    setVectorLines = function(value) lines = value end,
    editButton = function(button) label = button.label end,
}
env.self = cone
cone.setCustomObject = function() end
cone.setVar = function(name, value) env[name] = value end
cone.setLuaScript = function(source)
    coneSource = source
    assert(load(source, "target cone", "t", env))()
    env.onLoad("")
end
local callbacks = {}
Wait = {frames = function(fn, frames)
    assert(frames == 1, "loader should install the cone on the next frame")
    callbacks[#callbacks + 1] = fn
end}
local function nextFrame()
    local queued = callbacks
    callbacks = {}
    for _, fn in ipairs(queued) do fn() end
end
local function selectTarget(obj)
    env.onNumberTyped("Red", 1)
    env.onObjectPickUp("Red", obj)
    assert(#callbacks == 0, "selection draws immediately without a deferred callback")
end
self = {getGUID = function() return "shooter" end}
spawnObject = function(params)
    assert(params.position[1] == 0 and params.position[2] == 2, "original spawn location")
    return cone
end
agregaCono()
assert(#callbacks == 1, "model schedules cone installation")
nextFrame()
assert(coroutineStarts == 0, "loading must position the cone without starting a drag")
local radius = 16 * env.mtoi
assert(math.abs((pos.x - 10)^2 + (pos.z - 10)^2 - radius^2) < 1e-6,
    "spawning places the cone on the shooter base before target selection")
assert(pos.y == 1.5, "spawning sets origin height")
assert(lines == nil, "no target lines before selection")
env.onNumberTyped("Red", 1)
env.onObjectPickUp("Red", cone)
env.onObjectPickUp("Red", shooter)
assert(env.estado_cono == 1 and env.ObjMiniTarget == nil and lines == nil, "neither the cone nor the shooter is a target")
assert(hudText and hudText:find("target yourself", 1, true), tostring(hudText))
selectTarget(target)
assert(env.objModel == shooter and env.ObjMiniTarget == target, "selection resolves both models")
assert(lines and #lines[1].points == 3, "selection draws lines without moving the cone")
assert(label == "7''", "selection refreshes range")
-- Retargeting must redraw immediately too.
lines = nil
selectTarget(model(10, 22))
assert(lines and label == "11''", "retargeting refreshes lines and range")
env.pickedUp = true
selectTarget(model(10, 12.5))
assert(env.tooCloseState and hudText == 'Target within 2" - all cover is ignored',
    "selection forces analysis even between throttled drag frames")
env.pickedUp = false
selectTarget(model(10, 18, 3))
assert(hudText == "No cover", "installed cone checks cover for a raised target on selection: " .. tostring(hudText))
assert(coroutineStarts == 0, "selection never requires a cone drag")
selectTarget(model(10, 22))
-- TTS 2.0 cancels the player's drag when a script moves a held object: while
-- dragged the cone is hidden and a locked stand-in on the base edge carries the
-- lines; the cone itself is only moved once dropped.
local standIn, standInPos, standInLines, standInLabel, standInGone, hidden = nil, nil, nil, nil, false, false
cone.getCustomObject = function() return {mesh = "cone"} end
cone.getScale = function() return {x = 1, y = 1, z = 1} end
cone.setInvisibleTo = function(colors) hidden = #colors > 0 end
Player.getColors = function() return {"Red", "White"} end
spawnObject = function()
    standIn = {
        setCustomObject = function() end, setLock = function() end, setName = function() end,
        setTags = function() end, createButton = function() end, setRotation = function() end,
        setPosition = function(p) standInPos = p end,
        setVectorLines = function(value) standInLines = value end,
        editButton = function(button) standInLabel = button.label end,
        destruct = function() standInGone = true end,
    }
    return standIn
end
env.onPickUp("Red")
assert(env.pickedUp and coroutineStarts == 1, "dragging still starts normally")
assert(standIn and hidden, "dragging hides the cone behind a stand-in")
local moves = 0
cone.setPosition = function(p) moves = moves + 1; pos = p end
pos = {x = 10, y = 4, z = 14}
lines = nil
env.posicionLock(true)
assert(moves == 0 and pos.y == 4, "a held cone is never moved by the script")
assert(math.abs(standInPos.x - 10) < 1e-6 and math.abs(standInPos.z - (10 + radius)) < 1e-6
    and standInPos.y == 1.5, "the stand-in sits on the base edge toward the hand")
local tip = standInLines[1].points[2]
assert(tip.x == 0 and tip.z == 0 and math.abs(tip.y + 0.45) < 1e-6, "the stand-in's lines start at its tip")
assert(lines == nil and standInLabel, "the hidden cone draws nothing; the stand-in shows the range")
env.onDropped("Red")
assert(not env.pickedUp, "dropping ends the drag")
nextFrame()
assert(moves == 1 and math.abs(pos.z - (10 + radius)) < 1e-6 and pos.y == 1.5, "the dropped cone snaps to the base edge")
assert(standInGone and not hidden and lines, "dropping removes the stand-in and shows the cone with its lines")
-- Spawned by the KT Targeting node with the target already picked: lines at once.
lines, label = nil, nil
local preset = setmetatable({self = cone}, {__index = _G})
assert(load('KT_TARGET_GUID = "picked"\nKT_TARGET_COLOR = "Red"\n' .. coneSource, "preset cone", "t", preset))()
preset.onLoad("")
assert(preset.estado_cono == 2 and preset.ObjMiniTarget == target and preset.activeColor == "Red")
assert(lines and #lines[1].points == 3 and label == "7''", "a preset target draws its lines on load")
print("target selection lifecycle passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "target selection lifecycle passed", result.stderr
    assert not result.stderr


MOVE_TOOL_HARNESS = r'''
local clock = 0
os.clock = function() clock = clock + 1; return clock end   -- no click debounce
decoded = {
    me = {owner = "me", base = {x = 32, z = 32}, stats = {Move = 6}},
    enemy = {owner = "foe", base = {x = 32, z = 32}},
}
JSON = {decode = function(s) return decoded[s] end}
enemyObjects = {}
local vars, loop = {KT_MOVE_CATCHER_MODE = "button"}, nil
hud, said, placed = nil, {}, nil
pointer = {x = 0, y = 1, z = 4}
Global = {
    getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function() end,
    UI = {getXml = function() return "ktmove_hud" end, setXml = function() end,
          setAttribute = function() end,
          setValue = function(_, text) hudRaw = text; hud = (text:gsub("<color=#%x+>", ""):gsub("</color>", ""):gsub("\n", "  ")) end},
}
ktHudTestShim(Global.UI)
Player = {Red = {steam_id = "me", broadcast = function(text) said[#said + 1] = text end,
                 getPointerPosition = function() return pointer end}}
Physics = {cast = function() return {} end}
getObjectsWithTag = function() return {} end
-- Terrain in these tests only exists as Physics.cast hits; this stand-in (no
-- readable bounds, far away) keeps the open-ground shortcut off.
local unknownTerrain = {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
    getName = function() return "" end, getDescription = function() return "" end, getGUID = function() return "unknown" end,
    getPosition = function() return {x = 1000, y = 1, z = 1000} end}
getAllObjects = function()
    local all = {unknownTerrain}
    for _, o in ipairs(enemyObjects) do all[#all + 1] = o end
    return all
end
Wait = {time = function(fn) loop = fn; return 1 end, stop = function() end, frames = function() end}
self = {
    script_state = "me", getGUID = function() return "mover" end, getGMNotes = function() return "" end,
    getPosition = function() return {x = 0, y = 1, z = 0} end,
    getRotation = function() return {x = 0, y = 0, z = 0} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end,
    setPosition = function(p) placed = p end, setRotation = function() end,
    getButtons = function() return {} end, removeButton = function() end, createButton = function() end,
    getScale = function() return {x = 1, y = 1, z = 1} end,
    positionToLocal = function(p) return {x = p[1], y = p[2], z = p[3]} end,
}
function frames() for _ = 1, 3 do loop() end end
'''


def run_move_tool(body):
    move = (CONFIG / "defaults" / "tts-script" / "move-tool.lua").read_text(encoding="utf-8")
    script = "math.atan2 = math.atan2 or math.atan\n" + HUD_LUA + move + MOVE_TOOL_HARNESS + body
    return subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
    )


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_skips_the_ray_checks_on_open_ground():
    result = run_move_tool(r"""
local casts = 0
Physics = {cast = function() casts = casts + 1; return {} end}
local crate = {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
    getName = function() return "Crate" end, getDescription = function() return "" end, getGUID = function() return "crate" end,
    getPosition = function() return {x = 0, y = 1, z = 7} end,
    getBounds = function() return {center = {x = 0, y = 1, z = 7}, size = {x = 2, y = 2, z = 2}} end}
local function castsFor(objects, target)
    getAllObjects = function() return objects end
    pointer = target
    moveHotkeyTrigger({color = "Red"})
    casts = 0
    frames()
    local n = casts
    moveScriptingButton(0, "Red")
    return n
end
local open = castsFor({crate}, {x = 0, y = 1, z = 4})         -- crate from 6" on: corridor clear
local near = castsFor({crate}, {x = 0, y = 1, z = 5.5})       -- the base's reach touches it
local unknown = castsFor({}, {x = 0, y = 1, z = 4})            -- nothing listed: also open
assert(open <= 6, "open ground: no path scan / gap rays, got " .. open)
assert(unknown <= 6, "empty table: no path scan / gap rays, got " .. unknown)
assert(near > open + 20, "terrain near the leg: full checks, got " .. near .. " vs " .. open)
print("open ground passed")
""")
    assert result.stdout.strip() == "open ground passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_key_3_toggles_between_auto_and_free_move():
    result = run_move_tool(r'''
-- An enemy 3" straight ahead (out of control range at the start): the path to 4" runs into it.
enemyObjects = {{
    script_state = "enemy", hasTag = function(tag) return tag == "KTUIMini" end,
    getName = function() return "Enemy" end, getDescription = function() return "" end,
    getPosition = function() return {x = 0, y = 1, z = 3} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end,
}}

moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '4.0" / 6"  - blocked by control range', "auto warns about enemy control range: " .. tostring(hud))
assert(KT_HUD_TEST_COLORS.ktmove_txt_Red[2] == "#FF9F1A", "... in orange: " .. hudRaw)
assert(hudRaw:find('"\n- blocked', 1, true), "... on its own line below the distance: " .. hudRaw)

moveScriptingButton(3, "Red")
assert(said[#said]:find("Free move", 1, true), "key 3 announces free move")
frames()
assert(hud == '[FREE] 4.0" / 6"', "free ignores the enemy and marks the readout: " .. tostring(hud))
moveCatcherClick(nil, "Red", false)
frames()
moveScriptingButton(9, "Red")
assert(placed and placed[3] == 4, "free move commits past the enemy")

moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '4.0" / 6"  - blocked by control range', "every move starts in auto: " .. tostring(hud))
-- Only a warning: the step can be taken.
moveCatcherClick(nil, "Red", false)
frames()
assert(hud == '4.0" / 6"', "the step past the enemy was taken: " .. tostring(hud))
print("auto/free toggle passed")
''')
    assert result.stdout.strip() == "auto/free toggle passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_enemies_are_another_team_or_another_owner():
    result = run_move_tool(r'''
decoded.me.info = {categories = {"Operative", "KASRKIN", "IMPERIUM"}}
local function model(state)
    return {
        script_state = state, hasTag = function(tag) return tag == "KTUIMini" end,
        getName = function() return "Model" end, getDescription = function() return "" end,
        getPosition = function() return {x = 0, y = 1, z = 3} end,
        getTransformForward = function() return {x = 0, y = 0, z = 1} end,
    }
end
local function warned(state)
    enemyObjects = {model(state)}
    moveHotkeyTrigger({color = "Red"})
    frames()
    local shown = hud
    moveScriptingButton(0, "Red")
    return shown:find("control range", 1, true) ~= nil
end
-- Another team loaded by the same player (solo testing): an enemy.
decoded.otherTeam = {owner = "me", info = {categories = {"Operative", "ANGEL OF DEATH", "IMPERIUM"}}}
assert(warned("otherTeam"), "another team is an enemy, whoever owns it")
-- The same team and owner: a friend.
decoded.friend = {owner = "me", info = {categories = {"Operative", "KASRKIN", "IMPERIUM"}}}
assert(not warned("friend"), "own team is no enemy")
-- A mirror match: the same team owned by another player.
decoded.mirror = {owner = "foe", info = {categories = {"Operative", "KASRKIN", "IMPERIUM"}}}
assert(warned("mirror"), "same team, other player is an enemy")
print("enemy teams passed")
''')
    assert result.stdout.strip() == "enemy teams passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_injured_operative_moves_2_less_but_not_below_4():
    result = run_move_tool(r'''
pointer = {x = 0, y = 1, z = 20}   -- far away: the ghost stops at the budget
local function budget(trigger)
    trigger({color = "Red"})
    frames()
    local shown = hud
    moveScriptingButton(0, "Red")
    return shown
end

state = {stats = {Move = 6, Wounds = 10}, wounds = 4}   -- KTUI live state: injured
assert(budget(moveHotkeyTrigger) == '4.0" / 4" (injured -2")', "injured move: " .. tostring(hud))
assert(budget(chargeHotkeyTrigger) == '6.0" / 6" (injured -2")', "injured charge: " .. tostring(hud))
assert(budget(dashHotkeyTrigger) == '3.0" / 3"', "a dash is not shortened: " .. tostring(hud))

moveHotkeyTrigger({color = "Red"})
moveScriptingButton(3, "Red")
frames()
assert(hud == '[FREE] 6.0" / 6"', "free move ignores injured: " .. tostring(hud))
moveScriptingButton(0, "Red")

state.wounds = 5
assert(budget(moveHotkeyTrigger) == '6.0" / 6"', "half wounds is not injured: " .. tostring(hud))

state.wounds = 4
decoded.me.stats.Move = 5
assert(budget(moveHotkeyTrigger) == '4.0" / 4" (injured -1")', "never below 4\": " .. tostring(hud))
print("injured move passed")
''')
    assert result.stdout.strip() == "injured move passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_replaces_an_older_hud_left_in_the_table_ui():
    result = run_move_tool(r'''
-- The table still has an older move tool's HUD (small rows) after another
-- feature's UI; the new HUD must replace it and keep the other UI.
local old = '<Panel id="ktmove_hud" active="true" width="600" height="120">'
    .. '<VerticalLayout><Text id="ktmove_txt_Red" preferredHeight="32"> </Text></VerticalLayout></Panel>'
local xml = '<Panel id="fr_info_panel"></Panel>' .. old
local col = {}
function col:lerp() return self end
function col:toHex() return "FFFFFF" end
Color = {fromString = function() return col end, White = col}
Global.UI.getXml = function() return xml end
Global.UI.setXml = function(s) xml = s end
moveHotkeyTrigger({color = "Red"})
frames()
assert(xml:find('<Panel id="fr_info_panel"></Panel>', 1, true) == 1, "other UI kept: " .. xml:sub(1, 80))
assert(not xml:find('width="600"', 1, true), "the old HUD is removed")
assert(select(2, xml:gsub('id="ktmove_hud"', '')) == 1, "exactly one HUD")
assert(xml:find("ktmove_hud_v3", 1, true), "the current HUD is added")
local before = xml
moveScriptingButton(0, "Red")
moveHotkeyTrigger({color = "Red"})
frames()
assert(xml == before, "an up-to-date HUD is left alone")
print("hud replace passed")
''')
    assert result.stdout.strip() == "hud replace passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_door_in_a_building_mesh_costs_1_inch_not_a_climb():
    result = run_move_tool(r'''
os.clock = function() return 0 end
-- A Volkus Stronghold (one mesh, door listed by its mesh id): here just its
-- 3" high wall slab across x -3..3, z -3.5..-3.3 on the board (y = 1). The
-- door in mesh coordinates is x 0.35..1.48 at z -3.40; TTS mirrors x, so in
-- the world it is x -1.48..-0.35.
local bld = {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
    getGUID = function() return "bld" end, getName = function() return "Stronghold" end,
    getDescription = function() return "" end,
    getPosition = function() return {x = 0, y = 2.5, z = -3.4} end,
    getBounds = function() return {center = {x = 0, y = 2.5, z = -3.4}, size = {x = 6, y = 3, z = 0.2}} end,
    getCustomObject = function() return {mesh = "https://example/ugc/1/AD671DAAEC50D82C1A73515931A59AADFE3AB5A2/"} end,
    positionToWorld = function(p) return {x = p[1], y = 1 + p[2], z = p[3]} end}
local board = {type = "Surface", hasTag = function() return false end}
enemyObjects = {bld}
local x0, x1, z0, z1, top = -3, 3, -3.5, -3.3, 4
-- Behind the wall at x 0..3 the building has a Vantage floor (top y 3.6,
-- underside 3.5; the wall rises 0.4" above it as a rampart).
local function underFloor(x, z) return x >= 0 and x <= 3 and z >= -6 and z < -3.5 end
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local dx, dy, dz = d.x or d[1], d.y or d[2], d.z or d[3]
    if dy < 0 then
        local hits = {{point = {x = o.x, y = 1, z = o.z}, hit_object = board}}
        if underFloor(o.x, o.z) and o.y > 3.6 then
            table.insert(hits, 1, {point = {x = o.x, y = 3.6, z = o.z}, hit_object = bld})
        end
        if o.x >= x0 and o.x <= x1 and o.z >= z0 and o.z <= z1 and o.y > top then
            table.insert(hits, 1, {point = {x = o.x, y = top, z = o.z}, hit_object = bld})
        end
        return hits
    end
    if dy > 0 then
        if underFloor(o.x, o.z) and o.y < 3.5 and 3.5 - o.y <= p.max_distance then
            return {{point = {x = o.x, y = 3.5, z = o.z}, hit_object = bld}}
        end
        return {}
    end
    if o.y >= top then return {} end
    local n = math.sqrt(dx * dx + dz * dz)
    dx, dz = dx / n, dz / n
    local tmin, tmax = -math.huge, math.huge
    for _, s in ipairs({{o.x, dx, x0, x1}, {o.z, dz, z0, z1}}) do
        if math.abs(s[2]) < 1e-12 then
            if s[1] < s[3] or s[1] > s[4] then return {} end
        else
            local t1, t2 = (s[3] - s[1]) / s[2], (s[4] - s[1]) / s[2]
            tmin, tmax = math.max(tmin, math.min(t1, t2)), math.min(tmax, math.max(t1, t2))
        end
    end
    if tmax < tmin or tmin < 0 or tmin > p.max_distance then return {} end
    return {{point = {x = o.x + dx * tmin, y = o.y, z = o.z + dz * tmin}, hit_object = bld}}
end}
self.getPosition = function() return {x = -0.9, y = 1, z = -2} end
local drawn
Global.setVectorLines = function(lines) drawn = lines end

-- Straight through the door: 3" + 1" (Accessible), no climb.
pointer = {x = -0.9, y = 1, z = -5}
moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '4.0" / 6"  (+1" access)', "through the door: " .. tostring(hud))
local door = false
for _, l in ipairs(drawn) do
    if l.color[3] == 1 and l.color[1] == 0.25 then
        door = math.abs(l.points[1][1] + 0.35) < 1e-6 and math.abs(l.points[2][1] + 1.48) < 1e-6
    end
end
assert(door, "the door is drawn (blue) on the doorway, mirrored on x")

-- Over the wall where there is a floor behind it: that goes through the
-- Vantage -- blocked.
pointer = {x = 1.5, y = 1, z = -5}
frames()
assert(hud:find('blocked by a wall', 1, true), "over a full wall under a floor: " .. hud)
assert(not hud:find('climb', 1, true) and not hud:find('drop', 1, true),
    "a blocked step shows only the distance and why: " .. hud)
-- Over the wall where nothing is behind it: a climb.
pointer = {x = -2.5, y = 1, z = -5}
frames()
assert(hud:find('climb', 1, true) and not hud:find('access', 1, true) and not hud:find('blocked', 1, true),
    "over an open stretch of wall it is a climb: " .. hud)
moveScriptingButton(0, "Red")

-- Dropping off the wall top right above the door: a drop, not the door.
self.getPosition = function() return {x = -0.9, y = 4, z = -3.4} end
pointer = {x = -0.9, y = 1, z = -6}
moveHotkeyTrigger({color = "Red"})
frames()
assert(hud:find('drop', 1, true) and not hud:find('access', 1, true),
    "a drop over a ground-floor door is no door crossing: " .. hud)
moveScriptingButton(0, "Red")

-- A Vantage modelled at 2.92" (nominal 3"): the drop counts as 3" (1" cost).
top = 3.92
self.getPosition = function() return {x = -2.5, y = 3.92, z = -3.4} end
pointer = {x = -2.5, y = 1, z = -6}
moveHotkeyTrigger({color = "Red"})
frames()
assert(hud:find('+1" drop', 1, true), "a 2.92\" drop counts as 3\": " .. hud)
moveScriptingButton(0, "Red")
print("building door passed")
''')
    assert result.stdout.strip() == "building door passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_traces_raised_edges_onto_the_surface_below():
    move = (CONFIG / "defaults" / "tts-script" / "move-tool.lua").read_text(encoding="utf-8")
    result = run_move_tool("MOVE_SRC = " + lua_literal(move) + "\n" + r'''
os.clock = function() return 0 end   -- never yield: the edges are found in one tick
-- Board at y = 1. A stronghold (ONE object, like the TTS model): first floor
-- x 2..6, z -2..2 at y = 3 and a top floor x 2..4, z -2..2 at y = 5 -- a ray
-- returns one hit per object, so from above it only sees the top floor there.
-- Also a 1" Insignificant fire step (x -1..1, z -5..-3) and a 0.5" wide
-- barricade (x -3..-2.5, z -2..2), both with top y = 2, and a solid crate
-- (x -1..1, z 3..5, top y = 2.5) whose sides are wall faces down to the board.
local function piece(name, desc, x0, x1, z0, z1, top)
    local c = {x = (x0 + x1) / 2, y = (1 + top) / 2, z = (z0 + z1) / 2}
    return {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
        getGUID = function() return name end, getName = function() return name end,
        getDescription = function() return desc end, getPosition = function() return c end,
        getBounds = function() return {center = c, size = {x = x1 - x0, y = top - 1, z = z1 - z0}} end}
end
local board = {type = "Surface", hasTag = function() return false end}
local stronghold = piece("Stronghold", "", 2, 6.5, -2, 2, 5)
local crate = piece("Crate", "", -1, 1, 3, 5, 2.5)
local boxes = {
    {piece("Fire step", "Insignificant", -1, 1, -5, -3, 2), -1, 1, -5, -3, 2},
    {piece("Barricade", "Barricade", -3, -2.5, -2, 2, 2), -3, -2.5, -2, 2, 2},
    {crate, -1, 1, 3, 5, 2.5},
}
enemyObjects = {stronghold, crate, boxes[1][1], boxes[2][1]}   -- all objects on the table
local samples = 0
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local dy = d.y or d[2]
    if dy < 0 and o.y > 30 then samples = samples + 1 end   -- the edge tracer's sampling rays
    if dy > 0 then
        -- Up: the crate is solid from the board up; the floors' undersides, and a
        -- trim strip hanging under the first floor's edge (x 6..6.5, y 2.2..2.5)
        -- that the climb check would hit.
        if o.x >= -1 and o.x <= 1 and o.z >= 3 and o.z <= 5 and o.y < 1.05 then
            return {{point = {x = o.x, y = 1.05, z = o.z}, hit_object = crate}}
        end
        if o.z < -2 or o.z > 2 then return {} end
        local under = nil
        if o.x >= 2 and o.x <= 4 and o.y < 4.8 then under = 4.8 end
        if o.x >= 2 and o.x <= 6 and o.y < 2.8 then under = 2.8 end
        if o.x > 6 and o.x <= 6.5 and o.y < 2.2 then under = 2.2 end
        if under and under - o.y <= p.max_distance then
            return {{point = {x = o.x, y = under, z = o.z}, hit_object = stronghold}}
        end
        return {}
    end
    if dy == 0 then
        -- Foot level: only the crate has sides down to the board.
        local dx, dz = d.x or d[1], d.z or d[3]
        local n = math.sqrt(dx * dx + dz * dz)
        dx, dz = dx / n, dz / n
        if o.y >= 2.5 then return {} end
        local tmin, tmax = -math.huge, math.huge
        for _, s in ipairs({{o.x, dx, -1, 1}, {o.z, dz, 3, 5}}) do
            if math.abs(s[2]) < 1e-12 then
                if s[1] < s[3] or s[1] > s[4] then return {} end
            else
                local t1, t2 = (s[3] - s[1]) / s[2], (s[4] - s[1]) / s[2]
                tmin, tmax = math.max(tmin, math.min(t1, t2)), math.min(tmax, math.max(t1, t2))
            end
        end
        if tmax < tmin or tmin < 0 or tmin > p.max_distance then return {} end
        return {{point = {x = o.x + dx * tmin, y = o.y, z = o.z + dz * tmin}, hit_object = crate}}
    end
    local hits = {{point = {x = o.x, y = 1, z = o.z}, hit_object = board}}
    for _, b in ipairs(boxes) do
        if o.x >= b[2] and o.x <= b[3] and o.z >= b[4] and o.z <= b[5] and o.y > b[6] then
            table.insert(hits, 1, {point = {x = o.x, y = b[6], z = o.z}, hit_object = b[1]})
        end
    end
    if o.z >= -2 and o.z <= 2 then
        if o.x >= 2 and o.x <= 4 and o.y > 5 then
            table.insert(hits, 1, {point = {x = o.x, y = 5, z = o.z}, hit_object = stronghold})
        elseif o.x >= 2 and o.x <= 6 and o.y > 3 and not (o.y < 5 and math.abs(o.z) < 0.1) then
            -- (a small gap in the first floor's mesh at z = 0: a ray from under the
            -- top floor falls through it to the board -- must not spike the line)
            table.insert(hits, 1, {point = {x = o.x, y = 3, z = o.z}, hit_object = stronghold})
        elseif o.x > 6 and o.x <= 6.5 and o.y > 2.5 then
            table.insert(hits, 1, {point = {x = o.x, y = 2.5, z = o.z}, hit_object = stronghold})
        end
    end
    return hits
end}
local drawn
Global.setVectorLines = function(lines) drawn = lines end
pointer = {x = 0, y = 1, z = 1}

moveHotkeyTrigger({color = "Red"})
frames()
local circle, under = false, {}
for _, l in ipairs(drawn) do
    if l.color[1] == 0.55 and #l.points == 49 then circle = true end
    if l.color[1] == 0.92 then
        for _, q in ipairs(l.points) do
            assert(q[2] == l.points[1][2], "every traced line is flat (height locked)")
            under[#under + 1] = q
        end
    end
end
assert(circle, "the plain reach circle is drawn")
local function any(test)
    for _, q in ipairs(under) do
        if test(q[1], q[2], q[3]) then return true end
    end
    return false
end
local function near(a, b) return math.abs(a - b) <= 0.1 end
assert(any(function(x, y, z) return near(x, 4) and math.abs(z) < 1.5 and near(y, 3.2) end),
    "the top floor's edge over the first floor is traced ON the first floor")
assert(not any(function(x, y, z) return near(x, 4) and math.abs(z) < 1.5 and near(y, 1.2) end),
    "... not on the killzone floor")
assert(any(function(x, y, z) return near(x, 2) and math.abs(z) < 1.5 and near(y, 1.2) end),
    "the edges over open ground are traced on the ground")
assert(any(function(x, y, z) return math.abs(x - 6.55) <= 0.1 and math.abs(z) < 1.5 and near(y, 1.2) end),
    "the first floor's edge is traced on the ground just past the trim under it (the climb check hits it)")
assert(not any(function(x, y, z) return x > 5.8 and x < 6.4 and math.abs(z) < 1.5 end),
    "... not at the top surface's edge, where the base would still be under the trim")
assert(any(function(x, y, z) return near(z, -5) and math.abs(x) < 0.8 and near(y, 1.2) end),
    "the fire step's edge is traced")
assert(not any(function(x, y, z) return x < -2 and x > -3.5 end),
    "the barricade top is too narrow to stand on: not traced")
assert(not any(function(x, y, z) return x > -1.5 and x < 1.5 and z > 2.5 and z < 5.5 end),
    "the crate's sides are wall faces down to the board: nothing to clear, no line")
local first = 0
for _, l in ipairs(drawn) do if l.color[1] == 0.92 then first = first + 1 end end

-- Traced once per move, not per step: a committed step casts no sampling rays.
local traced, lines = samples, #drawn
pointer = {x = 0, y = 1, z = -1}
frames()
moveCatcherClick(nil, "Red", false)
frames()
assert(samples == traced, "a step reuses the move's edges: " .. (samples - traced) .. " new sampling rays")
-- ... and a new move from the same spot reuses them at once.
moveScriptingButton(0, "Red")
moveHotkeyTrigger({color = "Red"})
frames()
local again = 0
for _, l in ipairs(drawn) do if l.color[1] == 0.92 then again = again + 1 end end
assert(samples - traced <= 1 and again == first,
    "a new move from the same spot reuses the traced edges (only the board-finding ray): "
    .. (samples - traced) .. " rays, " .. again .. "/" .. first .. " lines")
traced = samples
moveScriptingButton(0, "Red")

-- Another model (a fresh script instance) reuses the trace shared via Global:
-- no sampling rays, the same lines.
assert(load(MOVE_SRC))()
moveHotkeyTrigger({color = "Red"})
frames()
local shared = 0
for _, l in ipairs(drawn) do if l.color[1] == 0.92 then shared = shared + 1 end end
assert(samples - traced <= 1 and shared == first,
    "another model reuses the shared trace: " .. (samples - traced) .. " rays, " .. shared .. "/" .. first .. " lines")
print("raised edges passed")
''')
    assert result.stdout.strip() == "raised edges passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_move_starting_in_enemy_control_range_is_a_fall_back():
    result = run_move_tool(r'''
-- An enemy 1.5" ahead: the model starts within its control range.
enemyObjects = {{
    script_state = "enemy", hasTag = function(tag) return tag == "KTUIMini" end,
    getName = function() return "Enemy" end, getDescription = function() return "" end,
    getPosition = function() return {x = 0, y = 1, z = 1.5} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end,
}}

pointer = {x = 0, y = 1, z = 0.5}
moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '(Fall Back) 0.5" / 6"  - must end outside enemy control range', "ending in range warns: " .. tostring(hud))
assert(hudRaw:find('- must end outside', 1, true) and KT_HUD_TEST_COLORS.ktmove_txt_Red[2] == "#FF9F1A", "... in orange")
pointer = {x = 0, y = 1, z = -4}
frames()
assert(hud == '(Fall Back) 4.0" / 6"', "falling back out of range is allowed: " .. tostring(hud))
moveCatcherClick(nil, "Red", false)
frames()
moveScriptingButton(9, "Red")
assert(placed and placed[3] == -4 and said[#said] == 'Fall Back complete: 4" used.', "fall back finishes: " .. tostring(said[#said]))

pointer = {x = 0, y = 1, z = -2}
dashHotkeyTrigger({color = "Red"})
frames()
assert(hud == '2.0" / 3"  - blocked by control range', "a dash in control range is warned about: " .. tostring(hud))
print("fall back passed")
''')
    assert result.stdout.strip() == "fall back passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_razor_wire_costs_1_inch_extra_to_cross():
    result = run_move_tool(r'''
-- A 1" high piece across the path from z = 1.5 to 2.5 on a board at y = 1.
local piece = {type = "Generic", name = "Barricade", desc = "",
    hasTag = function() return false end, getTags = function() return {} end,
    getGUID = function() return "piece" end}
piece.getName = function() return piece.name end
piece.getDescription = function() return piece.desc end
local z0, z1, top = 1.5, 2.5, 2
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local dx, dy, dz = d.x or d[1], d.y or d[2], d.z or d[3]
    if dy < 0 then   -- straight down: the piece's top
        if o.z >= z0 and o.z <= z1 and o.y > top then
            return {{point = {x = o.x, y = top, z = o.z}, hit_object = piece}}
        end
        return {}
    end
    if dy > 0 or o.y >= top then return {} end
    local entry = (dz > 0) and z0 or z1
    if (entry - o.z) * dz > 0 and math.abs(entry - o.z) <= p.max_distance then
        return {{point = {x = o.x, y = o.y, z = entry}, hit_object = piece}}
    end
    return {}
end}
pointer = {x = 0, y = 1, z = 3}

moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '5.0" / 6"  (+2" climb)', "plain obstacle: " .. tostring(hud))
moveScriptingButton(0, "Red")

piece.name = "Razor Wire"
moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '6.0" / 6"  (+2" climb +1" razor wire)', "razor wire by name: " .. tostring(hud))
moveScriptingButton(3, "Red")
frames()
assert(hud == '[FREE] 3.0" / 6"', "free ignores razor wire: " .. tostring(hud))
moveScriptingButton(0, "Red")

piece.name, piece.desc = "Fence", "Razorwire\nExposed"
moveHotkeyTrigger({color = "Red"})
frames()
assert(hud == '6.0" / 6"  (+2" climb +1" razor wire)', "razor wire by description: " .. tostring(hud))
print("razor wire passed")
''')
    assert result.stdout.strip() == "razor wire passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_ladder_climbs_cost_1_inch_once_per_action():
    result = run_move_tool(r'''
os.clock = function() return 0 end
decoded.me.stats.Move = 12
-- Box terrain on a board at y = 1; every box is also on the table (bounds for the ladders).
local board = {type = "Surface", hasTag = function() return false end}
local boxes = {}
local function box(name, x0, x1, z0, z1, top)
    local o = {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
        getGUID = function() return name .. x0 .. z0 end, getName = function() return name end,
        getDescription = function() return "" end,
        getPosition = function() return {x = (x0 + x1) / 2, y = 1, z = (z0 + z1) / 2} end,
        getRotation = function() return {x = 0, y = 0, z = 0} end,
        getBounds = function() return {center = {x = (x0 + x1) / 2, y = (1 + top) / 2, z = (z0 + z1) / 2},
            size = {x = x1 - x0, y = top - 1, z = z1 - z0}} end}
    boxes[#boxes + 1] = {o = o, x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = 1, y1 = top}
    enemyObjects[#enemyObjects + 1] = o
end
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local dx, dy, dz = d.x or d[1], d.y or d[2], d.z or d[3]
    local maxd, hits = p.max_distance or 1e9, {}
    local function inside(b) return o.x >= b.x0 and o.x <= b.x1 and o.z >= b.z0 and o.z <= b.z1 end
    if dy < 0 then
        for _, b in ipairs(boxes) do
            if inside(b) and o.y > b.y1 and o.y - b.y1 <= maxd then
                hits[#hits + 1] = {point = {x = o.x, y = b.y1, z = o.z}, hit_object = b.o}
            end
        end
        if o.y - 1 <= maxd then hits[#hits + 1] = {point = {x = o.x, y = 1, z = o.z}, hit_object = board} end
        return hits
    end
    if dy > 0 then return hits end
    local n = math.sqrt(dx * dx + dz * dz)
    dx, dz = dx / n, dz / n
    for _, b in ipairs(boxes) do
        if o.y >= b.y0 and o.y <= b.y1 then
            local tmin, tmax, ok = -math.huge, math.huge, true
            for _, s in ipairs({{o.x, dx, b.x0, b.x1}, {o.z, dz, b.z0, b.z1}}) do
                if math.abs(s[2]) < 1e-12 then
                    if s[1] < s[3] or s[1] > s[4] then ok = false end
                else
                    local t1, t2 = (s[3] - s[1]) / s[2], (s[4] - s[1]) / s[2]
                    tmin, tmax = math.max(tmin, math.min(t1, t2)), math.min(tmax, math.max(t1, t2))
                end
            end
            if ok and tmax >= tmin and tmin >= 0 and tmin <= maxd then
                hits[#hits + 1] = {point = {x = o.x + dx * tmin, y = o.y, z = o.z + dz * tmin}, hit_object = b.o}
            end
        end
    end
    return hits
end}
local function clear() boxes, enemyObjects = {}, {} end
local function readout(to)
    pointer = to
    moveHotkeyTrigger({color = "Red"})
    frames()
    return hud
end
local function aim(to) pointer = to; frames(); return hud end
local function done() moveScriptingButton(0, "Red") end
local function has(text, part) return text:find(part, 1, true) ~= nil end

-- A 4" ruin climbed by its ladder: 1".
clear()
box("Ruin", -3, 3, 3, 10, 5)
box("Ladder", -0.3, 0.3, 2.8, 3, 5)
assert(readout({x = 0, y = 5, z = 4.5}) == '5.5" / 12"  (+1" climb (ladder))', "by the ladder: " .. hud)
done()
-- Climbing more than 1" from it: normal.
clear()
box("Ruin", -3, 3, 3, 10, 5)
box("Ladder", 2, 2.6, 2.8, 3, 5)
assert(readout({x = 0, y = 5, z = 4.5}) == '8.5" / 12"  (+4" climb)', "beside: " .. hud)
done()
-- A 6" top Vantage by a 4" ladder: the climb ends 2" above the ladder, no ladder.
clear()
box("Vantage", -3, 3, 3, 10, 7)
box("Ladder", -0.3, 0.3, 2.8, 3, 5)
assert(readout({x = 0, y = 7, z = 4.5}) == '10.5" / 12"  (+6" climb)', "6 inch Vantage: " .. hud)
done()
-- A 1" barricade, then on up the ruin: barricade part normal (2"), ruin part 1".
clear()
box("Barricade", -3, 3, 2, 2.3, 2)
box("Ruin", -3, 3, 4.5, 10, 5)
box("Ladder", -0.3, 0.3, 4.3, 4.5, 5)
assert(readout({x = 0, y = 5, z = 6}) == '9.0" / 12"  (+3" climb (ladder))', "barricade then ruin: " .. hud)
done()
-- Once per action: the second wall's ladder (next leg) is a normal climb; undo frees it.
clear()
box("Wall A", -3, 3, 2, 2.5, 3)
box("Ladder", -0.3, 0.3, 1.8, 2, 3)
box("Wall B", -3, 3, 6, 6.5, 3)
box("Ladder", -0.3, 0.3, 5.8, 6, 3)
assert(readout({x = 0, y = 1, z = 4}) == '5.0" / 12"  (+1" climb (ladder))', "first leg: " .. hud)
moveCatcherClick(nil, "Red", false)
assert(aim({x = 0, y = 1, z = 8}) == '13.0" / 12"  (+2" climb +2" drop)  - too far', "second leg: " .. hud)
moveCatcherClick(nil, "Red", true)
assert(aim({x = 0, y = 1, z = 4}) == '5.0" / 12"  (+1" climb (ladder))', "after undo: " .. hud)
done()
-- Through a free-standing ladder: no cost; finishing on it is warned.
clear()
box("Ladder", -3, 3, 2, 2.2, 4)
assert(readout({x = 0, y = 1, z = 4}) == '4.0" / 12"', "through: " .. hud)
assert(aim({x = 0, y = 1, z = 2.1}) == '2.1" / 12"  - can\'t finish on a ladder', "on it: " .. hud)
-- FREE: distance only.
done()
clear()
box("Ruin", -3, 3, 3, 10, 5)
box("Ladder", -0.3, 0.3, 2.8, 3, 5)
readout({x = 0, y = 5, z = 4.5})
moveScriptingButton(3, "Red")
frames()
assert(hud == '[FREE] 4.5" / 12"', "free: " .. hud)
done()
print("ladders passed")
''')
    assert result.stdout.strip() == "ladders passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua movement integration")
def test_move_tool_jumps_gaps_drop_budget_chained_climbs_and_accessible_floors():
    result = run_move_tool(r'''
os.clock = function() return 0 end
decoded.me.stats.Move = 12
-- Box terrain on a board at y = 1: { x0, x1, z0, z1, y0, y1 }.
local board = {type = "Surface", hasTag = function() return false end}
local boxes = {}
local function box(name, x0, x1, z0, z1, y0, y1)
    local o = {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
        getGUID = function() return name end, getName = function() return name end,
        getDescription = function() return "" end}
    boxes[#boxes + 1] = {o = o, x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = y0, y1 = y1}
end
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local dx, dy, dz = d.x or d[1], d.y or d[2], d.z or d[3]
    local maxd, hits = p.max_distance or 1e9, {}
    local function inside(b) return o.x >= b.x0 and o.x <= b.x1 and o.z >= b.z0 and o.z <= b.z1 end
    if dy < 0 then
        for _, b in ipairs(boxes) do
            if inside(b) and o.y > b.y1 and o.y - b.y1 <= maxd then
                hits[#hits + 1] = {point = {x = o.x, y = b.y1, z = o.z}, hit_object = b.o}
            end
        end
        if o.y - 1 <= maxd then hits[#hits + 1] = {point = {x = o.x, y = 1, z = o.z}, hit_object = board} end
        return hits
    end
    if dy > 0 then
        for _, b in ipairs(boxes) do
            if inside(b) and o.y < b.y0 and b.y0 - o.y <= maxd then
                hits[#hits + 1] = {point = {x = o.x, y = b.y0, z = o.z}, hit_object = b.o}
            end
        end
        return hits
    end
    local n = math.sqrt(dx * dx + dz * dz)
    dx, dz = dx / n, dz / n
    for _, b in ipairs(boxes) do
        if o.y >= b.y0 and o.y <= b.y1 then
            local tmin, tmax, ok = -math.huge, math.huge, true
            for _, s in ipairs({{o.x, dx, b.x0, b.x1}, {o.z, dz, b.z0, b.z1}}) do
                if math.abs(s[2]) < 1e-12 then
                    if s[1] < s[3] or s[1] > s[4] then ok = false end
                else
                    local t1, t2 = (s[3] - s[1]) / s[2], (s[4] - s[1]) / s[2]
                    tmin, tmax = math.max(tmin, math.min(t1, t2)), math.min(tmax, math.max(t1, t2))
                end
            end
            if ok and tmax >= tmin and tmin >= 0 and tmin <= maxd then
                hits[#hits + 1] = {point = {x = o.x + dx * tmin, y = o.y, z = o.z + dz * tmin}, hit_object = b.o}
            end
        end
    end
    return hits
end}
local function readout(from, to)
    self.getPosition = function() return from end
    pointer = to
    moveHotkeyTrigger({color = "Red"})
    frames()
    return hud
end
local function done() moveScriptingButton(0, "Red") end

-- Jump: Vantage 3" up, a 3" gap to the next one at the same height: free.
boxes = {}
box("A", -3, 3, -3, 1, 1, 4)
box("B", -3, 3, 4, 8, 1, 4)
assert(readout({x = 0, y = 4, z = 0}, {x = 0, y = 4, z = 5}) == '5.0" / 12"  (jump)', "jump: " .. hud)
done()
-- A 5" gap is too wide to jump: drop in (3", 2" free) and climb out (3").
boxes = {}
box("A", -3, 3, -3, 1, 1, 4)
box("B", -3, 3, 6, 10, 1, 4)
assert(readout({x = 0, y = 4, z = 0}, {x = 0, y = 4, z = 7}) == '11.0" / 12"  (+3" climb +1" drop)',
    "wide gap: " .. hud)
done()
-- Platforms only 1.5" up: no jumping, drop in (free) and climb out (2").
boxes = {}
box("A", -3, 3, -3, 1, 1, 2.5)
box("B", -3, 3, 4, 8, 1, 2.5)
assert(readout({x = 0, y = 2.5, z = 0}, {x = 0, y = 2.5, z = 5}) == '7.0" / 12"  (+2" climb)', "low gap: " .. hud)
done()

-- Only 2" of drop is free per ACTION: a 3" drop (2" free), then a 2" barricade
-- (climb 2", its 2" drop now costs 2").
boxes = {}
box("A", -3, 3, -3, 1, 1, 4)
box("Barricade", -3, 3, 5, 5.5, 1, 3)
assert(readout({x = 0, y = 4, z = 0}, {x = 0, y = 1, z = 3}) == '4.0" / 12"  (+1" drop)', "first drop: " .. hud)
moveCatcherClick(nil, "Red", false)
pointer = {x = 0, y = 1, z = 7}
frames()
assert(hud == '12.0" / 12"  (+2" climb +2" drop)', "free drop used up: " .. hud)
done()

-- A drop beyond the free 2" is rounded UP (2.5" -> 1"; a Volkus 3" Vantage
-- modelled at 2.9" -> 1"); mesh noise just over 2" is free.
for _, c in ipairs({{3.5, '4.0" / 12"  (+1" drop)'}, {3.9, '4.0" / 12"  (+1" drop)'}, {3.03, '3.0" / 12"'}}) do
    boxes = {}
    box("Ledge", -3, 3, -3, 1, 1, c[1])
    assert(readout({x = 0, y = c[1], z = 0}, {x = 0, y = 1, z = 3}) == c[2], "drop " .. c[1] .. ": " .. hud)
    done()
end
-- Two pieces within 1" of each other are one climb (1.6" up: 2"); a 0.4" step is no climb.
boxes = {}
box("Crate", -3, 3, 1, 1.5, 1, 2)
box("Crate 2", -3, 3, 2.1, 2.6, 1, 2.6)
box("Plate", -3, 3, 5, 6, 1, 1.4)
assert(readout({x = 0, y = 1, z = 0}, {x = 0, y = 1, z = 8}) == '10.0" / 12"  (+2" climb)', "chained: " .. hud)
done()
-- A barricade with a higher ruin 2.2" behind it (within a base + 1"): carry on
-- from the barricade top, one climb to the ruin (no drop + second climb).
boxes = {}
box("Barricade", -3, 3, 2, 2.3, 1, 3)
box("Ruin", -3, 3, 4.5, 10, 1, 4)
assert(readout({x = 0, y = 1, z = 0}, {x = 0, y = 4, z = 6}) == '9.0" / 12"  (+3" climb)', "barricade to ruin: " .. hud)
done()
-- Like the table: a 0.9" barricade, then ONE ruin whose low plinth is all the
-- foot-level lines measure; the move ends on its floor 3" up. The ruin still
-- counts as higher, so it is one climb from the barricade top to the end (3").
boxes = {}
box("Barricade", -3, 3, 2, 2.3, 1, 1.9)
box("Ruin", -3, 3, 4.5, 10, 1, 1.2)
boxes[#boxes + 1] = {o = boxes[#boxes].o, x0 = -3, x1 = 3, z0 = 5.6, z1 = 10, y0 = 3.8, y1 = 4}
assert(readout({x = 0, y = 1, z = 0}, {x = 0, y = 4, z = 6}) == '9.0" / 12"  (+3" climb)', "ruin floor: " .. hud)
done()
-- Only the side line crosses the barricade (the centre passes beside it): same.
boxes = {}
box("Barricade", 0.3, 3, 2, 2.3, 1, 3)
-- (angled like the table's: a part of it reaches back beside the start)
boxes[#boxes + 1] = {o = boxes[#boxes].o, x0 = 0.55, x1 = 3, z0 = 0, z1 = 2, y0 = 1, y1 = 3}
box("Ruin", -3, 3, 4.5, 10, 1, 4)
assert(readout({x = 0, y = 1, z = 0}, {x = 0, y = 4, z = 6}) == '9.0" / 12"  (+3" climb)', "beside: " .. hud)
done()
-- The same ruin 4" behind it: drop off the barricade (free) and climb again.
boxes = {}
box("Barricade", -3, 3, 2, 2.3, 1, 3)
box("Ruin", -3, 3, 6.3, 10, 1, 4)
assert(readout({x = 0, y = 1, z = 0}, {x = 0, y = 4, z = 7}) == '12.0" / 12"  (+5" climb)',
    "barricade then far ruin: " .. hud)
done()

-- An Accessible gantry floor is climbed up THROUGH for +1"; another floor blocks.
boxes = {}
box("Gantry (long)", -3, 3, 2, 6, 3.8, 4)
assert(readout({x = 0, y = 1, z = 3}, {x = 0, y = 4, z = 5}) == '6.0" / 12"  (+3" climb +1" access)',
    "gantry: " .. hud)
done()
boxes = {}
box("Crate stack", -3, 3, 2, 6, 3.8, 4)
assert(readout({x = 0, y = 1, z = 3}, {x = 0, y = 4, z = 5}):find("can't climb through terrain", 1, true),
    "a plain floor still blocks: " .. hud)
done()
-- Crossing a gantry's leg (same piece) under its floor isn't a full wall.
boxes = {}
box("Gantry (long)", -3, 3, 1, 6, 3.5, 4)
box("Gantry (long)", -3, 3, 4, 4.5, 1, 4)
assert(readout({x = 0, y = 1, z = 2}, {x = 0, y = 4, z = 5}) == '7.0" / 12"  (+3" climb +1" access)',
    "gantry leg: " .. hud)
done()
print("jumps passed")
''')
    assert result.stdout.strip() == "jumps passed", result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua geometry integration")
def test_targeting_lines_touch_the_outer_points_of_an_oval_target():
    cone = (CONFIG / "defaults" / "tts-script" / "ktui-target-cone.lua").read_text(encoding="utf-8")
    script = "Color = function() return {} end\nmath.atan2 = math.atan2 or math.atan\n" + cone + r'''
local function model(x, z, rotY, st)
    return {
        getPosition = function() return {x = x, y = 1, z = z} end,
        getRotation = function() return {x = 0, y = rotY, z = 0} end,
        getTable = function() return st end,
        getBounds = function() return {offset = {y = 0}, center = {y = 1.25}, size = {y = 0.5}} end,
    }
end
Physics = {cast = function() return {} end}
getAllObjects = function() return {} end
local lines, label
local conePos = {x = 0, y = 1, z = 0}
self = {
    getPosition = function() return conePos end,
    getBounds = function() return {offset = {y = 0}} end,
    setVectorLines = function(l) lines = l end,
    editButton = function(b) label = b.label end,
}
local mm = 0.0393701
-- {target x, z, rotY, state, heading the long axis should run along}
local cases = {
    {6, 0, 0, {base = {x = 42, z = 75}}, 0},
    {5, 4, 30, {base = {x = 42, z = 75}}, 30},
    {-3, 7, 90, {base = {x = 42, z = 75}, kt_front = 45}, 135},
    {4, -5, 200, {base = {x = 42, z = 75}, kt_front = 90}, 290},
    {5, 0, 0, {base = {x = 32, z = 32}}, 0},
}
for i, c in ipairs(cases) do
    local tx, tz, rotY, st, heading = c[1], c[2], c[3], c[4], c[5]
    ObjMiniTarget = model(tx, tz, rotY, st)
    objModel = model(-0.63, 0, 0, {base = {x = 32, z = 32}})
    estado_cono = 2
    refrescaVectores()
    local pts = lines[1].points
    local center = math.atan2(tx, tz)
    local function rel(a) return (a - center + math.pi) % (2 * math.pi) - math.pi end
    local h = math.rad(heading)
    local a, b = st.base.x * mm / 2 - 0.02, st.base.z * mm / 2 - 0.02
    local lo, hi, gap = math.huge, -math.huge, math.huge
    for k = 0, 19999 do
        local t = k * 2 * math.pi / 20000
        local u, v = a * math.cos(t), b * math.sin(t)
        local x = tx + u * math.cos(h) + v * math.sin(h)
        local z = tz - u * math.sin(h) + v * math.cos(h)
        local ang = rel(math.atan2(x, z))
        lo, hi = math.min(lo, ang), math.max(hi, ang)
        local fu, fv = (a + 0.02) * math.cos(t), (b + 0.02) * math.sin(t)
        local fx = tx + fu * math.cos(h) + fv * math.sin(h)
        local fz = tz - fu * math.sin(h) + fv * math.cos(h)
        gap = math.min(gap, math.sqrt((fx + 0.63) ^ 2 + fz ^ 2) - 16 * mm)
    end
    local e1, e2 = rel(math.atan2(pts[1].x, pts[1].z)), rel(math.atan2(pts[3].x, pts[3].z))
    assert(math.abs(math.max(e1, e2) - hi) < 1e-3, "case " .. i .. " upper tangent")
    assert(math.abs(math.min(e1, e2) - lo) < 1e-3, "case " .. i .. " lower tangent")
    assert(pts[2].x == 0 and pts[2].z == 0, "case " .. i .. " apex")
    assert(label == math.ceil(gap) .. "''", "case " .. i .. " range " .. label .. " vs " .. gap)
end
print("oval targeting passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "oval targeting passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua geometry integration")
def test_targeting_lines_show_cover_and_obscured_from_terrain():
    cone = (CONFIG / "defaults" / "tts-script" / "ktui-target-cone.lua").read_text(encoding="utf-8")
    script = "Color = function() return {} end\nmath.atan2 = math.atan2 or math.atan\n" + HUD_LUA + cone + r'''
local function model(x, z, bottom)
    bottom = bottom or 1
    return {
        getGUID = function() return "model" end,
        getPosition = function() return {x = x, y = bottom, z = z} end,
        getRotation = function() return {x = 0, y = 0, z = 0} end,
        getTable = function() return {base = {x = 32, z = 32}} end,
        getBounds = function() return {offset = {y = 0}, center = {y = bottom + 0.25}, size = {y = 0.5}} end,
    }
end
local function terrain(name, z1, z2, opts)
    opts = opts or {}
    local set = {}
    for _, t in ipairs(opts.tags or {}) do set[t] = true end
    local o = {type = opts.kind or "Generic", minX = opts.minX or -3, maxX = opts.maxX or 3, minZ = z1, maxZ = z2,
        minY = 0, maxY = opts.top or 3,
        getName = function() return name end, getDescription = function() return opts.description or "" end,
        getGUID = function() return name .. z1 end,
        hasTag = function(t) return set[t] == true end, getTags = function() return opts.tags or {} end}
    o.getPosition = function()
        -- originAtEnd: like the Tomb World doors, whose mesh origin is at one end
        return {x = opts.originAtEnd and o.minX or (o.minX + o.maxX) / 2, y = 0, z = (o.minZ + o.maxZ) / 2}
    end
    o.getBounds = function() return {center = {x = (o.minX + o.maxX) / 2, y = (o.minY + o.maxY) / 2, z = (o.minZ + o.maxZ) / 2},
        size = {x = o.maxX - o.minX, y = o.maxY - o.minY, z = o.maxZ - o.minZ}} end
    o.noCollider = opts.noCollider
    o.getRotation = function() return {x = 0, y = opts.rotY or 0, z = 0} end
    -- Unrotated size: x/z swap for a piece turned 90 degrees.
    o.getBoundsNormalized = function()
        local sx, sz = o.maxX - o.minX, o.maxZ - o.minZ
        if (opts.rotY or 0) % 180 == 90 then sx, sz = sz, sx end
        return {offset = {x = 0, y = 0, z = 0}, size = {x = sx, y = o.maxY - o.minY, z = sz}}
    end
    if opts.outline then
        o.getLuaScript = function() return '__bundle_register("base-board/hatchway", function refreshVectors()' end
        local drawn = not opts.initiallyHidden
        o.getVectorLines = function() return drawn and {{points = opts.outline}} or {} end
        o.call = function(fn) assert(fn == "refreshVectors"); drawn = true; o.initialized = true end
        o.positionToWorld = function(p)
            local pos, h = o.getPosition(), math.rad(opts.rotY or 0)
            local x, z = p.x * (opts.scaleX or 1), p.z * (opts.scaleZ or 1)
            return {x = pos.x + x * math.cos(h) + z * math.sin(h), y = pos.y + p.y,
                z = pos.z - x * math.sin(h) + z * math.cos(h)}
        end
    end
    return o
end
-- Mock TTS ray: one hit per box, where the ray ENTERS it (none if it starts inside).
local boxes = {}
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local m = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
    local u = {x = d.x / m, y = d.y / m, z = d.z / m}
    local hits = {}
    for _, b in ipairs(boxes) do
        local lo, hi = -math.huge, math.huge
        local ok = not b.noCollider
        for _, ax in ipairs({{"x", b.minX, b.maxX}, {"y", b.minY, b.maxY}, {"z", b.minZ, b.maxZ}}) do
            local k, mn, mx = ax[1], ax[2], ax[3]
            if math.abs(u[k]) < 1e-12 then
                if o[k] < mn or o[k] > mx then ok = false end
            else
                local t1, t2 = (mn - o[k]) / u[k], (mx - o[k]) / u[k]
                lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
            end
        end
        if ok and lo <= hi and lo > 0 and lo <= p.max_distance then
            hits[#hits + 1] = {hit_object = b.owner or b, point = {x = o.x + u.x * lo, y = o.y + u.y * lo, z = o.z + u.z * lo}}
        end
    end
    return hits
end}
local lines, label
local hud = {}
Color = setmetatable({fromString = function() return {lerp = function(c) return c end, toHex = function() return "FFFFFF" end} end,
    White = {}}, {__call = function() return {} end})
-- Like TTS: writes right after setXml are lost until the new XML has loaded.
local hudLoading = false
Global = {UI = {getXml = function() return "" end, setXml = function() hudLoading = true end,
    setAttribute = function(id, k, v) if not hudLoading then hud[id .. "." .. k] = v end end,
    -- Every callout starts with its type line ("Shoot"); the tests check the readout.
    setValue = function(id, v) if not hudLoading then hud[id] = (v:gsub("^Shoot\n", "")) end end}}
ktHudTestShim(Global.UI)
Player = {Red = {}}
Wait = {frames = function(fn) hudLoading = false; fn() end}
activeColor = "Red"
local conePosition = {x = 0, y = 1.5, z = 0.03}
self = {
    getPosition = function() return conePosition end,
    setPosition = function(position) conePosition = position end,
    setVelocity = function() end, setAngularVelocity = function() end,
    setRotation = function() end,
    setVectorLines = function(l) lines = l end,
    editButton = function(b) label = b.label end,
}
objModel = model(0, -0.6)
getObjectFromGUID = function() return objModel end
estado_cono = 2
colorLinea = "user"
getAllObjects = function() return boxes end
local function check(name, targetZ, pieces, cover, obscured)
    boxes = pieces
    estado_cono = 1
    onObjectPickUp("Red", model(0, targetZ))
    assert(coverState == cover, name .. ": cover " .. tostring(coverState))
    assert(obscuredState == obscured, name .. ": obscured " .. tostring(obscuredState))
    local want = cover == "heavy" and 0.1 or (cover == "light" and 0.55 or nil)
    if want then assert(lines[1].color[2] == want, name .. ": colour") else assert(lines[1].color == "user", name .. ": colour") end
    assert((lines[2] ~= nil) == obscured, name .. ": obscured arc")
    assert(label:find("^%d+''$"), name .. ": range-only label " .. label)
    assert(hud["ktmove_txt_Red.active"] == "true", name .. ": hud shown")
    assert((hud["ktmove_txt_Red"]:find("Obscured", 1, true) ~= nil) == obscured, name .. ": hud obscured")
end
check("clear", 8, {}, nil, false)
check("light near target", 8, {terrain("Light Rubble", 6.6, 6.8)}, "light", false)
check("light half way", 8, {terrain("Light Rubble", 4.0, 4.2)}, nil, false)
check("heavy half way", 8, {terrain("Heavy Wall", 4.0, 4.2)}, nil, true)
check("heavy near target", 8, {terrain("Heavy Wall", 6.6, 6.8)}, "heavy", false)
check("thick heavy", 8, {terrain("Heavy Block", 3.0, 6.8)}, "heavy", true)
check("heavy near shooter", 8, {terrain("Heavy Wall", 0.4, 0.7)}, nil, false)
check("heavy beats light", 8, {terrain("Light Rubble", 6.6, 6.7), terrain("Heavy Wall", 6.9, 7.0)}, "heavy", false)
check("light in description", 8, {terrain("", 6.6, 6.8, {description = "Light terrain"})}, "light", false)
check("untyped is heavy", 8, {terrain("Crate", 6.6, 6.8)}, "heavy", false)
check("operatives ignored", 8, {terrain("Ork", 4.0, 6.8, {tags = {"KTUIMini"}})}, nil, false)
check("long terrain name", 8, {terrain("  Heavy Wall " .. string.rep("x", 8192) .. "  ", 6.6, 6.8)}, "heavy", false)
check("long no-cover name", 8, {terrain(" \tTeleport " .. string.rep("x", 8192) .. "\n  ", 6.6, 6.8)}, nil, false)
check("within 2 inches", 2.5, {terrain("Light Rubble", 1.0, 1.2)}, nil, false)
local function solid(name, x1, x2, z1, z2, y1, y2)
    local o = terrain(name, z1, z2, {minX = x1, maxX = x2, top = y2})
    o.minY = y1
    return o
end
-- A low barricade near the target blocks a level shot.
check("portable barricade, level shot", 8, {solid("Portable barricade", -2, 2, 6.5, 6.8, 1, 1.3)}, "light", false)
check("heavy barricade", 8, {solid("Heavy barricade", -2, 2, 6.5, 6.8, 1, 1.3)}, "heavy", false)
-- Vantage. The killzone floor is the table top (y = 1); a building is a solid
-- block up to its Vantage floor at y = 4 plus optional rampart boxes above it.
local tableTop = terrain("Table", -20, 20, {kind = "Surface", minX = -20, maxX = 20, top = 1})
local LARGE_RUIN = "Large Ruin\nA The upper level is Vantage terrain.\nB The upper rampart is Light terrain.\nAll other parts of it are Heavy terrain."
local STRONGHOLD = "Stronghold\nA The upper level(s) is Vantage terrain.\nAll other parts of it are Heavy terrain."
local function building(name, description, z1, z2, ramparts)
    local o = solid(name, -3, 3, z1, z2, 1, 4)
    o.getDescription = function() return description or "" end
    local list = {o}
    for _, r in ipairs(ramparts or {}) do
        list[#list + 1] = {owner = o, minX = -3, maxX = 3, minZ = r[1], maxZ = r[2], minY = 4, maxY = r[3] or 5.5}
    end
    return list
end
local function scene(...)
    local all = {tableTop}
    for _, group in ipairs({...}) do for _, b in ipairs(group) do all[#all + 1] = b end end
    return all
end
local function vantage(name, shooter, target, pieces, cover, obscured, hudText)
    boxes, objModel, ObjMiniTarget = pieces, shooter, target
    refrescaVectores(true)
    assert(coverState == cover, name .. ": cover " .. tostring(coverState))
    assert(obscuredState == obscured, name .. ": obscured " .. tostring(obscuredState))
    if hudText then assert(hud["ktmove_txt_Red"] == hudText, name .. ": readout " .. hud["ktmove_txt_Red"]) end
end
local ground = model(0, -0.6)
-- Shot at from below (errata examples): the target's Vantage is Light cover,
-- its own Heavy walls neither give cover nor obscure...
vantage("from below: light from the Vantage", ground, model(0, 7.5, 4),
    scene(building("Large Ruin", LARGE_RUIN, 6, 10)), "light", false, "Light cover")
-- ...a Heavy rampart above the lines within its 1" makes it Heavy cover...
vantage("from below: heavy rampart", ground, model(0, 7.2, 4),
    scene(building("Stronghold", STRONGHOLD, 6, 10, {{6, 6.2}})), "heavy", false)
-- ...a Light one (large ruin) stays Light.
vantage("from below: light rampart", ground, model(0, 7.2, 4),
    scene(building("Large Ruin", LARGE_RUIN, 6, 10, {{6, 6.2}})), "light", false)
-- A separate wall below the target's floor isn't visible to it: no cover.
vantage("from below: wall under the floor", ground, model(0, 7.2, 4),
    scene(building("Heavy, Vantage", nil, 6.2, 10), {solid("Heavy Wall", -3, 3, 5.9, 6.1, 1, 3.9)}), "light", false)
-- Vantage to Vantage at the same height: the target's rampart decides.
local perched = model(0, -0.6, 4)
local home = building("Heavy, Vantage", nil, -2, 1)
vantage("vantage to vantage: light rampart", perched, model(0, 7.2, 4),
    scene(home, building("Large Ruin", LARGE_RUIN, 6, 10, {{6, 6.2}})), "light", false)
vantage("vantage to vantage: heavy rampart", perched, model(0, 7.2, 4),
    scene(home, building("Stronghold", STRONGHOLD, 6, 10, {{6, 6.2}})), "heavy", false)
-- A lip under 1" high (the small one-level stronghold) is Insignificant: no cover.
vantage("vantage to vantage: low lip is insignificant", perched, model(0, 7.2, 4),
    scene(home, building("Stronghold", STRONGHOLD, 6, 10, {{6, 6.2, 4.5}})), nil, false)
-- A rampart of another building in between is Light: it doesn't obscure...
vantage("vantage to vantage: rampart between", perched, model(0, 7.2, 4),
    scene(home, building("Heavy, Vantage", nil, 3.2, 4, {{3, 3.2}}), building("Large Ruin", LARGE_RUIN, 6, 10, {{6, 6.2}})),
    "light", false)
-- ...but a full-height Heavy wall in between still does.
vantage("vantage to vantage: heavy wall between", perched, model(0, 7.2, 4),
    scene(home, {solid("Heavy Wall", -3, 3, 3, 3.2, 1, 5.5)}, building("Large Ruin", LARGE_RUIN, 6, 10, {{6, 6.2}})),
    "light", true)
-- Separate Heavy terrain standing on the target's Vantage (crates on a gantry)
-- isn't a rampart: it keeps its own type.
vantage("vantage to vantage: heavy crates on the platform", perched, model(0, 7.2, 4),
    scene(home, building("Heavy, Vantage", nil, 6, 10), {solid("G3: Heavy Terrain", -3, 3, 6, 6.3, 4, 5.5)}),
    "heavy", false)
-- Bheta-Decima: Vantage to the killzone floor across a gantry's footprint (the
-- lines pass under it) makes the target not valid; the shooter's own gantry and
-- floor-to-floor shots aren't.
local function gantryShot(name, shooter, pieces, blocked)
    Gantry.cache = nil
    vantage(name, shooter, model(0, 12), pieces, nil, false)
    local shown = hud["ktmove_txt_Red"]:find("- Not a valid target", 1, true) ~= nil
    assert(shown == blocked, name .. ": " .. hud["ktmove_txt_Red"])
end
local myGantry = building("Gantry", "Vantage", -2, 1)
gantryShot("gantry between", perched, scene(myGantry, {solid("Gantry", -3, 3, 5, 7, 3.5, 4)}), true)
gantryShot("only my gantry", perched, scene(myGantry), false)
gantryShot("floor to floor", model(0, -0.6), scene({solid("Gantry", -3, 3, 5, 7, 3.5, 4)}), false)
-- Shooting down from Vantage: normal cover near the target.
vantage("down from vantage: light", perched, model(0, 8),
    scene(home, {terrain("Light Rubble", 6.6, 6.8)}), "light", false, "Light cover")
-- Level 1 to the top of the SAME stronghold (one piece): the target is still
-- on its Vantage shot at from below -> Light cover.
local keep = building("Stronghold", STRONGHOLD, 6, 10)
keep[#keep + 1] = {owner = keep[1], minX = -3, maxX = 3, minZ = -2, maxZ = 1, minY = 1, maxY = 2.5}
vantage("same stronghold, level 1 to top", model(0, -0.6, 2.5), model(0, 7.5, 4), scene(keep), "light", false)
objModel = model(0, -0.6)
-- Equipment barricades: lines through the feet only (not across the panel) are
-- Exposed. The panel runs along z at x = 0.6; the lines here stay left of it.
local feet = terrain("Portable barricade", 6.2, 7.2, {minX = 0.45, maxX = 0.75, rotY = 90})
check("barricade feet only", 8, {feet}, nil, false)
boxes, ObjMiniTarget = {feet}, model(0.75, 8)
refrescaVectores(true)
assert(coverState == "light", "line across the barricade panel: light cover")
-- Both on the table itself: normal analysis.
objModel = model(0, -0.6)
check("level on a table", 8, {tableTop, terrain("Light Rubble", 6.6, 6.8)}, "light", false)
check("within 2 inches, explained", 2.5, {terrain("Heavy Wall", 1.0, 1.2)}, nil, false)
assert(hud["ktmove_txt_Red"] == "Target within 2\" - all cover is ignored", "2in readout: " .. hud["ktmove_txt_Red"])
-- The same bases with the target 3" up (on Vantage): 2" is measured in 3D.
boxes, ObjMiniTarget = {}, model(0, 2.5, 4)
refrescaVectores(true)
assert(not tooCloseState, "a target 3\" above is not within 2\"")
ObjMiniTarget = model(0, 2.5, 1.5)
refrescaVectores(true)
assert(tooCloseState, "half an inch up it still is")
-- Board-type custom models are terrain; game boards/mats (Board, >= 12" both ways) are not.
check("board-type terrain", 8, {terrain("Heavy", 6.6, 6.8, {kind = "Board"})}, "heavy", false)
check("board-type antenna", 8, {terrain("Antenna", 6.6, 6.8, {kind = "Board", description = "Light, Insignificant"})}, "light", false)
check("game mat ignored", 8, {terrain("matObjSurface", 3, 20, {kind = "Board", minX = -10, maxX = 10})}, nil, false)
-- Exposed pieces by name (start of the name only).
for _, n in ipairs({"Teleport pad", "Fire Steps", "Razor Wire", "Ladders"}) do
    check(n, 8, {terrain(n, 6.6, 6.8)}, nil, false)
end
check("ladder later in the name", 8, {terrain("Heavy, Vantage, Console: Insignificant / Ladder:  Heavy, Scalable", 6.6, 6.8, {kind = "Board"})}, "heavy", false)
-- Tables that colour their terrain text and put a map label in front (Theo's
-- Extension): BBCode is ignored, the label skipped, Exposed pieces give no cover.
check("labelled, coloured teleport pad", 8, {terrain("([31B32B][b]T[/b][-]) [31B32B]Teleport Pad[-]", 6.6, 6.8)}, nil, false)
check("renamed fire steps are Exposed", 8, {terrain("Stronghold (M)", 6.6, 6.8,
    {description = "\226\128\162 C The fire steps are Vantage, Insignificant, and Exposed terrain."})}, nil, false)
check("coloured Light keyword", 8, {terrain("([31B32B][b]C2[/b][-]) Debris", 6.6, 6.8,
    {description = " This is [b]Light[/b] terrain."})}, "light", false)
-- Both states of a Theo hatchway share one name: the open one says its access
-- point is Accessible.
local theoDoor = "([31B32B][b]A3[/b][-]) [31B32B]Long Wall With Hatchway[-]"
local theoSpan = {{x = -1.2, y = 0, z = -0.05}, {x = 1.2, y = 0, z = -0.05}, {x = 1.2, y = 0, z = 0.05}, {x = -1.2, y = 0, z = 0.05}}
check("open hatchway told by its description", 8, {terrain(theoDoor, 6.6, 6.8, {outline = theoSpan,
    description = " This is [b]Heavy[/b] and [b]Wall[/b] terrain.\n Its access point is [b]Accessible[/b] and [b]Insignificant[/b] terrain."})},
    nil, false)
check("closed hatchway of the same name", 8, {terrain(theoDoor, 6.6, 6.8, {outline = theoSpan,
    description = " This is [b]Heavy[/b] and [b]Wall[/b] terrain.\n The access point and hatch are [b]Heavy[/b] and [b]Wall[/b] terrain."})},
    "heavy", false)
check("objective-tagged G4 terrain", 8, {terrain("G4: Objective Marker", 6.6, 6.8, {tags = {"KT_Objective"}, description = "Light, Insignificant, Vantage"})}, "light", false)
-- The table's G4 marker isn't seen by sight rays; it is tested as a cylinder from its bounds.
local g4 = {tags = {"KT_Objective"}, description = "Light, Insignificant, Vantage", noCollider = true, minX = -0.9, maxX = 0.9}
check("G4 marker without a hit collider", 9, {terrain("G4: Objective Marker", 5.9, 7.7, g4)}, "light", false)
g4.minX, g4.maxX = 2.0, 3.8
check("G4 marker beside the lines", 9, {terrain("G4: Objective Marker", 5.9, 7.7, g4)}, nil, false)
-- Bounds that include the 3.68" control-range decal don't widen the marker
-- (capped at a 40mm base); a long rules description is fine.
local decal = {tags = {"KT_Objective"}, noCollider = true, minX = -0.24, maxX = 3.44,
    description = "Light, Insignificant, Vantage\n\n" .. string.rep("Beacon: this terrain feature provides Heavy. ", 400)}
check("G4 control-range bounds", 9, {terrain("G4: Objective Marker", 5.06, 8.74, decal)}, nil, false)
g4.minX, g4.maxX = -0.9, 0.9
-- The target stands inside the G4's control-range disc (part of its collider):
-- that is not standing on the marker, so the beacon still gives cover. Its
-- type is the description's first line, though the rules text says "Heavy".
local inRange = terrain("G4: Objective Marker", 5.76, 9.44, {tags = {"KT_Objective"},
    description = "Light, Insignificant, Vantage\n\nBeacon: this terrain feature provides the Heavy rule.",
    minX = -1.84, maxX = 1.84, top = 1.01})
inRange.minY = 1
check("target in the G4 control range", 9, {inRange}, "light", false)
check("objective token still ignored", 8, {terrain("Objective", 6.6, 6.8, {tags = {"KT_Objective"}})}, nil, false)
-- Open doors: lines through the outline the piece draws under its opening are
-- clear; lines through the wall either side still give cover.
local mm = 0.0393701
local function span(lo, hi)
    return {{x = lo, y = 0, z = -0.05}, {x = hi, y = 0, z = -0.05},
        {x = hi, y = 0, z = 0.05}, {x = lo, y = 0, z = 0.05}}
end
local doorway = span(-1.2, 1.2)
check("through an open door", 8, {terrain("Open Door 3", 6.6, 6.8, {outline = doorway})}, nil, false)
check("open door without an outline is a wall", 8, {terrain("Open Door 3", 6.6, 6.8)}, "heavy", false)
check("closed door outline is not an opening", 8, {terrain("Closed Door 3", 6.6, 6.8, {outline = doorway})}, "heavy", false)
-- The real Tomb World outline spans local x=24..59.3 mm from the piece's
-- end-placed origin, compensating for scale.
local outline = {{x = 24 * mm / 0.4, y = 0, z = 0},
    {x = 59.3 * mm / 0.4, y = 0, z = 0},
    {x = 59.3 * mm / 0.4, y = 0, z = 0.2},
    {x = 24 * mm / 0.4, y = 0, z = 0.2}}
local measured = terrain("Breached Wall 1", 4, 4.2,
    {originAtEnd = true, scaleX = 0.4, outline = outline, initiallyHidden = true})
local geometry = openingGeometry(measured)
assert(measured.initialized, "missing outline initialized")
assert(math.abs(geometry.lo - (-3 + 24 * mm)) < 1e-6, "outline start")
assert(math.abs(geometry.hi - (-3 + 59.3 * mm)) < 1e-6, "outline end")
check("measured off-centre breach obscures", 8, {measured}, nil, true)
local centered = {{x = -0.15, y = 0, z = 0}, {x = 0.15, y = 0, z = 0},
    {x = 0.15, y = 0, z = 0.1}, {x = -0.15, y = 0, z = 0.1}}
check("narrow measured opening obscures", 8, {terrain("Open Door", 4, 4.2, {outline = centered})}, nil, true)
local broad = {{x = -2, y = 0, z = 0}, {x = 2, y = 0, z = 0},
    {x = 2, y = 0, z = 0.1}, {x = -2, y = 0, z = 0.1}}
check("wide measured opening is clear", 8, {terrain("Open Door", 4, 4.2, {outline = broad})}, nil, false)
-- Gallowdark hatchway: a centred 35.4 x 6.1 outline (4 corners, drawn
-- open so only 3 sides show), on a mirrored (scaleX = -1) asset bundle.
local hx, hz = 35.4 / 2 * mm, 6.1 / 2 * mm
local hatchway = {{x = -hx, y = 0, z = hz}, {x = hx, y = 0, z = hz},
    {x = hx, y = 0, z = -hz}, {x = -hx, y = 0, z = -hz}}
local rotated = terrain("Open Hatchway", -3, 3,
    {minX = 2.9, maxX = 3.1, rotY = 90, scaleX = -1, outline = hatchway})
local rotatedGeometry = openingGeometry(rotated)
assert(math.abs(rotatedGeometry.lo + hx) < 1e-6 and math.abs(rotatedGeometry.hi - hx) < 1e-6,
    "rotated mirrored hatchway outline")
local angled = {{x = -2, y = 0, z = 0}, {x = 3, y = 0, z = 0},
    {x = 3, y = 0, z = 0.1}, {x = -2, y = 0, z = 0.1}}
boxes = {terrain("Open Door", 3, 7, {minX = -6, maxX = 6, outline = angled})}
ObjMiniTarget = model(4, 8)
analyseTerrain({x = 4, z = 8, a = 0.01, b = 0.01, h = 0}, {x = 0, z = 0.03})
assert(coverState == "heavy" and obscuredState, "angled line leaves opening before reaching target")
check("opening tests reset", 8, {}, nil, false)
-- Key 4 reports the result and what each terrain piece on the sight lines does.
local printed = {}
printToColor = function(text) printed[#printed + 1] = text end
boxes = {terrain("Open Door 3", 6.6, 6.8, {outline = doorway}), terrain("Objective", 4.0, 4.2, {tags = {"KT_Objective"}})}
onNumberTyped("Red", 4)
local out = table.concat(printed, "\n")
assert(out:find("Targeting: No cover", 1, true), "explain header: " .. out)
assert(out:find("Open Door 3: no cover, the line goes through the open doorway", 1, true), "explain opening: " .. out)
assert(not out:find("Objective", 1, true), "objective tokens are not listed: " .. out)
printed = {}
boxes = {terrain("Light Rubble", 6.6, 6.8), terrain("Heavy Wall", 4.0, 4.2), terrain("Teleport pad", 2.0, 2.2)}
onNumberTyped("Red", 4)
out = table.concat(printed, "\n")
assert(out:find("Targeting: Light cover  +  Obscured", 1, true), "explain result: " .. out)
assert(out:find("Light Rubble: light cover", 1, true), "explain cover: " .. out)
assert(out:find("Heavy Wall: obscures the target", 1, true), "explain obscured: " .. out)
assert(out:find("Teleport pad: no cover (exposed terrain)", 1, true), "explain exposed: " .. out)
check("closed door", 8, {terrain("Closed Door 3", 6.6, 6.8)}, "heavy", false)
ObjMiniTarget = model(2, 8)
boxes = {terrain("Open Hatchway", 6.6, 6.8, {outline = span(-1.35, 1.35)})}
refrescaVectores()
assert(coverState == "heavy", "beside the opening: wall gives cover")
-- Same wall turned 90 degrees, shot along x.
local conePos = self.getPosition
self.getPosition = function() return {x = -3.4, y = 1.5, z = 0} end
objModel = model(-4, 0)
boxes = {terrain("Breached Wall 1", -3, 3, {minX = 2.9, maxX = 3.1, rotY = 90, outline = span(-1.35, 1.35)})}
ObjMiniTarget = model(4, 0)
refrescaVectores()
assert(coverState == nil and not obscuredState, "rotated: through the breach")
ObjMiniTarget = model(4, 2.5)
refrescaVectores()
assert(coverState == "heavy", "rotated: beside the breach")
self.getPosition = conePos
ObjMiniTarget = model(0, 8)
local platform = solid("Heavy Walkway", -1, 1, 7.0, 9.0, 0, 2)
ObjMiniTarget = model(0, 8, 2)
boxes = {platform}
refrescaVectores()
assert(coverState == "heavy" and not obscuredState, "shooting up: target's platform intervenes")
-- Shooting down from a platform: the shooter's own terrain never counts.
local perch = solid("Heavy Walkway", -1, 1, -1.5, 0.3, 0, 2)
boxes = {perch}
objModel, ObjMiniTarget = model(0, -0.6, 2), model(0, 8)
refrescaVectores()
assert(coverState == nil and not obscuredState, "shooting down: own platform ignored")
-- Both up on separate platforms at the same height: neither counts.
boxes = {perch, platform}
ObjMiniTarget = model(0, 8, 2)
refrescaVectores()
assert(coverState == nil and not obscuredState, "same level: target's platform ignored")
objModel = model(0, -0.6)
assert(hud["ktmove_txt_Red"] == "No cover", "clear readout: " .. hud["ktmove_txt_Red"])
check("both shown", 8, {terrain("Heavy Block", 3.0, 6.8)}, "heavy", true)
assert(hud["ktmove_txt_Red"] == "Heavy cover  +  Obscured", "readout lists both")
onDestroy()
assert(hud["ktmove_txt_Red.active"] == "false", "hud hidden when the cone goes")
function broadcastToColor() end
local destroyed = false
self.destruct = function() destroyed = true end
onNumberTyped("Red", 1)
assert(estado_cono == 1, "1 selects a target")
local locked = lockEnabled
onNumberTyped("Red", 2)
assert(lockEnabled == not locked, "2 toggles the base lock")
onNumberTyped("Red", 3)
assert(destroyed, "3 finishes")
assert(tryRandomize == nil, "R is left free")
print("cover and obscured passed")
'''
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "cover and obscured passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua geometry integration")
def test_targeting_mounted_target_only_counts_wholly_intervening_heavy_terrain_2_inches_tall():
    """The cone is generic: it asks a target that carries its own cover rule (the
    Exodite MOUNTED block on the model) which crossed pieces it ignores."""
    cone = (CONFIG / "defaults" / "tts-script" / "ktui-target-cone.lua").read_text(encoding="utf-8")
    rules = (CONFIG / "defaults" / "tts-script" / "exodite-mounted-rules.lua").read_text(encoding="utf-8")
    script = ("Color = function() return {} end\nmath.atan2 = math.atan2 or math.atan\n" + HUD_LUA + cone
              + f"\nRULES_LUA = {lua_literal(rules)}\n" + r'''
local RIDER = {"EXODITE DRAGON MASTER", "AELDARI", "MOUNTED", "CLANBLADE"}
local DRAKOLITHE = {"EXODITE DRAGON MASTER", "AELDARI", "DRAKOLITHE"}
-- The model's own script environment with the MOUNTED block (cards install it on MOUNTED operatives).
local function withRules(obj, cats)
    local env = setmetatable({state = {info = {categories = cats}}}, {__index = _G})
    assert(load(RULES_LUA, "rules", "t", env))()
    obj.getVar = function(k) return env[k] end
    obj.call = function(name, p) return env[name](p) end
    return obj
end
local function model(x, z, cats, guid)
    local obj = {
        getGUID = function() return guid or "model" end,
        getPosition = function() return {x = x, y = 1, z = z} end,
        getRotation = function() return {x = 0, y = 0, z = 0} end,
        getTable = function() return {base = {x = 32, z = 32}, info = cats and {categories = cats} or nil} end,
        getBounds = function() return {offset = {y = 0}, center = {y = 1.25}, size = {y = 0.5}} end,
    }
    -- Only MOUNTED cards install the block.
    if cats == RIDER then withRules(obj, cats) end
    return obj
end
-- Box terrain on the table (floor y = 1): name, x / z extent, top.
local function box(name, x1, x2, z1, z2, top)
    return {type = "Generic", minX = x1, maxX = x2, minZ = z1, maxZ = z2, minY = 1, maxY = top,
        getName = function() return name end, getDescription = function() return "" end,
        getGUID = function() return name end,
        hasTag = function() return false end, getTags = function() return {} end,
        getRotation = function() return {x = 0, y = 0, z = 0} end,
        getBounds = function() return {center = {x = (x1 + x2) / 2, y = (1 + top) / 2, z = (z1 + z2) / 2},
            size = {x = x2 - x1, y = top - 1, z = z2 - z1}} end,
        getBoundsNormalized = function() return {size = {x = x2 - x1, y = top - 1, z = z2 - z1}} end}
end
local boxes = {}
Physics = {cast = function(p)
    local o, d = p.origin, p.direction
    local m = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
    local u = {x = d.x / m, y = d.y / m, z = d.z / m}
    local hits = {}
    for _, b in ipairs(boxes) do
        local lo, hi, ok = -math.huge, math.huge, true
        for _, ax in ipairs({{"x", b.minX, b.maxX}, {"y", b.minY, b.maxY}, {"z", b.minZ, b.maxZ}}) do
            local k, mn, mx = ax[1], ax[2], ax[3]
            if math.abs(u[k]) < 1e-12 then
                if o[k] < mn or o[k] > mx then ok = false end
            else
                local t1, t2 = (mn - o[k]) / u[k], (mx - o[k]) / u[k]
                lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
            end
        end
        if ok and lo <= hi and lo > 0 and lo <= p.max_distance then
            hits[#hits + 1] = {hit_object = b, point = {x = o.x + u.x * lo, y = o.y + u.y * lo, z = o.z + u.z * lo}}
        end
    end
    return hits
end}
local hud, said = {}, {}
Color = setmetatable({fromString = function() return {lerp = function(c) return c end, toHex = function() return "FFFFFF" end} end,
    White = {}}, {__call = function() return {} end})
Global = {UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end,
    setXml = function() end, setAttribute = function(id, k, v) hud[id .. "." .. k] = v end,
    setValue = function(id, v) hud[id] = v end}}
ktHudTestShim(Global.UI)
Player = {Red = {}}
Wait = {frames = function(fn) fn() end, time = function() end}
printToColor = function(text) said[#said + 1] = text end
activeColor = "Red"
local conePosition = {x = 0, y = 1.5, z = 0.03}
self = {
    getPosition = function() return conePosition end, setPosition = function(p) conePosition = p end,
    setVelocity = function() end, setAngularVelocity = function() end, setRotation = function() end,
    setVectorLines = function() end, editButton = function() end,
}
objModel = model(0, -0.6, RIDER, "shooter")
getObjectFromGUID = function() return objModel end
getAllObjects = function() return boxes end
local function shoot(name, targetZ, cats, pieces, cover, obscured)
    boxes, said = pieces, {}
    estado_cono = 1
    onObjectPickUp("Red", model(0, targetZ, cats))
    assert(coverState == cover, name .. ": cover " .. tostring(coverState))
    assert(obscuredState == obscured, name .. ": obscured " .. tostring(obscuredState))
    explainTerrain("Red")
    return table.concat(said, "\n"), hud["ktmove_txt_Red"] or ""
end
local NOTE = 'MOUNTED: only wholly intervening Heavy 2"+ terrain'
-- Rider behind a Light barricade within its 1": no cover, explained.
local report, shown = shoot("rider, barricade", 8, RIDER, {box("Light barricade", -3, 3, 6.6, 6.8, 2)}, nil, false)
assert(report:find("Light barricade: ignored (Light)", 1, true), report)
assert(shown:find(NOTE, 1, true), "HUD note: " .. shown)
-- Heavy rubble 1.5" tall crossed by every line: under 2".
report = shoot("rider, low rubble", 8, RIDER, {box("Heavy rubble", -3, 3, 6.6, 6.8, 2.5)}, nil, false)
assert(report:find('Heavy rubble: ignored (under 2" tall: 1.5")', 1, true), report)
-- A 3" Heavy wall only some of the lines cross: not wholly intervening.
report = shoot("rider, partly behind", 8, RIDER, {box("Heavy wall", 0.1, 3, 6.6, 6.8, 4)}, nil, false)
assert(report:find("Heavy wall: ignored (not wholly intervening)", 1, true), report)
-- Fully behind it: Heavy cover; a 3" ruin mid-way: Obscured.
shoot("rider, fully behind", 8, RIDER, {box("Heavy wall", -3, 3, 6.6, 6.8, 4)}, "heavy", false)
shoot("rider, ruin mid-way", 8, RIDER, {box("Heavy ruin", -3, 3, 3.5, 4.5, 4)}, nil, true)
-- Within 2": all cover ignored, as normal.
shoot("rider, within 2", 2.5, RIDER, {box("Heavy wall", -3, 3, 1.0, 1.2, 4)}, nil, false)
assert(tooCloseState, "within 2 inches")
-- Drakolithe (no MOUNTED) in the same spots: the normal rules.
report, shown = shoot("drakolithe, barricade", 8, DRAKOLITHE, {box("Light barricade", -3, 3, 6.6, 6.8, 2)}, "light", false)
assert(not shown:find(NOTE, 1, true) and not report:find("ignored", 1, true), shown .. report)
shoot("drakolithe, partly behind", 8, DRAKOLITHE, {box("Heavy wall", 0.1, 3, 6.6, 6.8, 4)}, "heavy", false)
shoot("drakolithe, low rubble", 8, DRAKOLITHE, {box("Heavy rubble", -3, 3, 6.6, 6.8, 2.5)}, "heavy", false)
-- A MOUNTED shooter at a normal target: normal cover.
shoot("mounted shooter", 8, nil, {box("Light barricade", -3, 3, 6.6, 6.8, 2)}, "light", false)
-- The block on a model without both keywords changes nothing.
boxes = {box("Light barricade", -3, 3, 6.6, 6.8, 2)}
estado_cono = 1
onObjectPickUp("Red", withRules(model(0, 8, DRAKOLITHE), DRAKOLITHE))
assert(coverState == "light" and not coverRuleNote, "keywords checked on the model")
print("mounted cover passed")
''')
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
    )
    assert result.stdout.strip() == "mounted cover passed", result.stderr
    assert not result.stderr


def test_model_scripts_bundle_is_tagged_and_published(tmp_path, monkeypatch):
    from pipeline.utils.ktui_model_script import compose_model_scripts_bundle
    bundle = compose_model_scripts_bundle(CONFIG)
    model = bundle["model"]
    assert model.startswith(f'KT_MODELSCRIPT_VERSION = "{bundle["version"]}"')
    order = [model.index(f"-- {edge} {tag} --")
             for tag in ("KTUI_EXTENDER_BASE", "KT_TARGETING_LINES", "KT_MODEL_FACING")
             for edge in ("START", "END")]
    assert order == sorted(order)
    assert bundle["move"].startswith("-- START KT_MOVE_TOOL --") and bundle["move"].endswith("-- END KT_MOVE_TOOL --")
    assert bundle["sprint"].startswith("-- START KT_SPRINT_TOOL --")
    target = tts_impl.write_ktui_model_scripts(CONFIG, tmp_path)
    assert json.loads(target.read_text(encoding="utf-8")) == bundle


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_extender_board_stamps_our_script_with_movement_and_owner():
    from tools.build_ktui_extender import build_board
    board = build_board("main")
    logic = board["LuaScript"][board["LuaScript"].index("KT_EXTENDER_XML = "):]
    assert "_generic-tts-objects/scripts/ktui-extender/manifest.json" in board["LuaScript"] and "xSpaghettyx" not in logic
    assert "onClick=\"ExtendUI\"" in board["XmlUI"]
    script = r"""
local requests, broadcasts, waits = {}, {}, {}
local manifestOk, scriptsV = true, "s1"
local now = 1000
os.time = function() return now end
WebRequest = {get = function(url, cb)
    requests[#requests + 1] = url
    if url:find("manifest.json?t=", 1, true) then
        if not manifestOk then return cb({is_error = true, error = "offline"}) end
        return cb({text = "manifest", response_code = 200})
    end
    if url:find("/model.lua?v=", 1, true) then
        local v = url:match("v=(.*)$")
        if v == "s3" then return cb({text = 'KT_MODELSCRIPT_VERSION = "s3"\nMODELs3'}) end
        return cb({text = "MODEL" .. v})
    end
    if url:find("/move.lua?v=", 1, true) then return cb({text = "MOVE"}) end
    if url:find("/sprint.lua?v=", 1, true) then return cb({text = "SPRINT"}) end
    error("unexpected " .. url)
end}
JSON = {decode = function(text)
    if type(text) ~= "string" then return text end
    if text == "manifest" then
        return {schema = 1, extra = true, board = {file = "board.lua", version = KT_EXTENDER_BOARD_VERSION},
            model = {file = "model.lua", version = scriptsV}, move = {file = "move.lua", version = "m1"},
            sprint = {file = "sprint.lua", version = "p1"}}
    end
    return text
end}
local conditions = {}
local activeVars = {}
Global = {getVar = function(k) return activeVars[k] end}
local waitDelays = {}
Wait = {frames = function(fn) fn() end, time = function(fn, delay) table.insert(waits, fn); table.insert(waitDelays, delay) end,
    condition = function(run, check) conditions[#conditions + 1] = {run, check} end}
local function loaded(m)
    m.loading_custom = false
    for _, c in ipairs(conditions) do if not c.done and c[2]() then c.done = true; c[1]() end end
end
function broadcastToAll(m) broadcasts[#broadcasts + 1] = m end
local function figurine(guid, state, kind)
    local m = {tag = kind or "Figurine", tags = {}, guid = guid, script_state = state}
    m.setLuaScript = function(s) m.script = s end
    m.getLuaScript = function() return m.script or "" end
    m.reload = function() m.reloaded = (m.reloaded or 0) + 1; m.loading_custom = true; return m end
    m.getLock = function() return m.locked == true end
    m.setLock = function(l) m.locked = l end
    m.addTag = function(t) m.tags[t] = true end
    m.hasTag = function(t) return m.tags[t] == true end
    m.getGUID = function() return guid end
    m.call = function(fn, arg) if fn == "setOwningPlayer" then m.owner = arg end end
    m.getPosition = function() return {x = 1, y = 2, z = 3} end
    m.setPosition = function(p) m.placed = p; m.placedAfterReloads = m.reloaded or 0 end
    m.getBounds = function() return {center = {y = 1.5}, size = {y = 1}} end
    m.getVar = function(k) return m.vars and m.vars[k] end
    return m
end
local rider = figurine("r", {info = {categories = {"Exodite", "Mounted"}}})
local trooper = figurine("t", {info = {categories = {"Trooper"}}})
local tile = figurine("x", nil, "Tile")
onBoard = {rider, trooper, tile}
self = {getPosition = function() return {0, 1, 0} end,
    getBounds = function() return {center = {y = 1}, size = {y = 0.4}} end}
Physics = {cast = function()
    local hits = {}
    for _, m in ipairs(onBoard) do hits[#hits + 1] = {hit_object = m} end
    return hits
end}
local said
local player = {steam_id = "123", broadcast = function(m) said = m end}
ExtendUI(player)
assert(requests[2]:find("/_generic-tts-objects/scripts/ktui-extender/model.lua?v=s1", 1, true), requests[2])
assert(#requests == 4, "manifest + the three plain-Lua parts")
assert(rider.script == "MODELs1\n\nSPRINT" and trooper.script == "MODELs1\n\nMOVE", "movement by keyword")
assert(rider.tags.KTUIMini and rider.tags.KTUIMiniDatacard and rider.reloaded == 1, "tags + reload")
assert(rider.measure_movement == true and trooper.measure_movement == true, "Measure Movement on")
assert(rider.owner == "123" and trooper.owner == "123", "owner set")
assert(rider.locked and rider.placed == nil, "locked while its mesh reloads")
loaded(rider); loaded(trooper)
assert(rider.placed and math.abs(rider.placed[2] - 2.7) < 1e-9 and rider.placed[1] == 1,
    "bottom lifted 0.5 above the board's top: " .. tostring(rider.placed and rider.placed[2]))
assert(rider.placedAfterReloads == 1 and rider.locked == false, "set above the board and unlocked once loaded")
assert(tile.script == nil, "only figurines")
assert(said == "Extended KT UI on 2 model(s)", said)
local npo = figurine("n", {})
npo.tags = {KTUIMini = true, Operative = true}
local objects = {n = npo}
function getObjectFromGUID(g) return objects[g] end
local bag = {hasTag = function(t) return t == "_NPO bag" end}
onObjectLeaveContainer(bag, npo)
assert(npo.script == nil and #waits == 1 and waitDelays[1] == 0.3, "NPO waits until it is out of the bag")
waits[1]()
assert(npo.script == "MODELs1\n\nMOVE" and npo.owner == nil and npo.tags.NPO, "NPO extended without owner, tagged NPO")
onObjectLeaveContainer({hasTag = function() return false end}, npo)
assert(#waits == 1, "other bags ignored")
assert(#requests == 4, "within the session cache: no new requests")
scriptsV = "s2"
ExtendUI(player)
assert(#requests == 4 and rider.script == "MODELs1\n\nSPRINT", "manifest not re-read within 5 minutes")
assert(rider.reloaded == 1 and trooper.reloaded == 1, "same script: no reload")
assert(said == "Extended KT UI on 0 model(s), 2 already up to date", said)
now = now + 301
ExtendUI(player)
assert(#requests == 6, "only the changed part is downloaded again")
assert(rider.script == "MODELs2\n\nSPRINT", "new scripts version downloaded without reloading the board")
assert(rider.reloaded == 2 and said == "Extended KT UI on 2 model(s)", said)
manifestOk = false
now = now + 301
ExtendUI(player)
assert(rider.script == "MODELs2\n\nSPRINT" and #broadcasts == 0, "offline: keeps the scripts it has")
-- A model on the current version whose card added a counter to its script
-- (Goremongers' Goretank) is up to date: re-stamping would remove the counter.
manifestOk, scriptsV = true, "s3"
now = now + 301
local goretank = figurine("g", {info = {categories = {"Goremongers"}}})
goretank.script = 'KT_MODELSCRIPT_VERSION = "s3"\nMODELs3\n\nMOVE\n-- goretank counter'
goretank.vars = {KT_MODELSCRIPT_VERSION = "s3"}
onBoard = {goretank}
ExtendUI(player)
assert(goretank.reloaded == nil and goretank.script:find("goretank counter", 1, true), "counter kept")
assert(said == "Extended KT UI on 0 model(s), 1 already up to date", said)
goretank.vars.KT_MODELSCRIPT_VERSION = "old"
ExtendUI(player)
assert(goretank.reloaded == 1, "an older version is still re-stamped")
activeVars.KT_SPRINT_ACTIVE_Red = "g"
goretank.vars.KT_MODELSCRIPT_VERSION = "old"
ExtendUI(player)
assert(goretank.reloaded == 1 and said:find("1 skipped", 1, true), "a model mid-sprint is left alone: " .. said)
print("extender board passed")
"""
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=board["LuaScript"] + "\n" + script, cwd=ROOT, capture_output=True, text=True,
        encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "extender board passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_restamping_keeps_only_other_tagged_blocks():
    from pipeline.utils.ktui_model_script import compose_extender_static
    from tools.build_ktui_extender import build_board
    static = compose_extender_static(CONFIG)
    new = static["model.lua"] + "\n\n" + static["move.lua"]
    counter = tts_impl._counter_block(
        name="Gore Tank", slug="gore_tank", single=True, min_val=0, max_val=1, default_val=0, offset_x=0,
        states=[{"value": 0, "token": "a%20b.png", "label": "No"}, {"value": 1, "token": "b.png", "label": "Yes"}],
        asset_base="https://x")
    callout = "-- START KT_ATTACK_CALLOUT --\nfunction callout() end\n-- END KT_ATTACK_CALLOUT --"
    # An older model: older own blocks, a counter written INTO the script by an
    # older build, untagged code, plus our other features' tagged blocks.
    old = ("-- START KT_MODELSCRIPT_V1 --\nold base <Panel><Image id=\"ktcnid-status-operative-counter\" /></Panel>\n"
           "-- END KT_MODELSCRIPT_V1 --\n\n-- START KT_SPRINT_TOOL_V1\nold sprint\n-- END KT_SPRINT_TOOL_V1\n"
           "--OC1_HELP:START\nfunction oldHelper() end\n--OC1_HELP:END\nloose code\n\n"
           + counter + "\n\n" + callout + "\n")
    def lua_long(text):
        eq = "="
        while f"]{eq}]" in text:
            eq += "="
        return f"[{eq}[{text}]{eq}]"
    check = r'''
for _, keep in ipairs({keepOtherBlocks, LOADER.keepOtherBlocks}) do
    local out = keep(OLD_SCRIPT, NEW_SCRIPT)
    assert(out:sub(1, #NEW_SCRIPT) == NEW_SCRIPT, "the new script, unchanged")
    local rest = out:sub(#NEW_SCRIPT + 1)
    assert(rest:find("-- START KT_COUNTER_GORE_TANK --", 1, true) and rest:find("-- END KT_COUNTER_GORE_TANK --", 1, true))
    assert(rest:find("function callout()", 1, true), "other blocks kept")
    for _, gone in ipairs({"old base", "old sprint", "oldHelper", "loose code"}) do
        assert(not out:find(gone, 1, true), gone .. " dropped")
    end
    assert(keep(NEW_SCRIPT, NEW_SCRIPT) == NEW_SCRIPT, "nothing extra: unchanged")
    assert(load((out:gsub("!=", "~="))), "still valid Lua")
end
print("keep blocks passed")
'''
    loader = read_lua(CONFIG / "defaults" / "tts-script" / "datacard-load-stats.lua")
    script = (f"OLD_SCRIPT = {lua_long(old)}\nNEW_SCRIPT = {lua_long(new)}\n"
              + build_board("main")["LuaScript"] + "\n"
              + f"LOADER = setmetatable({{}}, {{__index = _G}})\nassert(load({lua_long(loader)}, 'loader', 't', LOADER))()\n"
              + check)
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "keep blocks passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua counter integration")
def test_counter_block_adds_its_panel_and_images_through_the_ui_hook():
    from pipeline.utils.ktui_model_script import compose_extender_static
    static = compose_extender_static(CONFIG)
    block = tts_impl._counter_block(
        name="Gore Tank", slug="gore_tank", single=True, min_val=0, max_val=1, default_val=0, offset_x=0,
        states=[{"value": 0, "token": "no.png", "label": "No"}, {"value": 1, "token": "yes.png", "label": "Yes"}],
        asset_base="https://x")
    script = r'''
KT_UI_PARTS = {}
function ktUiXml(xml)
    for _, part in ipairs(KT_UI_PARTS) do if part.xml then xml = part.xml(xml) end end
    return xml
end
function ktUiAssets(bundle)
    for _, part in ipairs(KT_UI_PARTS) do for _, a in ipairs(part.assets or {}) do table.insert(bundle, a) end end
    return bundle
end
''' + block + r'''
state = {operative_counter = {current = 1, min = 0, max = 1}}
local xml = ktUiXml('<Panel>\n    <HorizontalLayout spacing="3" width="0" height="30" offsetXY="0 -80">\n    </HorizontalLayout></Panel>')
local panel = xml:find('id="ktcnid-status-operative-counter" image="oc_asset_1"', 1, true)
assert(panel and panel < xml:find("<HorizontalLayout", 1, true), xml)
local bundle = ktUiAssets({})
assert(#bundle == 2 and bundle[1].name == "oc_asset_0" and bundle[2].url == "https://x/yes.png")
print("ui hook passed")
'''
    assert "function ktUiXml" in static["model.lua"] and "self.UI.setXml(ktUiXml(" in static["model.lua"]
    assert "self.UI.setCustomAssets(ktUiAssets(" in static["model.lua"]
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "ui hook passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_extender_board_announces_a_newer_board(tmp_path, monkeypatch):
    from tools.build_ktui_extender import build_board
    static = tts_impl.write_ktui_extender_static(CONFIG, tmp_path)
    manifest = json.loads((static / "manifest.json").read_text(encoding="utf-8"))
    assert manifest["schema"] == 1
    assert manifest["scripts"] == {"file": "model-scripts.json", "version": manifest["scripts"]["version"]}
    bundle = json.loads((static / "model-scripts.json").read_text(encoding="utf-8"))
    assert "-- START KT_MOVE_TOOL --" in bundle["move"], "boards from before the split keep the own tools"
    published = (shared_tools.compose_shared_model_parts(CONFIG) if shared_tools.SHARED_TOOLS_PUBLISHED
                 else bundle)
    for key in ("model", "move", "sprint"):
        assert manifest[key]["file"] == f"{key}.lua"
        assert (static / f"{key}.lua").read_text(encoding="utf-8") == published[key], "the published parts"
    published = (static / "board.lua").read_text(encoding="utf-8")
    board = build_board("main")
    assert f'KT_EXTENDER_BOARD_VERSION = "{manifest["board"]["version"]}"' in board["LuaScript"]
    assert board["LuaScript"].endswith(published), "a fresh board runs the published logic"
    script = r"""
local boardV, boardText, set, reloads, xml = KT_EXTENDER_BOARD_VERSION, "logic KT_EXTENDER_BOARD_LOGIC", nil, 0, nil
local requests, prefetches = 0, 0
WebRequest = {get = function(url, cb)
    requests = requests + 1
    if url:find("manifest.json?t=", 1, true) then return cb({text = "manifest"}) end
    if url:find("/board.lua?v=" .. boardV, 1, true) then return cb(boardText) end
    if url:find("/p.lua?v=1", 1, true) then prefetches = prefetches + 1; return cb({is_error = true}) end
    error("unexpected " .. url)
end}
JSON = {decode = function()
    local part = {file = "p.lua", version = "1"}
    return {schema = 2, board = {file = "board.lua", version = boardV}, model = part, move = part, sprint = part}
end}
local delays = {}
Wait = {time = function(fn, s) delays[#delays + 1] = s; fn() end}
local menu, said, tags = {}, {}, {}
function printToColor(text, color) said[#said + 1] = color .. ": " .. text end
function printToAll(text) said[#said + 1] = "all: " .. text end
self = {UI = {getXml = function() return xml or "old" end, setXml = function(x) xml = x end},
    setLuaScript = function(s) set = s end, reload = function() reloads = reloads + 1 end,
    addTag = function(tag) tags[tag] = true end,
    addContextMenuItem = function(label, fn) menu[label] = fn end}
onLoad()
assert(tags.KTScriptWriter and type(ktWriteModelScript) == "function", "the board writes model scripts for cards")
assert(delays[1] and delays[1] >= 3, "waits after the table loads")
assert(xml == KT_EXTENDER_XML and xml:find("ExtendUI", 1, true), "buttons come with the logic")
assert(requests == 4 and prefetches == 3 and set == nil and reloads == 0, "same version: no update, scripts prefetched")
assert(#said == 0, "the automatic check says nothing")
menu["Check for update"]("Red")
assert(said[1] == "Red: [KT UI extender] Already up to date (version " .. boardV .. ").", said[1])
boardV = "new1"
boardText = {text = "logic KT_EXTENDER_BOARD_LOGIC", response_code = 200}
onLoad()
-- TTS 2.0 stops an object replacing its own logic: a newer board is announced only.
assert(set == nil and reloads == 0, "never replaces its own logic")
assert(said[#said]:find("all: [KT UI extender] A newer board (new1) is published", 1, true), said[#said])
print("extender update passed")
"""
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=board["LuaScript"] + "\n" + script, cwd=ROOT, capture_output=True, text=True,
        encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == "extender update passed", result.stderr
    assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_command_node_announces_a_newer_node(tmp_path, monkeypatch):
    from pipeline.utils.tts_saved_objects import build_command_node_save, compose_command_node_static
    tts_impl.write_ktui_extender_static(CONFIG, tmp_path)
    static = tmp_path / "_generic-tts-objects" / "scripts" / "command-node"
    manifest = json.loads((static / "manifest.json").read_text(encoding="utf-8"))
    assert manifest == {"schema": 1, "node": {"file": "node.lua", "version": manifest["node"]["version"]}}
    assert (static / "node.lua").read_text(encoding="utf-8") == compose_command_node_static(CONFIG)["node.lua"]
    node = build_command_node_save(CONFIG, "main")["ObjectStates"][0]["LuaScript"]
    assert f'KT_NODE_VERSION = "{manifest["node"]["version"]}"' in node
    harness = r'''
local nodeV, nodeText, set, reloads, requests, saved = KT_NODE_VERSION, nil, nil, 0, {}, nil
WebRequest = {get = function(url, cb)
    requests[#requests + 1] = url
    if url:find("manifest.json?t=", 1, true) then return cb({text = "manifest"}) end
    if url:find("/node.lua?v=" .. nodeV, 1, true) then return cb(nodeText) end
    if url:find("team-urls.json", 1, true) then return end -- setup stays in progress
    error("unexpected " .. url)
end}
local function teamListRequested() return requests[#requests]:find("team-urls.json", 1, true) ~= nil end
JSON = {decode = function(text)
    if text == "resume" then return saved end
    return {schema = 1, node = {file = "node.lua", version = nodeV}}
end, encode = function(value) saved = value; return "resume" end}
Wait = {frames = function(fn) fn() end}
local told = {}
function broadcastToColor(text) told[#told + 1] = text end
local items = {}
self = {setName = function() end, getScale = function() return {x = 1, y = 1, z = 1} end,
    addContextMenuItem = function(label, fn) items[label] = fn end,
    getBoundsNormalized = function() return {size = {x = 1, y = 0.2, z = 1}} end, setVectorLines = function() end,
    createButton = function() end, editButton = function() end, getGUID = function() return "node" end,
    UI = {setXml = function() end}, addTag = function() end,
    setLuaScript = function(s) set = s end, reload = function() reloads = reloads + 1; stateAtReload = self.script_state end}
function getObjectsWithTag() return {} end
'''
    same_version = node + harness + r'''
onLoad()
assert(#requests == 0, "nothing is downloaded on load")
commandNodeStart(nil, "White")
assert(requests[1]:find("manifest.json?t=", 1, true) and teamListRequested(), "Start checks, then opens the list")
assert(set == nil and reloads == 0, "same version: no update")
assert(onSave() == "", "no resume state without an update")
print("node update passed")
'''
    newer = node + harness + r'''
nodeV = "new1"
onLoad()
commandNodeStart(nil, "White")
-- TTS 2.0 stops an object replacing its own logic: a newer node is announced only.
assert(set == nil and reloads == 0 and teamListRequested(), "keeps its logic and carries on")
assert(told[#told]:find("A newer node (new1) is published", 1, true), told[#told])
print("node update passed")
'''
    resumed = node + harness + r'''
saved = {resume = "White", at = os.time() - 600}
onLoad("resume")
assert(#requests == 0, "an old resume state does not start a setup")
saved = {resume = "White", at = os.time()}
onLoad("resume")
assert(#requests == 1 and teamListRequested(), "after a self-update the list opens without a second check")
print("node update passed")
'''
    refresh = node + harness + r'''
onLoad()
items["Check for update"]("White")
assert(told[#told]:find("Already up to date", 1, true) and #requests == 1 and not teamListRequested(), told[#told])
nodeV = "new1"
items["Check for update"]("White")
assert(reloads == 0 and set == nil and told[#told]:find("A newer node (new1)", 1, true), told[#told])
assert(not teamListRequested(), "Check for update doesn't open the menu")
print("node update passed")
'''
    for lua in (same_version, newer, resumed, refresh):
        result = subprocess.run(
            [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
            input=lua, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
        )
        assert result.stdout.strip() == "node update passed", result.stderr
        assert not result.stderr


@pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")
def test_spawner_announces_a_newer_spawner_when_first_clicked(tmp_path):
    from pipeline.utils.tts_saved_objects import build_spawner_save, compose_spawner_static
    tts_impl.write_ktui_extender_static(CONFIG, tmp_path)
    static = tmp_path / "_generic-tts-objects" / "scripts" / "team-spawner"
    manifest = json.loads((static / "manifest.json").read_text(encoding="utf-8"))
    assert manifest == {"schema": 1, "spawner": {"file": "spawner.lua", "version": manifest["spawner"]["version"]}}
    assert (static / "spawner.lua").read_text(encoding="utf-8") == compose_spawner_static(CONFIG)["spawner.lua"]
    saved = build_spawner_save(CONFIG, "main")["ObjectStates"][0]
    spawner = saved["LuaScript"]
    assert spawner.startswith('SPAWNER_REPO_BASE_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main"')
    assert f'KT_SPAWNER_VERSION = "{manifest["spawner"]["version"]}"' in spawner
    assert saved["CustomImage"]["ImageURL"].endswith("/main/output/_generic-tts-objects/team-spawner-icon.png")
    harness = r"""
local spawnerV, logicText, set, reloads, requests, saved, menus = KT_SPAWNER_VERSION, nil, nil, 0, {}, nil, 0
WebRequest = {get = function(url, cb)
    requests[#requests + 1] = url
    if url:find("manifest.json?t=", 1, true) then return cb({text = "manifest"}) end
    if url:find("/spawner.lua?v=" .. spawnerV, 1, true) then return cb(logicText) end
    if url:find("/refs/heads/main/output/team-urls.json", 1, true) then
        return cb({text = "teams", response_code = 200})
    end
    error("unexpected " .. url)
end}
local function listRequested() return requests[#requests]:find("team-urls.json", 1, true) ~= nil end
JSON = {decode = function(text)
    if text == "resume" then return saved end
    if text == "teams" then return {kasrkin = {box = {url = "https://example.test/kasrkin.json"}}} end
    return {schema = 1, spawner = {file = "spawner.lua", version = spawnerV}}
end, encode = function(value) saved = value; return "resume" end}
Wait = {frames = function(fn) fn() end}
Player = {White = {broadcast = function() end}}
function broadcastToAll() end
local told, items = {}, {}
function broadcastToColor(text) told[#told + 1] = text end
self = {setName = function() end, setDescription = function() end,
    addContextMenuItem = function(label, fn) items[label] = fn end,
    getScale = function() return {x = 1, y = 1, z = 1} end,
    getBoundsNormalized = function() return {size = {x = 1, y = 0.2, z = 1}} end,
    createButton = function() end,
    UI = {setXml = function(xml) if xml ~= "" then menus = menus + 1 end end},
    setLuaScript = function(s) set = s end, reload = function() reloads = reloads + 1; stateAtReload = self.script_state end}
"""
    same_version = spawner + harness + r"""
onLoad()
assert(#requests == 0, "nothing is downloaded on load")
onSpawnClick(nil, "White")
assert(requests[1]:find("manifest.json?t=", 1, true) and listRequested() and menus == 1)
assert(set == nil and reloads == 0 and onSave() == "")
onSpawnClick(nil, "White") -- closes the menu
onSpawnClick(nil, "White")
assert(#requests == 2 and menus == 2, "checked once per load, list kept")
print("spawner update passed")
"""
    newer = spawner + harness + r"""
spawnerV = "new1"
onLoad()
onSpawnClick(nil, "White")
-- TTS 2.0 stops an object replacing its own logic: a newer spawner is announced only.
assert(set == nil and reloads == 0 and listRequested() and menus == 1, "keeps its logic and carries on")
assert(told[#told]:find("A newer spawner (new1) is published", 1, true), told[#told])
print("spawner update passed")
"""
    resumed = spawner + harness + r"""
saved = {resume = "White", at = os.time() - 600}
onLoad("resume")
assert(#requests == 0, "an old resume state does nothing")
saved = {resume = "White", at = os.time()}
onLoad("resume")
assert(#requests == 1 and listRequested() and menus == 1, "after a self-update the menu opens without a second check")
print("spawner update passed")
"""
    refresh = spawner + harness + r"""
onLoad()
items["Check for update"]("White")
assert(told[#told]:find("Already up to date", 1, true) and #requests == 1 and menus == 0, told[#told])
spawnerV = "new1"
items["Check for update"]("White")
assert(reloads == 0 and set == nil and told[#told]:find("A newer spawner (new1)", 1, true), told[#told])
assert(menus == 0, "Check for update doesn't open the menu")
print("spawner update passed")
"""
    for lua in (same_version, newer, resumed, refresh):
        result = subprocess.run(
            [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
            input=lua, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
        )
        assert result.stdout.strip() == "spawner update passed", result.stderr
        assert not result.stderr


def test_generic_saved_objects_point_at_the_branch(tmp_path):
    written = tts_impl.write_generic_saved_objects(CONFIG, tmp_path, "main")
    assert [p.relative_to(tmp_path).as_posix() for p in written] == [
        "_generic-tts-objects/KT UI Extender.json", "_generic-tts-objects/Kill Team Command Node.json",
        "_generic-tts-objects/Kill Team Spawner.json",
        "_generic-tts-objects/KT Move Node.json", "_generic-tts-objects/KT Targeting Node.json"]
    extender, node = (json.loads(p.read_text(encoding="utf-8"))["ObjectStates"][0] for p in written[:2])
    base = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main"
    assert extender["LuaScript"].startswith(
        f'KT_EXTENDER_MANIFEST_URL = "{base}/output/_generic-tts-objects/scripts/ktui-extender/manifest.json"')
    assert node["LuaScript"].startswith(f'NODE_REPO_BASE_URL = "{base}"')


def test_standalone_token_bag_preserves_contents_and_script(tmp_path):
    bag = {
        "Name": "Custom_Model_Bag", "LuaScript": "bag script", "LuaScriptState": "saved layout",
        "ContainedObjects": [{"Name": "Custom_Model_Infinite_Bag", "Nickname": "Team token"}],
    }
    target = tts_impl.write_token_bag_object("test-team", bag, tmp_path)
    assert target.relative_to(tmp_path).as_posix() == "test-team/tts_objects/test-team-token-bag.json"
    assert json.loads(target.read_text(encoding="utf-8")) == {"ObjectStates": [bag]}
    timestamp = target.stat().st_mtime_ns
    assert tts_impl.write_token_bag_object("test-team", bag, tmp_path).stat().st_mtime_ns == timestamp


def test_standalone_token_bag_mirrors_mesh_into_collider(tmp_path):
    mesh = {"MeshURL": "https://example/token.obj?v=1", "ColliderURL": ""}
    bag = {"Name": "Custom_Model_Bag", "ContainedObjects": [{"CustomMesh": mesh}]}
    target = tts_impl.write_token_bag_object("test-team", bag, tmp_path)
    written = json.loads(target.read_text(encoding="utf-8"))["ObjectStates"][0]
    assert written["ContainedObjects"][0]["CustomMesh"]["ColliderURL"] == "https://example/token.obj?v=1"
    assert mesh["ColliderURL"] == ""



def test_published_objects_point_at_the_branch_they_are_built_for(tmp_path):
    """Everything lands on acc and is tested there; main is acc with its links
    rewritten (tools/promote.py). So a build for a branch only links to that branch."""
    for branch in ("acc", "main"):
        root = tmp_path / branch
        base = f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/{branch}/output/_generic-tts-objects/"
        tts_impl.write_ktui_extender_static(CONFIG, root, branch)
        tts_impl.write_command_node_loader(CONFIG, root)
        objects = tts_impl.write_generic_saved_objects(CONFIG, root, branch)
        published = root / "_generic-tts-objects"
        assert base + "icons/" in (published / "scripts" / "move-node" / "move.lua").read_text(encoding="utf-8")
        assert [p.name for p in objects] == [f"{n}.json" for n in (
            "KT UI Extender", "Kill Team Command Node", "Kill Team Spawner", "KT Move Node", "KT Targeting Node")]
        for path in objects:
            obj = json.loads(path.read_text(encoding="utf-8"))["ObjectStates"][0]
            assert obj["Nickname"].endswith(" (acc)") == (branch == "acc"), obj["Nickname"]
            header = [line for line in obj["LuaScript"].split("\n")[:5] if "MANIFEST_URL" in line]
            assert len(header) == 1 and base + "scripts/" in header[0], (path.name, header)


def test_command_node_workflow_lua():
    """tests/command-node-test.lua: the node's whole setup flow (teams, loadouts,
    counters, faction rules asked before set-up) with stubbed TTS objects."""
    script = (ROOT / "tests" / "command-node-test.lua").read_text(encoding="utf-8")
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
    )
    assert result.stdout.strip().endswith("command node workflow passed"), result.stderr


@pytest.mark.parametrize("team", ["angels-of-death", "chaos-cult", "legionaries"])
def test_faction_rule_choices_carry_their_rule_text(team):
    """Every choice the card popup offers has its rule text (Marks of Chaos: the
    god's rule via `rule` in team-config)."""
    box = next(p for p in (ROOT / "output" / team / "tts_objects").glob("*.json") if "token-bag" not in p.name)
    text = box.read_text(encoding="utf-8")
    block = text.split("FACTION_RULE_OPTIONS = {", 1)[1].split("}\\n}", 1)[0]
    assert 'text = \\"\\"' not in block, f"{team}: a faction rule option without text"

