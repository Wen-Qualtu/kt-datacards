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
ktToolsStartMove = startMove
local function startTargeting(pc)
    callNode("KTTargetingNode", "sharedStartTargeting", {color = pc}, "KT Targeting Node", "Shoot")
end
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
local ASSETS = {}
if type(KT_UI_PARTS) == "table" then table.insert(KT_UI_PARTS, {assets = ASSETS}) end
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