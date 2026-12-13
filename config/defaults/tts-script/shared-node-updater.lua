-- KT_SHARED_UPDATER --
-- Self-update for the KT Move and KT Targeting nodes, appended after the node
-- logic. The saved node keeps three lines in front of it:
--   KT_SHARED_MANIFEST_URL = output/_generic-tts-objects/scripts/<role>-node/manifest.json
--   KT_SHARED_ROLE         = "move" or "targeting" (the manifest key)
--   KT_SHARED_VERSION      = the version of the logic below
-- A downloaded file must contain "-- KT_SHARED_ROLE <role> --" and this marker
-- and compile; it is not installed while a move is running (sharedToolsBusy).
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

local function sharedUpdaterBusy()
    if type(sharedToolsBusy) ~= "function" then return false end
    local ok, busy = pcall(sharedToolsBusy)
    -- If the tool cannot say whether it is busy, do not interrupt a session.
    return not ok or busy ~= false
end

local function sharedUpdaterValidBody(body, role)
    if type(body) ~= "string" or body == "" or body:find("%z") then return false end
    local beginning = body:match("^%s*(.)")
    if beginning == "<" or beginning == "{" or beginning == "[" then return false end
    local marker = "-- KT_SHARED_ROLE " .. role .. " --"
    local found = false
    for line in (body .. "\n"):gmatch("(.-)\r?\n") do
        if line == marker then found = true; break end
    end
    if not found or not body:find("-- KT_SHARED_UPDATER --", 1, true) then return false end
    local compiler = type(loadstring) == "function" and loadstring
        or (type(load) == "function" and load)
    if compiler then
        local ok, compiled = pcall(compiler, body)
        if not ok or not compiled then return false end
    end
    return true
end

local function sharedUpdaterInstall(body, version, player, deferred)
    if sharedUpdaterDestroyed then return end
    if sharedUpdaterBusy() then
        if not deferred then
            sharedUpdaterMessage("Update ready; waiting for active tools to finish.", player)
        end
        sharedUpdaterTimer = Wait.time(function()
            sharedUpdaterTimer = nil
            sharedUpdaterInstall(body, version, player, true)
        end, 5)
        return
    end
    local ok, oldScript = pcall(function() return self.getLuaScript() end)
    if not ok or type(oldScript) ~= "string" or oldScript == "" then
        sharedUpdaterChecking = false
        sharedUpdaterMessage("Cannot preserve installed script; update cancelled.", player)
        return
    end
    local header = "KT_SHARED_MANIFEST_URL = " .. string.format("%q", KT_SHARED_MANIFEST_URL)
        .. "\nKT_SHARED_ROLE = " .. string.format("%q", KT_SHARED_ROLE)
        .. "\nKT_SHARED_VERSION = " .. string.format("%q", version) .. "\n"
    local installed, err = pcall(function()
        self.setLuaScript(header .. body)
        self.reload()
    end)
    if not installed then
        pcall(function() self.setLuaScript(oldScript) end)
        sharedUpdaterChecking = false
        sharedUpdaterMessage("Update failed; kept installed script: " .. tostring(err), player)
        return
    end
    sharedUpdaterChecking = false
    sharedUpdaterMessage("Updated to " .. version .. ".", player)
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
            local base = KT_SHARED_MANIFEST_URL:match("^(https?://[^?#]*/)[^/?#]+")
            local cacheVersion = entry.version:gsub("[^%w%-_%.~]", function(c)
                return string.format("%%%02X", string.byte(c))
            end)
            local requested, requestError = pcall(function()
                WebRequest.get(base .. entry.file .. "?v=" .. cacheVersion, function(scriptResponse)
                    if sharedUpdaterDestroyed then return end
                    if not sharedUpdaterResponse(scriptResponse)
                        or not sharedUpdaterValidBody(scriptResponse.text, KT_SHARED_ROLE) then
                        fail("Invalid or unavailable role script")
                        return
                    end
                    sharedUpdaterInstall(scriptResponse.text, entry.version, player)
                end)
            end)
            if not requested then fail("Role request failed: " .. tostring(requestError)) end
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
