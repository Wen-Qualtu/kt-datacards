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

-- START KT_TOOLS_MOUNTED --
;(function()
local ACTIONS = {Sprint = "sprint", Turn = "turn", Leap = "leap"}
KT_MOVE_MODES = {
    {name = "Sprint", label = "Sprint", icon = "Reposition_Icon"},
    {name = "Turn", label = "Turn", icon = "Dash_Icon"},
    {name = "Leap", label = "Leap", icon = "Charge_Icon"},
}
function KT_MOVE_START(color, name)
    ktToolsStartMove(color, ACTIONS[name] or "sprint")
end
local ASSETS = {}
if type(KT_UI_PARTS) == "table" then table.insert(KT_UI_PARTS, {assets = ASSETS}) end
local function loadIcons(tries)
    local nodes = getObjectsWithTag("KTMoveNode")
    local ok, icons = false, nil
    if #nodes == 1 then ok, icons = pcall(function() return nodes[1].call("sharedModeIcons") end) end
    if not ok or type(icons) ~= "table" or next(icons) == nil then
        if tries > 1 then Wait.time(function() loadIcons(tries - 1) end, 2) end
        return
    end
    for i = #ASSETS, 1, -1 do ASSETS[i] = nil end
    for _, mode in ipairs(KT_MOVE_MODES) do
        local url = icons[mode.name]
        if type(url) == "string" and url ~= "" then
            local name = "KT_" .. mode.name .. "_Icon"
            table.insert(ASSETS, {name = name, url = url})
            mode.icon = name
        end
    end
    if #ASSETS == 0 or not createUI or not refreshUI then return end
    pcall(createUI)
    pcall(refreshUI)
    Wait.time(function() pcall(refreshUI) end, 2)
end
local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    for _, mode in ipairs(KT_MOVE_MODES) do
        local action = ACTIONS[mode.name]
        self.addContextMenuItem(mode.name, function(pc) ktToolsStartMove(pc, action) end)
    end
    Wait.time(function() loadIcons(5) end, 1)
end
end)()
-- END KT_TOOLS_MOUNTED --