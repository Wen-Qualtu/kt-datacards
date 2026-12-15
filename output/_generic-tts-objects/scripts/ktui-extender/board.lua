KT_EXTENDER_XML = [[<Button position="520 670 -60"   rotation="0 0 -90"  width="300" height="50" color="#00EB03FF" textColor="#000000" fontSize="30"  fontStyle="Bold" onClick="ExtendUI"> Extend KT UI </Button>
<Button position="520 -670 -60"  rotation="0 0 -90"  width="300" height="50" color="#FCEB03FF" textColor="#000000" fontSize="30"  fontStyle="BoldAndItalic" onClick="KTUI_ResetScripts"> Fix Display Issues </Button>

<Text position="-670 670 -60"   rotation="0 0 -90" width="300" height="50" fontSize="30" color="#ffffff" text="TABLE CONTROLS:"></Text>
<Button position="-780 350 -60"  rotation="0 0 -90"  width="300" height="50" fontSize="30" fontStyle="Bold" onClick="SaveAllPositions"> Save Positions </Button>
<Button position="-720 350 -60"  rotation="0 0 -90"  width="300" height="50" fontSize="30" fontStyle="BoldAndItalic" onClick="LoadAllPositions"> Load Positions </Button>
<Button position="-780 670 -60"  rotation="0 0 -90"  width="300" height="50" fontSize="30" fontStyle="Bold" onClick="ReadyAllOperatives"> Ready Operatives </Button>

<Text position="-590 -670 -60"   rotation="0 0 -90" width="300" height="50" fontSize="30" color="#ffffff" text="MAT CONTROLS:"></Text>
<Button position="-640 -670 -60" rotation="0 0 -90"  width="300" height="50" fontSize="30" fontStyle="Bold" onClick="EngageAllOperatives"> All Engage </Button>
<Button position="-700 -670 -60" rotation="0 0 -90"  width="300" height="50" fontSize="30" fontStyle="Bold" onClick="ConcealAllOperatives"> All Conceal </Button>

<Button position="-780 -670 -60" rotation="0 0 -90"  width="300" height="50" color="#e98c4c" fontSize="30" fontStyle="Bold" onClick="CleanAllOperatives"> Remove All Tokens </Button>]]

-- KT Datacards UI Extender board.
-- Does what the "UI Extender + Tools" board of the KT Command Node UI Extender
-- does (original authors: Nyirsh, Feuerfritas, Ixidior, Mal20k), but stamps OUR
-- composed KTUI model script -- tagged START/END blocks, oval-aware targeting
-- with cover/obscured, and our Move/Dash (or Sprint/Turn/Leap for MOUNTED
-- operatives) instead of the KTMT Movement tool -- downloaded from the
-- kt-datacards repo. With the shared nodes every model gets the same default
-- (KT_TOOLS connector); MOUNTED extras from our cards / Command Node are kept.
--
-- The saved object keeps two lines in front of this logic,
--   KT_EXTENDER_MANIFEST_URL  = the manifest (output/_generic-tts-objects/scripts/ktui-extender)
--   KT_EXTENDER_BOARD_VERSION = the version of the logic below
-- On load the board waits a few seconds, then reads the manifest. Extend KT UI
-- downloads the model script parts it lists (plain Lua files, only changed
-- ones). The board's own logic no longer replaces itself (TTS 2.0 stops that):
-- a newer published board is announced, and players replace the object.
-- It also writes model scripts for the datacards and the Command Node's
-- helper (model-script-writer.lua, appended when the board is built).
-- When a download fails, the board keeps what it already has. The manifest
-- contract is described in docs/ktui-extender.md.
-- KT_EXTENDER_BOARD_LOGIC (marker: a published board contains it)

-- Non-player operatives leaving an "_NPO bag" are extended too (this board
-- replaces the base table's separate NPO autoextender), after the same short
-- wait so the operative is out of the bag first.
local NPO_DELAY = 0.3
local MANIFEST_SCHEMA = 1
-- The manifest is read when the table loads and then at most this often (s);
-- in between, Extend uses the scripts downloaded for this session.
local MANIFEST_MAX_AGE = 300
-- Wait this long after the table loads before checking for updates and
-- downloading the scripts, so the board adds nothing to loading the table.
local LOAD_DELAY = 5
-- Model script parts, each a plain Lua file listed in the manifest (no JSON to
-- decode: TTS's JSON.decode is slow on large strings).
local SCRIPT_PARTS = { "model", "move", "sprint" }

local manifest = nil  -- last valid manifest
local checkedAt = nil -- os.time() of the last manifest request
local scripts = nil   -- downloaded {model, move, sprint} for this session
local parts, partVersions = {}, {}
local pending = {}    -- callbacks waiting for the scripts

local function warn(message)
  broadcastToAll("KT UI Extender: " .. message, {1, 0.5, 0})
end

local function downloaded(req)
  if req.is_error then return nil end
  local code = tonumber(req.response_code)
  if code and (code < 200 or code >= 300) then return nil end
  return type(req.text) == "string" and req.text ~= "" and req.text or nil
end

local function decode(text)
  local ok, data = pcall(function() return JSON.decode(text) end)
  return ok and type(data) == "table" and data or nil
end

local function validEntry(entry)
  return type(entry) == "table" and type(entry.file) == "string" and entry.file:match("^[%w%._%-]+$") ~= nil
    and type(entry.version) == "string" and entry.version:match("^[%w%._%-]+$") ~= nil
end

-- Files sit next to the manifest; their version busts GitHub's raw cache.
local function fileUrl(entry)
  return KT_EXTENDER_MANIFEST_URL:match("^(.*/)") .. entry.file .. "?v=" .. entry.version
end

-- Newer manifests may add fields; board, model, move and sprint must stay.
local function getManifest(callback, fresh)
  if type(KT_EXTENDER_MANIFEST_URL) ~= "string" then return callback(manifest) end
  if manifest and not fresh and os.time() - checkedAt < MANIFEST_MAX_AGE then return callback(manifest) end
  checkedAt = os.time()
  WebRequest.get(KT_EXTENDER_MANIFEST_URL .. "?t=" .. tostring(checkedAt), function(req)
    local data = decode(downloaded(req) or "")
    local valid = data and tonumber(data.schema) and tonumber(data.schema) >= MANIFEST_SCHEMA and validEntry(data.board)
    for _, key in ipairs(SCRIPT_PARTS) do valid = valid and validEntry(data[key]) end
    if valid then manifest = data end
    callback(manifest)
  end)
end

-- quiet: a prefetch, no warning when it fails. Parts are downloaded one after
-- another, and only those whose version changed. A part that can't be read
-- comes from KT_EXTENDER_FALLBACK (the parts the saved board was built with),
-- when the saved board has it.
local function fallbackPart(key)
  local fallback = KT_EXTENDER_FALLBACK
  local part = type(fallback) == "table" and fallback[key]
  return type(part) == "string" and part ~= "" and part or nil
end

local function withScripts(callback, quiet)
  table.insert(pending, callback)
  if #pending > 1 then return end
  local function finish(failure)
    local waiting = pending
    pending = {}
    if not scripts then
      if not quiet then warn(failure) end
      return
    end
    for _, cb in ipairs(waiting) do cb(scripts) end
  end
  local function useFallback()
    for _, key in ipairs(SCRIPT_PARTS) do
      if not parts[key] then parts[key], partVersions[key] = fallbackPart(key), nil end
    end
    if parts.model and parts.move and parts.sprint then scripts = parts end
  end
  getManifest(function(current)
    if not current then
      useFallback()
      return finish("could not download the manifest.")
    end
    local i = 0
    local function nextPart()
      i = i + 1
      local key = SCRIPT_PARTS[i]
      if not key then
        useFallback()
        return finish("could not download the model scripts.")
      end
      local entry = current[key]
      if partVersions[key] == entry.version then return nextPart() end
      WebRequest.get(fileUrl(entry), function(req)
        local text = downloaded(req)
        if text then parts[key], partVersions[key] = text, entry.version end
        nextPart()
      end)
    end
    nextPart()
  end)
end

-- On load (LOAD_DELAY after it): prefetch the model scripts so the first Extend
-- doesn't wait for a download. `player`: Check for update from the context menu
-- (reports the result to that player). TTS 2.0 stops an object that rewrites
-- its own script with logic that writes scripts, so a newer board is only
-- announced: replace the board to get it. The model parts update every load.
local function refreshMessage(player, text)
  if player then printToColor("[KT UI extender] " .. text, player, {1, 0.75, 0.3}) end
end

local function updateBoard(player)
  getManifest(function(current)
    if not current then
      refreshMessage(player, "Could not read the manifest; keeping version " .. tostring(KT_EXTENDER_BOARD_VERSION) .. ".")
    elseif current.board.version == KT_EXTENDER_BOARD_VERSION then
      refreshMessage(player, "Already up to date (version " .. tostring(KT_EXTENDER_BOARD_VERSION) .. ").")
    else
      printToAll("[KT UI extender] A newer board (" .. current.board.version .. ") is published: replace this"
        .. " board to get it. The model scripts it installs are already the latest.", {1, 0.75, 0.3})
    end
    withScripts(function() end, true)
  end, true)
end

function onLoad()
  if type(KT_EXTENDER_XML) == "string" and self.UI.getXml() ~= KT_EXTENDER_XML then
    self.UI.setXml(KT_EXTENDER_XML)
  end
  self.addContextMenuItem("Check for update", function(player) updateBoard(player) end)
  Wait.time(function() updateBoard() end, LOAD_DELAY)
end

local function isMounted(model)
  local ok, state = pcall(function() return JSON.decode(model.script_state or "") end)
  local categories = ok and type(state) == "table" and type(state.info) == "table" and state.info.categories
  for _, keyword in ipairs(type(categories) == "table" and categories or {}) do
    if tostring(keyword):upper() == "MOUNTED" then return true end
  end
  return false
end

-- Our script + the model's movement block; saved state (stats, wounds, base,
-- owner) lives in script_state and survives the swap. reload() also reloads the
-- model's mesh; until that has loaded it has no proper collider, falls into the
-- board and sticks there once the collider is back. So it is locked through
-- the reload and, once loaded, set with its bottom EXTEND_LIFT above the
-- board's top and given its own lock state back: it drops onto the board.
local EXTEND_LIFT = 0.5
local RELOAD_TIMEOUT = 10 -- s to wait for the mesh before unlocking anyway

local function liftedPosition(model)
  local p = model.getPosition()
  local lift = EXTEND_LIFT
  local okBoard, board = pcall(function() return self.getBounds() end)
  local okModel, bounds = pcall(function() return model.getBounds() end)
  if okBoard and okModel and board and bounds then
    local boardTop = board.center.y + board.size.y / 2
    local modelBottom = bounds.center.y - bounds.size.y / 2
    lift = math.max(lift, boardTop - modelBottom + EXTEND_LIFT)
  end
  return {p.x, p.y + lift, p.z}
end

-- Blocks every loader writes itself (and their older names): replaced, never
-- kept. Movement and targeting are listed so a model switching Move <-> Sprint,
-- or between its own tools and the shared nodes' KT_TOOLS, drops the other.
local REPLACED_BLOCKS = {
  KT_MOVE_TOOL = true, KT_SPRINT_TOOL = true, KT_TOOLS = true, KT_TOOLS_MOUNTED = true, KT_TARGETING_LINES = true,
  KT_MODELSCRIPT = true, KT_TARGETING = true, KT_EXTENSION = true, KT_NODE_OVAL = true,
}
-- With the shared nodes every model gets the same KT_TOOLS connector, which
-- replaces the operatives' own movement blocks (KT_MOVE_TOOL, and KT_SPRINT_TOOL
-- on MOUNTED operatives: the Move node runs Sprint / Turn / Leap for them).
local function sharedTools()
  return scripts ~= nil and scripts.move:find("-- START KT_TOOLS --", 1, true) ~= nil
end

-- "-- START NAME" / "-- END NAME" as a whole word (not "-- START NAME_2").
local function findMarker(s, marker, from)
  local i = from or 1
  while true do
    local a, b = s:find(marker, i, true)
    if not a then return nil end
    local c = s:sub(b + 1, b + 1)
    if c == "" or c == " " or c == "\n" or c == "\r" then return a, b end
    i = b + 1
  end
end

-- Re-stamping: everything in `old` that isn't in a tagged block is dropped;
-- tagged blocks `new` doesn't write itself (our other features, e.g. a
-- KT_COUNTER_* block, or the table owner's) are kept, appended to `new`.
function keepOtherBlocks(old, new)
  local own = {}
  for name in new:gmatch("%-%- START ([%w_]+)") do own[(name:gsub("_V%d+$", ""))] = true end
  local keep, seen = {}, {}
  for name in old:gmatch("%-%- START ([%w_]+)") do
    local base = name:gsub("_V%d+$", "")
    if not own[base] and not REPLACED_BLOCKS[base] and not seen[name] then
      seen[name] = true
      local i = findMarker(old, "-- START " .. name)
      local _, j = findMarker(old, "-- END " .. name, i)
      if j then keep[#keep + 1] = old:sub(i, (old:find("\n", j, true) or #old + 1) - 1) end
    end
  end
  if #keep == 0 then return new end
  return new .. "\n\n" .. table.concat(keep, "\n\n")
end

-- A model already on this version (KT_MODELSCRIPT_VERSION) with this movement
-- block is not reloaded (the reload is the slow part); only its tags and owner
-- are set. When it is re-stamped, keepOtherBlocks keeps our other features'
-- tagged blocks. Returns model, reloaded.
local function upToDate(model, movement)
  local version = scripts.model:match('^KT_MODELSCRIPT_VERSION = "([^"]+)"')
  local ok, modelVersion = pcall(function() return model.getVar("KT_MODELSCRIPT_VERSION") end)
  return version ~= nil and ok and modelVersion == version
    and (model.getLuaScript() or ""):find(movement, 1, true) ~= nil
end

function extendModel(model, steamId)
  local movement = (not sharedTools() and isMounted(model)) and scripts.sprint or scripts.move
  local old = model.getLuaScript() or ""
  local script = keepOtherBlocks(old, scripts.model .. "\n\n" .. movement)
  local reloaded = not upToDate(model, movement) and old ~= script
  -- Most players want Measure Movement on; set before the reload (it is saved
  -- with the object) and also on models that are already up to date.
  model.measure_movement = true
  if reloaded then
    local lifted = liftedPosition(model)
    local wasLocked = model.getLock()
    model.setLock(true)
    model.setLuaScript(script)
    model = model.reload()
    local function release()
      if model == nil then return end
      model.setPosition(lifted)
      model.setLock(wasLocked)
    end
    Wait.condition(release, function()
      return model == nil or (not model.spawning and not model.loading_custom)
    end, RELOAD_TIMEOUT, release)
  end
  model.addTag("KTUIMini")
  model.addTag("KTUIMiniDatacard")
  if steamId then
    Wait.frames(function() model.call("setOwningPlayer", steamId) end, 1)
  end
  return model, reloaded
end

function KTUI_ResetScripts()
  broadcastToAll("Reloading KT UI Extender")
  local r = 0
  for _, obj in ipairs(getAllObjects()) do
    if obj.hasTag('KTUIMini') then
      obj.reload()
      r = r+1
    end
  end
  broadcastToAll("Reloaded "..r.." items")
end

function detectItemOnTop()
  local pos = self.getPosition()
  return Physics.cast({
    origin       = {pos[1], pos[2]+3.1, pos[3]},
    direction    = {0,1,0},
    type         = 2,
    size         = {15,15,15},
    max_distance = 3,
  })
end

-- A model in the middle of a move or sprint is left alone: re-stamping it
-- would end the action without putting the model back.
local PLAYER_COLORS = {"White", "Brown", "Red", "Orange", "Yellow", "Green", "Teal", "Blue", "Purple", "Pink"}
local function inAction(model)
  local guid = model.getGUID()
  for _, color in ipairs(PLAYER_COLORS) do
    local shared = Global.getVar("KT_SHARED_MOVE_ACTIVE_" .. color)
    if Global.getVar("KT_MOVE_ACTIVE_" .. color) == guid or Global.getVar("KT_SPRINT_ACTIVE_" .. color) == guid
      or (type(shared) == "string" and shared:match(":([^:]+)$") == guid) then
      return true
    end
  end
  return false
end

function ExtendUI(player)
  withScripts(function()
    local extended, current, busy = 0, 0, 0
    for _, hit in ipairs(detectItemOnTop()) do
      local object = hit.hit_object
      if object.tag == "Figurine" then
        if inAction(object) then
          busy = busy + 1
        else
          local _, reloaded = extendModel(object, player.steam_id)
          if reloaded then extended = extended + 1 else current = current + 1 end
        end
      end
    end
    local text = "Extended KT UI on " .. extended .. " model(s)"
    if current > 0 then text = text .. ", " .. current .. " already up to date" end
    if busy > 0 then text = text .. ", " .. busy .. " skipped (finish their move first)" end
    player.broadcast(text)
    if scripts.move:find("-- START KT_TOOLS --", 1, true)
      and (#getObjectsWithTag("KTMoveNode") == 0 or #getObjectsWithTag("KTTargetingNode") == 0) then
      player.broadcast("Movement and targeting need a KT Move Node and a KT Targeting Node on the table.", {1, 0.5, 0})
    end
  end)
end

function onObjectLeaveContainer(container, object)
  if container.hasTag('_NPO bag') and object.hasTag('KTUIMini') and object.hasTag('Operative') then
    local guid = object.getGUID()
    Wait.time(function()
      withScripts(function()
        local npo = getObjectFromGUID(guid)
        -- NPOs are one team of their own for the movement tools (control range).
        if npo then
          npo.addTag("NPO")
          extendModel(npo, nil)
        end
      end)
    end, NPO_DELAY)
  end
end

local function forOwned(objects, fn)
  for _, obj in ipairs(objects) do
    if obj.hasTag('KTUIMini') and obj.call("getOwningPlayer") ~= nil then fn(obj) end
  end
end

local function onBoard()
  local found = {}
  for _, hit in ipairs(detectItemOnTop()) do table.insert(found, hit.hit_object) end
  return found
end

function SaveAllPositions(player)
  forOwned(getAllObjects(), function(obj) obj.call("savePosition") end)
  player.broadcast("All positions saved")
end

function LoadAllPositions(player)
  forOwned(getAllObjects(), function(obj) obj.call("loadPosition") end)
  player.broadcast("All positions loaded")
end

function ReadyAllOperatives(player)
  forOwned(getAllObjects(), function(obj) obj.call("KTUI_ReadyOperative") end)
  player.broadcast("All operatives have been readied")
end

function CleanAllOperatives(player)
  forOwned(onBoard(), function(obj) obj.call("KTUI_CleanOperative") end)
  player.broadcast("All operatives have been cleaned of their tokens")
end

function EngageAllOperatives()
  forOwned(onBoard(), function(obj) obj.call("setEngage") end)
end

function ConcealAllOperatives()
  forOwned(onBoard(), function(obj) obj.call("setConceal") end)
end

local KT_WRITER_MODEL_TYPES = {
    Custom_Model = true, Figurine_Custom = true, Custom_Assetbundle = true, Figurine = true,
}
function ktWriteModelScript(params)
    if type(params) ~= "table" or type(params.script) ~= "string"
        or params.script == "" or params.script:find("setLuaScript", 1, true) then
        return false
    end
    local model = params.model
    if model == nil or model == self or model.hasTag("KTScriptWriter")
        or not (KT_WRITER_MODEL_TYPES[model.type] or model.tag == "Figurine") then
        return false
    end
    return pcall(function() model.setLuaScript(params.script) end) == true
end
local ktWriterPreviousLoad = onLoad
function onLoad(...)
    self.addTag("KTScriptWriter")
    if ktWriterPreviousLoad then return ktWriterPreviousLoad(...) end
end
