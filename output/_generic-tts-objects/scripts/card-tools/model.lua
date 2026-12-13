KT_MODELSCRIPT_VERSION = "36739afc51a0"

-- START KTUI_EXTENDER_BASE --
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
function secretVisibility()
  local p = getOwningPlayer()
  if p == nil then return "" end
  return "Jokers|" .. p.color
end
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
    handled = false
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
  if state.stats.Wounds == nil and state.stats.W then state.stats.Wounds = tonumber(state.stats.W) or 0 end
  if state.stats.Move == nil and state.stats.M then state.stats.Move = tonumber(state.stats.M) or 0 end
  if state.stats.Save == nil and state.stats.SV then state.stats.Save = tonumber(state.stats.SV) or 0 end
  if state.wounds == nil or state.wounds > (state.stats.Wounds or 0) then
    state.wounds = state.stats.Wounds or 0
  end
  if state.attachments == nil then state.attachments = {} end
  if state.uiPositionIndex == nil then state.uiPositionIndex = 1 end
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
  local npo = self.hasTag("NPO")
  self.setTags(tags)
  self.addTag("KTUIMini")
  if npo then self.addTag("NPO") end
  createUI()
  refreshUI()
  refreshVectors(true)
  Wait.frames(function() refreshWounds() end, 1)
  if state.uiAutoHeight then
    Wait.condition(function() resetAutoUIHeight() refreshUI() end, function() return not self.loading_custom end, 30)
  end
end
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
local UI_HEIGHTS = {100, 120, 140, nil, 80}
local UI_ORDER = {4, 5, 1, 2, 3}
local AUTO_BUFFER = 0.25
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
-- END KTUI_EXTENDER_BASE --

-- START KT_MODEL_FACING --
function ktModelFront()
	return (tonumber(state and state.kt_front) or 0) % 360
end
local facingOnLoad = onLoad
function onLoad(...)
	local ok, saved = pcall(function() return JSON.decode(self.script_state or "") end)
	if ok and type(saved) == "table" and saved.kt_front ~= nil and type(saved.base) == "table" then
		local x, z = tonumber(saved.base.x), tonumber(saved.base.z)
		if x and z and x > z then
			saved.base.x, saved.base.z = z, x
			self.script_state = JSON.encode(saved)
		end
	end
	if facingOnLoad then return facingOnLoad(...) end
end
local facingCirclePoints = getCircleVectorPoints
function getCircleVectorPoints(radius, height, segments)
	local points = facingCirclePoints(radius, height, segments)
	local front = ktModelFront()
	if front == 0 or segments == 1 or not state.base or state.base.x == state.base.z then return points end
	local scale = self.getScale()
	local angle = math.rad(front)
	local cosine, sine = math.cos(angle), math.sin(angle)
	for _, point in ipairs(points) do
		local horizontal, depth = point.x * scale.x, point.z * scale.z
		point.x = (horizontal * cosine + depth * sine) / scale.x
		point.z = (-horizontal * sine + depth * cosine) / scale.z
	end
	return points
end
local facingUIPosition = getUIPosition
function getUIPosition()
	local position = facingUIPosition()
	local angle = math.rad(tonumber(state.uiAngle) or 0)
	if not position or angle == 0 then return position end
	local horizontal, vertical, depth = position:match("^(%S+)%s+(%S+)%s+(%S+)$")
	horizontal, vertical = tonumber(horizontal), tonumber(vertical)
	if not horizontal or not vertical then return position end
	local scale = self.getScale()
	local worldHorizontal = horizontal * scale.x
	local worldVertical = vertical * scale.z
	return string.format("%.6f %.6f %s",
		(worldHorizontal * math.cos(angle) - worldVertical * math.sin(angle)) / scale.x,
		(worldHorizontal * math.sin(angle) + worldVertical * math.cos(angle)) / scale.z,
		depth)
end
-- END KT_MODEL_FACING --

-- START KT_ACTION_BUTTONS --
do
local KT_HUD_VERSION = "ktmove_hud_v5"
local KT_TIP_VERSION = "kttip_hud_v4"
local KT_HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                        "Green", "Teal", "Blue", "Purple", "Pink" }
local KT_HUD_LINES = 12
local function ktHudHex(c)
	local ok, hex = pcall(function()
		return "#" .. Color.fromString(c):lerp(Color.White, 0.25):toHex(false)
	end)
	return ok and hex or "#FFFFFF"
end
local KT_RICH_TAGS = { "color", "b", "i", "size", "material" }
function ktHudStripRich(s)
	if type(s) ~= "string" then return "" end
	local tags, seen = {}, {}
	for _, tag in ipairs(KT_RICH_TAGS) do tags[#tags + 1] = tag; seen[tag] = true end
	local from = 1
	while true do
		local a = s:find("<", from, true)
		if not a then break end
		local name = s:sub(a + 1, a + 40):match("^(%a+)=")
		if name and not seen[name] then tags[#tags + 1] = name; seen[name] = true end
		from = a + 1
	end
	for _, tag in ipairs(tags) do
		for _, open in ipairs({ "<" .. tag .. "=", "<" .. tag .. ">", "</" .. tag .. ">" }) do
			local out, from = {}, 1
			while true do
				local a, b = s:find(open, from, true)
				if not a then break end
				out[#out + 1] = s:sub(from, a - 1)
				local close = open:sub(-1) == "=" and s:find(">", b + 1, true) or b
				from = (close or b) + 1
			end
			if from > 1 then
				out[#out + 1] = s:sub(from)
				s = table.concat(out)
			end
		end
	end
	return s
end
function ktHudLines(rich, default)
	local lines = {}
	for line in (tostring(rich or "") .. "\n"):gmatch("([^\n]*)\n") do
		local stack, pos, last = {}, 1, nil
		while pos <= #line do
			local a = line:find("<", pos, true)
			local chunk = line:sub(pos, (a or #line + 1) - 1)
			if chunk:find("%S") then
				local col = stack[#stack] or default
				if last and last.color == col then
					last.text = last.text .. chunk
				else
					last = { text = chunk, color = col }
					lines[#lines + 1] = last
				end
			end
			if not a then break end
			local b = line:find(">", a, true)
			if not b then break end
			local tag = line:sub(a + 1, b - 1)
			if tag:sub(1, 6) == "color=" then
				stack[#stack + 1] = tag:sub(7)
			elseif tag == "/color" then
				stack[#stack] = nil
			end
			pos = b + 1
		end
	end
	for _, l in ipairs(lines) do
		l.text = l.text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("&", "and")
		if l.color:sub(1, 1) ~= "#" then l.color = "#" .. l.color end
	end
	return lines
end
function ktHudWrite(id, rich)
	local colour = id:match("_txt_(%a+)$") or "White"
	local lines = (rich and rich ~= "") and ktHudLines(rich, ktHudHex(colour)) or {}
	if #lines > KT_HUD_LINES then
		local rest = {}
		for i = KT_HUD_LINES, #lines do rest[#rest + 1] = lines[i].text end
		lines[KT_HUD_LINES].text = table.concat(rest, "  ")
	end
	pcall(function() Global.setVar("KTHUD_" .. id, rich or "") end)
	pcall(function()
		for i = 1, KT_HUD_LINES do
			local line, lineId = lines[i], id .. "_" .. i
			if line then
				Global.UI.setAttribute(lineId, "color", line.color)
				Global.UI.setValue(lineId, line.text)
				Global.UI.setAttribute(lineId, "active", "true")
			else
				Global.UI.setAttribute(lineId, "active", "false")
				Global.UI.setValue(lineId, " ")
			end
		end
	end)
end
local function ktHudPanel(panelId, version, rowPrefix, private)
	local rows = {}
	for _, c in ipairs(KT_HUD_COLORS) do
		for i = 1, KT_HUD_LINES do
			rows[#rows + 1] = string.format('<Text id="%s%s_%d" class="ktHudLine"%s active="false"> </Text>',
				rowPrefix, c, i, private and (' visibility="' .. c .. '"') or "")
		end
	end
	return '<Defaults><Text class="ktHudLine" fontSize="26" fontStyle="Bold" alignment="UpperCenter" '
		.. 'horizontalOverflow="Wrap" verticalOverflow="Overflow" preferredHeight="32" '
		.. 'resizeTextForBestFit="true" resizeTextMinSize="14" resizeTextMaxSize="26" '
		.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false" /></Defaults>'
		.. '<Panel id="' .. panelId .. '" class="' .. version .. '" active="true" rectAlignment="UpperCenter" '
		.. 'width="1000" height="400" offsetXY="0 -80" color="#00000000" raycastTarget="false">'
		.. '<VerticalLayout childAlignment="UpperCenter" childForceExpandWidth="true" '
		.. 'childForceExpandHeight="false" spacing="0" raycastTarget="false">'
		.. table.concat(rows) .. '</VerticalLayout></Panel>'
end
local function ktCut(xml, startTag)
	local s = xml:find(startTag, 1, true)
	if not s then return xml end
	local _, e = xml:find("</Panel>", s, true)
	local d, from = nil, 1
	while true do
		local a = xml:find("<Defaults>", from, true)
		if not a or a > s then break end
		d, from = a, a + 1
	end
	if d then
		local _, de = xml:find("</Defaults>", d, true)
		if de and de < s and xml:sub(d, de):find("ktHudLine", 1, true) and not xml:sub(de + 1, s - 1):find("%S") then
			s = d
		end
	end
	return xml:sub(1, s - 1) .. (e and xml:sub(e + 1) or "")
end
local function ktHudEnsurePanel(panelId, version, rowPrefix, private)
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find(version, 1, true) then return false end
	cur = ktCut(cur, '<Panel id="' .. panelId .. '"')
	pcall(function() Global.UI.setXml(ktHudStripRich(cur) .. ktHudPanel(panelId, version, rowPrefix, private)) end)
	return true
end
function ktHudEnsureShared()
	return ktHudEnsurePanel("ktmove_hud", KT_HUD_VERSION .. " ktmove_hud_v4 ktmove_hud_v3", "ktmove_txt_", false)
end
local function ktHudEnsure() return ktHudEnsureShared() end
local function ktTipEnsure()
	return ktHudEnsurePanel("kttip_hud", KT_TIP_VERSION .. " kttip_hud_v3", "kttip_txt_", true)
end
local function ktHudSet(id, text)
	ktHudWrite(id, text)
end
local function ktHudRow(color, shared)
	return (shared and "ktmove_txt_" or "kttip_txt_") .. color
end
local ktHudReady = {}
local ktHudSent = {}
function ktHudFormat(color, kind, text, notes)
	local lines = {}
	if type(kind) == "string" and kind ~= "" then
		local hex = (type(color) == "string" and ktHudHex(color) or "#FFFFFF"):sub(2)
		lines[#lines + 1] = "<color=#" .. hex .. ">" .. kind .. "</color>"
	end
	if type(text) == "string" and text ~= "" then
		lines[#lines + 1] = "<color=#FFFFFF>" .. text .. "</color>"
	end
	for _, note in ipairs(type(notes) == "table" and notes or {}) do
		if type(note) == "table" and type(note.text) == "string" then
			lines[#lines + 1] = "<color=#" .. (note.color or "FFFFFF") .. ">" .. note.text .. "</color>"
		elseif type(note) == "string" and note ~= "" then
			lines[#lines + 1] = "<color=#FFFFFF>" .. note .. "</color>"
		end
	end
	return table.concat(lines, "\n")
end
function ktHudHide(color, shared)
	if type(color) ~= "string" then return end
	local id = ktHudRow(color, shared)
	ktHudSent[id] = nil
	ktHudWrite(id, nil)
end
function ktHud(color, callout)
	if type(color) ~= "string" or not Player[color] then return end
	if type(callout) == "string" then callout = {text = callout} end
	if type(callout) ~= "table" then return end
	local shared = callout.shared == true
	local id = ktHudRow(color, shared)
	local text = ktHudFormat(color, callout.type, callout.text, callout.notes)
	local created = false
	if not ktHudReady[shared] then
		if shared then created = ktHudEnsure() else created = ktTipEnsure() end
		ktHudReady[shared] = true
	end
	if callout.seconds or ktHudSent[id] ~= text then
		ktHudSent[id] = text
		ktHudSet(id, text)
		local other = ktHudRow(color, not shared)
		local okOther, otherShown = pcall(function() return Global.getVar("KTHUD_" .. other) end)
		if okOther and type(otherShown) == "string" and otherShown ~= "" then
			ktHudSent[other] = nil
			ktHudWrite(other, nil)
		end
		if created then
			Wait.frames(function() if ktHudSent[id] == text then ktHudSet(id, text) end end, 5)
		end
	end
	if callout.seconds then
		Wait.time(function()
			local ok, shown = pcall(function() return Global.getVar("KTHUD_" .. id) end)
			if ok and shown == text then ktHudHide(color, shared) end
		end, callout.seconds)
	end
end
function ktHudNotice(color, text, seconds, shared)
	local callout = type(text) == "table" and text or {text = text}
	callout.seconds = seconds or callout.seconds or 4
	if shared ~= nil then callout.shared = shared end
	ktHud(color, callout)
end
function ktHudClear(color)
	ktHudHide(color, false)
end
end

;(function()
local ICONS = {
	{ name = "Reposition_Icon", url = "https://steamusercontent-a.akamaihd.net/ugc/16924048628317169513/5A78504032E1BA5E570142E53B1168F432447284/" },
	{ name = "Dash_Icon", url = "https://steamusercontent-a.akamaihd.net/ugc/13995815929575892894/D1CDD6F6D84F5E6D36D7DAC59170B27D00D21409/" },
	{ name = "Charge_Icon", url = "https://steamusercontent-a.akamaihd.net/ugc/10255277010602814740/07CC8B238EC9FA56D3D283E5B583F65C53B3F7F2/" },
	{ name = "Attack_Icon", url = "https://steamusercontent-a.akamaihd.net/ugc/13622127832795148321/A5A0CAE8D79017D07CC67DA8C227D86ABF050BC3/" },
}
local TABLE_MANAGER = "efa3fe"
local function modes()
	return type(KT_MOVE_MODES) == "table" and #KT_MOVE_MODES > 0 and KT_MOVE_MODES or nil
end
local function currentMode()
	local list = modes()
	if not list then return nil end
	for _, mode in ipairs(list) do
		if state and mode.name == state.move_action then return mode end
	end
	return list[1]
end
local function setMode(mode)
	if not mode or not state then return end
	state.move_action = mode.name
	pcall(function() self.UI.setAttribute("ktcnid-move_action", "image", mode.icon or "Reposition_Icon") end)
end
function getCurrentMoveAction()
	local mode = currentMode()
	return mode and mode.icon or "Reposition_Icon"
end
local function addButtons(xml)
	local s = xml:find('<Image id="ktcnid-status-injured"', 1, true)
	local e = s and xml:find("/>", s, true)
	if not e then return xml end
	local panel = '<Image id="ktcnid-status-injured" width="0" height="0" active="false" />'
		.. '<Panel id="ktcnid-status-actions" width="50" height="26" rectAlignment="MiddleLeft" offsetXY="-57 1.2">'
		.. '<Image id="ktcnid-move_action" image="' .. getCurrentMoveAction() .. '" width="26" height="26" '
		.. 'offsetXY="-14.5 0" rectAlignment="MiddleCenter" onClick="MoveActionClick" />'
		.. '<Image id="ktcnid-attack_action" image="Attack_Icon" width="26" height="26" '
		.. 'offsetXY="14.5 0" rectAlignment="MiddleCenter" onClick="AttackActionClick" />'
		.. '</Panel>'
	return xml:sub(1, s - 1) .. panel .. xml:sub(e + 2)
end
if type(KT_UI_PARTS) == "table" then
	table.insert(KT_UI_PARTS, { xml = addButtons, assets = ICONS })
end
function MoveActionClick(player, value)
	local color = player and player.color
	local list = modes()
	if not list then
		ktHud(color, {type = "Move", text = "This operative has no movement actions.", seconds = 4})
		return
	end
	local mode = currentMode()
	if value == "-2" then
		local nextMode = list[1]
		for i, m in ipairs(list) do
			if m == mode then nextMode = list[i % #list + 1] end
		end
		setMode(nextMode)
		ktHud(color, {type = nextMode.label or nextMode.name, seconds = 3})
		return
	end
	if type(KT_MOVE_START) ~= "function" then
		ktHud(color, {type = "Move", text = "This operative has no movement actions.", seconds = 4})
		return
	end
	KT_MOVE_START(color, mode.name)
	setMode(list[1])
end
function AttackActionClick(player, value)
	local color = player and player.color
	if value == "-2" then
		local manager = getObjectFromGUID(TABLE_MANAGER)
		if not manager then
			ktHud(color, {type = "Attack", text = "No datacard manager on this table.", seconds = 4})
			return false
		end
		manager.call("onOperativeRandomize", { self, color })
		ktHud(color, {type = "Attack", text = "Select a weapon from the datacard to prepare attack dice", seconds = 6})
		return false
	end
	if type(KT_ATTACK_START) == "function" then
		KT_ATTACK_START(color)
	end
end
local actionButtonsLoad = onLoad
function onLoad(...)
	if actionButtonsLoad then actionButtonsLoad(...) end
	if state then state.move_action = nil end
	Wait.frames(function() if refreshUI then refreshUI() end end, 3)
	Wait.time(function() if refreshUI then refreshUI() end end, 2)
end
end)()
-- END KT_ACTION_BUTTONS --
