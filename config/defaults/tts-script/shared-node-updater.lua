-- KT_SHARED_UPDATER --
-- Update check for the KT Move and KT Targeting nodes, appended after the node
-- logic. The saved node keeps three lines in front of it:
--   KT_SHARED_MANIFEST_URL = output/_generic-tts-objects/scripts/<role>-node/manifest.json
--   KT_SHARED_ROLE         = "move" or "targeting" (the manifest key)
--   KT_SHARED_VERSION      = the version of the logic below
-- A newer published node is announced, not installed: TTS 2.0 stops an object
-- rewriting its own script with logic that writes scripts.
-- The contract is described in docs/ktui-extender.md.
;(function()
local sharedUpdaterPreviousLoad = onLoad
local sharedUpdaterPreviousDestroy = onDestroy
local sharedUpdaterChecking = false
local sharedUpdaterDestroyed = false
local sharedUpdaterTimer = nil
local sharedUpdaterQuiet = false      -- the automatic first-use check says nothing
local sharedUpdaterFirstUseDone = false

local function sharedUpdaterMessage(message, player)
    if sharedUpdaterQuiet then return end
    local text = "[KT " .. tostring(KT_SHARED_ROLE) .. " node] " .. message
    if player and player ~= "" then
        printToColor(text, player, {1, 0.75, 0.3})
    else
        printToAll(text, {1, 0.75, 0.3})
    end
end

local function sharedUpdaterResponse(response)
    local status = response and tonumber(response.response_code)
    return response and not response.is_error and status and status >= 200
        and status < 300 and type(response.text) == "string"
end

function sharedCheckUpdates(player, quiet)
    if sharedUpdaterDestroyed then return end
    if sharedUpdaterChecking then
        if not quiet then sharedUpdaterQuiet = false end
        sharedUpdaterMessage("An update check is already in progress.", player)
        return
    end
    if type(KT_SHARED_MANIFEST_URL) ~= "string"
        or not KT_SHARED_MANIFEST_URL:match("^https?://[^?#]+/[^/?#]+")
        or (KT_SHARED_ROLE ~= "move" and KT_SHARED_ROLE ~= "targeting")
        or type(KT_SHARED_VERSION) ~= "string" or KT_SHARED_VERSION == "" then
        sharedUpdaterMessage("Invalid updater header; keeping installed script.", player)
        return
    end
    sharedUpdaterChecking = true
    sharedUpdaterQuiet = quiet == true
    local function fail(reason)
        sharedUpdaterChecking = false
        sharedUpdaterMessage(reason .. "; keeping installed script.", player)
    end
    local ok, err = pcall(function()
        local separator = KT_SHARED_MANIFEST_URL:find("?", 1, true) and "&" or "?"
        WebRequest.get(KT_SHARED_MANIFEST_URL .. separator .. "t=" .. tostring(os.time()), function(response)
            if sharedUpdaterDestroyed then return end
            if not sharedUpdaterResponse(response) or #response.text > 65536 then
                fail("Manifest request failed")
                return
            end
            local decoded, manifest = pcall(JSON.decode, response.text)
            local entry = decoded and type(manifest) == "table" and manifest[KT_SHARED_ROLE]
            if not decoded or type(manifest) ~= "table" or manifest.schema ~= 1
                or type(entry) ~= "table" or type(entry.version) ~= "string"
                or entry.version == "" or #entry.version > 256
                or type(entry.file) ~= "string" or #entry.file > 255
                or not entry.file:match("^[%w_.%-]+$") or entry.file:find("..", 1, true) then
                fail("Invalid manifest")
                return
            end
            if entry.version == KT_SHARED_VERSION then
                sharedUpdaterChecking = false
                sharedUpdaterMessage("Already up to date (version " .. KT_SHARED_VERSION .. ").", player)
                return
            end
            -- TTS 2.0 stops an object that rewrites its own script with logic
            -- that writes scripts: a newer node is only announced.
            sharedUpdaterChecking = false
            sharedUpdaterQuiet = false
            sharedUpdaterMessage("A newer node (" .. entry.version .. ") is published: replace this node to get it."
                .. " This one keeps working.", player)
        end)
    end)
    if not ok then fail("Manifest request failed: " .. tostring(err)) end
end

function onLoad(...)
    sharedUpdaterDestroyed = false
    if sharedUpdaterPreviousLoad then
        local ok, err = pcall(sharedUpdaterPreviousLoad, ...)
        if not ok then sharedUpdaterMessage("Original onLoad failed: " .. tostring(err)) end
    end
    self.addContextMenuItem("Check for update", function(player) sharedCheckUpdates(player) end)
    -- Check quietly a while after the table has loaded (a small manifest request;
    -- nothing heavy during the load). Installs once no move is running.
    Wait.time(function()
        if not sharedUpdaterDestroyed then sharedCheckOnFirstUse() end
    end, 15)
end

-- Called after load (above) and by the node on its first use (a move /
-- targeting), whichever comes first; checks once per load, quietly. A newer
-- version is installed once no move is running (sharedToolsBusy).
function sharedCheckOnFirstUse()
    if sharedUpdaterFirstUseDone then return end
    sharedUpdaterFirstUseDone = true
    sharedCheckUpdates(nil, true)
end

function onDestroy(...)
    sharedUpdaterDestroyed = true
    if sharedUpdaterTimer then
        Wait.stop(sharedUpdaterTimer)
        sharedUpdaterTimer = nil
    end
    if sharedUpdaterPreviousDestroy then return sharedUpdaterPreviousDestroy(...) end
end
end)()
