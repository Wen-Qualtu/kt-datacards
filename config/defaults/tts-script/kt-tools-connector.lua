-- KT_TOOLS connector: the only movement / targeting code on an operative when
-- the shared nodes are used. It adds the context items and forwards them (and
-- the number row while a move runs) to the one KT Move node / KT Targeting node
-- on the table, found by tag. It also backs the operative UI's Move / Attack
-- buttons (KT_MOVE_MODES / KT_MOVE_START / KT_ATTACK_START). MOUNTED operatives
-- also carry the small KT_TOOLS_MOUNTED block, appended after this one, which
-- swaps the Move actions for Sprint / Turn / Leap (also on the Move node).
-- Feedback goes to the top-centre HUD (ktHudNotice, KT_ACTION_BUTTONS block).
-- START KT_TOOLS --
;(function()
local previousLoad = onLoad
local previousNumberTyped = onNumberTyped

local function notice(color, kind, text)
    if ktHudNotice then ktHudNotice(color, {type = kind, text = text}) end
end

local function callNode(tag, name, params, label, kind)
    local nodes = getObjectsWithTag(tag)
    if #nodes ~= 1 then
        if label then notice(params.color, kind, "Add exactly one " .. label .. " to the table.") end
        return nil
    end
    params.guid = self.getGUID()
    return nodes[1].call(name, params)
end

local function startMove(pc, action)
    local ok = callNode("KTMoveNode", "sharedStartMove",
        {color = pc, action = action}, "KT Move Node", "Move")
    if ok == false then
        notice(pc, "Move", "Could not start: finish or cancel the current move first.")
    end
end
-- Used by the KT_TOOLS_MOUNTED block (Sprint / Turn / Leap on the Move node).
ktToolsStartMove = startMove

local function startTargeting(pc)
    callNode("KTTargetingNode", "sharedStartTargeting", {color = pc}, "KT Targeting Node", "Shoot")
end

local ACTIONS = {Reposition = "move", Dash = "dash", Charge = "charge"}
KT_MOVE_MODES = {
    {name = "Reposition", label = "Reposition / Fall Back", icon = "Reposition_Icon"},
    {name = "Dash", label = "Dash", icon = "Dash_Icon"},
    {name = "Charge", label = "Charge", icon = "Charge_Icon"},
}
function KT_MOVE_START(color, name)
    startMove(color, ACTIONS[name] or "move")
end
KT_ATTACK_START = startTargeting

function onLoad(...)
    if previousLoad then previousLoad(...) end
    local mounted = false
    for _, keyword in ipairs(state and state.info and state.info.categories or {}) do
        if tostring(keyword):upper() == "MOUNTED" then mounted = true end
    end
    if not mounted then
        self.addContextMenuItem("Move", function(pc) startMove(pc, "move") end)
        self.addContextMenuItem("Dash", function(pc) startMove(pc, "dash") end)
        self.addContextMenuItem("Charge", function(pc) startMove(pc, "charge") end)
    end
    self.addContextMenuItem("Targeting lines", startTargeting)
end

function onNumberTyped(pc, number, alt)
    if callNode("KTMoveNode", "sharedModelEvent",
        {color = pc, event = "number", number = number, alt = alt}) then
        return true
    end
    if previousNumberTyped then return previousNumberTyped(pc, number, alt) end
end
end)()
-- END KT_TOOLS --
