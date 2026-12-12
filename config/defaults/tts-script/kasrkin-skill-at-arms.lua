-- Kasrkin Skill at Arms (faction rule, strategic gambit), on the model itself
-- (tagged block KT_SKILL_AT_ARMS, installed by card Load stats / the Command
-- Node on KASRKIN operatives; re-stamps keep it). Right-click any of your
-- Kasrkin -> "Skill at Arms: ..." toggles that option for ALL your Kasrkin (same
-- owner, KASRKIN keyword):
--   Strike Fast  : +1" Move on Reposition (state.kt_reposition_bonus, read by the
--                  KT Move Node; not on Dash / Charge / Fall Back).
--   Light 'Em Up : ranged weapons have Severe (weapon data + the description
--                  lines the datasheet reads; switched off = exactly as before).
;(function()
local SEVERE = "Severe"
local RANGED = "[1E87FF]R[-]"
local WR_LINE = "[84E680]WR[-]: "
local LABELS = {strike = "Strike Fast", light = "Light 'Em Up"}

local function skill()
    if type(state) ~= "table" then return {} end
    if type(state.kt_skill_at_arms) ~= "table" then state.kt_skill_at_arms = {} end
    return state.kt_skill_at_arms
end

local function weapons()
    local w = type(state) == "table" and type(state.info) == "table" and state.info.weapons
    return type(w) == "table" and w or {}
end

-- Light 'Em Up on: Severe on every ranged weapon that hasn't got it, in the
-- weapon data and in the description; remembers what it changed.
local function applyLight(saa)
    local changed = {}
    for i, weapon in ipairs(weapons()) do
        local stats = type(weapon) == "table" and weapon.stats
        local name = type(weapon) == "table" and tostring(weapon.name or "") or ""
        if type(stats) == "table" and name:sub(1, #RANGED) == RANGED then
            local wr = tostring(stats.WR or "")
            if not wr:find(SEVERE, 1, true) then
                local new = wr == "" and SEVERE or (wr .. ", " .. SEVERE)
                changed[tostring(i)] = {orig = wr, applied = new, name = name}
                stats.WR = new
            end
        end
    end
    local desc = self.getDescription() or ""
    local lines = {}
    for line in (desc .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
    local out, i = {}, 1
    while i <= #lines do
        local line = lines[i]
        out[#out + 1] = line
        local hit
        for _, c in pairs(changed) do if c.name == line then hit = c end end
        if hit and lines[i + 1] then
            out[#out + 1] = lines[i + 1]            -- the ATK / HIT / DMG line
            i = i + 2
            if lines[i] and lines[i]:sub(1, #WR_LINE) == WR_LINE then
                out[#out + 1] = WR_LINE .. hit.applied
                i = i + 1
            else
                out[#out + 1] = WR_LINE .. hit.applied
            end
        else
            i = i + 1
        end
    end
    local newDesc = table.concat(out, "\n")
    saa.lightBackup = {desc = desc, appliedDesc = newDesc, wr = changed}
    self.setDescription(newDesc)
end

-- Light 'Em Up off: undo only what it changed (and only if nothing replaced it since).
local function removeLight(saa)
    local backup = saa.lightBackup
    if type(backup) ~= "table" then return end
    local list = weapons()
    for i, c in pairs(backup.wr or {}) do
        local weapon = list[tonumber(i)]
        if type(weapon) == "table" and type(weapon.stats) == "table" and weapon.stats.WR == c.applied then
            weapon.stats.WR = c.orig
        end
    end
    if self.getDescription() == backup.appliedDesc then self.setDescription(backup.desc) end
    saa.lightBackup = nil
end

-- Set this operative's options ({strike = bool, light = bool}); called on every
-- Kasrkin of the player by the one that was clicked.
function ktSkillAtArmsApply(params)
    if type(state) ~= "table" or type(params) ~= "table" then return false end
    local saa = skill()
    state.kt_reposition_bonus = params.strike and 1 or nil
    saa.strike = params.strike and true or nil
    if params.light and not saa.light then
        applyLight(saa)
    elseif not params.light and saa.light then
        removeLight(saa)
    end
    saa.light = params.light and true or nil
    if saveState then saveState() end
    return true
end

function ktSkillAtArmsState()
    local saa = skill()
    return {strike = saa.strike == true, light = saa.light == true}
end

local function isKasrkin(st)
    local cats = type(st) == "table" and type(st.info) == "table" and st.info.categories
    for _, k in ipairs(type(cats) == "table" and cats or {}) do
        if tostring(k):upper() == "KASRKIN" then return true end
    end
    return false
end

-- Toggle `key` for all of this player's Kasrkin.
local function toggle(pc, key)
    local current = ktSkillAtArmsState()
    current[key] = not current[key]
    local owner = type(state) == "table" and state.owner or nil
    local count = 0
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        local ok, st = pcall(function() return obj.getTable("state") end)
        if ok and isKasrkin(st) and st.owner == owner then
            local applied = pcall(function() return obj.call("ktSkillAtArmsApply", current) end)
            if applied then count = count + 1 end
        end
    end
    if ktHud then
        local notes = {}
        for _, k in ipairs({"strike", "light"}) do
            if k ~= key then notes[#notes + 1] = LABELS[k] .. ": " .. (current[k] and "on" or "off") end
        end
        ktHud(pc, {type = "Skill at Arms",
            text = LABELS[key] .. " " .. (current[key] and "on" or "off") .. " for " .. count .. " Kasrkin",
            notes = notes, seconds = 5, shared = true})
    end
end

local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    self.addContextMenuItem("Skill: Strike Fast", function(pc) toggle(pc, "strike") end)
    self.addContextMenuItem("Skill: Light 'Em Up", function(pc) toggle(pc, "light") end)
    -- Load stats replaced the weapons / description while Light 'Em Up was on:
    -- apply it again to the new ones.
    local saa = skill()
    if saa.light and saa.lightBackup and self.getDescription() ~= saa.lightBackup.appliedDesc then
        saa.lightBackup = nil
        applyLight(saa)
        if saveState then saveState() end
    end
end
end)()
