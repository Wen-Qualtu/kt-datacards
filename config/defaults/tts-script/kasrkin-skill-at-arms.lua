-- Kasrkin Skill at Arms (faction rule, strategic gambit), on the model itself
-- (tagged block KT_SKILL_AT_ARMS, installed by card Load stats / the Command
-- Node on KASRKIN operatives; re-stamps keep it). Per operative: click a token on
-- top of the health bar (or right-click -> "Skill: ...") to switch that option
-- for THIS operative (the Sergeant's Tactical Command gives one operative an
-- extra one); a greyed-out token is off. The option cards in the box switch an
-- option for all your Kasrkin (ktSkillAtArmsSet, kasrkin-skill-at-arms-card.lua).
--   Strike Fast       : +1" Move on Reposition (state.kt_reposition_bonus, read
--                       by the KT Move Node; not on Dash / Charge / Fall Back).
--   Light 'Em Up      : ranged weapons have Severe.
--   For Cadia!        : +1 Atk on melee weapons (to a maximum of 4); the extra
--                       damage on the first strike is up to the players.
--   Ice In Your Veins : tracker only.
-- Weapon changes go into the weapon data and the description lines the datasheet
-- reads; switched off, only what the option changed is undone. A Load stats in
-- between (fresh weapons) gets them again.
;(function()
local SEVERE = "Severe"
local RANGED = "[1E87FF]R[-]"
local MELEE = "[F4641D]M[-]"
local WR_LINE = "[84E680]WR[-]: "
local ATK = "[84E680]ATK[-] "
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
    return on and ON_COLOR or OFF_COLOR, LABELS[key] .. (on and ": on" or ": off") .. " (click to switch)"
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

-- The description: lines, the line index of a weapon's name, edits in place.
local function descLines()
    local lines = {}
    for line in ((self.getDescription() or "") .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
    return lines
end

local function setDesc(lines) self.setDescription(table.concat(lines, "\n")) end

local function weaponLine(lines, name)
    for i, line in ipairs(lines) do
        if line == name then return i end
    end
end

-- Light 'Em Up: the weapon's WR (data + its "WR: ..." line, added when missing).
local function setWr(weapon, from, to)
    weapon.stats.WR = to
    local lines = descLines()
    local i = weaponLine(lines, weapon.name)
    if not i or not lines[i + 1] then return end
    local wr = lines[i + 2]
    local hasWr = wr and wr:sub(1, #WR_LINE) == WR_LINE
    if to == "" then
        if hasWr then table.remove(lines, i + 2) end
    elseif hasWr then
        lines[i + 2] = WR_LINE .. to
    else
        table.insert(lines, i + 2, WR_LINE .. to)
    end
    setDesc(lines)
end

-- For Cadia!: the weapon's Atk (data + the number after "ATK" on the line below its name).
local function setAtk(weapon, from, to)
    weapon.stats.ATK = to
    local lines = descLines()
    local i = weaponLine(lines, weapon.name)
    local line = i and lines[i + 1]
    if not line then return end
    local p = line:find(ATK .. tostring(from), 1, true)
    if not p then return end
    local s = p + #ATK
    lines[i + 1] = line:sub(1, s - 1) .. tostring(to) .. line:sub(s + #tostring(from))
    setDesc(lines)
end

local OPTIONS = {
    light = {
        prefix = RANGED, field = "WR", set = setWr,
        change = function(wr)
            wr = tostring(wr or "")
            if wr:find(SEVERE, 1, true) then return nil end
            return wr == "" and SEVERE or (wr .. ", " .. SEVERE)
        end,
    },
    cadia = {
        prefix = MELEE, field = "ATK", set = setAtk,
        change = function(atk)
            local n = tonumber(atk)
            if not n or n >= 4 then return nil end
            return tostring(n + 1)
        end,
    },
}

-- A weapon option's record: {[weapon index] = {orig, applied}}. Stale when a
-- weapon no longer shows what we applied (Load stats replaced it).
local function stale(rec, opt)
    local list = weapons()
    for i, c in pairs(rec) do
        local w = list[tonumber(i)]
        if type(w) ~= "table" or type(w.stats) ~= "table" or tostring(w.stats[opt.field] or "") ~= c.applied then
            return true
        end
    end
    return false
end

local function applyOption(saa, key)
    local opt, rec = OPTIONS[key], {}
    for i, w in ipairs(weapons()) do
        local name = type(w) == "table" and tostring(w.name or "") or ""
        if type(w) == "table" and type(w.stats) == "table" and name:sub(1, #opt.prefix) == opt.prefix then
            local orig = tostring(w.stats[opt.field] or "")
            local new = opt.change(w.stats[opt.field])
            if new then
                rec[tostring(i)] = {orig = orig, applied = new}
                opt.set(w, orig, new)
            end
        end
    end
    saa[key .. "Weapons"] = rec
end

local function removeOption(saa, key)
    local opt, rec = OPTIONS[key], saa[key .. "Weapons"]
    if type(rec) == "table" and not stale(rec, opt) then
        local list = weapons()
        for i, c in pairs(rec) do opt.set(list[tonumber(i)], c.applied, c.orig) end
    end
    saa[key .. "Weapons"] = nil
end

-- The first version kept one whole-description backup; turn it into the per-weapon record.
local function dropOldRecords(saa)
    if saa.lightBackup then
        local rec = {}
        for i, c in pairs(type(saa.lightBackup.wr) == "table" and saa.lightBackup.wr or {}) do
            rec[i] = {orig = c.orig, applied = c.applied}
        end
        saa.lightWeapons, saa.lightBackup = rec, nil
    end
end

-- Set this operative's options ({strike = bool, light = bool, cadia = bool, ice = bool}).
function ktSkillAtArmsApply(params)
    if type(state) ~= "table" or type(params) ~= "table" then return false end
    local saa = skill()
    dropOldRecords(saa)
    state.kt_reposition_bonus = params.strike and 1 or nil
    for _, key in ipairs(KEYS) do
        local on = params[key] and true or false
        if OPTIONS[key] then
            if on and not saa[key] then applyOption(saa, key)
            elseif not on and saa[key] then removeOption(saa, key) end
        end
        saa[key] = on or nil
    end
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

-- One option on / off for this operative (the option cards call it on each of
-- your Kasrkin).
function ktSkillAtArmsSet(params)
    if type(params) ~= "table" or not LABELS[params.key] then return false end
    local current = ktSkillAtArmsState()
    current[params.key] = params.on and true or false
    return ktSkillAtArmsApply(current)
end

-- The option cards show their result through one of the operatives' HUD.
function ktSkillAtArmsHud(params)
    if ktHud and type(params) == "table" then
        ktHud(params.color, {type = "Skill at Arms", text = params.text, seconds = 5, shared = true})
    end
end

local function toggle(pc, key)
    local on = not ktSkillAtArmsState()[key]
    ktSkillAtArmsSet({key = key, on = on})
    if ktHud then
        local notes = {}
        for _, k in ipairs(KEYS) do
            if k ~= key and skill()[k] then notes[#notes + 1] = LABELS[k] .. ": on" end
        end
        local name = (self.getName() or ""):gsub("%b[]", ""):gsub("{[^}]*}", ""):gsub("^%s*%a%s+", ""):gsub("^%s+", "")
        ktHud(pc, {type = "Skill at Arms", text = LABELS[key] .. (on and " on" or " off")
            .. (name ~= "" and (": " .. name) or ""), notes = notes, seconds = 5, shared = true})
    end
end

local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    for _, key in ipairs(KEYS) do
        self.addContextMenuItem("Skill: " .. LABELS[key], function(pc) toggle(pc, key) end)
    end
    -- Load stats replaced the weapons while an option was on: apply it again.
    local saa = skill()
    dropOldRecords(saa)
    local changed = false
    for key, opt in pairs(OPTIONS) do
        local rec = saa[key .. "Weapons"]
        if saa[key] and (type(rec) ~= "table" or stale(rec, opt)) then
            applyOption(saa, key)
            changed = true
        end
    end
    if changed and saveState then saveState() end
end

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
