-- Kill Team Spawner (clean) — spawns bare {Team}.json directly.
--
-- Reads output/team-urls.json (small index of clean per-team URLs), shows a
-- searchable team menu, downloads the chosen team's bare object JSON, hands it straight to
-- spawnObjectJSON. No save-file slicing, no manual URL cache-busting (the
-- generated files already carry ?v= on every asset URL).
--
-- Self-updating: the saved spawner keeps three lines in front of this logic,
--   SPAWNER_REPO_BASE_URL   = where team-urls.json is read
--   KT_SPAWNER_MANIFEST_URL = output/_generic-tts-objects/scripts/team-spawner/manifest.json
--   KT_SPAWNER_VERSION      = the version of the logic below
-- Nothing is downloaded on load. The first Spawn Team click reads the manifest;
-- when that lists another version it swaps in that logic (same three lines, new
-- version), reloads and opens the menu for the same player. A failed download
-- keeps the current logic and carries on.
-- KT_SPAWNER_LOGIC (marker: a downloaded spawner must contain it)

local REPO_BASE_URL = type(SPAWNER_REPO_BASE_URL) == "string" and SPAWNER_REPO_BASE_URL
    or "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main"
local TEAM_URLS_URL = REPO_BASE_URL .. "/output/team-urls.json"
-- Cards download what they stamp from main's card-tools. A spawner published
-- elsewhere (an ACC test copy: acc/_generic-tts-objects on its branch) points the
-- boxes it spawns at the card tools next to its own manifest.
local MAIN_CARD_TOOLS = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/output/_generic-tts-objects/scripts/card-tools/"
local PUBLISHED_URL = type(KT_SPAWNER_MANIFEST_URL) == "string"
    and KT_SPAWNER_MANIFEST_URL:match("^(.*/)scripts/team%-spawner/manifest%.json")
    or (REPO_BASE_URL .. "/output/_generic-tts-objects/")
local CARD_TOOLS = PUBLISHED_URL .. "scripts/card-tools/"

local function withBranchCardTools(json)
    if CARD_TOOLS == MAIN_CARD_TOOLS then return json end
    local parts, from = {}, 1
    while true do
        local a, b = json:find(MAIN_CARD_TOOLS, from, true)
        if not a then break end
        parts[#parts + 1] = json:sub(from, a - 1)
        parts[#parts + 1] = CARD_TOOLS
        from = b + 1
    end
    if from == 1 then return json end
    parts[#parts + 1] = json:sub(from)
    return table.concat(parts)
end
local allTeams = {}  -- { {slug, name, url}, ... } sorted by name
local started = false      -- the update check runs once, on the first click
local checkingUpdate = false
local resumeColor = nil    -- set just before a self-update reload, read back in onLoad
local refreshedColor, refreshedVersion = nil, nil -- Refresh installed an update: say so after the reload

local function slugToName(slug)
    local out = {}
    for word in string.gmatch(slug, "[^-]+") do
        out[#out + 1] = word:sub(1,1):upper() .. word:sub(2)
    end
    return table.concat(out, " ")
end

local function updateSpawner(playerColor, continue, refresh)
    -- refresh (Refresh item): report the result to that player, don't open the menu.
    local function done(text)
        if refresh and playerColor then
            broadcastToColor("[Kill Team Spawner] " .. text, playerColor, {1, 0.75, 0.3})
        end
        return continue()
    end
    if type(KT_SPAWNER_MANIFEST_URL) ~= "string" then return done("No update address; keeping this version.") end
    WebRequest.get(KT_SPAWNER_MANIFEST_URL .. "?t=" .. tostring(os.time()), function(req)
        if req.is_error then return done("Could not read the manifest; keeping this version.") end
        local ok, data = pcall(function() return JSON.decode(req.text or "") end)
        local entry = ok and type(data) == "table" and data.spawner
        if type(entry) ~= "table" or type(entry.file) ~= "string" or not entry.file:match("^[%w%._%-]+$")
            or type(entry.version) ~= "string" or not entry.version:match("^[%w%._%-]+$")
            then
            return done("Could not read the manifest; keeping this version.")
        end
        if entry.version == KT_SPAWNER_VERSION then
            return done("Already up to date (version " .. KT_SPAWNER_VERSION .. ").")
        end
        WebRequest.get(KT_SPAWNER_MANIFEST_URL:match("^(.*/)") .. entry.file .. "?v=" .. entry.version, function(logic)
            local code = tonumber(logic.response_code)
            if logic.is_error or (code and (code < 200 or code >= 300)) or type(logic.text) ~= "string"
                or not logic.text:find("KT_SPAWNER_LOGIC", 1, true) then
                return done("Could not download version " .. entry.version .. "; keeping this one.")
            end
            if refresh then
                refreshedColor, refreshedVersion = playerColor, entry.version
            else
                resumeColor = playerColor
            end
            self.setLuaScript('SPAWNER_REPO_BASE_URL = "' .. REPO_BASE_URL .. '"\n'
                .. 'KT_SPAWNER_MANIFEST_URL = "' .. KT_SPAWNER_MANIFEST_URL .. '"\n'
                .. 'KT_SPAWNER_VERSION = "' .. entry.version .. '"\n\n' .. logic.text)
            -- reload() doesn't run onSave: write the resume state itself.
            self.script_state = onSave()
            self.reload()
        end)
    end)
end

function onSave()
    if refreshedColor then
        return JSON.encode({refreshed = refreshedColor, version = refreshedVersion, at = os.time()})
    end
    if not resumeColor then return "" end
    return JSON.encode({resume = resumeColor, at = os.time()})
end

function onLoad(savedState)
    -- Objects reading another branch than main are ACC test copies.
    local onMain = REPO_BASE_URL:sub(-5) == "/main"
    self.setName("Kill Team Spawner" .. (onMain and "" or " (acc)"))
    self.setDescription("Click Spawn Team to pick or search a team.")
    local scale = self.getScale()
    self.createButton({
        label = "Spawn Team",
        click_function = "onSpawnClick",
        function_owner = self,
        position = {0, (self.getBoundsNormalized().size.y * 0.5 + 0.05) / scale.y, -1.2},
        width = 900, height = 320, font_size = 180,
        color = {0.15, 0.45, 0.36}, font_color = {1, 1, 1}
    })
    -- Just reloaded after a self-update: open the menu for the player who clicked.
    local ok, saved = false, nil
    if type(savedState) == "string" and savedState ~= "" then
        ok, saved = pcall(function() return JSON.decode(savedState) end)
    end
    if ok and type(saved) == "table" and type(saved.resume) == "string"
        and tonumber(saved.at) and math.abs(os.time() - tonumber(saved.at)) < 60 then
        started = true
        Wait.frames(function() onSpawnClick(nil, saved.resume) end, 5)
    end
    if ok and type(saved) == "table" and type(saved.refreshed) == "string"
        and tonumber(saved.at) and math.abs(os.time() - tonumber(saved.at)) < 60 then
        broadcastToColor("[Kill Team Spawner] Updated to " .. tostring(saved.version) .. ".", saved.refreshed, {1, 0.75, 0.3})
    end
    -- Manual update check (the automatic one runs on Spawn Team).
    self.addContextMenuItem("Check for update", function(playerColor)
        if checkingUpdate then return end
        checkingUpdate = true
        updateSpawner(playerColor, function() checkingUpdate = false end, true)
    end)
end

-- Downloaded on the first Spawn Team click, not on load: most tables carry the
-- spawner without using it every game.
local loading = false
local loadedCallbacks = {}

function loadTeamList(onLoaded)
    if onLoaded then loadedCallbacks[#loadedCallbacks + 1] = onLoaded end
    if loading then return end
    loading = true
    local function done(ok)
        loading = false
        local callbacks = loadedCallbacks
        loadedCallbacks = {}
        if ok then for _, callback in ipairs(callbacks) do callback() end end
    end
    local url = TEAM_URLS_URL .. "?v=" .. tostring(os.time())
    WebRequest.get(url, function(req)
        if req.is_error or (tonumber(req.response_code) or 0) >= 400 then
            broadcastToAll("Failed to load team list: " .. (req.error or ("HTTP " .. tostring(req.response_code))), {1, 0.3, 0.3})
            return done(false)
        end
        local ok, data = pcall(function() return JSON.decode(req.text) end)
        if not ok or type(data) ~= "table" then
            broadcastToAll("Failed to parse team list", {1, 0.3, 0.3})
            return done(false)
        end
        allTeams = {}
        for slug, entry in pairs(data) do
            if type(entry) == "table" and type(entry.box) == "table" and entry.box.url then
                allTeams[#allTeams + 1] = {
                    slug = slug,
                    name = slugToName(slug),
                    url = entry.box.url
                }
            end
        end
        table.sort(allTeams, function(a, b) return a.name:lower() < b.name:lower() end)
        updateDescription()
        done(true)
    end)
end

function updateDescription()
    self.setDescription("KILL TEAM SPAWNER\n\n" .. #allTeams .. " teams available.\nClick Spawn Team to pick or search a team.")
end

local COLUMNS = 3
local CELL_WIDTH, CELL_HEIGHT, CELL_SPACING = 290, 36, 6
local PANEL_WIDTH = COLUMNS * CELL_WIDTH + (COLUMNS - 1) * CELL_SPACING + 28
local menuOpen = false

local function xmlEscape(value)
    return tostring(value or ""):gsub("&", "&amp;"):gsub("<", "&lt;")
        :gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;")
end

local function matches(team, needle)
    return needle == "" or team.name:lower():find(needle, 1, true) ~= nil or team.slug:find(needle, 1, true) ~= nil
end

local function closeMenu()
    menuOpen = false
    self.UI.setXml("")
end

local function openMenu()
    menuOpen = true
    local buttons = {}
    for index, team in ipairs(allTeams) do
        buttons[#buttons + 1] = string.format('<Button id="team_%d" onClick="spawnerChooseTeam" fontSize="17" '
            .. 'colors="#34454A|#56686D|#293336|#333333" textColor="#FFFFFF">%s</Button>', index, xmlEscape(team.name))
    end
    local rows = math.ceil(#allTeams / COLUMNS)
    local gridHeight = rows * CELL_HEIGHT + math.max(0, rows - 1) * CELL_SPACING
    local panelHeight = 28 + 48 + 8 + 40 + 8 + gridHeight
    local scale = self.getScale()
    local halfDepth = self.getBoundsNormalized().size.z * 0.5
    local scaleX, scaleY = 0.8 / scale.x, 0.8 / scale.z
    local position = halfDepth / scale.z * 100 + panelHeight * scaleY * 0.5
    self.UI.setXml(string.format([[
<Panel id="spawnerPanel" width="%d" height="%d" position="0 %.3f -80" rotation="0 0 180" scale="%.4f %.4f 1"
       color="#171D1FF2" padding="14 14 14 14">
  <VerticalLayout spacing="8" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="25" fontStyle="Bold" color="#FFFFFF" alignment="UpperCenter" preferredHeight="48">Spawn a Kill Team</Text>
    <HorizontalLayout spacing="8" preferredHeight="40" flexibleHeight="0" childForceExpandWidth="false" childForceExpandHeight="false">
      <InputField id="spawner_search" onValueChanged="spawnerSearch" onSubmit="spawnerSubmit" placeholder="Search teams..."
                  flexibleWidth="1" preferredHeight="40" fontSize="18"></InputField>
      <Button id="spawner_close" onClick="spawnerClose" preferredWidth="120" flexibleWidth="0" preferredHeight="40" fontSize="17"
              colors="#34454A|#56686D|#293336|#333333" textColor="#FFFFFF">Close</Button>
    </HorizontalLayout>
    <GridLayout cellSize="%d %d" spacing="%d %d" constraint="FixedColumnCount" constraintCount="%d"
                preferredHeight="%d" flexibleHeight="0">%s</GridLayout>
  </VerticalLayout>
</Panel>]], PANEL_WIDTH, panelHeight, position, scaleX, scaleY,
        CELL_WIDTH, CELL_HEIGHT, CELL_SPACING, CELL_SPACING, COLUMNS, gridHeight, table.concat(buttons)))
end

function onSpawnClick(_, playerColor)
    if checkingUpdate then return end
    if menuOpen then closeMenu(); return end
    if not started then
        started = true
        checkingUpdate = true
        updateSpawner(playerColor, function()
            checkingUpdate = false
            onSpawnClick(nil, playerColor)
        end)
        return
    end
    if #allTeams == 0 then
        Player[playerColor].broadcast("Loading the team list...", {0.2, 0.8, 1})
        loadTeamList(openMenu)
        return
    end
    openMenu()
end

function spawnerClose()
    closeMenu()
end

function spawnerSearch(_, value)
    local needle = (value or ""):lower()
    for index, team in ipairs(allTeams) do
        self.UI.setAttribute("team_" .. index, "active", tostring(matches(team, needle)))
    end
end

function spawnerSubmit(player, value)
    local needle = (value or ""):lower()
    local found = {}
    for _, team in ipairs(allTeams) do
        if matches(team, needle) then found[#found + 1] = team end
    end
    if #found == 1 then
        closeMenu()
        spawnTeam(found[1], player.color)
    else
        player.broadcast(#found == 0 and "No team matches '" .. (value or "") .. "'."
            or #found .. " teams match; type more or click one.", {1, 0.8, 0.3})
    end
end

function spawnerChooseTeam(player, _, id)
    local team = allTeams[tonumber(id:match("^team_(%d+)$"))]
    if not team then return end
    closeMenu()
    spawnTeam(team, player.color)
end

local function findClearSpot(basePos)
    local hit = Physics.cast({origin = basePos, direction = {0,1,0}, type = 3, size = {3,3,3}, max_distance = 0})
    if #hit == 0 then return basePos, true end
    for i = 1, 5 do
        local p = basePos + Vector(i * 5, 0, 0)
        hit = Physics.cast({origin = p, direction = {0,1,0}, type = 3, size = {3,3,3}, max_distance = 0})
        if #hit == 0 then return p, true end
    end
    return basePos, false
end

function spawnTeam(team, playerColor)
    Player[playerColor].broadcast("Loading " .. team.name .. "...", {0.2, 0.8, 1})
    WebRequest.get(team.url, function(req)
        local code = tonumber(req.response_code) or 0
        if req.is_error or code >= 400 then
            Player[playerColor].broadcast("Failed to load " .. team.name .. ": " .. (req.error ~= "" and req.error or ("HTTP " .. code)), {1, 0.3, 0.3})
            return
        end
        local body = req.text or ""
        local i = 1
        while i <= #body and (body:byte(i) == 32 or body:byte(i) == 9 or body:byte(i) == 10 or body:byte(i) == 13) do
            i = i + 1
        end
        if i > #body or body:byte(i) ~= 123 then  -- '{'
            Player[playerColor].broadcast("Unexpected response format for " .. team.name, {1, 0.3, 0.3})
            return
        end
        local objJson = withBranchCardTools((i == 1) and body or body:sub(i))

        local basePos = self.getPosition() + Vector(0, 2, -5)
        local spawnPos, clear = findClearSpot(basePos)
        if not clear then
            Player[playerColor].broadcast("Spawn area blocked - move existing boxes first", {1, 0.3, 0.3})
            return
        end

        local spawned = spawnObjectJSON({
            json = objJson,
            position = spawnPos,
            rotation = {0, 270, 0}
        })
        if spawned then
            Player[playerColor].broadcast("Spawned " .. team.name, {0, 1, 0})
        else
            Player[playerColor].broadcast("Failed to spawn " .. team.name, {1, 0, 0})
        end
    end)
end
