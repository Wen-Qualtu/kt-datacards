-- KT_TOOLS connector: the only movement / targeting code on an operative when
-- the shared nodes are used. It adds the context items and forwards them (and
-- the number row while a move runs) to the one KT Move node / KT Targeting node
-- on the table, found by tag. It also backs the operative UI's Move / Attack
-- buttons (KT_MOVE_MODES / KT_MOVE_START / KT_ATTACK_START). Which movement
-- actions the model has comes from the Move node (sharedMoveModes): MOUNTED
-- operatives Sprint / Turn / Leap, the rest Reposition / Dash / Charge, so a new
-- action or icon is a node update, never a model update.
-- Feedback goes to the top-centre HUD (ktHud, KT_ACTION_BUTTONS block).
-- START KT_TOOLS --
;(function()
local previousLoad = onLoad
local previousNumberTyped = onNumberTyped

local function notice(color, kind, text)
    if ktHud then ktHud(color, {type = kind, text = text, seconds = 4}) end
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
-- Older KT_TOOLS_MOUNTED blocks call this.
ktToolsStartMove = startMove

local function startTargeting(pc)
    callNode("KTTargetingNode", "sharedStartTargeting", {color = pc}, "KT Targeting Node", "Shoot")
end

-- The actions until the Move node answers (or with a node from before
-- sharedMoveModes): MOUNTED operatives Sprint / Turn / Leap, the rest Reposition /
-- Dash / Charge, with the base table's icons. The node adds our icons and any
-- newer actions.
local DEFAULT_MODES = {
    {name = "Reposition", label = "Reposition / Fall Back", item = "Move", icon = "Reposition_Icon", action = "move"},
    {name = "Dash", label = "Dash", item = "Dash", icon = "Dash_Icon", action = "dash"},
    {name = "Charge", label = "Charge", item = "Charge", icon = "Charge_Icon", action = "charge"},
}
local MOUNTED_MODES = {
    {name = "Sprint", label = "Sprint", item = "Sprint", icon = "Reposition_Icon", action = "sprint"},
    {name = "Turn", label = "Turn", item = "Turn", icon = "Dash_Icon", action = "turn"},
    {name = "Leap", label = "Leap", item = "Leap", icon = "Charge_Icon", action = "leap"},
}
KT_MOVE_MODES = DEFAULT_MODES
function KT_MOVE_START(color, name)
    for _, mode in ipairs(KT_MOVE_MODES) do
        if mode.name == name then return startMove(color, mode.action or "move") end
    end
    startMove(color, "move")
end
KT_ATTACK_START = startTargeting

local function isMounted()
    for _, keyword in ipairs(state and state.info and state.info.categories or {}) do
        if tostring(keyword):upper() == "MOUNTED" then return true end
    end
    return false
end

-- Icons of the node's own actions (Sprint / Turn / Leap) for the operative UI.
local ASSETS = {}
if type(KT_UI_PARTS) == "table" then table.insert(KT_UI_PARTS, {assets = ASSETS}) end

-- Context items, each added once (a newer node may bring more actions).
local added = {}
local function addMoveItems()
    for _, mode in ipairs(KT_MOVE_MODES) do
        local item, action = mode.item or mode.name, mode.action or "move"
        if not added[item] then
            added[item] = true
            self.addContextMenuItem(item, function(pc) startMove(pc, action) end)
        end
    end
end

-- Ask the Move node which actions this model has. It may load after the model:
-- retry a few times; the node also calls ktToolsNodeReady when it loads.
local fromNode = false
local function loadModes(tries)
    if fromNode then return end
    local nodes = getObjectsWithTag("KTMoveNode")
    local ok, modes = false, nil
    if #nodes == 1 then
        ok, modes = pcall(function() return nodes[1].call("sharedMoveModes", {guid = self.getGUID()}) end)
    end
    if not ok or type(modes) ~= "table" or #modes == 0 then
        if tries > 1 then Wait.time(function() loadModes(tries - 1) end, 2) end
        return
    end
    fromNode = true
    KT_MOVE_MODES = modes
    for i = #ASSETS, 1, -1 do ASSETS[i] = nil end
    for _, mode in ipairs(modes) do
        if type(mode.url) == "string" and mode.url ~= "" then table.insert(ASSETS, {name = mode.icon, url = mode.url}) end
    end
    addMoveItems()
    if createUI and refreshUI then
        if #ASSETS > 0 then pcall(createUI) end
        pcall(refreshUI)
        -- A new custom image shows white until the UI is built again.
        if #ASSETS > 0 then Wait.time(function() pcall(refreshUI) end, 2) end
    end
end

function ktToolsNodeReady()
    loadModes(1)
end

function onLoad(...)
    if previousLoad then previousLoad(...) end
    KT_MOVE_MODES = isMounted() and MOUNTED_MODES or DEFAULT_MODES
    addMoveItems()
    self.addContextMenuItem("Targeting lines", startTargeting)
    loadModes(5)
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
