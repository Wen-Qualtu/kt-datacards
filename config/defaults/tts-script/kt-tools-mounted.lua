-- KT_TOOLS_MOUNTED: the only extra code on a MOUNTED operative (Exodite riders)
-- when the shared nodes are used. Appended after the KT_TOOLS connector, it swaps
-- the Move button's actions (KT_MOVE_MODES / KT_MOVE_START, see
-- ktui-action-buttons.lua) and the context items for Sprint / Turn / Leap, which
-- run on the KT Move Node like Move / Dash / Charge. The operative UI itself is
-- the same as on every other model. The Sprint / Turn / Leap icons come from the
-- Move node (sharedModeIcons, our repo), so new icons never need a model update;
-- until the node answers, the base icons stand in.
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

-- Ask the node for the icons (it may load after this model: retry a few times).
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
    -- A new custom image shows white until the UI is built again.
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
