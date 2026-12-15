-- Burn weapon rule (Nobz Mob Skorcha Boss), on the model itself (tagged block
-- KT_BURN, installed by card Load stats / the Command Node on operatives with a
-- Burn weapon; re-stamps keep it). No target is selected: a 40mm Burn marker is
-- placed wholly within 6" of the operative; the burn zone is the marker plus the
-- area between it and the operative. While aiming, the marker (the Burn token's
-- picture, a decal without collider) and the zone follow the cursor, every
-- operative in it is highlighted and the HUD shows how many. A click (or key 9)
-- applies it: everyone sees the names, closest first, "(obscured)" where Heavy
-- terrain is in the way, and the zone is removed. Right-click or 0 cancels.
-- KT_BURN_TOKEN_URL (the token picture) is set in front of this by the installer.
;(function()
local RANGE = 6
local RADIUS = 20 / 25.4          -- 40mm marker
local TICK = 0.05
local HIGHLIGHT = {1, 0.35, 0}
local HIGHLIGHT_OBSCURED = {0.7, 0.3, 1}  -- as the targeting lines' obscured colour
local LINE_COLOR = {1, 0.45, 0}
local UNITS_PER_IN = 450          -- createButton size per inch
local HUD_SECONDS = 10
local FOLLOW_SIZE = 2             -- inches, the cursor-following click button
local FOLLOW_RECENTER = 0.6
local MM = 1 / 25.4
local DECAL = "KTBurn_"
local burns = {}                  -- player colour -> {marker, shooterBase, loop, inZone, key, followAt}
local obscuredFor                 -- (shooterBase, target) -> obscured?; set below, cached

local function hud(color, text, seconds, shared, notes)
    if ktHud then ktHud(color, {type = "Burn", text = text, notes = notes, seconds = seconds, shared = shared}) end
end

local function hasBurnWeapon()
    local weapons = type(state) == "table" and type(state.info) == "table" and state.info.weapons
    for _, weapon in ipairs(type(weapons) == "table" and weapons or {}) do
        local rules = type(weapon) == "table" and type(weapon.stats) == "table" and weapon.stats.WR
        if type(rules) == "string" and rules:find("Burn", 1, true) then return true end
    end
    return false
end

-- A base as an ellipse: centre, half-width a, half-length b (along the front), heading.
local function baseOf(obj)
    local pos = obj.getPosition()
    local ok, st = pcall(function() return obj.getTable("state") end)
    local bx, bz
    if ok and type(st) == "table" and type(st.base) == "table" then
        bx = tonumber(st.base.x)
        bz = tonumber(st.base.z) or bx
    end
    if not bx or not bz or bx <= 0 or bz <= 0 then
        local size = obj.getBoundsNormalized().size
        local r = math.max(size.x, size.z) * 0.5
        return {x = pos.x, y = pos.y, z = pos.z, a = r, b = r, h = 0}
    end
    local front = (ok and type(st) == "table" and tonumber(st.kt_front)) or 0
    return {x = pos.x, y = pos.y, z = pos.z, a = bx * MM * 0.5, b = bz * MM * 0.5,
            h = math.rad(obj.getRotation().y + front)}
end

-- Distance from the base centre to its edge toward (dx, dz).
local function radius(base, dx, dz)
    if base.a == base.b then return base.a end
    local len = math.sqrt(dx * dx + dz * dz)
    if len < 1e-6 then return base.b end
    local angle = math.atan2(dx, dz) - base.h
    local c, s = math.cos(angle), math.sin(angle)
    return 1 / math.sqrt((c / base.b) ^ 2 + (s / base.a) ^ 2)
end

-- The marker centre for the cursor: wholly within 6" of the shooter's base.
local function clamp(shooter, px, pz)
    local dx, dz = px - shooter.x, pz - shooter.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 1e-6 then return shooter.x, shooter.z end
    local maxD = radius(shooter, dx, dz) + RANGE - RADIUS
    if d <= maxD then return px, pz end
    return shooter.x + dx / d * maxD, shooter.z + dz / d * maxD
end

-- Gap between `base` and the zone (shooter base + marker + the area between).
local function zoneGap(shooter, mx, mz, base)
    local sx, sz = shooter.x, shooter.z
    local vx, vz = mx - sx, mz - sz
    local len2 = vx * vx + vz * vz
    local t = 0
    if len2 > 1e-9 then
        t = math.max(0, math.min(1, ((base.x - sx) * vx + (base.z - sz) * vz) / len2))
    end
    local cx, cz = sx + vx * t, sz + vz * t
    local side = len2 > 1e-9 and radius(shooter, -vz, vx) or radius(shooter, 1, 0)
    local zoneR = side + (RADIUS - side) * t
    local dx, dz = base.x - cx, base.z - cz
    return math.sqrt(dx * dx + dz * dz) - zoneR - radius(base, -dx, -dz)
end

-- Operatives (KTUIMini, not this one) in the zone, closest first.
local function targetsIn(shooter, mx, mz)
    local found = {}
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        if obj ~= self and obj.getGUID() ~= self.getGUID() then
            local base = baseOf(obj)
            if zoneGap(shooter, mx, mz, base) <= 0 then
                local dx, dz = base.x - shooter.x, base.z - shooter.z
                local gap = math.sqrt(dx * dx + dz * dz) - radius(shooter, dx, dz) - radius(base, -dx, -dz)
                found[#found + 1] = {obj = obj, gap = math.max(0, gap)}
            end
        end
    end
    table.sort(found, function(p, q) return p.gap < q.gap end)
    return found
end

-- Lines are drawn on this model next to its own (the base ring); afterwards the
-- model redraws its own lines (refreshVectors).
local function line(points)
    local loc = {}
    for i, p in ipairs(points) do
        local l = self.positionToLocal(p)
        loc[i] = {l.x, l.y, l.z}
    end
    return {points = loc, color = LINE_COLOR, thickness = 0.05 / math.max(0.01, self.getScale().x)}
end

local function zoneLines(b)
    local lines, s, m = {}, b.shooterBase, b.marker
    local y = m.y + 0.06
    local circle = {}
    for i = 0, 40 do
        local t = i / 40 * 2 * math.pi
        circle[#circle + 1] = Vector(m.x + math.sin(t) * RADIUS, y, m.z + math.cos(t) * RADIUS)
    end
    lines[#lines + 1] = line(circle)
    local vx, vz = m.x - s.x, m.z - s.z
    local len = math.sqrt(vx * vx + vz * vz)
    if len > 1e-3 then
        local nx, nz = -vz / len, vx / len
        local rs = radius(s, nx, nz)
        for _, sign in ipairs({1, -1}) do
            lines[#lines + 1] = line({
                Vector(s.x + nx * rs * sign, s.y + 0.06, s.z + nz * rs * sign),
                Vector(m.x + nx * RADIUS * sign, y, m.z + nz * RADIUS * sign)})
        end
    end
    return lines
end

-- The token's picture under each marker: Global decals (no collider). Other
-- scripts' decals are kept.
local function drawAll()
    local all = {}
    for _, l in ipairs(type(burns.baseLines) == "table" and burns.baseLines or {}) do all[#all + 1] = l end
    local keep = {}
    local ok, current = pcall(function() return Global.getDecals() end)
    for _, d in ipairs(ok and type(current) == "table" and current or {}) do
        if tostring(d.name or ""):sub(1, #DECAL) ~= DECAL then keep[#keep + 1] = d end
    end
    local any = false
    for color, b in pairs(burns) do
        if type(b) == "table" and b.marker then
            any = true
            for _, l in ipairs(zoneLines(b)) do all[#all + 1] = l end
            if type(KT_BURN_TOKEN_URL) == "string" then
                keep[#keep + 1] = {name = DECAL .. self.getGUID() .. color, url = KT_BURN_TOKEN_URL,
                    position = {b.marker.x, b.marker.y + 0.03, b.marker.z}, rotation = {90, 0, 0},
                    scale = {RADIUS * 2, RADIUS * 2, 1}}
            end
        end
    end
    pcall(function() Global.setDecals(keep) end)
    if any then
        self.setVectorLines(all)
    elseif refreshVectors then
        pcall(refreshVectors)
    else
        self.setVectorLines(all)
    end
end

local function setTargets(b, targets)
    local keep = {}
    for _, t in ipairs(targets) do keep[t.obj.getGUID()] = true end
    for guid, obj in pairs(b.inZone) do
        if not keep[guid] and obj ~= nil then obj.highlightOff() end
    end
    b.inZone = {}
    for _, t in ipairs(targets) do
        t.obj.highlightOn(t.obscured and HIGHLIGHT_OBSCURED or HIGHLIGHT)
        b.inZone[t.obj.getGUID()] = t.obj
    end
end

-- A small transparent button follows the aiming player's cursor: left-click
-- applies, right-click cancels. Its (invisible) label is the player's colour.
local function buttonIndex(color)
    for _, b in ipairs(self.getButtons() or {}) do
        if b.click_function == "ktBurnClick" and b.label == color then return b.index end
    end
    return nil
end

local function follow(color, pointer)
    local b = burns[color]
    if b.followAt then
        local dx, dz = pointer.x - b.followAt.x, pointer.z - b.followAt.z
        if dx * dx + dz * dz < FOLLOW_RECENTER ^ 2 then return end
    end
    b.followAt = {x = pointer.x, z = pointer.z}
    local lp = self.positionToLocal(Vector(pointer.x, pointer.y + 0.7, pointer.z))
    -- Button positions mirror x vs positionToLocal.
    local pos = {-lp.x, lp.y, lp.z}
    local idx = buttonIndex(color)
    if idx then return self.editButton({index = idx, position = pos}) end
    local sc = self.getScale()
    local span = FOLLOW_SIZE * UNITS_PER_IN
    local clear = {0, 0, 0, 0}
    self.createButton({
        click_function = "ktBurnClick", function_owner = self, label = color, font_color = clear,
        position = pos, rotation = {0, 0, 0},
        width = span / (sc.x ~= 0 and sc.x or 1), height = span / (sc.z ~= 0 and sc.z or 1),
        font_size = 100, color = clear, hover_color = clear, press_color = clear,
        tooltip = "Click: apply Burn\nRight-click: cancel",
    })
end

local function clear(color, text)
    local b = burns[color]
    if not b then return end
    if b.loop then Wait.stop(b.loop) end
    for _, obj in pairs(b.inZone) do
        if obj ~= nil then obj.highlightOff() end
    end
    burns[color] = nil
    local idx = buttonIndex(color)
    if idx then self.removeButton(idx) end
    local active = false
    for _, other in pairs(burns) do if type(other) == "table" and other.inZone then active = true end end
    drawAll()
    if not active then burns.baseLines = nil end
    if ktHudHide then ktHudHide(color, true); ktHudHide(color) end
    if text then hud(color, text, 3) end
end

local function tick(color)
    local b = burns[color]
    if not b then return end
    local pointer = Player[color] and Player[color].getPointerPosition()
    if not pointer then return end
    follow(color, pointer)
    local shooter = baseOf(self)
    local mx, mz = clamp(shooter, pointer.x, pointer.z)
    local key = string.format("%.2f|%.2f|%.2f|%.2f", mx, mz, shooter.x, shooter.z)
    if key == b.key then return end
    b.key = key
    b.shooterBase = shooter
    b.marker = {x = mx, y = pointer.y, z = mz}
    local targets = targetsIn(shooter, mx, mz)
    for _, t in ipairs(targets) do t.obscured = obscuredFor(shooter, t.obj) end
    setTargets(b, targets)
    drawAll()
    hud(color, #targets .. " operative" .. (#targets == 1 and "" or "s") .. " in the burn zone")
end

-- The operative's name without colour tags and the card's "C {8/8} " prefix.
local function nameOf(obj)
    local name = tostring(obj.getName() or "operative"):gsub("%b[]", "")
    name = name:gsub("^.-{%d+/%d+}%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return name ~= "" and name or "operative"
end

-- Obscured: see `obscured` below.
local IGNORE_TYPES = {Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
    Dice = true, Tile = true}
local NO_COVER = {"teleport", "fire step", "razor wire", "ladder"}

-- Name / description as plain lower-case text: BBCode tags removed (some
-- tables colour their terrain text). Plain finds only.
local function plainText(s)
    s = tostring(s or "")
    local out, i = {}, 1
    while true do
        local a = s:find("[", i, true)
        local b = a and s:find("]", a, true)
        if not b then
            out[#out + 1] = s:sub(i)
            break
        end
        out[#out + 1] = s:sub(i, a - 1)
        i = b + 1
    end
    return table.concat(out):lower()
end

-- First description line (plain).
local function firstLineOf(obj)
    local desc = plainText(obj.getDescription())
    local start = desc:find("%S") or 1
    local stop = desc:find("\n", start, true)
    return desc:sub(start, stop and stop - 1 or #desc)
end

local function ignored(obj)
    if obj == nil or obj == self or IGNORE_TYPES[obj.type] then return true end
    -- Skip a map label in front of the name: "(T) Teleport Pad".
    local name = plainText(obj.getName()):gsub("^%s+", "")
    if name:sub(1, 1) == "(" then
        local close = name:find(")", 1, true)
        if close and close <= 7 then name = name:sub(close + 1):gsub("^%s+", "") end
    end
    for _, prefix in ipairs(NO_COVER) do
        if name:sub(1, #prefix) == prefix then return true end
    end
    -- Exposed terrain never gives cover (fire steps, teleport pads, renamed or not).
    local first = firstLineOf(obj)
    if first:find("exposed", 1, true) and not first:find("accessible", 1, true) then return true end
    if obj.type == "Board" then
        local size = obj.getBoundsNormalized().size
        if math.min(size.x, size.z) >= 12 then return true end
    end
    for _, tag in ipairs(obj.getTags() or {}) do
        tag = tostring(tag)
        if tag == "KTUIMini" or tag == "KTUI_ToolActive" or tag == "KT24Token" or tag == "KT_Objective"
            or tag:find("KTUIToken", 1, true) == 1 then return true end
    end
    return false
end

local function heavy(obj)
    local desc = plainText(obj.getDescription())
    local first = firstLineOf(obj)
    for _, text in ipairs({plainText(obj.getName()), first, desc}) do
        if text:find("heavy", 1, true) then return true end
        if text:find("light", 1, true) or text:find("portable", 1, true) then return false end
    end
    return true
end

local function bottom(obj)
    local b = obj.getBounds()
    return b.center.y - b.size.y * 0.5
end

local function supports(obj, skip)
    local pos = obj.getPosition()
    for _, hit in ipairs(Physics.cast({origin = {x = pos.x, y = bottom(obj) + 0.5, z = pos.z},
            direction = {x = 0, y = -1, z = 0}, type = 1, max_distance = 1.5}) or {}) do
        if hit.hit_object ~= nil then skip[hit.hit_object.getGUID()] = true end
    end
end

-- How far point p is outside a base (negative inside).
local function gapTo(base, px, pz)
    local dx, dz = px - base.x, pz - base.z
    return math.sqrt(dx * dx + dz * dz) - radius(base, dx, dz)
end

-- Does the line a -> b cross Heavy terrain that is more than 1" from both bases?
local function lineHitsHeavy(a, b, s, t, skip)
    local d = {x = b.x - a.x, y = b.y - a.y, z = b.z - a.z}
    local len = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
    if len < 1e-6 then return false end
    local pieces = {}
    local function record(hits)
        for _, hit in ipairs(hits or {}) do
            local obj = hit.hit_object
            if hit.point and not ignored(obj) and not skip[obj.getGUID()] then
                local p = hit.point
                local at = ((p.x - a.x) * d.x + (p.y - a.y) * d.y + (p.z - a.z) * d.z) / len
                local piece = pieces[obj.getGUID()] or {obj = obj, sIn = at, sOut = at}
                piece.sIn, piece.sOut = math.min(piece.sIn, at), math.max(piece.sOut, at)
                pieces[obj.getGUID()] = piece
            end
        end
    end
    record(Physics.cast({origin = a, direction = d, type = 1, max_distance = len}))
    record(Physics.cast({origin = b, direction = {x = -d.x, y = -d.y, z = -d.z}, type = 1, max_distance = len}))
    for _, piece in pairs(pieces) do
        if heavy(piece.obj) then
            -- The stretch inside the piece: its ends and middle, 1" clear of both bases.
            for _, at in ipairs({piece.sIn, (piece.sIn + piece.sOut) / 2, piece.sOut}) do
                local px, pz = a.x + d.x * at / len, a.z + d.z * at / len
                if gapTo(s, px, pz) > 1 and gapTo(t, px, pz) > 1 then return true end
            end
        end
    end
    return false
end

-- Obscured (house reading, the rules don't define it for Burn): any line from
-- a point of the shooter's base (centre + 8 around the rim) to a facing part of
-- the target's base that passes through Heavy terrain more than 1" from both
-- operatives.
local function obscured(s, targetObj, t)
    local skip = {}
    supports(self, skip)
    supports(targetObj, skip)
    local ay, ty = bottom(self) + 0.1, bottom(targetObj) + 0.1
    local dx, dz = t.x - s.x, t.z - s.z
    local flat = math.sqrt(dx * dx + dz * dz)
    if flat < 1e-6 then return false end
    local nx, nz = -dz / flat, dx / flat
    local side = radius(t, nx, nz) * 0.95
    local facing = {}
    for _, k in ipairs({0, -1, 1, -0.5, 0.5}) do
        facing[#facing + 1] = {x = t.x + nx * side * k, y = ty, z = t.z + nz * side * k}
    end
    local origins = {{x = s.x, y = ay, z = s.z}}
    for i = 0, 7 do
        local ang = i * math.pi / 4
        local ox, oz = math.sin(ang), math.cos(ang)
        local r = radius(s, ox, oz) * 0.95
        origins[#origins + 1] = {x = s.x + ox * r, y = ay, z = s.z + oz * r}
    end
    for _, a in ipairs(origins) do
        for _, b in ipairs(facing) do
            if lineHitsHeavy(a, b, s, t, skip) then return true end
        end
    end
    return false
end

-- Obscured depends only on where the shooter and the target stand, not on the
-- marker: checked once per pair of positions while aiming.
local obscuredCache = {}
obscuredFor = function(shooter, targetObj)
    local t = baseOf(targetObj)
    local key = string.format("%s|%.2f|%.2f|%.2f|%.2f|%.2f", targetObj.getGUID(), shooter.x, shooter.z, t.x, t.y, t.z)
    if obscuredCache[key] == nil then
        local ok, result = pcall(obscured, shooter, targetObj, t)
        obscuredCache[key] = ok and result == true
    end
    return obscuredCache[key]
end

-- Apply: the names for everyone (closest first, a few seconds), zone removed.
local function apply(color)
    local b = burns[color]
    if not b or not b.marker then return end
    local targets = targetsIn(b.shooterBase, b.marker.x, b.marker.z)
    local names = {}
    for _, t in ipairs(targets) do
        names[#names + 1] = nameOf(t.obj) .. (obscuredFor(b.shooterBase, t.obj) and " (obscured)" or "")
    end
    obscuredCache = {}
    clear(color)
    if #names == 0 then return hud(color, "No operatives in the burn zone", HUD_SECONDS, true) end
    hud(color, names[1], HUD_SECONDS, true, {(table.unpack or unpack)(names, 2)})
end

local function start(color)
    if burns[color] then return apply(color) end
    if not burns.baseLines then burns.baseLines = self.getVectorLines() or {} end
    burns[color] = {inZone = {}}
    burns[color].loop = Wait.time(function() tick(color) end, TICK, -1)
    hud(color, "Aim the Burn marker, click to apply")
end
ktBurnStart = start

function ktBurnClick(obj, color, alt)
    if not burns[color] then return end
    if alt then return clear(color, "Burn cancelled.") end
    apply(color)
end

local previousButton = onScriptingButtonDown
function onScriptingButtonDown(index, color, ...)
    if burns[color] then
        if index == 10 then return clear(color, "Burn cancelled.") end
        if index == 9 then return apply(color) end
    end
    if previousButton then return previousButton(index, color, ...) end
end

local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    if hasBurnWeapon() then self.addContextMenuItem("Burn", start) end
end

-- A small Burn token on top of the health bar, like the counters' images (through
-- the extender's KT_UI_PARTS): left-click starts / applies Burn, right-click cancels.
function ktBurnUiClick(player, value)
    local color = player and player.color
    if not color then return end
    if value == "-2" then
        if burns[color] then clear(color, "Burn cancelled.") end
        return
    end
    start(color)
end

if KT_UI_PARTS and type(KT_BURN_TOKEN_URL) == "string" then
    table.insert(KT_UI_PARTS, {
        assets = {{name = "kt_burn_icon", url = KT_BURN_TOKEN_URL}},
        xml = function(xml)
            if not hasBurnWeapon() then return xml end
            local panel = '<Panel color="#00000000" width="45" height="45" offsetXY="0 -10">'
                .. '<Image image="kt_burn_icon" preserveAspect="true" rectAlignment="MiddleCenter"'
                .. ' onClick="ktBurnUiClick" tooltip="Burn" /></Panel>'
            return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
                return panel .. "\n    " .. layout
            end, 1))
        end,
    })
end
end)()
