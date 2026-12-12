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

KT_NODE_RELEASE = "2026-12-12"
