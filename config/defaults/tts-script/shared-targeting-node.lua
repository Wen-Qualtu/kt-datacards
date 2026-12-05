-- KT Targeting node: targeting lines for every operative on the table. The
-- operative's KT_TOOLS connector calls sharedStartTargeting on the one object
-- tagged KTTargetingNode; the cone it spawns carries the targeting script
-- (ktui-target-cone.lua, SHARED_TARGET_CONE_CODE) only while it exists.
function sharedStartTargeting(params)
    -- First use after the table loads: check for an update (quietly, never on load).
    if type(sharedCheckOnFirstUse) == "function" then pcall(sharedCheckOnFirstUse) end
    local model = params and getObjectFromGUID(params.guid or "")
    if not model then
        if params and params.color then
            broadcastToColor("KT Targeting: model not found.", params.color, {1, 0.5, 0})
        end
        return
    end
    local cone = spawnObject({
        type = "Custom_Model",
        scale = {1, 1, 1},
        rotation = {0, 0, 0},
        position = {0, 2, 0},
    })
    cone.setCustomObject({
        mesh = "https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/CONE.obj",
        diffuse = "https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/KTMT%20Diffuse.png",
        collider = "https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/CONE_COLLIDER.obj",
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
    cone.setLuaScript('GUIDModel = "' .. model.getGUID() .. '"\n' .. SHARED_TARGET_CONE_CODE)
end
