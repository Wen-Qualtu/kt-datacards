-- KT Targeting node: targeting lines for every operative on the table. The
-- operative's KT_TOOLS connector (context item or the Attack button) calls
-- sharedStartTargeting on the one object tagged KTTargetingNode. The player then
-- clicks the operative to shoot (the pick is put straight back). Only then a cone
-- is spawned, with that target
-- already selected and the lines drawn. The shooter can't target itself, and
-- each player has at most one cone. The cone carries the targeting script
-- (ktui-target-cone.lua, SHARED_TARGET_CONE_CODE) only while it exists.
-- Feedback goes to the top-centre HUD, not the chat: hints (select a target,
-- cancelled, ...) only to that player, the chosen target to everyone. (TTS errors
-- on onPlayerAction in an object script, so a pick can't be stopped beforehand.)
local pending = {}   -- player colour -> GUID of the shooter waiting for a target
local pendingUntil = {} -- player colour -> os.time() the request expires (with its HUD hint)
local PENDING_SECONDS = 30
local cones = {}     -- player colour -> that player's cone

local SELECT_TEXT = "Select a target: click the operative to shoot. Press again to cancel."
-- Hints only to that player; `shared` callouts to everyone.
local function shoot(text, seconds, shared) return {type = "Shoot", text = text, seconds = seconds or 4, shared = shared} end

local function spawnCone(model, target, color)
    -- A cone finished with key 3 is already gone; a destroyed object equals nil
    -- in TTS, and touching it throws an error pcall can't catch.
    local old = cones[color]
    cones[color] = nil
    if old ~= nil then old.destruct() end
    local p = target.getPosition()
    local cone = spawnObject({
        type = "Custom_Model",
        scale = {1, 1, 1},
        rotation = {0, 0, 0},
        position = {p.x, p.y + 2, p.z},
    })
    cone.setCustomObject({
        mesh = KT_TARGET_CONE_ASSETS.mesh,
        diffuse = KT_TARGET_CONE_ASSETS.diffuse,
        collider = KT_TARGET_CONE_ASSETS.collider,
        type = 0, material = 0, specular_intensity = 0, specular_sharpness = 7,
        freshnel_strength = 0.4,
    })
    cone.angular_drag = 120
    cone.bounciness = 0
    cone.dynamic_friction = 1
    cone.drag = 120
    cone.mass = 10
    cone.static_friction = 1
    cone.use_gravity = false
    cone.setLuaScript(string.format("GUIDModel = %q\nKT_TARGET_GUID = %q\nKT_TARGET_COLOR = %q\n",
        model.getGUID(), target.getGUID(), color) .. SHARED_TARGET_CONE_CODE)
    cones[color] = cone
end

-- A player waiting for a target picked up `obj`. Returns true when the pick was
-- for targeting.
local function pickTarget(color, obj)
    local shooter = pending[color]
    if shooter and os.time() > (pendingUntil[color] or 0) then
        -- The hint is gone: later pickups are ordinary pickups again.
        pending[color], shooter = nil, nil
    end
    if not shooter or not obj then return false end
    if obj.getGUID() == shooter then
        pendingUntil[color] = os.time() + PENDING_SECONDS
        ktHud(color, shoot("Can't target yourself: select another operative.", PENDING_SECONDS))
        return true
    end
    if not obj.hasTag("KTUIMini") then return false end
    pending[color] = nil
    local model = getObjectFromGUID(shooter)
    if not model then
        ktHud(color, shoot("The shooting operative is gone."))
        return true
    end
    ktHudHide(color)
    ktHud(color, shoot("Target: " .. tostring(obj.getName() or "operative"), 2, true))
    -- The cone draws from where the target stands: spawn it once it is put back.
    return true, function() spawnCone(model, obj, color) end
end

function sharedStartTargeting(params)
    -- First use after the table loads: check for an update (quietly, never on load).
    if type(sharedCheckOnFirstUse) == "function" then pcall(sharedCheckOnFirstUse) end
    local color = params and params.color
    local model = params and getObjectFromGUID(params.guid or "")
    if not model then
        ktHud(color, shoot("Operative not found."))
        return
    end
    if pending[color] == model.getGUID() then
        pending[color] = nil
        ktHud(color, shoot("Cancelled.", 3))
        return
    end
    pending[color] = model.getGUID()
    pendingUntil[color] = os.time() + PENDING_SECONDS
    ktHud(color, shoot(SELECT_TEXT, PENDING_SECONDS))
end

-- Clicking the target selects it: the pick is put straight back where it was
-- picked up from (pick_up_position: the object is already lifted when this
-- runs), so the target (or the refused shooter) doesn't move. `after` runs once
-- it is back.
local function putBack(obj, after)
    local p, r = obj.pick_up_position, obj.pick_up_rotation
    if not p then p, r = obj.getPosition(), obj.getRotation() end
    pcall(function() obj.drop() end)
    Wait.frames(function()
        if obj ~= nil then
            obj.setPosition(p)
            obj.setRotation(r)
            obj.setVelocity({0, 0, 0})
            obj.setAngularVelocity({0, 0, 0})
        end
        if after then Wait.frames(after, 2) end
    end, 1)
end

function onObjectPickUp(color, obj)
    local picked, after = pickTarget(color, obj)
    if picked then putBack(obj, after) end
end

-- ---------------------------------------------------------------- Burn ----
-- Burn weapon rule (Nobz Mob Skorcha Boss): no target is selected. A 40mm Burn
-- marker is placed wholly within 6" of the operative; the burn zone is the marker
-- plus the area between it and the operative. The marker outline follows the
-- cursor (clamped), side lines show the zone, every operative in it is
-- highlighted and the HUD shows how many. A click (or Burn again / key 9)
-- applies it: everyone sees the names, closest first, with "(obscured)" where
-- Heavy terrain is in the way, for a few seconds, and the zone is removed.
-- Right-click or 0 cancels.
local BURN_RANGE = 6
local BURN_RADIUS = 20 / 25.4     -- 40mm marker
local BURN_TICK = 0.05
local BURN_HIGHLIGHT = {1, 0.35, 0}
local BURN_BUTTON_UNITS_PER_IN = 450   -- createButton size per inch (as the Move node's catcher)
local BURN_HUD_SECONDS = 10
local BURN_FOLLOW_SIZE = 2           -- inches, the cursor-following click button
local BURN_FOLLOW_RECENTER = 0.6
local MM = 1 / 25.4
local burns = {}                  -- player colour -> {shooter, marker, shooterBase, loop, inZone}

local function burnHud(text, seconds, shared, notes)
    return {type = "Burn", text = text, notes = notes, seconds = seconds, shared = shared}
end

-- The base as an ellipse: centre, half-width a, half-length b (along the front), heading.
function burnBase(obj)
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
function burnRadius(base, dx, dz)
    if base.a == base.b then return base.a end
    local len = math.sqrt(dx * dx + dz * dz)
    if len < 1e-6 then return base.b end
    local angle = math.atan2(dx, dz) - base.h
    local c, s = math.cos(angle), math.sin(angle)
    return 1 / math.sqrt((c / base.b) ^ 2 + (s / base.a) ^ 2)
end

-- The marker centre for the cursor: wholly within 6" of the shooter's base.
function burnClamp(shooter, px, pz)
    local dx, dz = px - shooter.x, pz - shooter.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 1e-6 then return shooter.x, shooter.z end
    local maxD = burnRadius(shooter, dx, dz) + BURN_RANGE - BURN_RADIUS
    if d <= maxD then return px, pz end
    return shooter.x + dx / d * maxD, shooter.z + dz / d * maxD
end

-- Gap between `base` and the zone (shooter base + marker + the area between).
function burnZoneGap(shooter, mx, mz, base)
    local sx, sz = shooter.x, shooter.z
    local vx, vz = mx - sx, mz - sz
    local len2 = vx * vx + vz * vz
    local t = 0
    if len2 > 1e-9 then
        t = math.max(0, math.min(1, ((base.x - sx) * vx + (base.z - sz) * vz) / len2))
    end
    local cx, cz = sx + vx * t, sz + vz * t
    local side = len2 > 1e-9 and burnRadius(shooter, -vz, vx) or burnRadius(shooter, 1, 0)
    local zoneR = side + (BURN_RADIUS - side) * t
    local dx, dz = base.x - cx, base.z - cz
    local d = math.sqrt(dx * dx + dz * dz)
    return d - zoneR - burnRadius(base, -dx, -dz)
end

-- Operatives (KTUIMini, not the shooter) in the zone, closest to the shooter first.
function burnTargets(shooterObj, shooter, mx, mz)
    local found = {}
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        if obj ~= shooterObj and obj.getGUID() ~= shooterObj.getGUID() then
            local base = burnBase(obj)
            if burnZoneGap(shooter, mx, mz, base) <= 0 then
                local dx, dz = base.x - shooter.x, base.z - shooter.z
                local d = math.sqrt(dx * dx + dz * dz)
                local gap = d - burnRadius(shooter, dx, dz) - burnRadius(base, -dx, -dz)
                found[#found + 1] = {obj = obj, gap = math.max(0, gap)}
            end
        end
    end
    table.sort(found, function(p, q) return p.gap < q.gap end)
    return found
end

local function burnLine(points, color)
    local loc = {}
    for i, p in ipairs(points) do
        local l = self.positionToLocal(p)
        loc[i] = {l.x, l.y, l.z}
    end
    return {points = loc, color = color, thickness = 0.05 / math.max(0.01, self.getScale().x)}
end

local function burnLines(b)
    local lines, s, m = {}, b.shooterBase, b.marker
    local y = m.y + 0.06
    local circle = {}
    for i = 0, 40 do
        local t = i / 40 * 2 * math.pi
        circle[#circle + 1] = Vector(m.x + math.sin(t) * BURN_RADIUS, y, m.z + math.cos(t) * BURN_RADIUS)
    end
    lines[#lines + 1] = burnLine(circle, {1, 0.45, 0})
    local vx, vz = m.x - s.x, m.z - s.z
    local len = math.sqrt(vx * vx + vz * vz)
    if len > 1e-3 then
        local nx, nz = -vz / len, vx / len
        local rs = burnRadius(s, nx, nz)
        local sy = s.y + 0.06
        for _, sign in ipairs({1, -1}) do
            lines[#lines + 1] = burnLine({
                Vector(s.x + nx * rs * sign, sy, s.z + nz * rs * sign),
                Vector(m.x + nx * BURN_RADIUS * sign, y, m.z + nz * BURN_RADIUS * sign)}, {1, 0.45, 0})
        end
    end
    return lines
end

-- The Burn token's picture under the marker: a Global decal (a flat image, no
-- collider, so it can't knock models over). Other scripts' decals are kept.
local BURN_DECAL_PREFIX = "KTBurn_"
local BURN_TOKEN_PATH = "/output/nobz-mob/tokens/nobz-mob-burn.png"

local function burnTokenUrl()
    local base = type(KT_SHARED_MANIFEST_URL) == "string" and KT_SHARED_MANIFEST_URL:match("^(.-)/output/")
    return (base or "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main") .. BURN_TOKEN_PATH
end

local function burnDecals()
    local keep = {}
    local ok, current = pcall(function() return Global.getDecals() end)
    for _, d in ipairs(ok and type(current) == "table" and current or {}) do
        if tostring(d.name or ""):sub(1, #BURN_DECAL_PREFIX) ~= BURN_DECAL_PREFIX then keep[#keep + 1] = d end
    end
    local size = BURN_RADIUS * 2
    for color, b in pairs(burns) do
        if b.marker then
            keep[#keep + 1] = {name = BURN_DECAL_PREFIX .. color, url = burnTokenUrl(),
                position = {b.marker.x, b.marker.y + 0.03, b.marker.z}, rotation = {90, 0, 0},
                scale = {size, size, 1}}
        end
    end
    pcall(function() Global.setDecals(keep) end)
end

local function burnDrawAll()
    local all = {}
    for _, b in pairs(burns) do
        if b.marker then
            for _, l in ipairs(burnLines(b)) do all[#all + 1] = l end
        end
    end
    self.setVectorLines(all)
    burnDecals()
end

local function burnSetTargets(b, targets)
    local keep = {}
    for _, t in ipairs(targets) do keep[t.obj.getGUID()] = true end
    for guid, obj in pairs(b.inZone) do
        if not keep[guid] and obj ~= nil then obj.highlightOff() end
    end
    b.inZone = {}
    for _, t in ipairs(targets) do
        t.obj.highlightOn(BURN_HIGHLIGHT)
        b.inZone[t.obj.getGUID()] = t.obj
    end
end

-- A small transparent button follows the aiming player's cursor (like the Move
-- node's): left-click applies the Burn, right-click cancels. Its (invisible)
-- label is the player's colour; buttons are shared, so a click is only used for
-- the clicking player's own Burn.
local function burnButtonIndex(color)
    for _, b in ipairs(self.getButtons() or {}) do
        if b.click_function == "ktBurnClick" and b.label == color then return b.index end
    end
    return nil
end

local function burnFollow(color, pointer)
    local b = burns[color]
    if not b or not pointer then return end
    if b.followAt then
        local dx, dz = pointer.x - b.followAt.x, pointer.z - b.followAt.z
        if dx * dx + dz * dz < BURN_FOLLOW_RECENTER ^ 2 then return end
    end
    b.followAt = {x = pointer.x, z = pointer.z}
    local lp = self.positionToLocal(Vector(pointer.x, pointer.y + 0.7, pointer.z))
    -- Button positions mirror x vs positionToLocal.
    local pos = {-lp.x, lp.y, lp.z}
    local idx = burnButtonIndex(color)
    if idx then return self.editButton({index = idx, position = pos}) end
    local sc = self.getScale()
    local span = BURN_FOLLOW_SIZE * BURN_BUTTON_UNITS_PER_IN
    local clear = {0, 0, 0, 0}
    self.createButton({
        click_function = "ktBurnClick", function_owner = self, label = color, font_color = clear,
        position = pos, rotation = {0, 0, 0},
        width = span / (sc.x ~= 0 and sc.x or 1), height = span / (sc.z ~= 0 and sc.z or 1),
        font_size = 100, color = clear, hover_color = clear, press_color = clear,
        tooltip = "Click: apply Burn\nRight-click: cancel",
    })
end

local function burnRemoveButton(color)
    local idx = burnButtonIndex(color)
    if idx then self.removeButton(idx) end
end

local function burnClear(color, text)
    local b = burns[color]
    if not b then return end
    if b.loop then Wait.stop(b.loop) end
    for _, obj in pairs(b.inZone) do
        if obj ~= nil then obj.highlightOff() end
    end
    burns[color] = nil
    burnDrawAll()
    burnRemoveButton(color)
    ktHudHide(color, true)
    ktHudHide(color)
    if text then ktHud(color, burnHud(text, 3)) end
end

local function burnTick(color)
    local b = burns[color]
    if not b then return end
    local shooterObj = getObjectFromGUID(b.shooter)
    local pointer = Player[color] and Player[color].getPointerPosition()
    if shooterObj == nil then return burnClear(color, "The operative is gone.") end
    if not pointer then return end
    burnFollow(color, pointer)
    local shooter = burnBase(shooterObj)
    local mx, mz = burnClamp(shooter, pointer.x, pointer.z)
    local key = string.format("%.2f|%.2f|%.2f|%.2f", mx, mz, shooter.x, shooter.z)
    if key == b.key then return end
    b.key = key
    b.shooterBase = shooter
    b.marker = {x = mx, y = pointer.y, z = mz}
    local targets = burnTargets(shooterObj, shooter, mx, mz)
    burnSetTargets(b, targets)
    burnDrawAll()
    ktHud(color, burnHud(#targets .. " operative" .. (#targets == 1 and "" or "s") .. " in the burn zone"))
end

-- The operative's name without colour tags and the card's "C {8/8} " prefix.
local function burnName(obj)
    local name = tostring(obj.getName() or "operative"):gsub("%b[]", "")
    name = name:gsub("^.-{%d+/%d+}%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return name ~= "" and name or "operative"
end

-- Obscured (approximate, like the cone's rules): a sight line from the shooter
-- to the target's base crosses Heavy terrain more than 1" from both bases.
local BURN_IGNORE_TYPES = {Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
    Dice = true, Tile = true}
local BURN_NO_COVER = {"teleport", "fire step", "razor wire", "ladder"}

local function burnIgnored(obj)
    if obj == nil or obj == self or BURN_IGNORE_TYPES[obj.type] then return true end
    local name = tostring(obj.getName() or ""):lower():gsub("^%s+", "")
    for _, prefix in ipairs(BURN_NO_COVER) do
        if name:sub(1, #prefix) == prefix then return true end
    end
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

local function burnHeavy(obj)
    local desc = tostring(obj.getDescription() or ""):lower()
    local first = desc:match("^%s*([^\n]*)") or ""
    for _, text in ipairs({tostring(obj.getName() or ""):lower(), first, desc}) do
        if text:find("heavy", 1, true) then return true end
        if text:find("light", 1, true) or text:find("portable", 1, true) then return false end
    end
    return true
end

local function burnBottom(obj)
    local b = obj.getBounds()
    return b.center.y - b.size.y * 0.5
end

-- What a model stands on never intervenes.
local function burnSupports(obj, skip)
    local pos = obj.getPosition()
    for _, hit in ipairs(Physics.cast({origin = {x = pos.x, y = burnBottom(obj) + 0.5, z = pos.z},
            direction = {x = 0, y = -1, z = 0}, type = 1, max_distance = 1.5}) or {}) do
        if hit.hit_object ~= nil then skip[hit.hit_object.getGUID()] = true end
    end
end

function burnObscured(shooterObj, s, targetObj, t)
    local skip = {}
    burnSupports(shooterObj, skip)
    burnSupports(targetObj, skip)
    local a = {x = s.x, y = burnBottom(shooterObj) + 0.1, z = s.z}
    local ty = burnBottom(targetObj) + 0.1
    local dx, dz = t.x - s.x, t.z - s.z
    local flat = math.sqrt(dx * dx + dz * dz)
    if flat < 1e-6 then return false end
    local nx, nz = -dz / flat, dx / flat
    local side = burnRadius(t, nx, nz) * 0.9
    local near = burnRadius(s, dx, dz) + 1
    for _, k in ipairs({0, -1, 1}) do
        local b = {x = t.x + nx * side * k, y = ty, z = t.z + nz * side * k}
        local d = {x = b.x - a.x, y = b.y - a.y, z = b.z - a.z}
        local len = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
        local far = len - burnRadius(t, -dx, -dz) - 1
        local pieces = {}
        local function record(hits)
            for _, hit in ipairs(hits or {}) do
                local obj = hit.hit_object
                if hit.point and not burnIgnored(obj) and not skip[obj.getGUID()] then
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
            if piece.sOut > near and piece.sIn < far and burnHeavy(piece.obj) then return true end
        end
    end
    return false
end

-- Apply: list the operatives in the zone for everyone (closest first, for a few
-- seconds) and remove the zone from the table.
local function burnPlace(color)
    local b = burns[color]
    if not b or not b.marker then return end
    local shooterObj = getObjectFromGUID(b.shooter)
    local targets = shooterObj and burnTargets(shooterObj, b.shooterBase, b.marker.x, b.marker.z) or {}
    local names = {}
    for _, t in ipairs(targets) do
        local okObscured, obscured = pcall(burnObscured, shooterObj, b.shooterBase, t.obj, burnBase(t.obj))
        names[#names + 1] = burnName(t.obj) .. ((okObscured and obscured) and " (obscured)" or "")
    end
    burnClear(color)
    if #names == 0 then
        return ktHud(color, burnHud("No operatives in the burn zone", BURN_HUD_SECONDS, true))
    end
    ktHud(color, burnHud(names[1], BURN_HUD_SECONDS, true, {(table.unpack or unpack)(names, 2)}))
end

function ktBurnClick(obj, color, alt)
    if not burns[color] then return end
    if alt then return burnClear(color, "Burn cancelled.") end
    burnPlace(color)
end

function sharedStartBurn(params)
    if type(sharedCheckOnFirstUse) == "function" then pcall(sharedCheckOnFirstUse) end
    local color = params and params.color
    local model = params and getObjectFromGUID(params.guid or "")
    if not model then
        ktHud(color, burnHud("Operative not found.", 4))
        return
    end
    local b = burns[color]
    if b and b.shooter == model.getGUID() then return burnPlace(color) end
    if b then burnClear(color) end
    pending[color] = nil
    burns[color] = {shooter = model.getGUID(), inZone = {}}
    burns[color].loop = Wait.time(function() burnTick(color) end, BURN_TICK, -1)
    ktHud(color, burnHud("Aim the Burn marker, click to apply"))
end

function onScriptingButtonDown(index, color)
    local b = burns[color]
    if not b then return end
    if index == 10 then
        burnClear(color, "Burn cancelled.")
    elseif index == 9 then
        burnPlace(color)
    end
end

KT_NODE_RELEASE = "2026-12-12"
