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

-- Your Kasrkin: the ones whose owner (state.owner, set by Load stats) is you. When none
-- are yours but all Kasrkin on the table have one owner (no mirror match: e.g. models
-- loaded from another seat or a saved team), those are used.
local function targets(steam)
    local mine, byOwner, owners = {}, {}, 0
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        local ok, st = pcall(function() return obj.getTable("state") end)
        if ok and isKasrkin(st) then
            local owner = tostring(st.owner)
            if st.owner == steam then mine[#mine + 1] = obj end
            if not byOwner[owner] then byOwner[owner], owners = {}, owners + 1 end
            table.insert(byOwner[owner], obj)
        end
    end
    if #mine > 0 then return mine end
    if owners == 1 then
        for _, list in pairs(byOwner) do return list end
    end
    return {}, owners
end

local function setAll(color, on)
    local player = Player[color]
    local list, owners = targets(player and player.steam_id)
    local count, outdated, first = 0, 0, nil
    for _, obj in ipairs(list) do
        local done, applied = pcall(function() return obj.call("ktSkillAtArmsSet", {key = KT_SAA_KEY, on = on}) end)
        if done and applied then
            count = count + 1
            first = first or obj
        else
            outdated = outdated + 1
        end
    end
    if outdated > 0 and player then
        player.broadcast(outdated .. " Kasrkin have an older script: use Load stats on them again.", {1, 0.6, 0.2})
    end
    local text = KT_SAA_LABEL .. (on and " on" or " off") .. " for " .. count .. " Kasrkin"
    if first then
        pcall(function() first.call("ktSkillAtArmsHud", {color = color, text = text}) end)
    elseif player and outdated == 0 then
        player.broadcast((owners or 0) > 1
            and "None of the Kasrkin are yours: Load stats on your own Kasrkin first."
            or "No Kasrkin with Skill at Arms found (Load stats on them first).", {1, 0.6, 0.2})
    end
end

local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    self.addContextMenuItem("All my Kasrkin: on", function(color) setAll(color, true) end)
    self.addContextMenuItem("All my Kasrkin: off", function(color) setAll(color, false) end)
end
end)()
