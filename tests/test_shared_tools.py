"""KT Move / KT Targeting nodes, their self-updater, the KT_TOOLS model parts and
the extender board's embedded shared-tools fallback (Lua run with fengari)."""
import json
import shutil
import subprocess

import pytest

from pipeline.steps import tts_impl
from pipeline.utils import shared_tools, tts_saved_objects
from pipeline.utils.ktui_model_script import compose_extender_static
from tools.build_command_node import ROOT

CONFIG = ROOT / "config"
MAIN = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main"
pytestmark = pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")


def lua_long(text):
    equals = "="
    while f"]{equals}]" in text:
        equals += "="
    return f"[{equals}[{text}]{equals}]"


def run_lua(script, expected):
    result = subprocess.run(
        [shutil.which("npx"), "--yes", "--package=fengari-node-cli", "fengari", "-"],
        input=script, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True,
    )
    assert result.stdout.strip() == expected, result.stderr
    assert not result.stderr


def node_script(role):
    return tts_saved_objects.build_shared_node_save(CONFIG, "main", role)["ObjectStates"][0]["LuaScript"]


def test_nodes_and_their_published_scripts(tmp_path):
    tts_impl.write_ktui_extender_static(CONFIG, tmp_path)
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
        assert obj["Tags"] == [tag] and obj["Locked"] is True
        assert obj["CustomImage"]["ImageURL"].startswith(f"{MAIN}/output/_generic-tts-objects/{role}-node-icon.png?v=")
        assert obj["CustomImage"]["CustomTile"]["Type"] == 0 and obj["Transform"]["scaleX"] == 0.7
        assert (ROOT / "output" / "_generic-tts-objects" / f"{role}-node-icon.png").exists()
    connector = (CONFIG / "defaults" / "tts-script" / "kt-tools-connector.lua").read_text(encoding="utf-8")
    assert '"KTMoveNode"' in connector and '"KTTargetingNode"' in connector


def test_main_publishes_the_shared_tools_to_the_extender_only(monkeypatch):
    from pipeline.utils.ktui_model_script import compose_command_node_loader
    assert shared_tools.SHARED_TOOLS_PUBLISHED is True
    static = compose_extender_static(CONFIG)
    parts = shared_tools.compose_shared_model_parts(CONFIG)
    assert {key: static[f"{key}.lua"] for key in ("model", "move", "sprint")} == parts
    # Every Command Node downloads its loader from main: it keeps the own tools.
    assert shared_tools.COMMAND_NODE_SHARED_TOOLS is False
    loader = compose_command_node_loader(CONFIG)
    assert "KT_NODE_MODEL" not in loader and "MOVE_TOOL_CODE = [" in loader
    monkeypatch.setattr(shared_tools, "COMMAND_NODE_SHARED_TOOLS", True)
    loader = compose_command_node_loader(CONFIG)
    for name, key in (("KT_NODE_MODEL", "model"), ("KT_NODE_MOVE", "move"), ("KT_NODE_SPRINT", "sprint")):
        assert f"{name} = [" in loader and parts[key] in loader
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
    assert "-- START KTUI_EXTENDER_BASE --" in parts["model"] and "-- START KT_MODEL_FACING --" in parts["model"]
    assert "KT_TARGETING_LINES" not in parts["model"] and '"Targeting lines"' not in parts["model"]
    assert parts["move"].startswith("-- START KT_TOOLS --") and "KT_MOVE_TOOL" not in parts["move"]
    assert parts["sprint"].startswith(parts["move"]) and "-- START KT_SPRINT_TOOL --" in parts["sprint"]
    for key, text in parts.items():
        run_lua(f"assert(load({lua_long(text.replace('!=', '~='))}))\nprint('{key} ok')", f"{key} ok")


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
    UI = {getXml = function() return "ktmove_hud_v3" end, setAttribute = function() end, setValue = function() end}}
Color = setmetatable({}, {__call = function() return {} end})
Wait = {time = function() return 1 end, stop = function() end, frames = function() end}
Player = {Red = {broadcast = function() end}}
function Vector(x, y, z) return {x = x, y = y, z = z} end
function broadcastToColor() end
function addHotkey() end
local node = {call = function(name, params) calls[#calls + 1] = {name, params} end}
function getObjectsWithTag(tag) return tag == "KTTargetingNode" and {node} or {} end
''' + f"assert(load({lua_long(sprint)}))()\n" + r'''
onLoad()
setupSprintTool()
assert(items["Targeting lines"] and not items.Move, "mounted: targeting, no Move/Dash/Charge")
items["Targeting lines"]("Red")
assert(calls[1][1] == "sharedStartTargeting" and calls[1][2].guid == "rider" and calls[1][2].color == "Red")
for _, name in ipairs({"Sprint", "Turn", "Leap"}) do
    items[name]("Red")
    assert(vars.KT_SPRINT_ACTIVE_Red == "rider", name)
    sprintKeyCancel({color = "Red"})
    assert(vars.KT_SPRINT_ACTIVE_Red == "", name)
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
    UI = {getXml = function() return "ktmove_hud_v3" end, setAttribute = function() end,
        setValue = function(id, v) rows[id] = v end, getValue = function(id) return rows[id] end}}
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
assert(rows.ktmove_txt_Red:find("Dash", 1, true), rows.ktmove_txt_Red)
MoveActionClick(red, "-1")
assert(calls[1][1] == "sharedStartMove" and calls[1][2].action == "dash" and calls[1][2].guid == "shooter")
assert(state.move_action == "Reposition", "back to the first action after starting one")
MoveActionClick(red, "-2"); MoveActionClick(red, "-2")
MoveActionClick(red, "-1")
assert(calls[2][2].action == "charge")
result = false
MoveActionClick(red, "-1")
assert(calls[3][2].action == "move" and rows.ktmove_txt_Red:find("could not start", 1, true))
nodes.KTMoveNode = {}
MoveActionClick(red, "-1")
assert(#calls == 3 and rows.ktmove_txt_Red:find("KT Move Node", 1, true))
-- Attack: left-click starts targeting on the node, right-click opens the datacard.
AttackActionClick(red, "-1")
assert(calls[4][1] == "sharedStartTargeting" and calls[4][2].color == "Red")
AttackActionClick(red, "-2")
assert(calls[5][1] == "onOperativeRandomize" and calls[5][2][1] == self and calls[5][2][2] == "Red")
assert(rows.ktmove_txt_Red:find("Select a weapon", 1, true))
-- A notice clears itself only while it is still shown.
local shown = rows.ktmove_txt_Red
for _, fn in ipairs(waits) do fn() end
assert(rows.ktmove_txt_Red == " ", "the notice is cleared")
print("buttons ok")
'''
    run_lua(script, "buttons ok")


def test_mounted_move_button_cycles_the_sprint_actions():
    script = buttons_script("sprint") + r'''
state = {info = {categories = {"Exodite", "Mounted"}}}
self.getGUID = function() return "rider" end
function getObjectsWithTag() return {} end
local red = {color = "Red"}
local names = {}
for _, mode in ipairs(KT_MOVE_MODES) do names[#names + 1] = mode.name end
assert(table.concat(names, ",") == "Sprint,Turn,Leap", table.concat(names, ","))
MoveActionClick(red, "-2")
assert(state.move_action == "Turn" and rows.ktmove_txt_Red:find("Turn", 1, true))
MoveActionClick(red, "-1")
assert(vars.KT_SPRINT_ACTIVE_Red == "rider", "Turn started")
assert(KT_SPRINT_NOTICE == nil, "no start instructions: the catcher's tooltip has them")
sprintKeyMode({color = "Red", key = 3})
assert(KT_SPRINT_NOTICE and KT_SPRINT_NOTICE.line:find("<color=", 1, true), "messages under the readout")
MoveActionClick(red, "-1")
assert(rows.ktmove_txt_Red:find("current sprint", 1, true), "busy: told in the HUD")
sprintKeyCancel({color = "Red"})
assert(vars.KT_SPRINT_ACTIVE_Red == "" and rows.ktmove_txt_Red:find("Sprint cancelled", 1, true))
print("mounted buttons ok")
'''
    run_lua(script, "mounted buttons ok")


def test_targeting_node_picks_the_target_before_spawning_the_cone():
    script = r'''
local function noChat() error("feedback must go to the HUD, not the chat") end
broadcastToColor, broadcastToAll, printToColor, printToAll = noChat, noChat, noChat, noChat
local rows, spawned = {}, {}
Global = {UI = {getXml = function() return "ktmove_hud_v3" end, setAttribute = function() end,
    setValue = function(id, v) rows[id] = v end, getValue = function(id) return rows[id] end}}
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
assert(rows.ktmove_txt_Red:find("Select a target", 1, true) and #spawned == 0, "no cone before a target")
pick(shooter)
assert(#spawned == 0, "the shooter is refused")
assert(rows.ktmove_txt_Red:find("Can't target yourself", 1, true))
pick(crate)
assert(#spawned == 0, "other objects are not targets")
pick(target)
assert(#spawned == 1, "the target is selected")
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
assert(rows.ktmove_txt_Red:find("cancelled", 1, true))
pick(target)
assert(#spawned == 2)
assert(target.dropped == 1 and other.dropped == 1 and shooter.dropped == 1 and not crate.dropped,
    "a targeting pick is put straight back")
print("targeting node ok")
'''
    run_lua(script, "targeting node ok")


def test_board_stamps_the_shared_fallback_offline_and_main_parts_online():
    board = tts_saved_objects.build_extender_board(CONFIG, "main")["LuaScript"]
    static = compose_extender_static(CONFIG)
    script = board + "\n" + f"MAIN_MODEL, MAIN_MOVE = {lua_long(static['model.lua'])}, {lua_long(static['move.lua'])}\n" + r'''
local online = false
WebRequest = {get = function(url, cb)
    if not online then return cb({is_error = true}) end
    if url:find("manifest.json?t=", 1, true) then return cb({text = "manifest"}) end
    if url:find("/model.lua?v=", 1, true) then return cb({text = MAIN_MODEL}) end
    if url:find("/move.lua?v=", 1, true) then return cb({text = MAIN_MOVE}) end
    return cb({text = "-- START KT_SPRINT_TOOL --\n-- END KT_SPRINT_TOOL --"})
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
local old = "-- START KTUI_EXTENDER_BASE --\nold\n-- END KTUI_EXTENDER_BASE --\n\n"
    .. "-- START KT_TARGETING_LINES --\nold cone\n-- END KT_TARGETING_LINES --\n\n"
    .. "-- START KT_MOVE_TOOL --\nold move\n-- END KT_MOVE_TOOL --\n\n" .. counter
local trooper = figurine("t", '{"info":{"categories":["Goremongers"]}}', old)
local rider = figurine("r", '{"info":{"categories":["Exodite","Mounted"]}}', nil)
JSON.decode = (function(decode) return function(text)
    if text == trooper.script_state then return {info = {categories = {"Goremongers"}}} end
    if text == rider.script_state then return {info = {categories = {"Exodite", "Mounted"}}} end
    return decode(text)
end end)(JSON.decode)
self = {getPosition = function() return {0, 1, 0} end, getBounds = function() return {center = {y = 1}, size = {y = 0.4}} end}
Physics = {cast = function() return {{hit_object = trooper}, {hit_object = rider}} end}
local said, nodes = {}, {}
function getObjectsWithTag(tag) return nodes[tag] or {} end
local player = {steam_id = "1", broadcast = function(m) said[#said + 1] = m end}
ExtendUI(player)
assert(said[1] == "Extended KT UI on 2 model(s)", tostring(said[1]) .. " / " .. tostring(warnings[1]))
assert(said[2] and said[2]:find("KT Move Node", 1, true), "warns when the nodes are missing")
assert(trooper.script:sub(1, #KT_EXTENDER_FALLBACK.model) == KT_EXTENDER_FALLBACK.model, "offline: shared fallback")
assert(trooper.script:find("-- START KT_TOOLS --", 1, true) and trooper.script:find("keepCounter", 1, true))
for _, gone in ipairs({"old cone", "old move", "\nold\n"}) do assert(not trooper.script:find(gone, 1, true), gone) end
assert(rider.script:find("-- START KT_TOOLS --", 1, true) and rider.script:find("-- START KT_SPRINT_TOOL --", 1, true))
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


def test_move_node_runs_sessions_per_player():
    script = r'''
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
vars, waits, errors, hud, pendingHelpers, globalLines = {}, {}, {}, {}, {}, {}
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function(lines) globalLines = lines end,
    UI = {getXml = function() return "ktmove_hud_v3" end, setXml = function() end,
        setAttribute = function() end, setValue = function(k, v) hud[k] = v end}}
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
        positionToLocal = function(p) return {x = p[1], y = p[2], z = p[3]} end,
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
assert(sharedToolsBusy(), "a session or helper spawn is still active")
onObjectPickUp("Blue", models.m2)
assert(vars.KT_SHARED_MOVE_ACTIVE_Blue == "")
for _, complete in ipairs(pendingHelpers) do complete({destruct = function() end}) end
assert(not sharedToolsBusy())
realPrint("move node ok")
'''
    run_lua(script, "move node ok")


def test_move_node_carries_an_unfinished_edge_trace_into_the_next_move():
    def run(interrupt):
        return r"""
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
vars, waits, hud = {}, {}, {}
local casts, clock = 0, 0
os.clock = function() clock = clock + 0.004; return clock end
Global = {getVar = function(k) return vars[k] end, setVar = function(k, v) vars[k] = v end,
    setVectorLines = function() end,
    UI = {getXml = function() return "ktmove_hud_v3" end, setXml = function() end,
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
assert(#names == 1 and items.Refresh, table.concat(names, ", "))
print("menu ok")
"""
    run_lua(script, "menu ok")


def test_node_updater_installs_only_valid_logic_when_idle():
    updater = (CONFIG / "defaults" / "tts-script" / "shared-node-updater.lua").read_text(encoding="utf-8")
    body = "-- KT_SHARED_ROLE move --\nroleLoads = (roleLoads or 0) + 1\n" + updater
    script = (f"BODY = {lua_long(body)}\n" + r'''
KT_SHARED_MANIFEST_URL = "https://example.test/scripts/move-node/manifest.json"
KT_SHARED_ROLE, KT_SHARED_VERSION = "move", "old"
local requests, timers, reloads, busy = {}, {}, 0, false
local manifestVersion, scriptText = "new", BODY
self = {script = "installed", getLuaScript = function() return self.script end,
    setLuaScript = function(s) self.script = s end, reload = function() reloads = reloads + 1 end,
    addContextMenuItem = function() end}
WebRequest = {get = function(url, cb) requests[#requests + 1] = url
    if url:find("manifest.json?t=", 1, true) then return cb({response_code = 200, text = "manifest"}) end
    return cb({response_code = 200, text = scriptText})
end}
JSON = {decode = function() return {schema = 1, move = {file = "move.lua", version = manifestVersion}} end}
Wait = {time = function(cb) timers[#timers + 1] = cb; return #timers end, stop = function() end}
local said = {}
function printToColor(m) said[#said + 1] = m end
function printToAll(m) said[#said + 1] = m end
function sharedToolsBusy() return busy end
''' + updater + r'''
onLoad()
assert(#requests == 0 and #timers == 0, "nothing is checked on load")
manifestVersion = "old"
sharedCheckOnFirstUse()
sharedCheckOnFirstUse()
assert(#requests == 1 and self.script == "installed", "first use: one check, same version: nothing downloaded")
assert(#said == 0, "the automatic check says nothing")
sharedCheckUpdates("Red")
assert(#requests == 2 and said[#said]:find("Already up to date", 1, true), "Refresh reports")
manifestVersion = "new"
for _, bad in ipairs({"<html>404</html>", BODY:gsub("ROLE move", "ROLE targeting", 1), "-- KT_SHARED_ROLE move --\nreturn"}) do
    scriptText = bad
    sharedCheckUpdates()
    assert(self.script == "installed" and reloads == 0, "invalid logic kept out")
end
scriptText, busy = BODY, true
sharedCheckUpdates()
assert(self.script == "installed", "never replaced during a move")
busy = false
timers[#timers]()
assert(reloads == 1 and self.script == 'KT_SHARED_MANIFEST_URL = "' .. KT_SHARED_MANIFEST_URL
    .. '"\nKT_SHARED_ROLE = "move"\nKT_SHARED_VERSION = "new"\n' .. BODY, self.script:sub(1, 200))
assert(requests[#requests] == "https://example.test/scripts/move-node/move.lua?v=new", requests[#requests])
print("updater ok")
''')
    run_lua(script, "updater ok")


def test_saved_objects_compile():
    for name, script in (("extender", tts_saved_objects.build_extender_board(CONFIG, "main")["LuaScript"]),
                         ("move", node_script("move")), ("targeting", node_script("targeting"))):
        run_lua(f"assert(load({lua_long(script.replace('!=', '~='))}))\nprint('{name} ok')", f"{name} ok")
