"""KT Move / KT Targeting nodes, their self-updater, the KT_TOOLS model parts and
the extender board's embedded shared-tools fallback (Lua run with fengari)."""
import json
import shutil
import subprocess

import pytest

from pipeline.steps import tts_impl
from pipeline.utils import ktui_model_script, shared_tools, tts_saved_objects
from pipeline.utils.ktui_model_script import compose_extender_static, compose_ktui_model_script
from tools.build_command_node import ROOT

CONFIG = ROOT / "config"
MAIN = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main"
pytestmark = pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")


def lua_long(text):
    equals = "="
    while f"]{equals}]" in text:
        equals += "="
    return f"[{equals}[{text}]{equals}]"


#  Cards / the Command Node's helper write model scripts through a placed writer
#  (the board / Command Node: model-script-writer.lua); this one writes directly.
FAKE_WRITER = """
function getObjectsWithTag(tag)
    if tag == "KTScriptWriter" then
        return {{call = function(_, p) p.model.setLuaScript(p.script) return true end}}
    end
    return {}
end
"""


def run_lua(script, expected):
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=FAKE_WRITER + script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == expected, result.stderr
    assert not result.stderr


def node_script(role):
    return tts_saved_objects.build_shared_node_save(CONFIG, "main", role)["ObjectStates"][0]["LuaScript"]


def test_nodes_and_their_published_scripts(tmp_path):
    tts_impl.write_ktui_extender_static(CONFIG, tmp_path, "main")
    for role, tag in (("move", "KTMoveNode"), ("targeting", "KTTargetingNode")):
        folder = tmp_path / shared_tools.node_static_dir(role)
        manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
        assert manifest == {"schema": 1, role: {"file": f"{role}.lua", "version": manifest[role]["version"]}}
        logic = (folder / f"{role}.lua").read_text(encoding="utf-8")
        assert logic.startswith(f"-- KT_SHARED_ROLE {role} --\n") and "-- KT_SHARED_UPDATER --" in logic
        obj = tts_saved_objects.build_shared_node_save(CONFIG, "main", role)["ObjectStates"][0]
        assert obj["LuaScript"] == shared_tools.node_header(
            f"{MAIN}/output/_generic-tts-objects/scripts/{role}-node/manifest.json", role,
            manifest[role]["version"]) + logic
        assert obj["Tags"] == [tag] and obj["Locked"] is False
        assert obj["CustomImage"]["ImageURL"].startswith(f"{MAIN}/output/_generic-tts-objects/{role}-node-icon.png?v=")
        assert obj["CustomImage"]["CustomTile"]["Type"] == 0 and obj["Transform"]["scaleX"] == 0.7
        assert (ROOT / "output" / "_generic-tts-objects" / f"{role}-node-icon.png").exists()
    connector = (CONFIG / "defaults" / "tts-script" / "kt-tools-connector.lua").read_text(encoding="utf-8")
    assert '"KTMoveNode"' in connector and '"KTTargetingNode"' in connector
    # The Move node hands out the MOUNTED icons published next to it, cache-busted by content.
    move_logic = (tmp_path / shared_tools.node_static_dir("move") / "move.lua").read_text(encoding="utf-8")
    for name in ("sprint", "turn", "leap"):
        assert (tmp_path / shared_tools.MODE_ICONS_STATIC_DIR / f"{name}.png").exists()
        assert f'{MAIN}/output/_generic-tts-objects/icons/{name}.png?v=' in move_logic


def test_main_publishes_the_shared_tools_to_the_extender_only(monkeypatch):
    from pipeline.utils.ktui_model_script import compose_command_node_loader
    assert shared_tools.SHARED_TOOLS_PUBLISHED is True
    static = compose_extender_static(CONFIG)
    parts = shared_tools.compose_shared_model_parts(CONFIG)
    assert {key: static[f"{key}.lua"] for key in ("model", "move", "sprint")} == parts
    # The release: every Command Node stamps the shared parts too.
    assert shared_tools.COMMAND_NODE_SHARED_TOOLS is True
    loader = compose_command_node_loader(CONFIG)
    for name, key in (("KT_NODE_MODEL", "model"), ("KT_NODE_MOVE", "move"), ("KT_NODE_SPRINT", "sprint")):
        assert f"{name} = [" in loader and (key == "model" or parts[key] in loader)
    monkeypatch.setattr(shared_tools, "COMMAND_NODE_SHARED_TOOLS", False)
    assert "KT_NODE_MODEL" not in compose_command_node_loader(CONFIG)
    board = tts_saved_objects.build_extender_board(CONFIG, "main")["LuaScript"]
    version = json.loads(static["manifest.json"])["board"]["version"]
    assert f'KT_EXTENDER_BOARD_VERSION = "{version}"' in board, "same logic as main: no reload once published"
    assert board.endswith(static["board.lua"]) and "KT_EXTENDER_FALLBACK = {" in board


def test_command_node_stamps_the_shared_parts():
    node = (CONFIG / "defaults" / "tts-script" / "command-node.lua").read_text(encoding="utf-8")
    adapter = node.split("local APPLY_ADAPTER = [[", 1)[1].split("\n]]\n", 1)[0]
    script = r"""
KT_NODE_MODEL, KT_NODE_MOVE, KT_NODE_SPRINT = "model", "-- START KT_TOOLS --", "tools+sprint"
MOVE_TOOL_CODE, SPRINT_TOOL_CODE, KTUI_MODELSCRIPT = "full move", "full sprint", "full model"
JSON = {decode = function() return {} end, encode = function() return "" end}
function rebuildDescription() return "" end
local stamped = {}
function diffAndApply(model, data, color, replace, modelScript) stamped[#stamped + 1] = modelScript; return {} end
local function model()
    return {script_state = "", getRotation = function() return {y = 0} end, clearButtons = function() end,
        clearInputs = function() end, UI = {setXml = function() end}}
end
""" + adapter + r"""
ktCommandNodeApply({model = model(), data = {keywords = {"Kasrkin"}}, heading = 0})
ktCommandNodeApply({model = model(), data = {keywords = {"MOUNTED"}}, heading = 0})
assert(stamped[1] == "model\n\n-- START KT_TOOLS --" and stamped[2] == "model\n\ntools+sprint", stamped[1])
KT_NODE_MODEL = nil
ktCommandNodeApply({model = model(), data = {keywords = {}}, heading = 0})
assert(stamped[3]:find("full model", 1, true) and stamped[3]:find("full move", 1, true), "old loader: own tools")
print("node parts ok")
"""
    run_lua(script, "node parts ok")


def test_shared_model_parts():
    parts = shared_tools.compose_shared_model_parts(CONFIG)
    assert "-- START KTUI_EXTENDER_BASE --" in parts["model"] and "KT_MODEL_FACING" not in parts["model"], \
        "facing comes from the Command Node / cards, the board keeps it"
    assert "agregaCono" not in parts["model"], "Attack goes through KT_ATTACK_START (the connector)"
    own = compose_ktui_model_script(CONFIG)
    assert "KT_ATTACK_START = function(color)\n    agregaCono()" in own, "own tools: Attack spawns the model's cone"
    assert "KT_TARGETING_LINES" not in parts["model"] and '"Targeting lines"' not in parts["model"]
    assert parts["move"].startswith("-- START KT_TOOLS --") and "KT_MOVE_TOOL" not in parts["move"]
    assert parts["sprint"] == parts["move"], "every model carries the same connector; the node knows MOUNTED"
    for key, text in parts.items():
        run_lua(f"assert(load({lua_long(text.replace('!=', '~='))}))\nprint('{key} ok')", f"{key} ok")


def test_cards_download_the_tools_they_stamp(tmp_path):
    slug = "kasrkin"
    data = ROOT / "output" / slug / "data" / f"{slug}-team-data.json"
    (tmp_path / slug / "data").mkdir(parents=True)
    shutil.copy(data, tmp_path / slug / "data" / data.name)
    operative = json.loads(data.read_text(encoding="utf-8"))["datacards"][0]["name"]
    bag = {"ContainedObjects": [{"CardID": 100, "Nickname": operative}]}
    assert tts_impl.embed_datacard_stats(bag, slug, tmp_path, CONFIG)
    script = bag["ContainedObjects"][0]["LuaScript"]
    assert f'KT_CARD_TOOLS_URL = "{shared_tools.CARD_TOOLS_URL}"' in script
    for embedded in ("KTUI_MODELSCRIPT = [", "MOVE_TOOL_CODE = [", "SPRINT_TOOL_CODE = ["):
        assert embedded not in script, "cards download the tools, they don't embed them"
    # The release: cards stamp the clean model base + facing + buttons and the node connector.
    tools = shared_tools.compose_card_tools(CONFIG)
    connector = shared_tools.compose_shared_model_parts(CONFIG)["move"]
    assert "-- START KT_MODEL_FACING --" in tools["model.lua"] and "-- START KT_ACTION_BUTTONS --" in tools["model.lua"]
    assert tools["move.lua"] == tools["sprint.lua"] == connector
    # Two cards: the first downloads model + move, the second reuses them through Global;
    # a model with the old own Move tool gets it swapped for the connector, once.
    loader = (CONFIG / "defaults" / "tts-script" / "datacard-load-stats.lua").read_text(encoding="utf-8")
    move = connector
    run_lua(f"""
local files = {{["model.lua"] = 'KT_MODELSCRIPT_VERSION = "abc123"\\n\\nmodel', ["move.lua"] = {lua_long(move)}}}
local requests, globals = {{}}, {{}}
WebRequest = {{get = function(url, callback)
    local file = url:match("([%w]+%.lua)%?t=")
    requests[#requests + 1] = file
    callback({{is_error = false, response_code = 200, text = files[file]}})
end}}
Global = {{getVar = function(k) return globals[k] end, setVar = function(k, v) globals[k] = v end}}
Wait = {{frames = function() end}}
Color = {{}}
function broadcastToColor() end
local loaderCode = {lua_long(loader.replace('!=', '~='))}
local function card()
    local env = setmetatable({{KT_CARD_TOOLS_URL = "https://x/card-tools/",
        self = {{getGMNotes = function() return '{{"keywords":["KASRKIN"]}}' end}}}}, {{__index = _G}})
    assert(load(loaderCode, "card", "t", env))()
    return env
end
local model = {{script = "base\\n\\n-- START KT_MOVE_TOOL --\\nold\\n-- END KT_MOVE_TOOL --\\n"}}
function model.getLuaScript() return model.script end
function model.setLuaScript(s) model.script = s end
for i = 1, 2 do
    local env = card()
    env.findModelOnCard = function() return model end
    env.withCardTools("White", env.addMoveAction)
    assert(env.KTUI_MODELSCRIPT_VERSION == "abc123", tostring(env.KTUI_MODELSCRIPT_VERSION))
end
assert(#requests == 2 and requests[1] == "model.lua" and requests[2] == "move.lua", table.concat(requests, ","))
local _, count = model.script:gsub("%-%- START KT_TOOLS", "")
assert(count == 1 and not model.script:find("KT_MOVE_TOOL", 1, true), model.script)
print("card ok")
""", "card ok")


def test_spawned_and_installed_scripts_never_write_scripts(tmp_path):
    """TTS 2.0 stops a script that spawns or installs code containing
    setLuaScript: the Spawner spawns the card boxes, the Command Node installs
    its loader on a helper, cards / the board install the model parts. Only the
    objects players place (board, Command Node, targeting node) write scripts."""
    from pipeline.utils.ktui_model_script import compose_command_node_loader
    loader = compose_command_node_loader(CONFIG)
    assert "setLuaScript" not in loader and "script_code" not in loader
    for name, text in shared_tools.compose_card_tools(CONFIG).items():
        assert "setLuaScript" not in text, name
    static = compose_extender_static(CONFIG)
    for key in ("model", "move", "sprint"):
        assert "setLuaScript" not in static[f"{key}.lua"], key
    for slug in ("kasrkin", "exodite-dragon-masters"):
        data = ROOT / "output" / slug / "data" / f"{slug}-team-data.json"
        (tmp_path / slug / "data").mkdir(parents=True)
        shutil.copy(data, tmp_path / slug / "data" / data.name)
        cards = json.loads(data.read_text(encoding="utf-8"))["datacards"]
        bag = {"ContainedObjects": [{"CardID": 100 + i, "Nickname": c["name"]} for i, c in enumerate(cards)]}
        assert tts_impl.embed_datacard_stats(bag, slug, tmp_path, CONFIG)
        for card in bag["ContainedObjects"]:
            script = card.get("LuaScript", "")
            assert "setLuaScript" not in script and "script_code" not in script, (slug, card["Nickname"])
    writer = (CONFIG / "defaults" / "tts-script" / "model-script-writer.lua").read_text(encoding="utf-8")
    for name, script in (("board", tts_saved_objects.build_extender_board(CONFIG, "main")["LuaScript"]),
                         ("command node", tts_saved_objects.compose_command_node_static(CONFIG)["node.lua"])):
        assert "function ktWriteModelScript(params)" in script, name
    run_lua(writer.replace("local ktWriterPreviousLoad = onLoad", "local ktWriterPreviousLoad = nil") + r"""
local function obj(kind, tags)
    local o = {type = kind, tag = kind, tags = tags or {}}
    function o.hasTag(t) return o.tags[t] == true end
    function o.setLuaScript(s) o.script = s end
    return o
end
self = obj("Board")
local model, card, writer = obj("Figurine"), obj("Card"), obj("Figurine", {KTScriptWriter = true})
assert(ktWriteModelScript({model = model, script = "x = 1"}) == true and model.script == "x = 1")
assert(not ktWriteModelScript({model = card, script = "x = 1"}) and card.script == nil, "only models")
assert(not ktWriteModelScript({model = writer, script = "x = 1"}), "never another writer")
assert(not ktWriteModelScript({model = model, script = "o.setLuaScript('y')"}) and model.script == "x = 1",
    "never code that writes scripts (TTS would stop the writer)")
print("writer ok")
""", "writer ok")


def test_load_stats_restamps_an_outdated_movement_block():
    loader = (CONFIG / "defaults" / "tts-script" / "datacard-load-stats.lua").read_text(encoding="utf-8")
    run_lua(f"""
JSON = {{encode = function() return "{{}}" end, decode = function() return {{}} end}}
Player, Color = {{}}, {{}}
function broadcastToColor() end
local env = setmetatable({{KTUI_MODELSCRIPT = 'KT_MODELSCRIPT_VERSION = "v1"\\nmodel',
    KTUI_MODELSCRIPT_VERSION = "v1", MOVE_TOOL_CODE = "-- START KT_TOOLS --\\nnew connector\\n-- END KT_TOOLS --",
    self = {{getGMNotes = function() return '{{"keywords":["SPECTRAL"]}}' end}}}}, {{__index = _G}})
assert(load({lua_long(loader.replace('!=', '~='))}, "card", "t", env))()
-- Our mini on the current model script, but its connector is from before a new
-- context item (e.g. Burn): Load stats re-stamps it; with the current one it doesn't.
local model = {{tags = {{KTUIMini = true, KTUIMiniDatacard = true}}, reloads = 0,
    script = 'KT_MODELSCRIPT_VERSION = "v1"\\nmodel\\n\\n-- START KT_TOOLS --\\nold connector\\n-- END KT_TOOLS --'}}
function model.hasTag(t) return model.tags[t] end
function model.addTag(t) model.tags[t] = true end
function model.getVar() return "v1" end
function model.getLuaScript() return model.script end
function model.setLuaScript(s) model.script = s end
function model.reload() model.reloads = model.reloads + 1 end
function model.call() end
function model.getName() return "" end
function model.setName() end
env.diffAndApply(model, {{stats = {{}}}}, "White")
assert(model.reloads == 1 and model.script:find("new connector", 1, true)
    and not model.script:find("old connector", 1, true), model.script)
env.diffAndApply(model, {{stats = {{}}}}, "White")
assert(model.reloads == 1, "current connector: no re-stamp")
print("restamp ok")
""", "restamp ok")

def test_clean_model_base_builds_the_operative_ui():
    from pipeline.utils.lua_minify import read_lua
    base = read_lua(CONFIG / "defaults" / "tts-script" / "kt-model-base.lua")
    for stale in ("Ixidior", "agregaCono", "agregaRuta", "triangle", "pentagon", "addRole", "!="):
        assert stale not in base, stale
    script = r'''
local xml, assets, name, said, saved = nil, nil, "{} Trooper", {}, nil
local shown = {}
local stored = {}
JSON = {encode = function(t) stored[#stored + 1] = t; return "s" .. #stored end,
        decode = function(s) return stored[tonumber(s:sub(2))] end}
stored[1] = {stats = {Wounds = 8, Move = 6}, base = {x = 32, z = 32}, owner = "1", modelid = "m",
             info = {categories = {"Kasrkin"}, weapons = {}}}
self = {script_state = "s1", max_typed_number = 0,
    clearContextMenu = function() end, addContextMenuItem = function() end,
    setTags = function() end, addTag = function() end, hasTag = function() return false end,
    getGUID = function() return "g" end,
    getName = function() return name end, setName = function(n) name = n end,
    getScale = function() return {x = 1, y = 1, z = 1} end, getRotation = function() return {x = 0, y = 0, z = 0} end,
    setVectorLines = function() end, reload = function() end,
    UI = {setXml = function(x) xml = x end, setCustomAssets = function(a) assets = a end,
          setValue = function() end, show = function(id) shown[id] = true end, hide = function(id) shown[id] = false end}}
Player = setmetatable({getPlayers = function() return {{steam_id = "1", color = "Blue"}} end}, {__index = function() return {} end})
Color = setmetatable({fromString = function() return {} end}, {__call = function() return {} end})
Wait = {frames = function(fn) fn() end, condition = function(run) run() end}
Timer = {create = function() end, destroy = function() end}
function getObjectFromGUID() return nil end
function broadcastToAll(m) said[#said + 1] = m end
math.random = function() return 1 end
''' + base + r'''
KT_UI_PARTS[1] = {xml = function(x) return x .. "<!--part-->" end, assets = {{name = "extra", url = "u"}}}
onLoad()
assert(state.uiAutoHeight == true and uiPositionNumber() == 6, "auto height is the default")
assert(xml:find("<!--part-->", 1, true) and assets[#assets].name == "extra", "UI parts hook")
assert(xml:find('position="0 30 -100"', 1, true) and xml:find('image="Engage_ready"', 1, true))
assert(xml:find('image="Wound_blue"', 1, true) and xml:find('text="8/8"', 1, true))
assert(name == "[FF5500]E[-] {8/8} Trooper", name)
-- Orders: left-click activates, right-click swaps Engage / Conceal.
callback_orders(nil, "-1")
assert(state.ready == false and name:find("[999999]E", 1, true))
callback_orders(nil, "-2")
assert(state.order == "Conceal" and xml:find('image="Conceal_activated"', 1, true))
-- Wounds: injured below half, shown in the name.
for _ = 1, 5 do damage() end
assert(state.wounds == 3 and isInjured() and shown["ktcnid-status-injured"] and name:find("*[-]3/8", 1, true), name)
heal()
assert(state.wounds == 4 and not isInjured())
-- Tokens: equipment + secrets on top (hidden secret for the owner only), stacks below.
state.attachments = {
    gear = {name = "gear", url = "u1", equipment = true, active = true, secret = false},
    plan = {name = "plan", url = "u2", secret = true, active = true},
    mark = {name = "mark", url = "u3", secret = false, active = true, stackable = true, stack = 2, removable = true},
    fixed = {name = "fixed", url = "u4", secret = false, active = true, removable = false},
}
refreshUI()
assert(xml:find('id="ktcnid%-status%-plan" image="plan"[^>]-visibility="Jokers|Blue"'), "secret visible to the owner")
assert(xml:find('text="2x"', 1, true) and xml:find('width="85" height="30"', 1, true), "two tokens + one stack")
assert(xml:find('id="ktcnid-status-fixed"', 1, true) and not xml:find('id="ktcnid%-status%-fixed"[^>]-onclick'),
    "a fixed token has no click")
assert(xml:find('<HorizontalLayout spacing="3" width="60" height="20"', 1, true), "gear + plan on top")
-- A dropped order token sets the order.
local token = {getLock = function() return false end, destruct = function() end,
    getDescription = function() return "Engage ready" end,
    hasTag = function(_, t) return t == "KTUITokenOrder" end}
token.hasTag = function(t) return t == "KTUITokenOrder" end
onCollisionEnter({collision_object = token})
assert(state.order == "Engage" and state.ready == true)
-- UI position cycles 1..5, then auto; 4 sits below the model.
state.uiPositionIndex = 4
assert(getUIPosition() == "0 -60 -20" and getCurrentOrder() == "Engage_ready")
-- Auto: the first step of the uiHeight x (80, 100, 120, ...) ladder 0.25" above the
-- model's mesh (1.5" tall: 1.75" -> 180 with uiHeight 2: 160, 200 -> 200).
state.uiHeight = 2
self.getPosition = function() return {x = 0, y = 1, z = 0} end
self.getVisualBoundsNormalized = function() return {center = {y = 1.75}, size = {y = 1.5}} end
state.uiAutoHeight, state.uiPositionIndex = false, 3
cycleUIPosition()
assert(state.uiAutoHeight and state.uiPositionIndex == 1, "after the highest comes auto; older scripts see 1")
assert(getUIPosition() == "0 30 -200", getUIPosition())
self.getVisualBoundsNormalized = function() return {center = {y = 2.0}, size = {y = 2.0}} end
resetAutoUIHeight()
assert(getUIPosition() == "0 30 -240", "a taller model: the next step up")
-- Animated meshes / attachments: a child transform (bone) above the visual bounds
-- counts; the UI's own canvas doesn't.
local function transform(y) return {get = function() return {y = y} end} end
self.getChildren = function() return {
    {name = "Model", getComponentsInChildren = function() return {transform(1.2), transform(3.4)} end},
    {name = "XmlUIWorldCanvas(Clone)", getComponentsInChildren = function() return {transform(9)} end}} end
resetAutoUIHeight()
assert(getUIPosition() == "0 30 -280", getUIPosition())
self.getChildren = nil
-- Heights are in inches on every model: UI units shrink with the model's scale.
self.getScale = function() return {x = 0.4, y = 0.4, z = 0.4} end
state.uiAutoHeight, state.uiPositionIndex = false, 3
assert(getUIPosition() == "0 75 -700", getUIPosition())
state.uiAutoHeight = true
resetAutoUIHeight()
assert(getUIPosition() == "0 75 -600", getUIPosition())
self.getScale = function() return {x = 1, y = 1, z = 1} end
self.getVisualBoundsNormalized = function() return {center = {y = 1.75}, size = {y = 1.5}} end
resetAutoUIHeight()
-- Players see 1 = ground ... 5 = highest, 6 = auto; the default (stored 1) is 3.
local seen = {}
for _ = 1, 6 do
    cycleUIPosition()
    seen[#seen + 1] = uiPositionNumber() .. "=" .. (state.uiAutoHeight and "auto" or getUIPosition())
end
assert(table.concat(seen, ",") == "1=0 -60 -20,2=0 30 -160,3=0 30 -200,4=0 30 -240,5=0 30 -280,6=auto",
    table.concat(seen, ","))
cycleUIPosition()
assert(state.uiAutoHeight == false and uiPositionNumber() == 1, "leaving auto stores the choice")
state.uiAutoHeight, state.uiPositionIndex = false, 1
assert(uiPositionNumber() == 3, "stored index 1 is the middle fixed position")
-- A chosen fixed height survives a reload; a model that never chose gets auto.
stored[1].uiAutoHeight = false
onLoad()
assert(state.uiAutoHeight == false, "the player's fixed height is kept")
stored[1].uiAutoHeight = nil
onLoad()
assert(state.uiAutoHeight == true, "no choice yet: auto")
print("base ok")
'''
    run_lua(script, "base ok")


def test_mounted_part_has_targeting_and_sprint_actions():
    sprint = shared_tools.compose_shared_model_parts(CONFIG)["sprint"].replace("!=", "~=")
    script = r'''
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local items, vars, calls = {}, {}, {}
state = {info = {categories = {"Exodite", "Mounted"}}}
self = {
    clearContextMenu = function() end, addContextMenuItem = function(n, f) items[n] = f end,
    getGUID = function() return "rider" end, getPosition = function() return {x = 0, y = 1, z = 0} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end,
    getRotation = function() return {x = 0, y = 0, z = 0} end, setPosition = function() end,
    setRotation = function() end, getScale = function() return {x = 1, y = 1, z = 1} end,
    positionToLocal = function(p) return p end, getButtons = function() return {} end,
    createButton = function() end,
}
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function() end,
    UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end, setAttribute = function() end, setValue = function() end}}
Color = setmetatable({}, {__call = function() return {} end})
Wait = {time = function() return 1 end, stop = function() end, frames = function() end}
Player = {Red = {broadcast = function() end}}
function Vector(x, y, z) return {x = x, y = y, z = z} end
function broadcastToColor() end
function addHotkey() end
local MODES = {
    {name = "Sprint", item = "Sprint", icon = "KT_Sprint_Icon", action = "sprint", url = "https://x/sprint.png"},
    {name = "Turn", item = "Turn", icon = "KT_Turn_Icon", action = "turn", url = "https://x/turn.png"},
    {name = "Leap", item = "Leap", icon = "KT_Leap_Icon", action = "leap", url = "https://x/leap.png"},
}
local moveNode = {call = function(name, params)
    if name == "sharedMoveModes" then return params.guid == "rider" and MODES or {} end
    calls[#calls + 1] = {name, params}; return true
end}
local node = {call = function(name, params) calls[#calls + 1] = {name, params} end}
function getObjectsWithTag(tag)
    if tag == "KTTargetingNode" then return {node} end
    if tag == "KTMoveNode" then return {moveNode} end
    return {}
end
''' + f"assert(load({lua_long(sprint)}))()\n" + r'''
onLoad()
assert(items["Targeting lines"] and not items.Move, "mounted: the node's actions, no Move/Dash/Charge")
assert(KT_MOVE_MODES[1].name == "Sprint" and #KT_MOVE_MODES == 3, "the Move button cycles the node's actions")
items["Targeting lines"]("Red")
assert(calls[1][1] == "sharedStartTargeting" and calls[1][2].guid == "rider" and calls[1][2].color == "Red")
for i, name in ipairs({"Sprint", "Turn", "Leap"}) do
    items[name]("Red")
    local call = calls[#calls]
    assert(call[1] == "sharedStartMove" and call[2].action == name:lower() and call[2].guid == "rider", name)
end
print("mounted ok")
'''
    run_lua(script, "mounted ok")


# A model with the action buttons block (and the HUD helper) but without the KTUI
# base: KT_UI_PARTS, state and self.UI stand in for it. Chat output fails the test.
BUTTONS_ENV = r'''
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local function noChat() error("feedback must go to the HUD, not the chat") end
broadcastToColor, broadcastToAll, printToColor, printToAll = noChat, noChat, noChat, noChat
rows, attrs, vars, calls, items, waits = {}, {}, {}, {}, {}, {}
KT_UI_PARTS = {}
self = {
    clearContextMenu = function() end, addContextMenuItem = function(n, f) items[n] = f end,
    getGUID = function() return "shooter" end, getPosition = function() return {x = 0, y = 1, z = 0} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end,
    getRotation = function() return {x = 0, y = 0, z = 0} end, setPosition = function() end,
    setRotation = function() end, getScale = function() return {x = 1, y = 1, z = 1} end,
    positionToLocal = function(p) return p end, getButtons = function() return {} end,
    createButton = function() end,
    UI = {setAttribute = function(id, k, v) attrs[id .. "." .. k] = v end},
}
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function() end,
    UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end, setAttribute = function() end,
        setValue = function(id, v) rows[id] = v end, getValue = function(id) return rows[id] end}}
dofile("tests/hud-test-shim.lua"); ktHudTestShim(Global.UI)
Color = setmetatable({fromString = function() return nil end}, {__call = function() return {} end})
Wait = {time = function(fn) waits[#waits + 1] = fn; return #waits end, stop = function() end, frames = function() end}
Player = {Red = {broadcast = noChat}}
function Vector(x, y, z) return {x = x, y = y, z = z} end
function addHotkey() end
'''


def buttons_script(part):
    from pipeline.utils.ktui_model_script import compose_action_buttons
    code = (compose_action_buttons(CONFIG) + "\n\n" + shared_tools.compose_shared_model_parts(CONFIG)[part])
    return BUTTONS_ENV + f"assert(load({lua_long(code.replace('!=', '~='))}))()\n"


def test_move_and_attack_buttons_use_the_nodes_and_the_hud():
    script = buttons_script("move") + r'''
state = {info = {categories = {"Kasrkin"}}}
local result = true
local moveNode = {call = function(name, params) calls[#calls + 1] = {name, params}; return result end}
local targetNode = {call = function(name, params) calls[#calls + 1] = {name, params} end}
local manager = {call = function(name, args) calls[#calls + 1] = {name, args} end}
local nodes = {KTMoveNode = {moveNode}, KTTargetingNode = {targetNode}}
function getObjectsWithTag(tag) return nodes[tag] or {} end
function getObjectFromGUID(guid) return guid == "efa3fe" and manager or nil end
local red = {color = "Red"}
-- The buttons replace the injured marker; its id stays for the base's show/hide.
local xml = KT_UI_PARTS[1].xml('<Panel><Image id="ktcnid-status-injured" image="Wound_red" active="true" /><Text /></Panel>')
assert(xml:find('onClick="MoveActionClick"', 1, true) and xml:find('onClick="AttackActionClick"', 1, true))
assert(xml:find('id="ktcnid-status-injured" width="0"', 1, true) and xml:find('image="Reposition_Icon"', 1, true))
assert(#KT_UI_PARTS[1].assets == 4)
-- Right-click cycles Reposition -> Dash -> Charge -> Reposition, shown in the HUD.
MoveActionClick(red, "-2")
assert(state.move_action == "Dash" and attrs["ktcnid-move_action.image"] == "Dash_Icon")
-- Every callout: {TYPE} (player colour) / {TEXT} (white) / {NOTES}; switching
-- the action shows just its name.
assert(rows.kttip_txt_Red == "Dash", rows.kttip_txt_Red)
assert(ktHudFormat("Red", "Shoot", "Heavy cover", {"plain", {text = "- Not a valid target", color = "FF9F1A"}})
    == "<color=#FFFFFF>Shoot</color>\n<color=#FFFFFF>Heavy cover</color>\n<color=#FFFFFF>plain</color>\n<color=#FF9F1A>- Not a valid target</color>",
    "type / text / notes (no player colour in this mock: white)")
MoveActionClick(red, "-1")
assert(calls[1][1] == "sharedStartMove" and calls[1][2].action == "dash" and calls[1][2].guid == "shooter")
assert(state.move_action == "Reposition", "back to the first action after starting one")
MoveActionClick(red, "-2"); MoveActionClick(red, "-2")
MoveActionClick(red, "-1")
assert(calls[2][2].action == "charge")
result = false
MoveActionClick(red, "-1")
assert(calls[3][2].action == "move" and rows.kttip_txt_Red:find("Could not start", 1, true))
nodes.KTMoveNode = {}
MoveActionClick(red, "-1")
assert(#calls == 3 and rows.kttip_txt_Red:find("KT Move Node", 1, true))
-- Attack: left-click starts targeting on the node, right-click opens the datacard.
AttackActionClick(red, "-1")
assert(calls[4][1] == "sharedStartTargeting" and calls[4][2].color == "Red")
AttackActionClick(red, "-2")
assert(calls[5][1] == "onOperativeRandomize" and calls[5][2][1] == self and calls[5][2][2] == "Red")
assert(rows.kttip_txt_Red:find("Select a weapon", 1, true))
-- A notice clears itself only while it is still shown.
local shown = rows.kttip_txt_Red
for _, fn in ipairs(waits) do fn() end
assert(rows.kttip_txt_Red == " ", "the notice is cleared")
print("buttons ok")
'''
    run_lua(script, "buttons ok")


def test_mounted_move_button_cycles_the_sprint_actions():
    script = buttons_script("sprint") + r'''
state = {info = {categories = {"Exodite", "Mounted"}}}
self.getGUID = function() return "rider" end
local result, modes = true, nil
local moveNode = {call = function(name, params)
    if name == "sharedMoveModes" then return modes end
    calls[#calls + 1] = {name, params}; return result
end}
function getObjectsWithTag(tag) return tag == "KTMoveNode" and {moveNode} or {} end
local built = 0
function createUI() built = built + 1 end
function refreshUI() built = built + 10 end
-- The node may load after the model: the connector asks again until it answers.
onLoad()
assert(KT_MOVE_MODES[1].name == "Reposition" and not items.Sprint and built == 0, "defaults until the node answers")
modes = {
    {name = "Sprint", item = "Sprint", icon = "KT_Sprint_Icon", action = "sprint", url = "https://x/sprint.png?v=1"},
    {name = "Turn", item = "Turn", icon = "KT_Turn_Icon", action = "turn", url = "https://x/turn.png?v=1"},
    {name = "Leap", item = "Leap", icon = "KT_Leap_Icon", action = "leap", url = "https://x/leap.png?v=1"},
}
waits[#waits]()
assert(items.Sprint and items.Turn and items.Leap and not items.Move, "the node's actions as context items")
local assets = KT_UI_PARTS[2].assets
assert(#assets == 3 and assets[3].name == "KT_Leap_Icon" and assets[3].url == modes[3].url, "their icons")
assert(built == 11, "the UI is rebuilt with the icons: " .. built)
assert(KT_UI_PARTS[1].xml('<Image id="ktcnid-status-injured" />'):find('image="KT_Sprint_Icon"', 1, true))
local red = {color = "Red"}
MoveActionClick(red, "-2")
assert(state.move_action == "Turn" and rows.kttip_txt_Red:find("Turn", 1, true))
MoveActionClick(red, "-1")
assert(calls[1][1] == "sharedStartMove" and calls[1][2].action == "turn" and calls[1][2].guid == "rider",
    "Turn runs on the Move node")
assert(state.move_action == "Sprint", "back to the first action")
result = false
MoveActionClick(red, "-1")
assert(calls[2][2].action == "sprint" and rows.kttip_txt_Red:find("Could not start", 1, true), "busy: told in the HUD")
print("mounted buttons ok")
'''
    run_lua(script, "mounted buttons ok")


def test_targeting_node_picks_the_target_before_spawning_the_cone():
    script = r'''
local function noChat() error("feedback must go to the HUD, not the chat") end
broadcastToColor, broadcastToAll, printToColor, printToAll = noChat, noChat, noChat, noChat
local rows, spawned = {}, {}
local globalXml = "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3"
Global = {UI = {getXml = function() return globalXml end, setXml = function(x) globalXml = x end,
    setAttribute = function(id, k, v) if k == "active" and v == "false" then rows[id] = " " end end,
    setValue = function(id, v) rows[id] = v end, getValue = function(id) return rows[id] end},
    getVar = function(k) return rows["var:" .. k] end, setVar = function(k, v) rows["var:" .. k] = v end}
dofile("tests/hud-test-shim.lua"); ktHudTestShim(Global.UI)
Color = {fromString = function() return nil end}
Wait = {time = function() end, frames = function(fn) fn() end}
WebRequest = {get = function() end}
Player = {Red = {color = "Red"}, Action = {PickUp = "PickUp", Delete = "Delete"}}
local function obj(guid, tagged)
    local o = {getGUID = function() return guid end, getName = function() return guid end,
        hasTag = function(t) return tagged and t == "KTUIMini" end,
        getPosition = function() return {x = 3, y = 1, z = 4} end,
        getRotation = function() return {x = 0, y = 90, z = 0} end,
        setPosition = function() end, setRotation = function() end,
        setVelocity = function() end, setAngularVelocity = function() end}
    o.drop = function() o.dropped = (o.dropped or 0) + 1 end
    return o
end
local shooter, target, other, crate = obj("shooter", true), obj("target", true), obj("other", true), obj("crate")
local byGuid = {shooter = shooter, target = target, other = other}
function getObjectFromGUID(guid) return byGuid[guid] end
function spawnObject(params)
    local cone = {position = params.position}
    cone.setCustomObject = function() end
    cone.setLuaScript = function(s) cone.script = s end
    cone.destruct = function() cone.destroyed = true end
    spawned[#spawned + 1] = cone
    return cone
end
self = {getGUID = function() return "node" end, addContextMenuItem = function() end}
''' + node_script("targeting") + r'''
local red = Player.Red
local function pick(o) onObjectPickUp("Red", o) end
sharedStartTargeting({guid = "shooter", color = "Red"})
assert(rows.kttip_txt_Red:find("Select a target", 1, true) and #spawned == 0, "no cone before a target")
pick(shooter)
assert(#spawned == 0, "the shooter is refused")
assert(rows.kttip_txt_Red:find("Can't target yourself", 1, true))
pick(crate)
assert(#spawned == 0, "other objects are not targets")
assert(globalXml:find('id="kttip_txt_Red_1" class="ktHudLine" visibility="Red"', 1, true), "the tip row is only visible to its player")
-- The pick lifts the target: it goes back to where it was picked up, and only
-- then the cone (and its lines) is made.
target.getPosition = function() return {x = 3, y = 3.5, z = 4} end
target.pick_up_position = {x = 3, y = 1, z = 4}
local placedAt
target.setPosition = function(p) placedAt = p end
local frameQueue = {}
Wait.frames = function(fn) frameQueue[#frameQueue + 1] = fn end
pick(target)
assert(#spawned == 0, "no cone while the target is still lifted")
while #frameQueue > 0 do table.remove(frameQueue, 1)() end
Wait.frames = function(fn) fn() end
assert(placedAt and placedAt.y == 1, "put back where it was picked up")
assert(#spawned == 1, "the target is selected")
assert(rows.kttip_txt_Red == " " and rows.ktmove_txt_Red:find("Target: target", 1, true),
    "the hint is cleared; the chosen target is shown to everyone")
assert(spawned[1].script:find('GUIDModel = "shooter"\nKT_TARGET_GUID = "target"\nKT_TARGET_COLOR = "Red"\n', 1, true) == 1)
assert(spawned[1].position[1] == 3 and spawned[1].position[3] == 4, "spawned at the target, toward which it locks")
pick(other)
assert(#spawned == 1, "no longer selecting")
-- A new targeting replaces that player's cone; Attack twice cancels.
sharedStartTargeting({guid = "shooter", color = "Red"})
onObjectPickUp("Red", other)
assert(#spawned == 2 and spawned[1].destroyed and not spawned[2].destroyed, "one cone per player")
sharedStartTargeting({guid = "shooter", color = "Red"})
sharedStartTargeting({guid = "shooter", color = "Red"})
assert(rows.kttip_txt_Red:find("Cancelled", 1, true))
pick(target)
assert(#spawned == 2)
assert(target.dropped == 1 and other.dropped == 1 and shooter.dropped == 1 and not crate.dropped,
    "a targeting pick is put straight back")
-- The request expires with its hint: later pickups are ordinary again.
local now = os.time()
local realTime = os.time
sharedStartTargeting({guid = "shooter", color = "Red"})
os.time = function() return now + 31 end
local shooterDrops = shooter.dropped
pick(shooter)
os.time = realTime
assert(shooter.dropped == shooterDrops and #spawned == 2, "an expired request doesn't hijack the pickup")
print("targeting node ok")
'''
    run_lua(script, "targeting node ok")


def test_board_stamps_the_shared_fallback_offline_and_main_parts_online():
    board = tts_saved_objects.build_extender_board(CONFIG, "main")["LuaScript"]
    static = compose_extender_static(CONFIG)
    script = board + "\n" + f"MAIN_MODEL, MAIN_MOVE, MAIN_SPRINT = {lua_long(static['model.lua'])}, {lua_long(static['move.lua'])}, {lua_long(static['sprint.lua'])}\n" + r'''
local online = false
WebRequest = {get = function(url, cb)
    if not online then return cb({is_error = true}) end
    if url:find("manifest.json?t=", 1, true) then return cb({text = "manifest"}) end
    if url:find("/model.lua?v=", 1, true) then return cb({text = MAIN_MODEL}) end
    if url:find("/move.lua?v=", 1, true) then return cb({text = MAIN_MOVE}) end
    return cb({text = MAIN_SPRINT})
end}
JSON = {decode = function(text)
    if text == "manifest" then
        local function part(f) return {file = f, version = "v"} end
        return {schema = 1, board = {file = "board.lua", version = KT_EXTENDER_BOARD_VERSION},
            model = part("model.lua"), move = part("move.lua"), sprint = part("sprint.lua")}
    end
    return text
end}
Global = {getVar = function() return nil end}
Wait = {frames = function(fn) fn() end, time = function() end, condition = function(run) run() end}
local warnings = {}
function broadcastToAll(m) warnings[#warnings + 1] = m end
local function figurine(guid, state, script)
    local m = {tag = "Figurine", tags = {}, script_state = state, script = script}
    m.setLuaScript = function(s) m.script = s end
    m.getLuaScript = function() return m.script or "" end
    m.reload = function() m.reloaded = (m.reloaded or 0) + 1; return m end
    m.getLock = function() return false end
    m.setLock = function() end
    m.addTag = function(t) m.tags[t] = true end
    m.getGUID = function() return guid end
    m.call = function() end
    m.getPosition = function() return {x = 0, y = 1, z = 0} end
    m.setPosition = function() end
    m.getBounds = function() return {center = {y = 1}, size = {y = 1}} end
    m.getVar = function() return nil end
    return m
end
local counter = "-- START KT_COUNTER_GORE_TANK --\nkeepCounter = true\n-- END KT_COUNTER_GORE_TANK --"
local facing = "-- START KT_MODEL_FACING --\nkeepFacing = true\n-- END KT_MODEL_FACING --"
local old = "-- START KTUI_EXTENDER_BASE --\nold\n-- END KTUI_EXTENDER_BASE --\n\n" .. facing .. "\n\n"
    .. "-- START KT_TARGETING_LINES --\nold cone\n-- END KT_TARGETING_LINES --\n\n"
    .. "-- START KT_MOVE_TOOL --\nold move\n-- END KT_MOVE_TOOL --\n\n" .. counter
local trooper = figurine("t", '{"info":{"categories":["Goremongers"]}}', old)
-- Riders with an own Sprint block (cards / Command Node) or an older
-- KT_TOOLS_MOUNTED block: the connector replaces both (the Move node knows the
-- MOUNTED actions).
local riderOld = "-- START KT_TARGETING_LINES --\nold cone\n-- END KT_TARGETING_LINES --\n\n"
    .. "-- START KT_TOOLS_MOUNTED --\nmountedExtra = true\n-- END KT_TOOLS_MOUNTED --"
local rider = figurine("r", '{"info":{"categories":["Exodite","Mounted"]}}', riderOld)
local rider2 = figurine("r2", '{"info":{"categories":["Exodite","Mounted"]}}',
    "-- START KT_SPRINT_TOOL --\nownSprint = true\n-- END KT_SPRINT_TOOL --")
JSON.decode = (function(decode) return function(text)
    if text == trooper.script_state then return {info = {categories = {"Goremongers"}}} end
    if text == rider.script_state then return {info = {categories = {"Exodite", "Mounted"}}} end
    return decode(text)
end end)(JSON.decode)
self = {getPosition = function() return {0, 1, 0} end, getBounds = function() return {center = {y = 1}, size = {y = 0.4}} end}
Physics = {cast = function() return {{hit_object = trooper}, {hit_object = rider}, {hit_object = rider2}} end}
local said, nodes = {}, {}
function getObjectsWithTag(tag) return nodes[tag] or {} end
local player = {steam_id = "1", broadcast = function(m) said[#said + 1] = m end}
ExtendUI(player)
assert(said[1] == "Extended KT UI on 3 model(s)", tostring(said[1]) .. " / " .. tostring(warnings[1]))
assert(said[2] and said[2]:find("KT Move Node", 1, true), "warns when the nodes are missing")
assert(trooper.script:sub(1, #KT_EXTENDER_FALLBACK.model) == KT_EXTENDER_FALLBACK.model, "offline: shared fallback")
assert(trooper.script:find("-- START KT_TOOLS --", 1, true) and trooper.script:find("keepCounter", 1, true))
local kept = trooper.script:find("keepFacing = true", 1, true)
assert(kept and kept > trooper.script:find("-- START KTUI_EXTENDER_BASE --", 1, true),
    "the facing block the Command Node / card added stays, after the base it wraps")
for _, gone in ipairs({"old cone", "old move", "\nold\n"}) do assert(not trooper.script:find(gone, 1, true), gone) end
for _, r in ipairs({rider, rider2}) do
    assert(r.script:find("-- START KT_TOOLS --", 1, true), "the same connector on riders")
    for _, gone in ipairs({"mountedExtra", "ownSprint", "old cone", "KT_TOOLS_MOUNTED", "KT_SPRINT_TOOL"}) do
        assert(not r.script:find(gone, 1, true), gone)
    end
end
-- Once the manifest is reachable the board uses main's parts: the shared ones
-- (KT_TOOLS), with a warning while a node is missing from the table.
online = true
said = {}
os.time = (function(t) return function() return t() + 1000 end end)(os.time)
trooper.script = old
ExtendUI(player)
assert(said[2] and said[2]:find("KT Move Node", 1, true), "warns when the nodes are missing")
nodes = {KTMoveNode = {{}}, KTTargetingNode = {{}}}
said = {}
ExtendUI(player)
assert(#said == 1, "no warning with both nodes on the table")
assert(trooper.script:sub(1, #MAIN_MODEL) == MAIN_MODEL and trooper.script:find("-- START KT_TOOLS --", 1, true))
assert(not trooper.script:find("KT_MOVE_TOOL", 1, true) and trooper.script:find("keepCounter", 1, true))
print("fallback ok")
'''
    run_lua(script, "fallback ok")



def test_own_sprint_tool_catches_clicks_like_the_move_tool():
    sprint = (CONFIG / "defaults" / "tts-script" / "sprint-movement-tool.lua").read_text(encoding="utf-8")
    script = r"""
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
vars, waits, spawns, buttons = {}, {}, {}, {}
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function(l) drawn = l end,
    UI = {getXml = function() return "" end, setXml = function() end, setAttribute = function() end, setValue = function() end}}
pointer = {x = 0, y = 1, z = 2}
local clock = 0
os.clock = function() clock = clock + 1; return clock end
Player = {Red = {getPointerPosition = function() return pointer end, broadcast = function() end}}
Wait = {time = function(fn, _, repetitions) if repetitions == -1 then waits[#waits + 1] = fn end return #waits end,
    stop = function() end, frames = function() end}
local states = {s = {base = {x = 42, z = 75}, owner = "me", info = {categories = {"OPERATIVE", "EXODITE"}}},
    enemy = {base = {x = 32, z = 32}, owner = "them", info = {categories = {"OPERATIVE", "KASRKIN"}}},
    friend = {base = {x = 32, z = 32}, owner = "me", info = {categories = {"OPERATIVE", "EXODITE"}}}}
JSON = {decode = function(s) return states[s] or {base = {x = 42, z = 75}} end}
local function mini(state, x, z)
    return {script_state = state, hasTag = function(t) return t == "KTUIMini" end,
        getPosition = function() return {x = x, y = 1, z = z} end,
        getTransformForward = function() return {x = 0, y = 0, z = 1} end}
end
function getAllObjects() return {mini("enemy", 6, 0), mini("friend", -6, 0)} end
function Vector(x, y, z) return {x = x, y = y, z = z} end
function getObjectsWithTag() return {} end
function spawnObjectData(p) spawns[#spawns + 1] = p end
function addHotkey() end
self = {script_state = "s", getGUID = function() return "rider" end, getPosition = function() return {x = 0, y = 1, z = 0} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end, getGMNotes = function() return "" end,
    getBoundsNormalized = function() return {size = {x = 1, y = 1, z = 1}} end,
    getScale = function() return {x = 1, y = 1, z = 1} end, getRotation = function() return {x = 0, y = 0, z = 0} end,
    positionToLocal = function(p) return {x = p[1], y = p[2], z = p[3]} end,
    setPosition = function() end, setRotation = function() end, addContextMenuItem = function() end,
    createButton = function(b) buttons[#buttons + 1] = b end,
    editButton = function(b) buttons[b.index + 1].position = b.position end,
    removeButton = function(i) table.remove(buttons, i + 1) end}
self.getButtons = function()
    local out = {}
    for i, b in ipairs(buttons) do out[i] = {index = i - 1, click_function = b.click_function, label = b.label} end
    return out
end
""" + f"assert(load({lua_long(sprint)}))()\n" + r"""
KT_MOVE_START("Red", "Sprint")
waits[#waits]()
-- Enemy control range shown as an orange ring (a Sprint may enter it); none for a friend.
local rings = {}
for _, l in ipairs(drawn or {}) do
    if l.color[1] == 1 and l.color[2] == 0.55 then rings[#rings + 1] = l end
end
assert(#rings == 1, "one control-range ring: " .. #rings)
local r = 32 / 2 / 25.4 + 1
assert(math.abs(rings[1].points[1][1] - 6) < 0.01 and math.abs(rings[1].points[1][3] - r) < 0.01,
    "around the enemy, 1 inch out: " .. rings[1].points[1][3])
assert(#buttons == 1 and buttons[1].click_function == "sprintCatcherClick" and buttons[1].position[3] > 1,
    "a button under the cursor")
pointer = {x = 0, y = 1, z = 5}
waits[#waits]()
assert(#buttons == 1 and buttons[1].position[3] > 4, "it follows the cursor")
local xml, gone = nil, 0
assert(#spawns == 1 and spawns[1].data.Tags[1] == "KTSprintCatcher" and spawns[1].data.Memo == "rider")
spawns[1].callback_function({setLock = function() end, setColorTint = function() end, setMemo = function() end,
    setPosition = function() end, destruct = function() gone = gone + 1 end, UI = {setXml = function(x) xml = x end}})
assert(xml:find('id="ktSprintCatcher_1"', 1, true) and xml:find('visibility="Red"', 1, true)
    and xml:find('onClick="rider/sprintCatcherUIClick"', 1, true) and not xml:find("rotation=\"0 [^0]"), xml)
sprintCatcherUIClick({color = "Red"}, "-2", "ktSprintCatcher_1")
assert(vars.KT_SPRINT_ACTIVE_Red == "" and #buttons == 0 and gone == 1, "right click at the first step cancels")
print("sprint catcher ok")
"""
    run_lua(script, "sprint catcher ok")

def test_move_node_runs_sessions_per_player():
    script = r'''
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
vars, waits, errors, hud, pendingHelpers, globalLines = {}, {}, {}, {}, {}, {}
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function(lines) globalLines = lines end,
    UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end, setXml = function() end,
        setAttribute = function() end, setValue = function(k, v) hud[k] = v end}}
dofile("tests/hud-test-shim.lua"); ktHudTestShim(Global.UI)
Player = {Red = {getPointerPosition = function() return {x = 0, y = 0, z = 0} end, broadcast = function() end},
    Blue = {getPointerPosition = function() return {x = 0, y = 0, z = 0} end, broadcast = function() end}}
Color = {White = {}, fromString = function()
    return {lerp = function() return {toHex = function() return "FFFFFF" end} end} end}
Wait = {time = function(fn, delay, repetitions)
    if repetitions == -1 then waits[#waits + 1] = fn end
    return #waits
end, stop = function() end, frames = function() end}
JSON = {decode = function() return {base = {x = 32, z = 32}, stats = {Move = 6, Wounds = 8}, wounds = 8} end}
Physics = {cast = function() return {} end}
WebRequest = {get = function() end}
function Vector(x, y, z) return {x = x, y = y, z = z} end
function getAllObjects() return {} end
function getObjectsWithTag() return {} end
function spawnObjectData(p) pendingHelpers[#pendingHelpers + 1] = p.callback_function end
function broadcastToColor() end
function printToColor() end
function printToAll() end
local realPrint = print
function print(v) errors[#errors + 1] = v end
self = {getGUID = function() return "host" end, setVectorLines = function() end,
    addContextMenuItem = function() end, positionToLocal = function(p) return {x = p[1], y = p[2], z = p[3]} end}
local function model(g)
    local obj = {script_state = "state", liveState = {base = {x = 32, z = 32}, stats = {Move = 6, Wounds = 8}, wounds = 8},
        getGUID = function() return g end, getPosition = function() return {x = 0, y = 1, z = 0} end,
        getTransformForward = function() return {x = 0, y = 0, z = 1} end, getGMNotes = function() return "" end,
        getBoundsNormalized = function() return {size = {x = 1, y = 1, z = 1}} end,
        getButtons = function() return {} end, removeButton = function() end, createButton = function() end,
        positionToLocal = function(p) return {x = p.x or p[1], y = p.y or p[2], z = p.z or p[3]} end,
        getScale = function() return {x = 1, y = 1, z = 1} end, getRotation = function() return {x = 0, y = 0, z = 0} end}
    obj.getTable = function(name) if name == "state" then return obj.liveState end end
    return obj
end
models = {m1 = model("m1"), m2 = model("m2")}
function getObjectFromGUID(g) return models[g] end
''' + node_script("move") + r'''
onLoad()
models.m1.liveState.stats.Move = 7
models.m1.liveState.wounds = 2
assert(sharedStartMove({guid = "m1", color = "Red", action = "move"}))
assert(vars.KT_SHARED_MOVE_ACTIVE_Red == "host:m1")
assert(sharedStartMove({guid = "m2", color = "Blue", action = "dash"}))
waits[1](); waits[2]()
assert(#errors == 0, table.concat(errors, "; "))
local worldPoints = 0
for _, line in ipairs(globalLines) do worldPoints = worldPoints + #line.points end
assert(worldPoints > 0, "both previews drawn as Global lines in world coordinates")
assert(hud.ktmove_txt_Red:find(' / 5"', 1, true), "injured Move 7 - 2: " .. tostring(hud.ktmove_txt_Red))
assert(not sharedStartMove({guid = "m1", color = "Blue"}), "one session per model")
assert(not sharedModelEvent({guid = "m1", color = "Blue", event = "number", number = 0}), "only the driver")
assert(sharedModelEvent({guid = "m1", color = "Red", event = "number", number = 0}))
assert(vars.KT_SHARED_MOVE_ACTIVE_Red == "")
-- Kasrkin Strike Fast: +1" on a Reposition only (not on a Charge).
models.m1.liveState.kt_reposition_bonus = 1
assert(sharedStartMove({guid = "m1", color = "Red", action = "move"}))
waits[#waits]()
assert(hud.ktmove_txt_Red:find(' / 6"', 1, true), "Reposition 7 - 2 + 1: " .. tostring(hud.ktmove_txt_Red))
assert(sharedModelEvent({guid = "m1", color = "Red", event = "number", number = 0}))
assert(sharedStartMove({guid = "m1", color = "Red", action = "charge"}))
waits[#waits]()
assert(hud.ktmove_txt_Red:find(' / 7"', 1, true), "Charge 7 + 2 - 2, no bonus: " .. tostring(hud.ktmove_txt_Red))
assert(sharedModelEvent({guid = "m1", color = "Red", event = "number", number = 0}))
models.m1.liveState.kt_reposition_bonus = nil
assert(sharedToolsBusy(), "a session or helper spawn is still active")
onObjectPickUp("Blue", models.m2)
assert(vars.KT_SHARED_MOVE_ACTIVE_Blue == "")
for _, complete in ipairs(pendingHelpers) do complete({destruct = function() end}) end
assert(not sharedToolsBusy())
-- MOUNTED: Sprint / Turn / Leap run on the node too (the Sprint tool's rules).
local buttons = {}
models.m3 = model("m3")
models.m3.createButton = function(b) buttons[#buttons + 1] = b end
models.m3.getButtons = function()
    local out = {}
    for i, b in ipairs(buttons) do out[i] = {index = i - 1, click_function = b.click_function, label = b.label} end
    return out
end
models.m3.removeButton = function(i) table.remove(buttons, i + 1) end
models.m3.editButton = function() end
models.m3.setPosition = function() end
models.m3.setRotation = function() end
pendingHelpers = {}
local helperXml, helpersGone = nil, 0
local function completeHelpers()
    local list = pendingHelpers
    pendingHelpers = {}
    for _, complete in ipairs(list) do
        complete({setLock = function() end, setColorTint = function() end, setMemo = function() end,
            setPosition = function() end, destruct = function() helpersGone = helpersGone + 1 end,
            UI = {setXml = function(xml) helperXml = xml end}})
    end
end
assert(sharedStartMove({guid = "m3", color = "Red", action = "sprint"}))
assert(vars.KT_SPRINT_ACTIVE_Red == "m3", "the extender sees the sprint")
waits[#waits]()
assert(buttons[1] and buttons[1].click_function == "KTSharedMoveCatcherClick" and buttons[1].function_owner == self,
    "the cursor follower on the model calls the node")
completeHelpers()
local catchId = helperXml and helperXml:match('id="(ktShared_%d+_)1"')
assert(catchId and helperXml:find('onClick="host/KTSharedMoveUIClick"', 1, true)
    and helperXml:find('visibility="Red"', 1, true), "the catch area is the driver's, routed to the node: " .. tostring(helperXml))
assert(#errors == 0, table.concat(errors, "; "))
assert(hud.ktmove_txt_Red and hud.ktmove_txt_Red:find('"', 1, true), "sprint readout: " .. tostring(hud.ktmove_txt_Red))
assert(not sharedStartMove({guid = "m1", color = "Red", action = "move"}), "one action per player")
assert(not sharedModelEvent({guid = "m3", color = "Red", event = "toggle"}), "Move-only keys are ignored")
KTSharedMoveUIClick({color = "Red"}, "-2", catchId .. "1")
assert(vars.KT_SPRINT_ACTIVE_Red == "" and #buttons == 0 and helpersGone == 1,
    "a right click on the catch area at the first step cancels and removes the catcher")
assert(sharedStartMove({guid = "m3", color = "Red", action = "sprint"}))
waits[#waits]()
assert(sharedModelEvent({guid = "m3", color = "Red", event = "number", number = 0}), "0 cancels")
completeHelpers()
assert(vars.KT_SPRINT_ACTIVE_Red == "" and #buttons == 0, "cancel frees the model and removes the catcher")
for _, action in ipairs({"turn", "leap"}) do
    assert(sharedStartMove({guid = "m3", color = "Red", action = action}), action)
    waits[#waits]()
    assert(#errors == 0, table.concat(errors, "; "))
    onObjectPickUp("Red", models.m3)
    completeHelpers()
    assert(vars.KT_SPRINT_ACTIVE_Red == "" and #buttons == 0, action .. ": a pickup ends it quietly")
end
assert(sharedStartMove({guid = "m3", color = "Red", action = "sprint"}))
assert(sharedModelEvent({guid = "m3", color = "Red", event = "number", number = 9}), "9 finishes")
completeHelpers()
assert(vars.KT_SPRINT_ACTIVE_Red == "" and not sharedToolsBusy(), "finishing frees the session")
assert(#errors == 0, table.concat(errors, "; "))
-- The Move node tells each model its actions: MOUNTED Sprint / Turn / Leap with our icons.
local rider = model("r1")
rider.liveState.info = {categories = {"Exodite", "Mounted"}}
models.r1 = rider
local names, urls = {}, 0
for _, m in ipairs(sharedMoveModes({guid = "r1"})) do
    names[#names + 1] = m.name .. ":" .. m.action .. ":" .. m.icon
    if m.url and m.url:find("/icons/" .. m.name:lower() .. ".png?v=", 1, true) then urls = urls + 1 end
end
assert(table.concat(names, ",") == "Sprint:sprint:KT_Sprint_Icon,Turn:turn:KT_Turn_Icon,Leap:leap:KT_Leap_Icon"
    and urls == 3, table.concat(names, ","))
names = {}
for _, m in ipairs(sharedMoveModes({guid = "m1"})) do names[#names + 1] = m.item .. ":" .. m.action end
assert(table.concat(names, ",") == "Move:move,Dash:dash,Charge:charge", table.concat(names, ","))
-- NPOs (tag NPO) are one team: an enemy of every other operative, not of each other.
-- The neighbour stands on the mover's spot, so a Move there starts as a Fall Back.
local function tagged(g, tags)
    local m = model(g)
    m.hasTag = function(t) return tags[t] == true end
    m.getName = function() return g end
    m.getDescription = function() return "" end
    return m
end
local npoNeighbour = tagged("n1", {KTUIMini = true, NPO = true})
function getAllObjects() return {npoNeighbour} end
local function startsAsFallBack(g, tags)
    models[g] = tagged(g, tags)
    local started, why = sharedStartMove({guid = g, color = "Red", action = "move"})
    assert(started, g .. ": " .. tostring(why) .. " " .. table.concat(errors, "; "))
    waits[#waits]()
    local fallBack = hud.ktmove_txt_Red:find("Fall Back", 1, true) ~= nil
    assert(sharedModelEvent({guid = g, color = "Red", event = "number", number = 0}))
    return fallBack
end
assert(startsAsFallBack("p1", {KTUIMini = true}), "an operative next to an NPO is in enemy control range")
assert(not startsAsFallBack("p2", {KTUIMini = true, NPO = true}), "NPOs are not enemies of each other")
assert(#errors == 0, table.concat(errors, "; "))
realPrint("move node ok")
'''
    run_lua(script, "move node ok")


# The Move node with box terrain on a board at y = 1 and one MOUNTED rider at the
# origin (75 x 42 mm, facing +z), for the Sprint / Turn / Leap terrain rules.
SPRINT_TERRAIN_ENV = r'''
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
vars, waits, errors, hud, helpers = {}, {}, {}, {}, {}
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function(lines) drawn = lines end,
    UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end, setXml = function() end,
        setAttribute = function() end, setValue = function(k, v) hud[k] = v end}}
dofile("tests/hud-test-shim.lua"); ktHudTestShim(Global.UI)
pointer = {x = 0, y = 1, z = 4}
Player = {Red = {steam_id = "me", getPointerPosition = function() return pointer end, broadcast = function() end}}
Color = {White = {}, fromString = function()
    return {lerp = function() return {toHex = function() return "FFFFFF" end} end} end}
Wait = {time = function(fn, delay, repetitions)
    if repetitions == -1 then waits[#waits + 1] = fn end
    return #waits
end, stop = function() end, frames = function() end}
local states = {rider = {base = {x = 42, z = 75}, owner = "me", info = {categories = {"OPERATIVE", "EXODITE DRAGON MASTER", "MOUNTED"}}},
    foe = {base = {x = 32, z = 32}, owner = "them", info = {categories = {"OPERATIVE", "KASRKIN"}}}}
JSON = {decode = function(s) return states[s] end}
WebRequest = {get = function() end}
function Vector(x, y, z) return {x = x, y = y, z = z} end
function getObjectsWithTag() return {} end
function spawnObjectData(p) helpers[#helpers + 1] = p.callback_function end
function broadcastToColor() end
function printToColor() end
function printToAll() end
local realPrint = print
function print(v) errors[#errors + 1] = v end
self = {getGUID = function() return "host" end, setVectorLines = function() end,
    addContextMenuItem = function() end, positionToLocal = function(p) return {x = p[1], y = p[2], z = p[3]} end}
-- Box terrain: { name, x0, x1, z0, z1, top[, bottom] } on the board (y = 1); returns the object.
local board = {type = "Surface", hasTag = function() return false end, getTags = function() return {} end}
boxes, minis = {}, {}
function box(name, x0, x1, z0, z1, top, bottom)
    local o = {type = "Generic", hasTag = function() return false end, getTags = function() return {} end,
        getGUID = function() return name .. x0 .. z0 end, getName = function() return name end,
        getDescription = function() return "" end,
        getPosition = function() return {x = (x0 + x1) / 2, y = 1, z = (z0 + z1) / 2} end,
        getRotation = function() return {x = 0, y = 0, z = 0} end,
        getBounds = function() return {center = {x = (x0 + x1) / 2, y = (1 + top) / 2, z = (z0 + z1) / 2},
            size = {x = x1 - x0, y = top - 1, z = z1 - z0}} end}
    boxes[#boxes + 1] = {o = o, x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = bottom or 1, y1 = top}
    return o
end
function mini(state, x, z)
    minis[#minis + 1] = {script_state = state, hasTag = function(t) return t == "KTUIMini" end,
        getGUID = function() return state end, getName = function() return state end, getDescription = function() return "" end,
        getTags = function() return {"KTUIMini"} end, type = "Figurine",
        getPosition = function() return {x = x, y = 1, z = z} end,
        getTransformForward = function() return {x = 0, y = 0, z = 1} end}
end
function getAllObjects()
    local all = {}
    for _, b in ipairs(boxes) do all[#all + 1] = b.o end
    for _, m in ipairs(minis) do all[#all + 1] = m end
    return all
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
placed = nil
rider = {script_state = "rider", getGUID = function() return "rider" end,
    getPosition = function() return {x = 0, y = 1, z = 0} end,
    getTransformForward = function() return {x = 0, y = 0, z = 1} end, getGMNotes = function() return "" end,
    getBoundsNormalized = function() return {size = {x = 1, y = 1, z = 1}} end,
    getButtons = function() return {} end, removeButton = function() end, createButton = function() end,
    editButton = function() end, hasTag = function() return false end,
    positionToLocal = function(p) return {x = p.x or p[1], y = p.y or p[2], z = p.z or p[3]} end,
    getScale = function() return {x = 1, y = 1, z = 1} end, getRotation = function() return {x = 0, y = 0, z = 0} end,
    setPosition = function(p) placed = p end, setRotation = function() end}
rider.getTable = function(name) if name == "state" then return states.rider end end
-- The rider's own script: the Exodite MOUNTED block (Drakesteed Agility).
riderEnv = setmetatable({state = states.rider}, {__index = _G})
assert(load(RULES_LUA, "rules", "t", riderEnv))()
rider.getVar = function(k) return riderEnv[k] end
rider.call = function(name, p) return riderEnv[name](p) end
function getObjectFromGUID(g) return g == "rider" and rider or nil end
-- Start an action, aim, one tick; returns the readout.
function aim(action, at)
    pointer = at
    if action then assert(sharedStartMove({guid = "rider", color = "Red", action = action})) end
    waits[#waits]()
    return hud.ktmove_txt_Red or ""
end
function key(n) return sharedModelEvent({guid = "rider", color = "Red", event = "number", number = n}) end
function click() KTSharedMoveCatcherClick(rider, "Red", false) end
function active() return vars.KT_SPRINT_ACTIVE_Red == "rider" end
function reset() if active() then key(0) end; boxes, minis, placed = {}, {}, nil end
function has(text, part) return text:find(part, 1, true) ~= nil end
'''


def sprint_terrain_script(body):
    rules = (CONFIG / "defaults" / "tts-script" / "exodite-mounted-rules.lua").read_text(encoding="utf-8")
    return f"RULES_LUA = {lua_long(rules)}\n" + SPRINT_TERRAIN_ENV + node_script("move") + body


def test_move_node_sprint_charges_low_terrain_and_refuses_tall_terrain_and_walls():
    """The node measures (shared terrain helpers); the rider's own MOUNTED block decides."""
    session = shared_tools.compose_sprint_session(CONFIG)
    assert "local TERRAIN_HELPERS = bridge.terrain" in session, "the node hands its terrain helpers to Sprint"
    assert "terrain=newTerrain" in node_script("move")
    assert "Drakesteed" not in node_script("move") and "ktSprintRules" in node_script("move")
    script = sprint_terrain_script(r'''
onLoad()
-- A 1" barricade across the path: a 4" leg costs 5".
box("Barricade", -3, 3, 2, 2.3, 2)
local text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, '5.0"  (+1" Accessible)'), text)
key(9)
assert(placed and math.abs(placed[3] - 4) < 1e-6 and placed[2] == 1, "finished on the floor at 4")
reset()
-- Two low parts: +2".
box("Barricade", -3, 3, 2, 2.3, 2)
box("Rubble", -3, 3, 3, 3.3, 2.5)
text = aim("sprint", {x = 0, y = 1, z = 5})
assert(has(text, '7.0"  (+2" Accessible)'), text)
reset()
-- Open ground: as before.
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, '4.0"') and not has(text, "Accessible"), text)
reset()
-- A 3" ruin wall: refused, and a click doesn't commit it.
box("Ruin", -3, 3, 2, 2.3, 4)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, "can't cross terrain 2\" or taller"), text)
click()
text = aim(nil, {x = 0, y = 1, z = 4})
assert(active() and has(text, "Can't do that"), "still the first step: " .. text)
key(9)
assert(active() and placed == nil, "9 can't finish through it either")
reset()
-- Close Quarters wall.
box("Closed door", -3, 3, 2, 2.3, 2)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, "blocked by a wall"), text)
reset()
-- A wall with a map label and a coloured description (Theo's Extension): still a wall.
local labelled = box("([31B32B][b]B1[/b][-]) [31B32B]Short Wall[-]", -3, 3, 2, 2.3, 2)
labelled.getDescription = function() return " This is [b]Heavy[/b] and [b]Wall[/b] terrain." end
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, "blocked by a wall"), "coloured wall: " .. text)
reset()
-- Equipment terrain: a reminder, never removed.
box("Portable barricade", -3, 3, 2, 2.3, 2)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, "remove Portable barricade from the battle (Sprint)"), text)
reset()
-- An open door (Close Quarters: the outline its script draws is the way
-- through) and a barricade: two access / Accessible parts, +2".
local door = box("Open door", -3, 3, 1.8, 2.0, 4)
door.getLuaScript = function() return '__bundle_register("base-board/hatchway" function refreshVectors()' end
door.getVectorLines = function() return {{points = {{x = -1, y = 1, z = 1.9}, {x = 1, y = 1, z = 1.9}, {x = 1, y = 1, z = 1.95}, {x = -1, y = 1, z = 1.95}}}} end
door.positionToWorld = function(p) return {x = p.x, y = p.y, z = p.z} end
door.getBoundsNormalized = function() return {size = {x = 6, y = 3, z = 0.2}} end
box("Barricade", -3, 3, 3, 3.3, 2)
text = aim("sprint", {x = 0, y = 1, z = 5})
assert(has(text, '7.0"  (+2" Accessible)'), "open door + barricade: " .. text)
reset()
-- A door in a Volkus Stronghold's mesh: +1", the building is no wall there.
-- (its front wall with the door; the sprint ends on the floor behind it)
local hold = box("Stronghold", -5, 5, 2.8, 3.1, 5)
hold.getCustomObject = function() return {mesh = "https://x/AD671DAAEC50D82C1A73515931A59AADFE3AB5A2/"} end
hold.positionToWorld = function(p) return {x = (p[1] or p.x) + 0.9, y = 1 + (p[2] or p.y), z = (p[3] or p.z) + 6.4} end
text = aim("sprint", {x = 0, y = 1, z = 5})
assert(has(text, '6.0"  (+1" Accessible)') and not has(text, "can't"), "through the mesh door: " .. text)
reset()
-- Razor wire: Accessible and Obstructing, +2" in all.
box("Razor wire", -3, 3, 2, 2.3, 2)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, '6.0"  (+1" Accessible +1" razor wire)'), text)
assert(has(text, "remove Razor wire from the battle (Sprint)"), text)
reset()
-- Key 5: FREE ignores the wall.
box("Ruin", -3, 3, 2, 2.3, 4)
aim("sprint", {x = 0, y = 1, z = 4})
key(5)
text = aim(nil, {x = 0, y = 1, z = 4})
assert(has(text, '[FREE] 4.0"') and not has(text, "can't"), text)
key(9)
assert(placed and math.abs(placed[3] - 4) < 1e-6, "free sprint finishes through it")
reset()
box("Ruin", -3, 3, 2, 2.3, 4)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(not has(text, "[FREE]") and has(text, "can't cross"), "every action starts in auto: " .. text)
reset()
-- The Move session reads the same shared terrain helpers: the barricade is a climb there.
box("Barricade", -3, 3, 2, 2.3, 2)
text = aim("move", {x = 0, y = 1, z = 4})
assert(has(text, '(+2" climb)'), "move: " .. text)
key(0)
assert(#errors == 0, table.concat(errors, "; "))
-- Without the rules on the model (an older stamp): distance only.
reset()
riderEnv.KT_SPRINT_RULES = nil
box("Ruin", -3, 3, 2, 2.3, 4)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, '4.0"') and not has(text, "can't"), "no rules on the model: " .. text)
riderEnv.KT_SPRINT_RULES = true
assert(#errors == 0, table.concat(errors, "; "))
realPrint("sprint terrain ok")
''')
    run_lua(script, "sprint terrain ok")


def test_move_node_sprint_ends_only_where_the_operative_can_be_placed():
    script = sprint_terrain_script(r'''
onLoad()
-- A 3" platform: can't end on it (Vantage higher than 2").
box("Platform", -3, 3, 3, 9, 4)
local text = aim("sprint", {x = 0, y = 1, z = 6})
assert(has(text, "can't end on Vantage higher than 2\""), text)
key(9)
assert(active() and placed == nil, "not finished on it")
reset()
-- A 1.5" platform reached as Accessible: fine, placed on top.
box("Platform", -3, 3, 3, 9, 2.5)
text = aim("sprint", {x = 0, y = 1, z = 6})
assert(has(text, '7.0"  (+1" Accessible)') and not has(text, "can't"), text)
key(9)
assert(placed and math.abs(placed[2] - 2.5) < 1e-6 and math.abs(placed[3] - 6) < 1e-6, "placed on the platform")
reset()
-- Through an enemy operative at no cost; not ending on it.
mini("foe", 0, 3)
text = aim("sprint", {x = 0, y = 1, z = 6})
assert(has(text, '6.0"') and not has(text, "Accessible") and not has(text, "can't"), text)
key(0)
placed = nil
text = aim("sprint", {x = 0, y = 1, z = 3.5})
assert(has(text, "can't end on another operative"), text)
key(9)
assert(active() and placed == nil, "not finished on the operative")
reset()
-- Turn over a low barricade (the front sweeps over it, ends clear): allowed.
box("Barricade", 0.47, 0.67, 1.27, 1.45, 2)
text = aim("turn", {x = 10, y = 1, z = 10})
assert(not has(text, "can't"), text)
click()
assert(not active() and placed, "turn done")
reset()
-- Through a wall: refused.
box("Closed door", 0.47, 0.67, 1.27, 1.45, 2)
text = aim("turn", {x = 10, y = 1, z = 10})
assert(has(text, "can't pivot through a wall"), text)
click()
assert(active(), "not turned")
reset()
-- Under an upper floor (its underside 3" up): the base is on the ground there.
box("Upper floor", -3, 3, 3, 9, 5, 4)
text = aim("sprint", {x = 0, y = 1, z = 4})
assert(has(text, '4.0"') and not has(text, "can't"), "ending under an upper floor: " .. text)
reset()
box("Upper floor", -3, 3, -3, 9, 5, 4)
text = aim("turn", {x = 10, y = 1, z = 10})
assert(not has(text, "can't"), "turning under an upper floor: " .. text)
reset()
-- A 3" pillar in the sweep (solid down to the floor): refused.
box("Pillar", 0.47, 0.67, 1.27, 1.45, 4)
text = aim("turn", {x = 10, y = 1, z = 10})
assert(has(text, "can't pivot through terrain taller than 2"), text)
reset()
-- Ending with the base over terrain: refused.
box("Barricade", 0.9, 1.3, 0.8, 1.2, 2)
text = aim("turn", {x = 10, y = 1, z = 10})
assert(has(text, "can't be placed there"), text)
reset()
-- Leap: not measured through a 3" wall; onto a 1" platform with nothing tall between: fine.
box("Wall", 0.85, 0.87, -3, 3, 4)
text = aim("leap", {x = 1.8, y = 1, z = 0})
assert(has(text, "can't Leap through terrain taller than 2\""), text)
click()
assert(active(), "no leap through the wall")
reset()
box("Platform", 1.0, 4, -3, 3, 4)
text = aim("leap", {x = 1.9, y = 1, z = 0})
assert(has(text, "can't"), "no leap onto 3 inch Vantage: " .. text)
click()
assert(active(), "not leapt up")
reset()
box("Crates", 1.0, 4, -3, 3, 2)
text = aim("leap", {x = 1.9, y = 1, z = 0})
assert(not has(text, "can't"), text)
click()
assert(placed and math.abs(placed[1] - 1.9) < 1e-6 and math.abs(placed[2] - 2) < 1e-6, "leapt onto the crates")
assert(#errors == 0, table.concat(errors, "; "))
realPrint("sprint end ok")
''')
    run_lua(script, "sprint end ok")


def test_move_node_ladder_climbs_cost_1_inch_once_per_action():
    """Universal Equipment ladders (errata 02-12) on the Move node's Move / Dash."""
    script = sprint_terrain_script(r'''
onLoad()
states.rider.stats = {Move = 16}
function moving() return (vars.KT_SHARED_MOVE_ACTIVE_Red or "") ~= "" end
function stop() if moving() then key(0) end; boxes, minis, placed = {}, {}, nil end
function back() KTSharedMoveCatcherClick(rider, "Red", true) end
-- The Move readout redraws every 2nd tick: tick a few times.
local aimOnce = aim
function aim(action, at)
    local text = aimOnce(action, at)
    for _ = 1, 3 do waits[#waits]() end
    return hud.ktmove_txt_Red or text
end
-- A 4" ruin with a ladder against it: one drag onto the top past the ladder.
local function ruin(ladderX, ladderZ0, ladderZ1)
    box("Ruin", -3, 3, 3, 10, 5)
    box("Ladder", ladderX - 0.3, ladderX + 0.3, ladderZ0, ladderZ1, 5)
end
ruin(0, 2.8, 3)
local text = aim("move", {x = 0, y = 5, z = 4.5})
assert(has(text, '5.5" / 16"') and has(text, '+1" climb (ladder)'), "ruin by its ladder: " .. text)
key(0)
-- Climbing more than 1" from the ladder: a normal climb.
stop(); ruin(2.6, 2.8, 3)
text = aim("move", {x = 0, y = 5, z = 4.5})
assert(has(text, '8.5" / 16"') and has(text, '+4" climb') and not has(text, "ladder"), "beside: " .. text)
-- The ladder must be within 1" at the END of the climb too (vertically): a 6"
-- top Vantage by a 4" ladder ends 2" above it -- no ladder, a normal 6" climb ...
stop()
box("Vantage", -3, 3, 3, 10, 7)
box("Ladder", -0.3, 0.3, 2.8, 3, 5)
text = aim("move", {x = 0, y = 7, z = 4.5})
assert(has(text, '+6" climb') and not has(text, "ladder"), "6 inch Vantage, 4 inch ladder: " .. text)
-- ... a 5" wall by the same ladder ends 1" above it: still in range, 1".
stop()
box("Wall", -3, 3, 3, 10, 6)
box("Ladder", -0.3, 0.3, 2.8, 3, 5)
text = aim("move", {x = 0, y = 6, z = 4.5})
assert(has(text, '+1" climb (ladder)'), "5 inch wall, 4 inch ladder: " .. text)
-- Standing 0.5" off the wall (not touching it): still its ladder.
stop(); ruin(0, 2.3, 2.5)
text = aim("move", {x = 0, y = 5, z = 4.5})
assert(has(text, '+1" climb (ladder)'), "ladder off the wall: " .. text)
-- A 1.5" climb onto the feature (its walls are taller): 1", not the 2" minimum.
stop()
local low = box("Ruin", -3, 3, 3, 10, 2.5)
low.getBounds = function() return {center = {x = 0, y = 3, z = 6.5}, size = {x = 6, y = 4, z = 7}} end
box("Ladder", -0.3, 0.3, 2.8, 3, 5)
text = aim("move", {x = 0, y = 2.5, z = 4.5})
assert(has(text, '+1" climb (ladder)'), "low climb: " .. text)
-- A barricade within 1" of a ladder against a ruin beside the path: normal climb.
stop()
box("Ruin", 1.3, 4, 1, 4, 5)
box("Ladder", 1.0, 1.2, 2, 2.6, 5)
box("Barricade", -3, 0.9, 2, 2.3, 2)
text = aim("move", {x = 0, y = 1, z = 4})
assert(has(text, '6.0" / 16"') and has(text, '+2" climb') and not has(text, "ladder"), "barricade: " .. text)
-- A barricade, then on up the ruin in one climb: the barricade part is normal (2"), the ruin part 1".
stop()
box("Barricade", -3, 3, 2, 2.3, 2)
box("Ruin", -3, 3, 4.5, 10, 5)
box("Ladder", -0.3, 0.3, 4.3, 4.5, 5)
text = aim("move", {x = 0, y = 5, z = 6})
assert(has(text, '9.0" / 16"') and has(text, '+3" climb (ladder)'), "barricade then ruin: " .. text)
-- Over a 3" wall by its ladder and down the other side: the drop is normal.
stop()
box("Wall", -3, 3, 3, 3.5, 4)
box("Ladder", -0.3, 0.3, 2.8, 3, 4)
text = aim("move", {x = 0, y = 1, z = 6})
assert(has(text, '8.0" / 16"') and has(text, '+1" climb (ladder) +1" drop'), "climb and drop: " .. text)
-- Once per action: two walls with ladders in one drag, the second is normal.
stop()
box("Wall A", -3, 3, 2, 2.5, 3)
box("Ladder", -0.3, 0.3, 1.8, 2, 3)
box("Wall B", -3, 3, 6, 6.5, 3)
box("Ladder", -0.3, 0.3, 5.8, 6, 3)
text = aim("move", {x = 0, y = 1, z = 8})
assert(has(text, '13.0" / 16"') and has(text, '+3" climb (ladder) +2" drop'), "two ladders, one leg: " .. text)
key(0)
-- ... and over two legs: the ladder used on the first leg, the second is normal.
text = aim("move", {x = 0, y = 1, z = 4})
assert(has(text, '5.0" / 16"') and has(text, '+1" climb (ladder)'), "first leg: " .. text)
click()
text = aim(nil, {x = 0, y = 1, z = 8})
assert(has(text, '13.0" / 16"') and has(text, '+2" climb +2" drop') and not has(text, "ladder"), "second leg: " .. text)
-- Undoing the first leg frees the ladder again.
back()
text = aim(nil, {x = 0, y = 1, z = 4})
assert(has(text, '+1" climb (ladder)'), "after undo: " .. text)
-- The next action can use a ladder again.
key(0)
text = aim("move", {x = 0, y = 1, z = 4})
assert(has(text, '+1" climb (ladder)'), "next action: " .. text)
-- Two legs: to the ladder's foot, then up: the second leg climbs by the ladder.
stop(); ruin(0, 2.8, 3)
text = aim("move", {x = 0.5, y = 1, z = 1.2})
click()
text = aim(nil, {x = 0.5, y = 5, z = 4.5})
assert(has(text, '+1" climb (ladder)'), "two legs: " .. text)
-- Moving through a free-standing ladder costs nothing; finishing on one is warned.
stop()
box("Ladder", -3, 3, 2, 2.2, 4)
text = aim("move", {x = 0, y = 1, z = 4})
assert(has(text, '4.0" / 16"') and not has(text, "climb") and not has(text, "finish on a ladder"), "through: " .. text)
text = aim(nil, {x = 0, y = 1, z = 2.5})
assert(has(text, "can't finish on a ladder"), "end on it: " .. text)
-- Ending on the ruin's top beside its ladder is fine.
stop(); ruin(0, 2.8, 3)
text = aim("move", {x = 0, y = 5, z = 4.5})
assert(not has(text, "finish on a ladder"), "top beside it: " .. text)
-- FREE mode: distance only.
key(3)
text = aim(nil, {x = 0, y = 5, z = 4.5})
assert(has(text, '[FREE] 4.5" / 16"') and not has(text, "climb"), "free: " .. text)
-- A Dash still can't climb, ladder or not.
stop()
box("Ruin", -3, 3, 1.5, 10, 5)
box("Ladder", -0.3, 0.3, 1.3, 1.5, 5)
text = aim("dash", {x = 0, y = 5, z = 2.5})
assert(has(text, "no climbing on a Dash"), "dash: " .. text)
stop()
assert(#errors == 0, table.concat(errors, "; "))
realPrint("ladders ok")
''')
    run_lua(script, "ladders ok")


def test_move_node_carries_an_unfinished_edge_trace_into_the_next_move():
    def run(interrupt):
        return r"""
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
vars, waits, hud = {}, {}, {}
local casts, clock = 0, 0
os.clock = function() clock = clock + 0.004; return clock end
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function() end,
    UI = {getXml = function() return "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3" end, setXml = function() end,
        setAttribute = function() end, setValue = function() end}}
Player = {Red = {getPointerPosition = function() return {x = 0, y = 1, z = 0} end, broadcast = function() end}}
Color = {White = {}, fromString = function()
    return {lerp = function() return {toHex = function() return "FFFFFF" end} end} end}
Wait = {time = function(fn, delay, repetitions)
    if repetitions == -1 then waits[#waits + 1] = fn end
    return #waits
end, stop = function() end, frames = function() end}
JSON = {decode = function() return {} end}
Physics = {cast = function() casts = casts + 1; return {} end}
WebRequest = {get = function() end}
function Vector(x, y, z) return {x = x, y = y, z = z} end
local crate = {type = "Generic", getPosition = function() return {x = 3, y = 1, z = 3} end,
    getBounds = function() return {center = {x = 3, y = 1, z = 3}, size = {x = 10, y = 2, z = 10}} end,
    hasTag = function() return false end, getTags = function() return {} end, getGUID = function() return "crate" end,
    getName = function() return "Crate" end, getDescription = function() return "" end}
function getAllObjects() return {crate} end
function getObjectsWithTag() return {} end
function spawnObjectData(p) end
function broadcastToColor() end
function printToColor() end
function printToAll() end
self = {getGUID = function() return "host" end, setVectorLines = function() end, addContextMenuItem = function() end}
local function model(g)
    local obj = {script_state = "", getGUID = function() return g end, getPosition = function() return {x = 0, y = 1, z = 0} end,
        getTransformForward = function() return {x = 0, y = 0, z = 1} end, getGMNotes = function() return "" end,
        getBoundsNormalized = function() return {size = {x = 1, y = 1, z = 1}} end,
        getButtons = function() return {} end, removeButton = function() end, createButton = function() end,
        editButton = function() end, positionToLocal = function(p) return {x = p[1], y = p[2], z = p[3]} end,
        getScale = function() return {x = 1, y = 1, z = 1} end, getRotation = function() return {x = 0, y = 0, z = 0} end,
        getTable = function() return {base = {x = 32, z = 32}, stats = {Move = 6, Wounds = 8}, wounds = 8} end}
    return obj
end
models = {m1 = model("m1")}
function getObjectFromGUID(g) return models[g] end
""" + node_script("move") + r"""
onLoad()
local INTERRUPT = """ + ("true" if interrupt else "false") + r"""
assert(sharedStartMove({guid = "m1", color = "Red", action = "move"}))
local loop = waits[#waits]
for i = 1, (INTERRUPT and 20 or 100000) do
    if vars.KT_MOVE_EDGES_SIG then break end
    loop()
end
if INTERRUPT then
    assert(not vars.KT_MOVE_EDGES_SIG, "trace still running when the move ends")
    assert(sharedModelEvent({guid = "m1", color = "Red", event = "number", number = 0}))
    assert(sharedStartMove({guid = "m1", color = "Red", action = "move"}))
    loop = waits[#waits]
    for i = 1, 100000 do
        if vars.KT_MOVE_EDGES_SIG then break end
        loop()
    end
end
assert(vars.KT_MOVE_EDGES_SIG, "trace finished")
print("casts=" .. casts)
"""
    def casts(interrupt):
        result = subprocess.run(
            [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
            input=run(interrupt), cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
        assert result.returncode == 0 and not result.stderr, result.stderr[-2000:]
        return int(result.stdout.split("casts=")[1].split()[0])
    whole, split = casts(False), casts(True)
    # The interrupted trace is continued, not restarted: the same trace work,
    # plus the second move's first preview.
    assert whole > 200 and split < whole + 40, (whole, split)


def test_nodes_offer_only_refresh():
    script = r"""
local items = {}
self = {addContextMenuItem = function(name, fn) items[name] = fn end}
Wait = {time = function() return 1 end, stop = function() end}
""" + node_script("targeting") + r"""
onLoad()
local names = {}
for name in pairs(items) do names[#names + 1] = name end
assert(#names == 1 and items["Check for update"], table.concat(names, ", "))
print("menu ok")
"""
    run_lua(script, "menu ok")


def test_node_updater_announces_a_newer_node_and_never_replaces_itself():
    updater = (CONFIG / "defaults" / "tts-script" / "shared-node-updater.lua").read_text(encoding="utf-8")
    assert "setLuaScript" not in updater, "TTS 2.0 stops an object replacing its own logic"
    script = r'''
KT_SHARED_MANIFEST_URL = "https://example.test/scripts/move-node/manifest.json"
KT_SHARED_ROLE, KT_SHARED_VERSION = "move", "old"
local requests, timers = {}, {}
local manifestVersion = "old"
self = {addContextMenuItem = function() end}
WebRequest = {get = function(url, cb) requests[#requests + 1] = url
    assert(url:find("manifest.json?t=", 1, true), "only the manifest is read: " .. url)
    return cb({response_code = 200, text = "manifest"})
end}
JSON = {decode = function() return {schema = 1, move = {file = "move.lua", version = manifestVersion}} end}
Wait = {time = function(cb) timers[#timers + 1] = cb; return #timers end, stop = function() end}
local said = {}
function printToColor(m) said[#said + 1] = m end
function printToAll(m) said[#said + 1] = m end
''' + updater + r'''
onLoad()
assert(#requests == 0 and #timers == 1, "nothing is requested during the load, one delayed check is scheduled")
timers[1]()
sharedCheckOnFirstUse()
assert(#requests == 1 and #said == 0, "after load: one quiet check, same version: nothing said")
sharedCheckUpdates("Red")
assert(#requests == 2 and said[#said]:find("Already up to date", 1, true), "Check for update reports")
manifestVersion = "new"
sharedCheckUpdates()
assert(#requests == 3 and said[#said]:find("A newer node (new) is published", 1, true), said[#said])
print("updater ok")
'''
    run_lua(script, "updater ok")


def test_saved_objects_compile():
    for name, script in (("extender", tts_saved_objects.build_extender_board(CONFIG, "main")["LuaScript"]),
                         ("move", node_script("move")), ("targeting", node_script("targeting"))):
        run_lua(f"assert(load({lua_long(script.replace('!=', '~='))}))\nprint('{name} ok')", f"{name} ok")


def test_acc_spawner_points_cards_at_the_acc_card_tools():
    spawner = (CONFIG / "defaults" / "tts-script" / "team-spawner-clean-script.lua").read_text(encoding="utf-8")
    main_tools = shared_tools.CARD_TOOLS_URL
    box = '{"Name":"Bag","LuaScript":"KT_CARD_TOOLS_URL = \\"' + main_tools + '\\"","Other":"' + main_tools + 'x"}'
    main_tools = shared_tools.published_url("main") + "scripts/card-tools/"
    box = box.replace(shared_tools.CARD_TOOLS_URL, main_tools)
    acc_tools = shared_tools.published_url("acc") + "scripts/card-tools/"
    assert acc_tools.endswith("/refs/heads/acc/output/_generic-tts-objects/scripts/card-tools/")
    for branch, expected in (("acc", acc_tools), ("main", main_tools)):
        manifest = tts_saved_objects.spawner_header(branch, "v").split("\n")[1]
        run_lua(f"""
SPAWNER_REPO_BASE_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/{branch}"
{manifest}
local spawned
WebRequest = {{get = function(url, cb) cb({{is_error = false, response_code = 200, text = {lua_long(box)}}}) end}}
Physics = {{cast = function() return {{}} end}}
function spawnObjectJSON(p) spawned = p.json; return {{}} end
function Vector(x, y, z) return setmetatable({{x = x, y = y, z = z}}, {{__add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end}}) end
Player = {{White = {{broadcast = function() end}}}}
self = {{getPosition = function() return Vector(0, 1, 0) end}}
assert(load({lua_long(spawner.replace('!=', '~='))}))()
spawnTeam({{name = "Kasrkin", url = "x"}}, "White")
assert(spawned:find({lua_long(expected)}, 1, true), spawned)
local count, from = 0, 1
while true do
    local a, b = spawned:find({lua_long(expected)}, from, true)
    if not a then break end
    count, from = count + 1, b + 1
end
assert(count == 2, count)
print("{branch} ok")
""", f"{branch} ok")


def test_hud_keeps_rich_text_out_of_the_global_ui():
    """Global.UI.getXml() returns values unescaped: rich text in a HUD row broke every
    later getXml -> setXml (ours and the base table's datacard overlay)."""
    hud = (CONFIG / "defaults" / "tts-script" / "kt-hud.lua").read_text(encoding="utf-8")
    table_xml = ('<Panel id="fr_info_panel">\n  <Text id="a">Hi</Text>\n'
                 '  <Text id="b"><font=Bold><Mark=#FF000080>Ork</Mark></font> <b>x</b></Text>\n</Panel>\n'
                 '<Panel id="ktmove_hud" class="ktmove_hud_v3">\n  <VerticalLayout>\n'
                 '    <Text id="ktmove_txt_Blue" active="true"><color=#56a5ff>Reposition</color>\n'
                 '<color=#FFFFFF><color=#33D84C>Move complete: 6" used.</color></color></Text>\n'
                 '  </VerticalLayout>\n</Panel>\n<Panel id="after"></Panel>')
    run_lua(f"""
local xml, values, attrs, vars = {lua_long(table_xml)}, {{}}, {{}}, {{}}
Global = {{UI = {{
    getXml = function() return xml end,
    setXml = function(x) xml = x end,
    setValue = function(id, v) values[id] = v end,
    setAttribute = function(id, k, v) attrs[id .. "." .. k] = v end,
}}, setVar = function(k, v) vars[k] = v end, getVar = function(k) return vars[k] end}}
Color = {{fromString = function(c) return {{lerp = function(self) return self end, toHex = function() return "56A5FF" end}} end, White = {{}}}}
Player = {{Blue = {{}}}}
local waits = {{}}
Wait = {{frames = function() end, time = function(f) waits[#waits + 1] = f end}}
{hud}
ktHud("Blue", {{type = "Charge", text = "4.0\\" / 8\\"", notes = {{{{text = "Not in control range & alone", color = "FF9F1A"}}}}, shared = true}})
assert(not xml:find("<color", 1, true), xml)
assert(xml:find('<Text id="b">Ork x</Text>', 1, true), xml)
assert(xml:find('<Panel id="fr_info_panel">', 1, true) and xml:find('<Panel id="after"></Panel>', 1, true), xml)
local _, panels = xml:gsub('<Panel id="ktmove_hud"', "")
assert(panels == 1 and xml:find("ktmove_hud_v4 ktmove_hud_v3", 1, true), xml)
assert(values["ktmove_txt_Blue_1"] == "Charge" and attrs["ktmove_txt_Blue_1.color"] == "#56A5FF")
assert(values["ktmove_txt_Blue_2"] == '4.0" / 8"' and attrs["ktmove_txt_Blue_2.color"] == "#FFFFFF")
assert(values["ktmove_txt_Blue_3"] == "Not in control range and alone" and attrs["ktmove_txt_Blue_3.color"] == "#FF9F1A")
assert(attrs["ktmove_txt_Blue_4.active"] == "false")
local lines = ktHudLines("<color=#FFFFFF>Heavy cover  <color=#FF9F1A>(Not a valid target)</color></color>", "#000000")
assert(#lines == 2 and lines[1].text == "Heavy cover" and lines[2].color == "#FF9F1A")
for _, v in pairs(values) do assert(not v:find("<", 1, true), v) end
ktHudHide("Blue", true)
assert(attrs["ktmove_txt_Blue_1.active"] == "false")
print("hud ok")
""", "hud ok")


def test_command_node_stamps_the_model_facing_block():
    from pipeline.utils.ktui_model_script import compose_command_node_loader
    loader = compose_command_node_loader(CONFIG)
    model = loader.split("KT_NODE_MODEL = [", 1)[1].split("KT_NODE_MOVE = [", 1)[0]
    assert "-- START KT_MODEL_FACING" in model and "-- START KTUI_EXTENDER_BASE" in model, \
        "the node sets kt_front; the facing block turns the base ring and UI with it"


def test_model_base_keeps_the_npo_tag_on_load():
    base = (CONFIG / "defaults" / "tts-script" / "kt-model-base.lua").read_text(encoding="utf-8")
    set_tags = base.index("self.setTags(tags)")
    assert 'local npo = self.hasTag("NPO")' in base[set_tags - 200:set_tags]
    assert 'if npo then self.addTag("NPO") end' in base[set_tags:set_tags + 200]


def test_burn_marker_zone_lists_operatives_closest_first():
    features = ktui_model_script.compose_model_features(CONFIG, {"Burn"})
    assert "/refs/heads/main/output/nobz-mob/tokens/nobz-mob-burn.png" in features
    # The model's own HUD (KT_ACTION_BUTTONS carries kt-hud.lua).
    features = (CONFIG / "defaults" / "tts-script" / "kt-hud.lua").read_text(encoding="utf-8") + "\n" + features
    script = r'''
local function noChat() error("feedback must go to the HUD, not the chat") end
broadcastToColor, broadcastToAll, printToColor, printToAll = noChat, noChat, noChat, noChat
local rows, globalXml, lines, loops = {}, "ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3 kttip_hud_v4 kttip_hud_v3", nil, {}
Global = {UI = {getXml = function() return globalXml end, setXml = function(x) globalXml = x end,
    setAttribute = function() end, setValue = function(id, v) rows[id] = v end},
    getVar = function(k) return rows["var:" .. k] end, setVar = function(k, v) rows["var:" .. k] = v end}
local decals = {{name = "someone else's", url = "x"}}
Global.getDecals = function() return decals end
Global.setDecals = function(d) decals = d end
local function burnDecal()
    for _, d in ipairs(decals) do if d.name == "KTBurn_bossRed" then return d end end
end
dofile("tests/hud-test-shim.lua"); ktHudTestShim(Global.UI)
Color = {fromString = function() return nil end}
Wait = {time = function(fn) loops[#loops + 1] = fn; return #loops end, stop = function(id) loops[id] = nil end,
    frames = function(fn) fn() end}
WebRequest = {get = function() end}
function Vector(x, y, z) return {x = x, y = y, z = z} end
local pointer = {x = 0, y = 1, z = 10}
Player = {Red = {color = "Red", getPointerPosition = function() return pointer end}}
-- 32mm bases (0.63"); the shooter at the origin facing +z.
local function mini(guid, name, x, z)
    local o = {guid = guid, highlighted = false}
    o.getGUID = function() return guid end
    o.getName = function() return name end
    o.getPosition = function() return {x = x, y = 1, z = z} end
    o.getRotation = function() return {x = 0, y = 0, z = 0} end
    o.getTable = function() return {base = {x = 32, z = 32}} end
    o.getBounds = function() return {center = {x = x, y = 1.5, z = z}, size = {x = 1.26, y = 1, z = 1.26}} end
    o.highlightOn = function(c) o.highlighted, o.highlightColor = true, c end
    o.highlightOff = function() o.highlighted = false end
    return o
end
local shooter = mini("boss", "[FF5500]E[-] {8/8} Skorcha Boss", 0, 0)
local near = mini("near", "[FF5500]C[-] {8/8} Near", 0.4, 2.5)
local far = mini("far", "Far", -0.3, 5.5)
local beside = mini("beside", "Beside", 4, 3)
local all = {shooter, near, far, beside}
function getObjectsWithTag(tag) assert(tag == "KTUIMini"); return all end
-- A wall at z = 3 between the shooter and Far: Heavy, 1"+ from both bases.
local wall = {type = "Generic", getName = function() return wallName end, getDescription = function() return "" end,
    getTags = function() return {} end, getGUID = function() return "wall" end}
wallName = "Heavy Wall"
Physics = {cast = function(c)
    if c.direction.y == -1 then return {} end
    local from, to = c.origin.z, c.origin.z + c.direction.z
    if math.min(from, to) < 3 and math.max(from, to) > 3 then
        local s = (3 - c.origin.z) / c.direction.z
        local x = c.origin.x + c.direction.x * s
        if wallMaxX and x > wallMaxX then return {} end
        return {{hit_object = wall, point = {x = x, y = c.origin.y, z = 3}}}
    end
    return {}
end}
function getObjectFromGUID(guid) for _, o in ipairs(all) do if o.guid == guid then return o end end end
-- The block runs on the shooter itself.
self = shooter
local items, ring = {}, {points = {}, color = {1, 1, 1}}
self.addContextMenuItem = function(name, fn) items[name] = fn end
self.positionToLocal = function(p) return p end
self.getScale = function() return {x = 1, y = 1, z = 1} end
self.getVectorLines = function() return lines end
self.setVectorLines = function(l) lines = l end
lines = {ring}
function refreshVectors() lines = {ring} end
state = {info = {weapons = {{stats = {WR = "Range 6\", Burn*"}}}}}
local buttons = {}
self.getButtons = function()
    local out = {}
    for i, b in ipairs(buttons) do out[i] = {index = i - 1, click_function = b.click_function, label = b.label} end
    return out
end
self.createButton = function(b) buttons[#buttons + 1] = b end
self.removeButton = function(i) table.remove(buttons, i + 1) end
self.editButton = function(e) for k, v in pairs(e) do if k ~= "index" then buttons[e.index + 1][k] = v end end end
''' + features + r'''
assert(#KT_MODEL_FEATURES == 1 and KT_MODEL_FEATURES[1].weaponRule == "Burn")
KT_UI_PARTS = {}
assert(load(KT_MODEL_FEATURES[1].block))()
onLoad()
-- A small Burn token on the health bar (KT_UI_PARTS) starts it too.
assert(#KT_UI_PARTS == 1 and KT_UI_PARTS[1].assets[1].name == "kt_burn_icon")
local bar = KT_UI_PARTS[1].xml('<HorizontalLayout spacing="3" width="100" height="30">')
assert(bar:find('onClick="ktBurnUiClick"', 1, true) and bar:find('image="kt_burn_icon"', 1, true), bar)
local function startBurn(color) items.Burn(color) end
local function tick() for _, fn in pairs(loops) do fn() end end
startBurn("Red")
tick()
-- Aimed 10" away: clamped so the marker is wholly within 6" of the base edge.
local maxD = 32 / 25.4 / 2 + 6 - 20 / 25.4
assert(lines and #lines == 4 and lines[1] == ring, "its own ring + marker circle + two side lines")
local c = lines[2].points[1]
assert(math.abs(c[3] - 20 / 25.4 - maxD) < 1e-6, "clamped marker: " .. c[3])
assert(near.highlighted and far.highlighted and not beside.highlighted and not shooter.highlighted)
assert(far.highlightColor[1] == 0.7 and near.highlightColor[1] == 1, "obscured targets in their own colour while aiming")
-- The Burn token's picture lies under the marker (a decal: no collider), 40mm across.
local decal = burnDecal()
assert(decal and decal.url:find("/output/nobz-mob/tokens/nobz-mob-burn.png", 1, true), "token decal")
assert(math.abs(decal.position[3] - c[3] + 20 / 25.4) < 1e-6 and math.abs(decal.scale[1] - 40 / 25.4) < 1e-6)
assert(#decals == 2 and decals[1].name == "someone else's", "other decals kept")
assert(rows.kttip_txt_Red:find("2 operatives in the burn zone", 1, true), rows.kttip_txt_Red)
-- A small transparent button follows the cursor and catches the click.
assert(#buttons == 1 and buttons[1].click_function == "ktBurnClick" and buttons[1].color[4] == 0)
assert(buttons[1].label == "Red" and buttons[1].width == 2 * 450 and buttons[1].position[3] == 10, "at the cursor")
pointer = {x = 0, y = 1, z = 11}
tick()
assert(#buttons == 1 and buttons[1].position[3] == 11, "moved with the cursor, not recreated")
pointer = {x = 0, y = 1, z = 10}
-- Click: everyone sees the targets, closest first, names without order/wounds; the zone goes.
ktBurnClick(self, "Red", false)
local shown = rows.ktmove_txt_Red
assert(shown:find("Burn\nNear\nFar (obscured)", 1, true) and not shown:find('"', 1, true), shown)
assert(not near.highlighted and not far.highlighted and #lines == 1 and lines[1] == ring and #buttons == 0, "applied: zone removed, own ring back")
assert(not burnDecal() and #decals == 1, "the token picture goes too")
pointer = {x = 4, y = 1, z = 3}
tick()
assert(not beside.highlighted, "nothing follows the cursor after applying")
-- Another player's click on the button does nothing.
ktBurnClick(self, "Blue", false)
-- Aiming at the side: only that operative; 0 cancels.
startBurn("Red")
tick()
assert(beside.highlighted and not near.highlighted, "zone follows the marker")
onScriptingButtonDown(10, "Red")
assert(not beside.highlighted and rows.kttip_txt_Red:find("Burn cancelled", 1, true))
-- A Light wall doesn't obscure.
wallName = "Light Wall"
startBurn("Red")
pointer = {x = 0, y = 1, z = 10}
tick()
ktBurnClick(self, "Red", false)
assert(rows.ktmove_txt_Red:find("Burn\nNear\nFar", 1, true) and not rows.ktmove_txt_Red:find("obscured", 1, true), rows.ktmove_txt_Red)
pointer = {x = 4, y = 1, z = 3}
-- A short Heavy wall that only one line (from the shooter's left, past the
-- target's left side) passes through: obscured all the same.
wallName, wallMaxX = "Heavy Wall", -0.6
startBurn("Red")
pointer = {x = 0, y = 1, z = 10}
tick()
ktBurnClick(self, "Red", false)
assert(rows.ktmove_txt_Red:find("Far (obscured)", 1, true), rows.ktmove_txt_Red)
wallMaxX = nil
pointer = {x = 4, y = 1, z = 3}
-- The health-bar button: left-click starts, right-click cancels.
ktBurnUiClick({color = "Red"}, "-1")
tick()
assert(#buttons == 1, "started from the health bar")
ktBurnUiClick({color = "Red"}, "-2")
assert(#buttons == 0)
-- Right-click cancels too.
startBurn("Red")
tick()
ktBurnClick(self, "Red", true)
assert(not beside.highlighted and #buttons == 0 and #lines == 1 and rows.kttip_txt_Red:find("Burn cancelled", 1, true))
print("burn ok")
'''
    run_lua(script, "burn ok")



def test_load_stats_installs_team_features_on_operatives_that_need_them():
    """KT_MODEL_FEATURES blocks (KT_BURN), appended after the generic card loader,
    go onto operatives with the weapon rule and stay up to date; others never get them."""
    loader = (CONFIG / "defaults" / "tts-script" / "datacard-load-stats.lua").read_text(encoding="utf-8")
    features = ktui_model_script.features_lua([("weaponRule", "Burn", "-- START KT_BURN --\nburn v2\n-- END KT_BURN --")])
    run_lua(f"""
JSON = {{encode = function() return "{{}}" end, decode = function() return {{}} end}}
Player, Color = {{}}, {{}}
function broadcastToColor() end
local env = setmetatable({{KTUI_MODELSCRIPT = 'KT_MODELSCRIPT_VERSION = "v1"\\nmodel',
    KTUI_MODELSCRIPT_VERSION = "v1", MOVE_TOOL_CODE = "-- START KT_TOOLS --\\nconnector\\n-- END KT_TOOLS --",
    self = {{getGMNotes = function() return '{{"keywords":["NOB"]}}' end}}}}, {{__index = _G}})
assert(load({lua_long(loader.replace('!=', '~='))}, "card", "t", env))()
-- Only the card that needs a feature appends its installer after the loader.
assert(load({lua_long(features)}, "features", "t", env))()
local function mini(script)
    local m = {{tags = {{KTUIMini = true, KTUIMiniDatacard = true}}, reloads = 0, script = script}}
    function m.hasTag(t) return m.tags[t] end
    function m.addTag(t) m.tags[t] = true end
    function m.getVar() return "v1" end
    function m.getLuaScript() return m.script end
    function m.setLuaScript(s) m.script = s end
    function m.reload() m.reloads = m.reloads + 1 end
    function m.call() end
    function m.getName() return "" end
    function m.setName() end
    return m
end
local current = 'KT_MODELSCRIPT_VERSION = "v1"\\nmodel\\n\\n-- START KT_TOOLS --\\nconnector\\n-- END KT_TOOLS --'
local skorcha = {{weapons = {{{{name = "Skorcha", stats = {{WR = "Range 6\\", Burn*"}}}}}}, stats = {{}}}}
local boss = mini(current .. "\\n\\n-- START KT_BURN --\\nburn v1\\n-- END KT_BURN --")
env.diffAndApply(boss, skorcha, "White")
assert(boss.reloads == 1 and boss.script:find("burn v2", 1, true) and not boss.script:find("burn v1", 1, true), boss.script)
env.diffAndApply(boss, skorcha, "White")
assert(boss.reloads == 1, "current block: no re-stamp")
local nob = mini(current)
env.diffAndApply(nob, {{weapons = {{{{name = "Choppa", stats = {{WR = "Lethal 5+"}}}}}}, stats = {{}}}}, "White")
assert(nob.reloads == 0 and not nob.script:find("KT_BURN", 1, true), "no Burn weapon: no block")
print("features ok")
""", "features ok")


def test_kasrkin_skill_at_arms_per_operative_and_option_cards():
    """A token on the health bar (or right-click) switches an option for that one
    operative, greyed out when off; an option card's "All my Kasrkin" switches it for
    all of that player's Kasrkin. Light 'Em Up = Severe on ranged weapons, For Cadia!
    = +1 Atk on melee weapons (max 4), each undone exactly, also when both are on;
    Load stats in between gets them again."""
    from pipeline.steps import tts_impl
    features = ktui_model_script.compose_model_features(CONFIG, {"KASRKIN"})
    assert "KT_SKILL_AT_ARMS" in features and "KT_BURN" not in features
    card = tts_impl._card_scripts("kasrkin", CONFIG)
    assert set(card) == {f"kasrkin-skill-at-arms-card{i}" for i in (2, 3, 4, 5)}
    deck = {"Nickname": "Faction Rules", "ContainedObjects": [
        {"Nickname": "kasrkin-skill-at-arms-card1", "LuaScript": "updater"},
        {"Nickname": "kasrkin-skill-at-arms-card5", "LuaScript": "updater"}]}
    tts_impl._add_card_scripts(deck, card)
    assert deck["ContainedObjects"][0]["LuaScript"] == "updater"
    cadia_card = deck["ContainedObjects"][1]["LuaScript"]
    assert cadia_card.startswith("updater\n\nKT_SAA_KEY = \"cadia\"\nKT_SAA_LABEL = \"For Cadia!\"\n")
    run_lua(features + "\nCADIA_CARD = " + lua_long(cadia_card[len("updater"):]) + r"""
local hud
local all = {}
local function mini(name, owner, team, weaponList, desc)
    local env = setmetatable({}, {__index = _G})
    local obj = {items = {}, desc = desc, saves = 0}
    env.state = {owner = owner, info = {categories = {"OPERATIVE", team}, weapons = weaponList}}
    env.KT_UI_PARTS = {}
    obj.attrs = {}
    env.self = {addContextMenuItem = function(label, fn) obj.items[label] = fn end,
        getName = function() return "[FF5500]C[-] {8/8} " .. name end,
        getDescription = function() return obj.desc end, setDescription = function(d) obj.desc = d end,
        UI = {setAttribute = function(id, k, v) obj.attrs[id .. "." .. k] = v end}}
    env.saveState = function() obj.saves = obj.saves + 1 end
    env.ktHud = function(color, msg) hud = msg end
    obj.env = env
    obj.getTable = function() return env.state end
    obj.call = function(fn, params) return env[fn](params) end
    all[#all + 1] = obj
    return obj
end
function getObjectsWithTag(tag) assert(tag == "KTUIMini"); return all end
local desc = "[31B32B]Weapons[-]\n[1E87FF]R[-] Hot-shot lasgun\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 3/4\n\n"
    .. "[1E87FF]R[-] Bolt pistol\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 3/4\n[84E680]WR[-]: Range 8\"\n\n"
    .. "[F4641D]M[-] Fists\n[84E680]ATK[-] 3 [84E680]HIT[-] 4+ [84E680]DMG[-] 2/3\n\n"
    .. "[F4641D]M[-] Chainsword\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 4/5"
local function guns() return {
    {name = "[1E87FF]R[-] Hot-shot lasgun", stats = {ATK = "4", WR = ""}},
    {name = "[1E87FF]R[-] Bolt pistol", stats = {ATK = "4", WR = "Range 8\""}},
    {name = "[F4641D]M[-] Fists", stats = {ATK = "3", WR = ""}},
    {name = "[F4641D]M[-] Chainsword", stats = {ATK = "4", WR = ""}}} end
local a = mini("KASRKIN GUNNER", "me", "KASRKIN", guns(), desc)
local b = mini("KASRKIN MEDIC", "me", "KASRKIN", guns(), desc)
local theirs = mini("KASRKIN SNIPER", "them", "KASRKIN", guns(), desc)
local other = mini("VETERAN", "me", "VETERAN GUARDSMEN", guns(), desc)
for _, m in ipairs(all) do
    if m ~= other then assert(load(KT_MODEL_FEATURES[1].block, "saa", "t", m.env))(); m.env.onLoad() end
end
-- Four tokens on top of the health bar, all greyed out (off).
local part = a.env.KT_UI_PARTS[1]
assert(#part.assets == 4 and part.assets[3].url:find("kasrkin-for-cadia.png", 1, true))
local xml = part.xml('<Panel><HorizontalLayout spacing="3" width="60" height="30" offsetXY="0 0"></HorizontalLayout></Panel>')
local _, images = xml:gsub('<Image id="kt_saa_', "")
assert(images == 4 and xml:find('id="kt_saa_strike" image="kt_saa_strike_icon" color="#5A5A5A99"', 1, true), xml)
-- A token: that operative only.
a.env.ktSaaUiClick({color = "Red"}, "-1", "kt_saa_strike")
assert(a.env.state.kt_reposition_bonus == 1 and b.env.state.kt_reposition_bonus == nil)
assert(a.attrs["kt_saa_strike.color"] == "#FFFFFF" and b.attrs["kt_saa_strike.color"] == nil)
assert(hud.text == "Strike Fast on: KASRKIN GUNNER", hud.text)
-- For Cadia! on A: +1 Atk on melee weapons below 4, data and description.
a.items["Skill: For Cadia!"]("Red")
local w = a.env.state.info.weapons
assert(w[3].stats.ATK == "4" and w[4].stats.ATK == "4" and w[1].stats.ATK == "4")
assert(a.desc:find("Fists\n[84E680]ATK[-] 4 [84E680]HIT[-] 4+", 1, true), a.desc)
assert(hud.notes[1] == "Strike Fast: on")
-- Light 'Em Up on A too, then For Cadia! off: Severe stays, Atk back.
a.env.ktSaaUiClick({color = "Red"}, "-1", "kt_saa_light")
assert(w[1].stats.WR == "Severe" and w[2].stats.WR == "Range 8\", Severe" and w[3].stats.WR == "")
assert(a.desc:find("Hot-shot lasgun\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 3/4\n[84E680]WR[-]: Severe\n", 1, true), a.desc)
a.items["Skill: For Cadia!"]("Red")
assert(w[3].stats.ATK == "3" and a.desc:find("Fists\n[84E680]ATK[-] 3 [84E680]HIT", 1, true), a.desc)
assert(a.desc:find("[84E680]WR[-]: Range 8\", Severe", 1, true))
a.items["Skill: Light 'Em Up"]("Red")
assert(a.desc == desc, a.desc)
-- Load stats while Light 'Em Up is on: fresh weapons get it again on load.
a.items["Skill: Light 'Em Up"]("Red")
a.env.state.info.weapons = guns(); a.desc = desc
a.env.onLoad()
assert(a.env.state.info.weapons[1].stats.WR == "Severe" and a.desc:find("WR[-]: Severe", 1, true))
a.items["Skill: Light 'Em Up"]("Red")
assert(a.desc == desc and a.env.state.info.weapons[1].stats.WR == "", a.desc)
-- The For Cadia! card: all of the clicking player's Kasrkin, not the opponent's.
Player = {Red = {steam_id = "me"}}
local cardEnv = setmetatable({}, {__index = _G})
local cardItems = {}
cardEnv.self = {addContextMenuItem = function(label, fn) cardItems[label] = fn end}
assert(load(CADIA_CARD, "card", "t", cardEnv))()
cardEnv.onLoad()
cardItems["All my Kasrkin: on"]("Red")
assert(a.env.state.kt_skill_at_arms.cadia and b.env.state.kt_skill_at_arms.cadia)
assert(theirs.env.state.kt_skill_at_arms.cadia == nil and b.env.state.info.weapons[3].stats.ATK == "4")
assert(b.attrs["kt_saa_cadia.color"] == "#FFFFFF" and hud.text == "For Cadia! on for 2 Kasrkin", hud.text)
cardItems["All my Kasrkin: off"]("Red")
assert(b.env.state.kt_skill_at_arms.cadia == nil and b.desc == desc and a.env.state.kt_reposition_bonus == 1)
-- Not the owner of any Kasrkin and two owners on the table (mirror match): nothing changes.
local said
Player.Green = {steam_id = "nobody", broadcast = function(msg) said = msg end}
cardItems["All my Kasrkin: on"]("Green")
assert(a.env.state.kt_skill_at_arms.cadia == nil and said:find("None of the Kasrkin are yours", 1, true), said)
-- One owner on the table (models loaded from another seat): those are used.
theirs.env.state.owner = "me"
cardItems["All my Kasrkin: on"]("Green")
assert(theirs.env.state.kt_skill_at_arms.cadia and a.env.state.kt_skill_at_arms.cadia)
cardItems["All my Kasrkin: off"]("Green")
-- A model with an older block (no ktSkillAtArmsSet): told to Load stats again.
b.env.ktSkillAtArmsSet = nil
said = nil
cardItems["All my Kasrkin: on"]("Green")
assert(said == "1 Kasrkin have an older script: use Load stats on them again.", tostring(said))
print("skill at arms ok")
""", "skill at arms ok")


def test_pyromortis_level_sets_apl_and_damage():
    """LoD Pyromortis on the model: level 2+ = APL 3, level 4 = +1 to both Dmg stats,
    in the stats and the description, undone exactly; a Load stats in between
    (fresh stats) gets the effects again."""
    features = ktui_model_script.compose_model_features(CONFIG, {"LEGION OF THE DAMNED"})
    assert "KT_PYROMORTIS" in features and "KT_SKILL_AT_ARMS" not in features
    run_lua(features + r"""
local desc = "[D36B3E][[84E680]APL[-] [ffffff]2[-]] [[84E680]MOVE[-] [ffffff]6\"[-]]\n[31B32B]Weapons[-]\n"
    .. "[1E87FF]R[-] Boltgun\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 3/4\n\n"
    .. "[F4641D]M[-] Spectral weapons\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 3/4\n[84E680]WR[-]: Brutal"
local obj = {desc = desc, saves = 0, refreshes = 0}
local env = setmetatable({}, {__index = _G})
local function fresh() return {stats = {APL = 2, Move = 6}, operative_counter_pyromortis = {current = 1},
    info = {weapons = {{name = "[1E87FF]R[-] Boltgun", stats = {DMG = "3/4"}},
        {name = "[F4641D]M[-] Spectral weapons", stats = {DMG = "3/4", WR = "Brutal"}}}}} end
env.state = fresh()
env.self = {getDescription = function() return obj.desc end, setDescription = function(d) obj.desc = d end}
env.saveState = function() obj.saves = obj.saves + 1 end
env.refreshUI = function() obj.refreshes = obj.refreshes + 1 end
assert(load(KT_MODEL_FEATURES[1].block, "pyro", "t", env))()
local st = function() return env.state end
local function at(level) st().operative_counter_pyromortis.current = level; env.refreshUI() end
at(1)
assert(st().stats.APL == 2 and obj.desc == desc and obj.saves == 0 and obj.refreshes == 1)
at(2)
assert(st().stats.APL == 3 and obj.desc:find("APL[-] [ffffff]3[-]", 1, true), obj.desc)
assert(st().info.weapons[1].stats.DMG == "3/4")
at(4)
assert(st().info.weapons[1].stats.DMG == "4/5" and st().info.weapons[2].stats.DMG == "4/5")
assert(obj.desc:find("Boltgun\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 4/5\n", 1, true), obj.desc)
assert(obj.desc:find("Spectral weapons\n[84E680]ATK[-] 4 [84E680]HIT[-] 3+ [84E680]DMG[-] 4/5\n", 1, true), obj.desc)
at(4)
assert(st().info.weapons[1].stats.DMG == "4/5", "applied once")
at(3)
assert(st().info.weapons[1].stats.DMG == "3/4" and st().stats.APL == 3)
at(1)
assert(st().stats.APL == 2 and obj.desc == desc, obj.desc)
-- Load stats at level 4: fresh stats and description, the effects come back.
at(4)
env.state = fresh(); env.state.operative_counter_pyromortis.current = 4
env.state.kt_pyromortis = {apl = {orig = 2, applied = 3}, dmg = {["1"] = {orig = "3/4", applied = "4/5"}}}
obj.desc = desc
env.refreshUI()
assert(st().stats.APL == 3 and st().info.weapons[2].stats.DMG == "4/5", tostring(st().stats.APL))
assert(obj.desc:find("APL[-] [ffffff]3[-]", 1, true) and obj.desc:find("DMG[-] 4/5\n\n", 1, true), obj.desc)
print("pyromortis ok")
""", "pyromortis ok")


def test_burn_lives_on_the_model_not_the_shared_tools():
    """Burn is the model's own KT_BURN block (only operatives with a Burn weapon get
    the item); the connector and the Targeting node carry none of it."""
    for name in ("kt-tools-connector.lua", "shared-targeting-node.lua"):
        assert "burn" not in (CONFIG / "defaults" / "tts-script" / name).read_text(encoding="utf-8").lower()
    features = ktui_model_script.compose_model_features(CONFIG, {"Burn"})
    for weapons, expected in (('{{stats = {WR = "Range 6\\", Saturate, Burn*"}}}', "true"), ("{{stats = {WR = \"Lethal 5+\"}}}", "false")):
        run_lua(features + f"""
local items = {{}}
self = {{addContextMenuItem = function(name) items[name] = true end, getGUID = function() return "m" end}}
state = {{info = {{weapons = {weapons}}}}}
assert(load(KT_MODEL_FEATURES[1].block))()
onLoad()
assert((items["Burn"] == true) == {expected}, "Burn item")
print("ok")
""", "ok")


def test_hud_newest_message_replaces_the_players_other_row():
    hud = (CONFIG / "defaults" / "tts-script" / "kt-hud.lua").read_text(encoding="utf-8")
    run_lua(f"""
local rows, vars = {{}}, {{}}
Global = {{UI = {{getXml = function() return "ktmove_hud_v5 kttip_hud_v4" end, setXml = function() end,
    setAttribute = function() end, setValue = function(id, v) rows[id] = v end}},
    getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end}}
dofile("tests/hud-test-shim.lua"); ktHudTestShim(Global.UI)
Player = {{Red = {{}}, Blue = {{}}}}
Color = {{fromString = function() return nil end}}
Wait = {{time = function() end, frames = function() end}}
{hud}
local function shown(id) return rows[id] ~= nil and rows[id] ~= " " end
-- A move readout (shared), then a button hint (private) in the same spot: the hint replaces it.
ktHud("Red", {{type = "Move", text = '2.0" / 6"', shared = true}})
ktHud("Blue", {{type = "Move", text = '1.0" / 6"', shared = true}})
ktHud("Red", {{type = "Shoot", text = "Select a target", seconds = 4}})
assert(shown("kttip_txt_Red") and not shown("ktmove_txt_Red"), "the hint replaced Red's readout")
assert(shown("ktmove_txt_Blue"), "other players are untouched")
-- The readout changes again: it replaces the hint.
ktHud("Red", {{type = "Move", text = '2.5" / 6"', shared = true}})
assert(shown("ktmove_txt_Red") and not shown("kttip_txt_Red"), "the newest message wins")
print("hud ok")
""", "hud ok")

