"""A counter with `turning_point` follows the scoreboard (Legion of the Damned Pyromortis)."""
import pytest

from pipeline.steps import tts_impl
from tests.test_shared_tools import lua_long, run_lua, shutil

pytestmark = pytest.mark.skipif(not shutil.which("npx"), reason="npx is required for Lua integration")


def test_pyromortis_level_follows_the_turning_point():
    states = [{"value": v, "label": str(v), "token": f"counters/pyromortis-{v}.png"} for v in range(1, 5)]
    block = tts_impl._counter_block(
        name="Pyromortis", slug="pyromortis", single=False, states=states, min_val=1, max_val=4,
        default_val=1, asset_base="https://x", offset_x=0, turning_point={"bonus_keywords": ["SERGEANT"]})
    plain = tts_impl._counter_block(
        name="Pyromortis", slug="pyromortis", single=False, states=states, min_val=1, max_val=4,
        default_val=1, asset_base="https://x", offset_x=0)
    assert "339b7f" not in plain and "<<" not in plain and "<<" not in block
    run_lua(f"""
local round, readied, refreshed = 0, 0, 0
local board = {{call = function(name) assert(name == "getCurrentRound"); return round end}}
function getObjectFromGUID(guid) return guid == "339b7f" and board or nil end
function broadcastToColor() error("counter changes go to the HUD, not the chat") end
local hud
function ktHud(color, msg) hud = {{color = color, type = msg.type, text = msg.text}} end
Color = {{}}
function KTUI_ReadyOperative() readied = readied + 1 end
function refreshUI() refreshed = refreshed + 1 end
local poll, every
Wait = {{time = function(fn, seconds, repeats) poll, every = fn, seconds; assert(repeats == -1) end}}
state = {{info = {{categories = {{"LEGION OF THE DAMNED", "SPECTRAL"}}}},
         operative_counter_pyromortis = {{current = 1, min = 1, max = 4}}}}
assert(load({lua_long(block)}))()
local c = state.operative_counter_pyromortis
local player = {{color = "Red"}}
refreshUI()
assert(c.current == 1 and c.tp == 1, "before the game: level 1")
round = 2
KTUI_ReadyOperative()
assert(readied == 1 and c.current == 2, "Ready Operatives in TP 2: level 2")
change_operative_counter_pyromortis(player, "-2")
change_operative_counter_pyromortis(player, "-2")
assert(c.current == 3, "a manual bump goes up to TP + 1, not further: " .. c.current)
assert(hud and hud.color == "Red" and hud.type == "Pyromortis" and hud.text == "3", "shown in the HUD")
refreshUI()
assert(c.current == 3, "the bump stays during the turning point")
poll()
assert(c.current == 3, "the 3 s check keeps a manual bump until the turning point changes")
round = 3
refreshUI()
assert(c.current == 3, "Ready pressed before initiative: the next refresh catches up")
round = 4
KTUI_ReadyOperative()
assert(c.current == 4, "max 4")
-- The Sergeant (Grasp of Reality) is always 1 higher.
state.info.categories = {{"LEGION OF THE DAMNED", "SERGEANT"}}
c.tp, round = nil, 1
refreshUI()
assert(c.current == 2, "Sergeant in TP 1: level 2")
-- The turn changes on the scoreboard only: the poll catches it, the UI refreshes once.
assert(poll and every == 3, "polls the scoreboard every 3 s")
round = 2
local before = refreshed
poll()
assert(c.current == 3 and refreshed == before + 1, "poll: TP 2 -> level 3, one refresh")
poll()
assert(refreshed == before + 1, "no change: no refresh")
-- No scoreboard: manual only, no cap.
board = nil
function getObjectFromGUID() return nil end
change_operative_counter_pyromortis(player, "-2")
change_operative_counter_pyromortis(player, "-2")
assert(c.current == 4, "without a scoreboard the counter is manual: " .. c.current)
print("pyromortis ok")
""", "pyromortis ok")
