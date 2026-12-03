-- KT_TOOLS connector: the only movement / targeting code on an operative when
-- the shared nodes are used. It adds the context items and forwards them (and
-- the number row while a move runs) to the one KT Move node / KT Targeting node
-- on the table, found by tag. Sprint/Turn/Leap for MOUNTED operatives is still
-- the model's own KT_SPRINT_TOOL block.
-- START KT_TOOLS --
;(function()
local previousLoad = onLoad
local previousNumberTyped = onNumberTyped

local function callNode(tag, name, params, label)
    local nodes = getObjectsWithTag(tag)
    if #nodes ~= 1 then
        if label then
            broadcastToColor("KT Tools: add exactly one " .. label .. " to the table.", params.color, {1, 0.5, 0})
        end
        return nil
    end
    params.guid = self.getGUID()
    return nodes[1].call(name, params)
end

local function startMove(pc, action)
    local ok = callNode("KTMoveNode", "sharedStartMove",
        {color = pc, action = action}, "KT Move node")
    if ok == false then
        broadcastToColor("KT Tools: movement could not start; check for an active move.", pc, {1, 0.5, 0})
    end
end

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
    self.addContextMenuItem("Targeting lines", function(pc)
        callNode("KTTargetingNode", "sharedStartTargeting",
            {color = pc}, "KT Targeting node")
    end)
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
