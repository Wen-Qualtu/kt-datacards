-- KT model base: the operative UI every model carries when the shared KT Move /
-- KT Targeting nodes are used (our UI Extender, and later cards / Command Node).
-- Based on the KT Command Node UI Extender model script by Nyirsh, Feuerfritas,
-- Ixidior and Mal20k, as updated for the KT24 table by xSpaghettyx; cleaned up:
-- no movement / targeting spawners (the nodes do that), no previous-edition
-- range shapes or roles. Composed by pipeline/utils/shared_tools.py.
--
-- Other blocks hook in without editing this one:
--   KT_UI_PARTS: {xml = function(xml) return xml end, assets = {{name=, url=}}}
--   (action buttons, operative counters, MOUNTED action icons)
-- Called from outside (keep the names): loadState, refreshUI, createUI,
-- refreshVectors, refreshWounds, getUIPosition, getCircleVectorPoints, damage,
-- heal, kill, notify, setEngage / setConceal / setGuard / setGuardConceal,
-- savePosition / loadPosition, getOwningPlayer / setOwningPlayer,
-- KTUI_ReadyOperative, KTUI_CleanOperative, callback_Attack, com* functions.

self.clearContextMenu()

KT_UI_PARTS = {}

function ktUiXml(xml)
  for _, part in ipairs(KT_UI_PARTS) do
    if part.xml then
      local ok, changed = pcall(part.xml, xml)
      if ok and type(changed) == "string" then xml = changed end
    end
  end
  return xml
end

function ktUiAssets(bundle)
  for _, part in ipairs(KT_UI_PARTS) do
    for _, asset in ipairs(part.assets or {}) do table.insert(bundle, asset) end
  end
  return bundle
end

self.addContextMenuItem("Save place", function(pc) savePosition() end)
self.addContextMenuItem("Load place", function(pc) loadPosition() end)

state = {}
self.max_typed_number = 99

local GAMELOG_GUID = "bafa93"
local TABLE_MANAGER_GUID = "efa3fe"
local MM_TO_INCH = 1 / 25.4

local function startsWith(s, prefix) return s:sub(1, #prefix) == prefix end
local function endsWith(s, suffix) return suffix == "" or s:sub(-#suffix) == suffix end

function textColorXml(color, text)
  return string.format("<textcolor color=\"#%s\">%s</textcolor>", color, text)
end

-- Secret tokens are shown to the owner's colour only.
function secretVisibility()
  local p = getOwningPlayer()
  if p == nil then return "" end
  return "Jokers|" .. p.color
end

-- Range measuring: type a number while hovering the model (twice: highlight
-- what is in range).
modelMeasureLineRadius = 0.05
baseLineRadius = 0.0125
baseLineHeight = 0.2
rangeShown = false
measureColor = nil
measureRange = 0
local lastRange = nil

function onNumberTyped(pc, n)
  local handled = true
  rangeShown = n > 0
  measureColor = Color.fromString(pc)
  measureRange = n
  if lastRange == measureRange then
    local scaleFactor = 1 / self.getScale().x
    local sphereRange = getCircleVectorPoints(measureRange - modelMeasureLineRadius + 0.05, 0.125, 1)[1].x * 2 / scaleFactor
    Physics.cast({
      origin = self.getPosition(),
      direction = {0, 1, 0},
      type = 2,
      size = {sphereRange, sphereRange, sphereRange},
      max_distance = 0,
      debug = true,
    })
    handled = false -- let other handlers run too (e.g. a state change)
  end
  lastRange = measureRange
  refreshVectors()
  Player[pc].broadcast(string.format("%d\"", measureRange))
  return handled
end

function saveState()
  local old = self.script_state
  if state.attachments == nil then state.attachments = {} end
  self.script_state = JSON.encode(state)
  if old ~= self.script_state then
    local gamelog = getObjectFromGUID(GAMELOG_GUID)
    if gamelog then
      gamelog.call("gameLogAppendOperativeChangedState",
        {guid = self.getGUID(), old_state = old, cur_state = self.script_state})
    end
  end
end

function loadState()
  state = JSON.decode(self.script_state)
end

function savePosition(p, r)
  state.savePos = {position = p or self.getPosition(), rotation = r or self.getRotation()}
  saveState()
  self.highlightOn(Color(0.19, 0.63, 0.87), 0.5)
end

function loadPosition()
  local sp = state.savePos
  if not sp then return end
  local event = {id = self.getGUID(), operative = self.getName(), coords = sp.position, old_coords = self.getPosition()}
  self.setPositionSmooth(sp.position, false, true)
  self.setRotationSmooth(sp.rotation, false, true)
  self.highlightOn(Color(0.87, 0.43, 0.19), 0.5)
  local gamelog = getObjectFromGUID(GAMELOG_GUID)
  if gamelog then gamelog.call("gameLogAppendOperativeMovedEvent", event) end
end

-- Wounds on the UI and in the name: "[FF5500]E[-] {8/8} Name".
function refreshWounds()
  local w, m = state.wounds, state.stats.Wounds
  self.UI.setValue("ktcnid-status-wounds", w == 0 and textColorXml("DA1A18", "DEAD") or string.format("%d/%d", w, m))

  local wounds
  if w == 0 then
    wounds = "{[DA1A18]DEAD[-]}"
  elseif w < m / 2 then
    wounds = string.format("{[9A1111]*[-]%d/%d[9A1111]*[-]}", w, m)
  else
    wounds = string.format("{%d/%d}", w, m)
  end

  local name = self.getName()
  local braces = string.find(name, "%b{}")
  if braces == nil then
    name = "{} " .. name
  else
    name = string.sub(name, braces, 100)
  end
  local order = (state.ready == false and "[999999]" or "[FF5500]")
    .. (state.order == "Conceal" and "C" or "E") .. "[-] "
  self.setName(string.gsub(name, "%b{}", order .. wounds))
end

function callback_attachment(player, value, id)
  local attachment = state.attachments[id:gsub("ktcnid[-]status[-]", "")]
  if attachment.active == false or attachment.removable == false then return end
  local changed = false
  if attachment.stackable then
    attachment.stack = attachment.stack + (value == "-1" and 1 or -1)
    if attachment.stack <= 0 then
      attachment.stack = 0
      attachment.active = false
    end
    changed = true
  elseif value == "-2" then
    attachment.active = false
    changed = true
  end
  if changed then
    saveState()
    refreshUI()
  end
end

function callback_secret(player, value, id)
  local attachment = state.attachments[id:gsub("ktcnid[-]status[-]", "")]
  if value == "-1" then attachment.active = not attachment.active end
  saveState()
  refreshUI()
end

-- Left-click: ready <-> activated; right-click: Engage <-> Conceal. Guard ends.
function callback_orders(player, value, id)
  local guard = state.order == "Guard" or state.order == "GuardConceal"
  if value == "-1" then
    state.ready = state.ready == false
    if guard then
      state.order = "Engage"
      state.ready = false
    end
  elseif guard then
    state.order = "Engage"
    state.ready = false
  else
    state.order = (state.order or "Engage") == "Engage" and "Conceal" or "Engage"
  end
  refreshUI()
  refreshWounds()
  saveState()
end

local function getWoundPanelWidth()
  local wounds = state.stats and state.stats.Wounds or 0
  if wounds <= 7 then return 60
  elseif wounds <= 10 then return 80
  elseif wounds <= 14 then return 100
  elseif wounds <= 18 then return 120
  end
  return 140
end

function buildHPBar()
  local maxWounds = state.stats.Wounds or 0
  local currentWounds = state.wounds or 0
  local width = getWoundPanelWidth()
  local filled = maxWounds > 0 and math.floor(width * currentWounds / maxWounds) or 0
  local color = "#098e00"
  if currentWounds < maxWounds / 2 then
    color = "#FF0000"
  elseif currentWounds < maxWounds then
    color = "#e29300"
  end
  return '<Panel width="' .. width .. '" height="23" color="#000000" outline="#FF5500" outlineSize="2 2" rectAlignment="LowerCenter" raycastTarget="false">'
    .. '<Panel width="' .. filled .. '" height="23" color="' .. color .. '" rectAlignment="MiddleLeft" raycastTarget="false" />'
    .. '</Panel>'
end

local function circOffset(d, a)
  local ra = math.rad(a)
  return string.format("%d %d", math.floor(math.cos(ra) * d + 0.5), math.floor(math.sin(ra) * d + 0.5))
end

local function tokenImage(i, extra, onclick)
  return '<Image id="ktcnid-status-' .. i.name .. '" image="' .. i.name .. '" width="30" height="30" preserveAspect="true"'
    .. extra .. ' active="true"' .. (onclick and (' onclick="' .. onclick .. '"') or "") .. ' />'
end

function refreshUI()
  local sc = self.getScale()
  local p = getOwningPlayer()
  local woundColor = (p ~= nil and p.color ~= "Red") and "blue" or "red"
  local woundPanelWidth = getWoundPanelWidth()
  if state.attachments == nil then state.attachments = {} end

  -- Tokens: equipment, then secrets (hidden ones last) in the top row; the
  -- other tokens below the wounds.
  local equipment, secrets, hiddenSecrets, bottom = {}, {}, {}, {}
  local stacks = 0
  for _, i in pairs(state.attachments) do
    if i.equipment == true and i.active == true then
      table.insert(equipment, tokenImage(i, "", "callback_attachment"))
    elseif i.secret == false then
      if i.active then
        local image = tokenImage(i, "", i.removable and "callback_attachment" or nil)
        if i.stackable and (i.stack or 0) > 0 then
          stacks = stacks + 1
          image = '<Panel width="30" height="30"><Text id="ktcnid-status-stack-' .. i.name .. '" text="' .. i.stack
            .. 'x" width="20" rectAlignment="Middle" color="#ffffff" /></Panel> ' .. image
        end
        table.insert(bottom, image)
      end
    elseif i.active then
      table.insert(hiddenSecrets, tokenImage(i, ' visibility="' .. secretVisibility() .. '" color="#333333DD"', "callback_secret"))
    else
      table.insert(secrets, tokenImage(i, "", "callback_secret"))
    end
  end
  local top = equipment
  for _, image in ipairs(secrets) do table.insert(top, image) end
  for _, image in ipairs(hiddenSecrets) do table.insert(top, image) end

  local xml = '<Defaults><Image class="statusDisplay" hideAnimation="Shrink" showAnimation="Grow" preserveAspect="true" /></Defaults>'
    .. '<Panel position="' .. getUIPosition() .. '" width="100" height="100" rotation="0 0 ' .. (state.uiAngle or 0)
    .. '" scale="' .. (1 / sc.x) .. ' ' .. (1 / sc.y) .. ' ' .. (1 / sc.z) .. '">'
    .. '<HorizontalLayout spacing="3" width="' .. (#top * 30) .. '" height="20" offsetXY="-30 -10">' .. table.concat(top) .. '</HorizontalLayout>'
    .. '<Panel offsetXY="' .. circOffset(0, 90) .. '" rectAlignment="UpperCenter">' .. buildHPBar() .. '</Panel>'
    .. '<Panel color="#80808000" outline="#FF5500" outlineSize="2 2" width="' .. woundPanelWidth .. '" height="25" offsetXY="' .. circOffset(40, 270) .. '">'
    .. '<Text id="ktcnid-status-wounds" text="' .. string.format("%d/%d", state.wounds or 0, state.stats.Wounds or 0)
    .. '" resizeTextForBestFit="true" color="#ffffff" rectAlignment="UpperCenter" onClick="change_wounds" />'
    .. '<Image id="ktcnid-status-injured" image="Wound_' .. woundColor .. '" width="30" height="30" rectAlignment="MiddleLeft" offsetXY="-35 0" active="' .. tostring(isInjured()) .. '" />'
    .. '<Image id="ktcnid-status-order" image="' .. getCurrentOrder() .. '" rectAlignment="MiddleRight" width="55" height="55" offsetXY="65 0" active="true" onClick="callback_orders" />'
    .. '</Panel>'
    .. '<HorizontalLayout spacing="3" width="' .. (#bottom * 30 + stacks * 25) .. '" height="30" offsetXY="' .. circOffset(80, 270) .. '">' .. table.concat(bottom) .. '</HorizontalLayout>'
    .. '</Panel>'

  self.UI.setXml(ktUiXml(xml))
  if state.wounds == 0 then
    Wait.frames(function() refreshWounds() end, 1)
  end
end

local SPAGHETTY = "https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/"

function createUI()
  local bundle = {
    {name = "Engage_ready", url = SPAGHETTY .. "Engage%20Ready.png?v=2"},
    {name = "Engage_activated", url = SPAGHETTY .. "Engage%20Expended.png?v=2"},
    {name = "Conceal_ready", url = SPAGHETTY .. "Conceal%20Ready.png?v=2"},
    {name = "Conceal_activated", url = SPAGHETTY .. "Conceal%20Expended.png?v=3"},
    {name = "Guard_ready", url = SPAGHETTY .. "Guard.png"},
    {name = "Guard_activated", url = SPAGHETTY .. "Guard.png"},
    {name = "GuardConceal_ready", url = SPAGHETTY .. "Guard%20Conceal.png"},
    {name = "GuardConceal_activated", url = SPAGHETTY .. "Guard%20Conceal.png"},
    {name = "Wound_blue", url = "https://steamusercontent-a.akamaihd.net/ugc/1857171492582455772/CFB7B4D001501AC54B4D0CC7FEE35AF679B73D34/"},
    {name = "Wound_red", url = "https://steamusercontent-a.akamaihd.net/ugc/1857171826950614938/C515FF37C3D1D269533C1B5FDA675895F792BC15/"},
  }
  for _, i in pairs(state.attachments) do
    table.insert(bundle, {name = i.name, url = i.url})
  end
  self.UI.setCustomAssets(ktUiAssets(bundle))
end

function isInjured()
  return state.stats.Wounds and state.wounds < state.stats.Wounds / 2 or false
end

-- Wound changes are announced once they settle (repeated clicks: one message).
local notifyTimer = nil
local pendingMessage = nil

function notify(pc, message)
  pendingMessage = message
  if notifyTimer then Timer.destroy(notifyTimer) end
  notifyTimer = "notifyTimer_" .. math.random(1000000)
  Timer.create({identifier = notifyTimer, function_name = "notifyBroadcast", delay = 0.7})
end

function notifyBroadcast()
  if pendingMessage then
    broadcastToAll(pendingMessage)
    pendingMessage = nil
  end
  notifyTimer = nil
end

function change_wounds(player, value, id)
  if value == "-1" then
    damage()
  elseif value == "-2" then
    heal()
  end
end

function damage(pc)
  local wasInjured = isInjured()
  state.wounds = math.max(0, (state.wounds or 0) - 1)
  if not wasInjured and isInjured() then self.UI.show("ktcnid-status-injured") end
  saveState()
  refreshWounds()
  refreshUI()
  notify(pc, string.format("%s took damage", self.getName()))
end

function heal(pc)
  local wasInjured = isInjured()
  state.wounds = math.min(state.stats.Wounds or 0, (state.wounds or 0) + 1)
  if wasInjured and not isInjured() then self.UI.hide("ktcnid-status-injured") end
  saveState()
  refreshWounds()
  refreshUI()
  notify(pc, string.format("%s recovered", self.getName()))
end

function kill(pc)
  state.wounds = 0
  saveState()
  refreshWounds()
  notify(pc, string.format("%s KO", self.getName()))
end

function onLoad()
  loadState()
  if not state.stats then state.stats = {} end
  -- Older saves used W / M / SV.
  if state.stats.Wounds == nil and state.stats.W then state.stats.Wounds = tonumber(state.stats.W) or 0 end
  if state.stats.Move == nil and state.stats.M then state.stats.Move = tonumber(state.stats.M) or 0 end
  if state.stats.Save == nil and state.stats.SV then state.stats.Save = tonumber(state.stats.SV) or 0 end
  if state.wounds == nil or state.wounds > (state.stats.Wounds or 0) then
    state.wounds = state.stats.Wounds or 0
  end
  if state.attachments == nil then state.attachments = {} end
  if state.uiPositionIndex == nil then state.uiPositionIndex = 1 end
  -- Auto height is the default: only a position the player chose (uiAutoHeight
  -- = false) keeps the fixed heights.
  if state.uiAutoHeight == nil then state.uiAutoHeight = true end

  self.addContextMenuItem("Change UI position", function(pc)
    cycleUIPosition()
    refreshUI()
    if ktHud then
      local number = uiPositionNumber()
      ktHud(pc, {type = "UI position", text = number .. "/6" .. (number == 6 and ": auto" or ""), seconds = 3})
    end
  end, true)

  local tags = {state.modelid, "Operative"}
  for _, category in pairs(state.info and state.info.categories or {}) do
    table.insert(tags, category)
  end
  -- setTags replaces every tag: keep the NPO tag the extender board gives
  -- non-player operatives (the movement tools treat them as one team).
  local npo = self.hasTag("NPO")
  self.setTags(tags)
  self.addTag("KTUIMini")
  if npo then self.addTag("NPO") end
  createUI()
  refreshUI()
  refreshVectors(true)
  Wait.frames(function() refreshWounds() end, 1)
  -- Auto height needs the model's mesh: place the UI again once it has loaded.
  if state.uiAutoHeight then
    Wait.condition(function() resetAutoUIHeight() refreshUI() end, function() return not self.loading_custom end, 30)
  end
end

-- Rolls the weapon's attack dice on the table's dice roller.
function callback_Attack(i)
  local weapon = state.info.weapons[i]
  local name = weapon.name:gsub("%(R%)", "[1E87FF]R[-]"):gsub("%(M%)", "[F4641D]M[-]")
  local attacks = weapon.stats["ATK"]
  local hit = weapon.stats["HIT"]
  if isInjured() then
    print("Attacking with " .. name .. " " .. attacks .. "D6 @ [FF0000]" .. (hit + 1) .. "+[-]")
  else
    print("Attacking with " .. name .. " " .. attacks .. "D6 @ " .. hit)
  end
  local owner = getOwningPlayer()
  if owner == nil then return end
  local roller = nil
  for _, obj in ipairs(getAllObjects()) do
    if obj.hasTag("KTUIDiceRoller") then roller = obj end
  end
  if roller == nil then return end
  Wait.frames(function()
    Player[owner.color].clearSelectedObjects()
    roller.call("askSpawn", {player = owner, number = attacks, auto = 1})
  end, 5)
end

local function setOrder(order)
  state.order = order
  state.ready = true
  refreshUI()
end
function setGuard() setOrder("Guard") end
function setGuardConceal() setOrder("GuardConceal") end
function setEngage() setOrder("Engage") end
function setConceal() setOrder("Conceal") end

function getCurrentOrder()
  return (state.order or "Engage") .. ((state.ready == nil or state.ready) and "_ready" or "_activated")
end

function onPickUp(pc)
  if rangeShown then refreshVectors(true) end
end

-- Randomize (R) opens the operative's datasheet on the table manager instead.
function tryRandomize(playerColor)
  local manager = getObjectFromGUID(TABLE_MANAGER_GUID)
  if manager then manager.call("onOperativeRandomize", {self, playerColor}) end
  return false
end

function getOwningPlayer()
  for _, player in ipairs(Player.getPlayers()) do
    if player.steam_id == state.owner then return player end
  end
  return nil
end

function setOwningPlayer(newOwner)
  state.owner = newOwner
end

function onPlayerChangeColor(color)
  if color ~= "Grey" and Player[color].steam_id == state.owner then
    refreshVectors()
    refreshUI()
  end
end

-- The base ring in the owner's colour, plus the typed range.
function refreshVectors(norotate)
  local owner = getOwningPlayer()
  local scaleFactor = 1 / self.getScale().x
  local rotation = self.getRotation()
  local lines = {{
    points = getCircleVectorPoints(0 - baseLineRadius, baseLineHeight),
    color = owner and Color.fromString(owner.color) or {0.5, 0.5, 0.5},
    thickness = baseLineRadius * scaleFactor,
  }}
  if rangeShown and measureRange > 0 then
    table.insert(lines, {
      points = getCircleVectorPoints(measureRange - modelMeasureLineRadius + 0.05, 0.125),
      color = measureColor,
      thickness = modelMeasureLineRadius * scaleFactor,
      rotation = norotate and {0, 0, 0} or {-rotation.x, 0, -rotation.z},
    })
  end
  self.setVectorLines(lines)
end

-- Points `radius` inches outside the (oval) base, in local coordinates.
function getCircleVectorPoints(radius, height, segments)
  local scale = self.getScale()
  local steps = segments or 64
  local step = 360 / steps
  local baseX = state.base.x * 0.5 * MM_TO_INCH
  local baseZ = state.base.z * 0.5 * MM_TO_INCH
  local result = {}
  for i = 0, steps do
    local a = math.rad(step * i)
    table.insert(result, {
      x = math.cos(a) * (radius + baseX) / scale.x,
      z = math.sin(a) * (radius + baseZ) / scale.z,
      y = height / scale.y,
    })
  end
  return result
end

-- Scales the model so its footprint matches the base size.
function doAutoSize()
  local bounds = self.getBoundsNormalized()
  if bounds.size.x == 0 or bounds.size.y == 0 then
    local r = self.getRotation()
    self.setRotation(Vector(0, 0, 0))
    bounds = self.getBounds()
    self.setRotation(r)
  end
  local scale = self.getScale()
  local xs = (state.base.x * MM_TO_INCH / bounds.size.x) * scale.x
  local zs = (state.base.z * MM_TO_INCH / bounds.size.z) * scale.z
  self.setScale(Vector(xs, (xs + zs) / 2, zs))
  refreshVectors()
end

function setBaseSize(x, z)
  state.base = {x = x, z = z}
  saveState()
  refreshVectors()
  refreshUI()
end

-- Tokens dropped on the model become attachments on its UI.
local isColliding = false

local function attach(name, url, fields)
  local existing = state.attachments[name]
  if existing == nil then
    fields.name, fields.url, fields.active = name, url, true
    state.attachments[name] = fields
    saveState()
    createUI()
    refreshUI()
    return nil
  end
  if existing.url ~= url then
    existing.url = url
    saveState()
    createUI()
    refreshUI()
  end
  return existing
end

function onCollisionEnter(a)
  local token = a.collision_object
  if isColliding or token.getLock() then return end
  isColliding = true

  local changed = false
  if token.hasTag("KTUITokenOrder") then
    local face = token.getDescription()
    token.destruct()
    state.order = startsWith(face, "Engage") and "Engage" or "Conceal"
    state.ready = endsWith(face, "ready")
    changed = true
  elseif token.hasTag("KTUITokenGuard") or token.hasTag("KTUITokenGuardConceal") then
    state.order = token.hasTag("KTUITokenGuard") and "Guard" or "GuardConceal"
    token.destruct()
    state.ready = true
    changed = true
  elseif token.hasTag("KTUITokenSimple") or token.hasTag("KTUITokenEquipment") or token.hasTag("KTUIStackable") then
    local name = token.getDescription()
    local url = token.getCustomObject().image
    local equipment = token.hasTag("KTUITokenEquipment")
    local stackable = not equipment and (token.getCustomObject().stackable or token.hasTag("KTUIStackable")) or false
    token.destruct()
    local existing = attach(name, url, {removable = not equipment, stackable = stackable, secret = false,
      equipment = equipment, stack = 1})
    if existing then
      if existing.active == false then
        existing.active = true
        existing.stack = 1
      else
        existing.stack = existing.stack + 1
      end
    end
    changed = true
  elseif token.hasTag("KTUITokenAdvanced") then
    -- The token's script describes it (KTUI_GetTokenFace).
    local face = token.call("KTUI_GetTokenFace")
    token.destruct()
    local secret = face.secret == true
    local equipment = not secret and face.equipment
    local existing = attach(face.name, face.url, {
      removable = not secret and face.removable, stackable = not secret and not equipment and face.stackable,
      secret = secret, equipment = equipment, stack = 0})
    if existing then existing.active = true end
    changed = true
  end

  if changed then
    saveState()
    refreshUI()
    Wait.frames(function() isColliding = false self.reload() end, 30)
  end
  Wait.frames(function() isColliding = false end, 40)
end

function KTUI_ReadyOperative()
  if state.order == "Guard" or state.order == "GuardConceal" then state.order = "Engage" end
  state.ready = true
  refreshUI()
end

function KTUI_CleanOperative()
  state.attachments = {}
  refreshUI()
end

function comCheckOwner(t) return t[1] == state.owner end
function comBaseSize() return state.base end
function comSetBase(t) setBaseSize(t.x, t.z) end
function comAutoSize() doAutoSize() refreshUI() end
function comSavePosition(t) savePosition(t.position, t.rotation) end
function comLoadPosition() loadPosition() end

function comSetUIAngle(t)
  state.uiAngle = t.uiAngle
  saveState()
  refreshUI()
end

-- Five UI heights by stored index (kept as the original extender numbered them,
-- which other scripts read): 4 = below the model, 5 low, 1 middle (default),
-- 2, 3 higher. "Change UI position" goes from low to high, numbered 1-5 in that
-- order, then 6 = auto (state.uiAutoHeight), the default: the UI floats just
-- above the model. uiAutoHeight = false means the player picked a fixed height.
-- Auto keeps uiPositionIndex at 1, so scripts that don't know it still find a
-- valid height.
local UI_HEIGHTS = {100, 120, 140, nil, 80}
local UI_ORDER = {4, 5, 1, 2, 3}
local AUTO_BUFFER = 0.25 -- inches between the top of the model and its UI

-- The position number shown to players (1 = ground ... 5 = highest, 6 = auto).
function uiPositionNumber()
  if state.uiAutoHeight then return 6 end
  for number, index in ipairs(UI_ORDER) do
    if index == state.uiPositionIndex then return number end
  end
  return 3
end

function cycleUIPosition()
  if resetAutoUIHeight then resetAutoUIHeight() end
  local number = uiPositionNumber()
  if number == 6 then
    state.uiAutoHeight = false
    state.uiPositionIndex = UI_ORDER[1]
  elseif number == 5 then
    state.uiAutoHeight = true
    state.uiPositionIndex = 1
  else
    state.uiPositionIndex = UI_ORDER[number + 1]
  end
  saveState()
end

-- Height of the model's top above its position, in inches. Visual bounds miss
-- animated (skinned) meshes and attachments, so the highest child transform
-- (bones, attached parts) counts too; the UI's own canvas is skipped. Cached
-- per scale: refreshUI runs on every wound / token change.
local autoTopCache = nil
function resetAutoUIHeight() autoTopCache = nil end

local function measureTop()
  local baseY = self.getPosition().y
  local top = nil
  local ok, bounds = pcall(function() return self.getVisualBoundsNormalized() end)
  if ok and bounds and bounds.size.y > 0 then
    top = bounds.center.y + bounds.size.y / 2 - baseY
  end
  pcall(function()
    for _, child in ipairs(self.getChildren()) do
      if not child.name:find("XmlUI", 1, true) then
        for _, t in ipairs(child.getComponentsInChildren("Transform")) do
          local y = t.get("position").y - baseY
          if top == nil or y > top then top = y end
        end
      end
    end
  end)
  return top
end

local function modelTop()
  local scaleY = self.getScale().y
  if autoTopCache and autoTopCache.scale == scaleY then return autoTopCache.top end
  local ok, top = pcall(measureTop)
  if not ok or top == nil then return nil end
  autoTopCache = {scale = scaleY, top = top}
  return top
end

-- The fixed heights' ladder continued (uiHeight x 80, 100, 120, ...): the first
-- step at least AUTO_BUFFER above the model, so similar models (a team) share a
-- height. In world units (100 per inch), like the fixed heights.
local function autoUIHeight()
  local top = modelTop()
  if not top then return nil end
  local needed = (top + AUTO_BUFFER) * 100
  local unit = (state.uiHeight or 1) * 20
  if unit <= 0 then return nil end
  local step = 4
  while step * unit < needed and step < 500 do step = step + 1 end
  return step * unit
end

-- UI units are the model's local units (100 per unit), so they shrink with its
-- scale: divide by it, so a height is the same in inches on every model.
local function uiPosition(side, height)
  local sc = self.getScale()
  return string.format("0 %g -%g", side / sc.z, height / sc.y)
end

function getUIPosition()
  if state.uiAutoHeight then
    local height = autoUIHeight()
    if height then return uiPosition(30, height) end
  end
  local index = state.uiPositionIndex
  if index == 4 then return uiPosition(-60, 20) end
  local height = UI_HEIGHTS[index]
  if not height then return nil end
  return uiPosition(30, (state.uiHeight or 1) * height)
end
