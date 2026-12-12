-- Kasrkin Skill at Arms option card (KT_SAA_KEY / KT_SAA_LABEL are set in front of
-- this by the build): right-click -> switch this option on / off for all your
-- Kasrkin at once (the strategic gambit). The tokens on each operative's health
-- bar switch it for one operative (KT_SKILL_AT_ARMS on the model).
;(function()
local function isKasrkin(st)
    local cats = type(st) == "table" and type(st.info) == "table" and st.info.categories
    for _, k in ipairs(type(cats) == "table" and cats or {}) do
        if tostring(k):upper() == "KASRKIN" then return true end
    end
    return false
end

local function setAll(color, on)
    local player = Player[color]
    local steam = player and player.steam_id
    local count, first = 0, nil
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        local ok, st = pcall(function() return obj.getTable("state") end)
        if ok and isKasrkin(st) and st.owner == steam then
            local done = pcall(function() return obj.call("ktSkillAtArmsSet", {key = KT_SAA_KEY, on = on}) end)
            if done then
                count = count + 1
                first = first or obj
            end
        end
    end
    local text = KT_SAA_LABEL .. (on and " on" or " off") .. " for " .. count .. " Kasrkin"
    if first then
        pcall(function() first.call("ktSkillAtArmsHud", {color = color, text = text}) end)
    elseif player then
        player.broadcast("No Kasrkin of yours with Skill at Arms (Load stats on them first).", {1, 0.6, 0.2})
    end
end

local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    self.addContextMenuItem("All my Kasrkin: on", function(color) setAll(color, true) end)
    self.addContextMenuItem("All my Kasrkin: off", function(color) setAll(color, false) end)
end
end)()
