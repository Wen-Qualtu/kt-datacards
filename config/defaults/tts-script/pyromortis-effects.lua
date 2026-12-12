-- Legion of the Damned PYROMORTIS level effects, on the model itself (tagged
-- block KT_PYROMORTIS, installed by card Load stats / the Command Node on LEGION
-- OF THE DAMNED operatives; re-stamps keep it). The level is the Pyromortis
-- counter (KT_COUNTER_PYROMORTIS); every UI refresh (counter click, turning point
-- change, load) brings the stats in line with it:
--   level 2+ : APL becomes 3.
--   level 4  : +1 to both Dmg stats of every weapon.
-- In the stats / weapon data the datasheet reads and in the description; only
-- what this changed is undone, and a Load stats in between starts afresh.
;(function()
local DMG = "[84E680]DMG[-] "
local APL = "[84E680]APL[-] [ffffff]"

local function level()
    local counter = type(state) == "table" and (state.operative_counter_pyromortis
        or (type(state.operative_counter) == "table" and tostring(state.operative_counter.name):upper()
            == "PYROMORTIS" and state.operative_counter))
    return type(counter) == "table" and tonumber(counter.current) or 0
end

local function record()
    if type(state.kt_pyromortis) ~= "table" then state.kt_pyromortis = {} end
    return state.kt_pyromortis
end

-- Replace `old` right after `prefix` in the first line that has it (after line
-- `after`, when given); plain text, no patterns.
local function replaceIn(desc, prefix, old, new, after)
    local from = 1
    if after then
        local a = desc:find(after .. "\n", 1, true)
        if not a then return desc end
        from = a + #after + 1
    end
    local lineEnd = desc:find("\n", from, true) or (#desc + 1)
    local p = desc:find(prefix .. old, from, true)
    if not p or p > lineEnd then return desc end
    local s = p + #prefix
    return desc:sub(1, s - 1) .. new .. desc:sub(s + #old)
end

local function setApl(value)
    local old = tostring(state.stats.APL)
    state.stats.APL = value
    self.setDescription(replaceIn(self.getDescription() or "", APL, old, tostring(value)))
end

local function weapons()
    local w = type(state.info) == "table" and state.info.weapons
    return type(w) == "table" and w or {}
end

local function setDmg(weapon, old, new)
    weapon.stats.DMG = new
    self.setDescription(replaceIn(self.getDescription() or "", DMG, old, new, tostring(weapon.name or "")))
end

local function plusOne(dmg)
    local n, c = tostring(dmg or ""):match("^(%d+)/(%d+)$")
    if not n then return nil end
    return (tonumber(n) + 1) .. "/" .. (tonumber(c) + 1)
end

function ktPyromortisApply()
    if type(state) ~= "table" or type(state.stats) ~= "table" then return false end
    local lvl, rec, changed = level(), record(), false
    -- APL 3 from level 2.
    if rec.apl and state.stats.APL ~= rec.apl.applied then rec.apl = nil end
    if lvl >= 2 and not rec.apl and tonumber(state.stats.APL) and tonumber(state.stats.APL) ~= 3 then
        rec.apl = {orig = state.stats.APL, applied = 3}
        setApl(3)
        changed = true
    elseif lvl < 2 and rec.apl then
        setApl(rec.apl.orig)
        rec.apl = nil
        changed = true
    end
    -- +1 Dmg at level 4 (both stats).
    local list = weapons()
    if rec.dmg then
        for i, d in pairs(rec.dmg) do
            local w = list[tonumber(i)]
            if type(w) ~= "table" or type(w.stats) ~= "table" or w.stats.DMG ~= d.applied then
                rec.dmg = nil
                break
            end
        end
    end
    if lvl >= 4 and not rec.dmg then
        rec.dmg = {}
        for i, w in ipairs(list) do
            local new = type(w) == "table" and type(w.stats) == "table" and plusOne(w.stats.DMG)
            if new then
                rec.dmg[tostring(i)] = {orig = w.stats.DMG, applied = new}
                setDmg(w, w.stats.DMG, new)
            end
        end
        changed = true
    elseif lvl < 4 and rec.dmg then
        for i, d in pairs(rec.dmg) do setDmg(list[tonumber(i)], d.applied, d.orig) end
        rec.dmg = nil
        changed = true
    end
    if changed and saveState then saveState() end
    return changed
end

local previousRefresh = refreshUI
function refreshUI(...)
    -- After the earlier hooks: the counter's own turning point check runs in them.
    local result = previousRefresh and previousRefresh(...)
    ktPyromortisApply()
    return result
end
end)()
