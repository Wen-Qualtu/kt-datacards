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
-- highlighted and the HUD lists them closest first. Burn again (or key 9)
-- places it and shows the list to everyone; Burn again / 0 clears it, 0 while
-- aiming cancels. Visible / obscured stays the players' call.
local BURN_RANGE = 6
local BURN_RADIUS = 20 / 25.4     -- 40mm marker
local BURN_TICK = 0.05
local BURN_HIGHLIGHT = {1, 0.35, 0}
local MM = 1 / 25.4
local burns = {}                  -- player colour -> {shooter, marker, placed, loop, inZone}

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

local function burnDrawAll()
    local all = {}
    for _, b in pairs(burns) do
        if b.marker then
            for _, l in ipairs(burnLines(b)) do all[#all + 1] = l end
        end
    end
    self.setVectorLines(all)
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

local function burnList(targets)
    local notes = {}
    for i, t in ipairs(targets) do
        local name = tostring(t.obj.getName() or "operative"):gsub("%b[]", "")
        notes[#notes + 1] = string.format('%d. %s  %.1f"', i, name, t.gap)
    end
    return notes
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
    ktHudHide(color, true)
    ktHudHide(color)
    if text then ktHud(color, burnHud(text, 3)) end
end

local function burnTick(color)
    local b = burns[color]
    if not b or b.placed then return end
    local shooterObj = getObjectFromGUID(b.shooter)
    local pointer = Player[color] and Player[color].getPointerPosition()
    if shooterObj == nil then return burnClear(color, "The operative is gone.") end
    if not pointer then return end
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
    ktHud(color, burnHud(#targets .. " operative" .. (#targets == 1 and "" or "s") .. " in the burn zone",
        nil, false, {"Burn again (or 9) to place the marker, 0 to cancel"}))
end

local function burnPlace(color)
    local b = burns[color]
    if not b or not b.marker then return end
    if b.loop then Wait.stop(b.loop) end
    b.loop, b.placed = nil, true
    local shooterObj = getObjectFromGUID(b.shooter)
    local targets = shooterObj and burnTargets(shooterObj, b.shooterBase, b.marker.x, b.marker.z) or {}
    burnSetTargets(b, targets)
    ktHudHide(color)
    local notes = burnList(targets)
    notes[#notes + 1] = {text = "Not in cover; check visible / obscured. Burn again or 0 to clear.", color = "FF9F1A"}
    ktHud(color, burnHud(#targets == 0 and "No operatives in the burn zone"
        or "Shoot each, closest first:", nil, true, notes))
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
    if b and b.shooter == model.getGUID() then
        if b.placed then return burnClear(color) end
        return burnPlace(color)
    end
    if b then burnClear(color) end
    pending[color] = nil
    burns[color] = {shooter = model.getGUID(), inZone = {}}
    burns[color].loop = Wait.time(function() burnTick(color) end, BURN_TICK, -1)
    ktHud(color, burnHud("Aim the 40mm Burn marker (wholly within 6\")", nil, false,
        {"Burn again (or 9) to place the marker, 0 to cancel"}))
end

function onScriptingButtonDown(index, color)
    local b = burns[color]
    if not b then return end
    if index == 10 then
        burnClear(color, b.placed and nil or "Burn cancelled.")
    elseif index == 9 then
        if b.placed then burnClear(color) else burnPlace(color) end
    end
end
