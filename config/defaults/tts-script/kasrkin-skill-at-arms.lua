-- Kasrkin Skill at Arms (faction rule, strategic gambit), on the model itself
-- (tagged block KT_SKILL_AT_ARMS, installed by card Load stats / the Command
-- Node on KASRKIN operatives; re-stamps keep it). Click a token on top of the
-- health bar (or right-click -> "Skill: ...") to toggle that option for ALL your
-- Kasrkin (same owner, KASRKIN keyword); a greyed-out token is off:
--   Strike Fast  : +1" Move on Reposition (state.kt_reposition_bonus, read by the
--                  KT Move Node; not on Dash / Charge / Fall Back).
--   Light 'Em Up : ranged weapons have Severe (weapon data + the description
--                  lines the datasheet reads; switched off = exactly as before).
--   For Cadia! / Ice In Your Veins : trackers only (nothing is changed).
;(function()
local SEVERE = "Severe"
local RANGED = "[1E87FF]R[-]"
local WR_LINE = "[84E680]WR[-]: "
local KEYS = {"strike", "light", "cadia", "ice"}
local LABELS = {strike = "Strike Fast", light = "Light 'Em Up", cadia = "For Cadia!",
    ice = "Ice In Your Veins"}

local function skill()
    if type(state) ~= "table" then return {} end
    if type(state.kt_skill_at_arms) ~= "table" then state.kt_skill_at_arms = {} end
    return state.kt_skill_at_arms
end

-- The tokens on top of the health bar: full colour = on, greyed out = off.
local ON_COLOR, OFF_COLOR = "#FFFFFF", "#5A5A5A99"
local TOKENS = {}
for _, key in ipairs(KEYS) do TOKENS[key] = {id = "kt_saa_" .. key, icon = "kt_saa_" .. key .. "_icon"} end

local function tokenLook(key)
    local on = type(state) == "table" and type(state.kt_skill_at_arms) == "table"
        and state.kt_skill_at_arms[key] == true
    return on and ON_COLOR or OFF_COLOR, LABELS[key] .. (on and ": on" or ": off")
        .. " (click: toggle for all your Kasrkin)"
end

local function showTokens()
    for key, t in pairs(TOKENS) do
        local color, tip = tokenLook(key)
        pcall(function()
            self.UI.setAttribute(t.id, "color", color)
            self.UI.setAttribute(t.id, "tooltip", tip)
        end)
    end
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
    saa.cadia = params.cadia and true or nil
    saa.ice = params.ice and true or nil
    if params.light and not saa.light then
        applyLight(saa)
    elseif not params.light and saa.light then
        removeLight(saa)
    end
    saa.light = params.light and true or nil
    if saveState then saveState() end
    showTokens()
    return true
end

function ktSkillAtArmsState()
    local saa = skill()
    local out = {}
    for _, key in ipairs(KEYS) do out[key] = saa[key] == true end
    return out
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
        for _, k in ipairs(KEYS) do
            if k ~= key and current[k] then notes[#notes + 1] = LABELS[k] .. ": on" end
        end
        ktHud(pc, {type = "Skill at Arms",
            text = LABELS[key] .. " " .. (current[key] and "on" or "off") .. " for " .. count .. " Kasrkin",
            notes = notes, seconds = 5, shared = true})
    end
end

local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    for _, key in ipairs(KEYS) do
        self.addContextMenuItem("Skill: " .. LABELS[key], function(pc) toggle(pc, key) end)
    end
    -- Load stats replaced the weapons / description while Light 'Em Up was on:
    -- apply it again to the new ones.
    local saa = skill()
    if saa.light and saa.lightBackup and self.getDescription() ~= saa.lightBackup.appliedDesc then
        saa.lightBackup = nil
        applyLight(saa)
        if saveState then saveState() end
    end
end

-- Click a token: toggle that option for all your Kasrkin (like the context items).
function ktSaaUiClick(player, value, id)
    local color = player and player.color
    if not color then return end
    for _, key in ipairs(KEYS) do
        if id == TOKENS[key].id then return toggle(color, key) end
    end
end

local URLS = {strike = KT_SAA_STRIKE_URL, light = KT_SAA_LIGHT_URL, cadia = KT_SAA_CADIA_URL,
    ice = KT_SAA_ICE_URL}
local assets = {}
for _, key in ipairs(KEYS) do
    if type(URLS[key]) == "string" then assets[#assets + 1] = {name = TOKENS[key].icon, url = URLS[key]} end
end
if KT_UI_PARTS and #assets == #KEYS then
    table.insert(KT_UI_PARTS, {
        assets = assets,
        xml = function(xml)
            local images = {}
            for _, key in ipairs(KEYS) do
                local color, tip = tokenLook(key)
                images[#images + 1] = '<Image id="' .. TOKENS[key].id .. '" image="' .. TOKENS[key].icon
                    .. '" color="' .. color .. '" preserveAspect="true" onClick="ktSaaUiClick"'
                    .. ' tooltip="' .. tip .. '" />'
            end
            local panel = '<HorizontalLayout spacing="3" width="153" height="36" offsetXY="0 -10"'
                .. ' childForceExpandWidth="false" childAlignment="MiddleCenter">'
                .. table.concat(images) .. '</HorizontalLayout>'
            return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
                return panel .. "\n    " .. layout
            end, 1))
        end,
    })
end
end)()
