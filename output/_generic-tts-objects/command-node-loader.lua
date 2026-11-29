KTUI_MODELSCRIPT_VERSION = "fc29ab55e13d"

KTUI_MODELSCRIPT = [==[KT_MODELSCRIPT_VERSION = "fc29ab55e13d"

-- START KT_MODELSCRIPT_V1 --
self.clearContextMenu()

-- KTUI EXTENDER + KTMT Spaghetty mod--

-- Original mods by Nyirsh, Feuerfritas, Ixidior and Mal20k--



  self.addContextMenuItem("Save place", function(pc) savePosition() end)

  self.addContextMenuItem("Load place", function(pc) loadPosition() end)



-- [KT] Movement context item removed (we load our own movement).
self.addContextMenuItem("Targeting lines", function(pc)  agregaCono() end)



--parte2

function agregaRuta()

--Actualizado KTMT

CUBO = nill

DataObjeto = 

{

    type = "Custom_Model",

    scale = {1,1,1},

    rotation = {0, 0, 0},

    position = {85, 2, 100}

}

DataModel =

{

    mesh = "https://raw.githubusercontent.com/Ixidior/KTMT/main/"..state.base.x.."MM.obj",

    diffuse = "https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/KTMT%20Diffuse.png",

    collider = "https://raw.githubusercontent.com/Ixidior/KTMT/main/collider4.obj",

    type = 0,

    material = 0,

    specular_intensity = 0,

	specular_sharpness = 7,

	freshnel_strength = 0.4

   

}

if CUBO == nill then



        CUBO = spawnObject(DataObjeto)

	--print(CUBO.getGUID())

        CUBO.setCustomObject(DataModel)

	CUBO.angular_drag = 0.1

	CUBO.bounciness = 0

	CUBO.dynamic_friction = 0.7

	CUBO.drag = 0.1

	CUBO.mass = 1

	CUBO.static_friction = 1



end

 WebRequest.get("https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/KTMT%20Movement.lua", function(req)

local script = req.text

CUBO.setLuaScript(script)

CUBO.setVar("GUIDModel",self.getGUID())

CUBO.setVar("GUIDNodPrev",self.getGUID())

end



)

end



function agregaCono()

CONO = nill

DataObjetoCono = 

{

    type = "Custom_Model",

    scale = {1,1,1},

    rotation = {0, 0, 0},

    position = {0, 2, 0}

}

DataModelCono =

{

    mesh = "https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/CONE.obj",

    diffuse = "https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/KTMT%20Diffuse.png",

    collider = "https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/CONE_COLLIDER.obj",

    type = 0,

    material = 0,

    specular_intensity = 0,

	specular_sharpness = 7,

	freshnel_strength = 0.4

   

}

if CONO == nill then



        CONO = spawnObject(DataObjetoCono)

	--print(CUBO.getGUID())

        CONO.setCustomObject(DataModelCono)

	CONO.angular_drag = 120

	CONO.bounciness = 0

	CONO.dynamic_friction = 1

	CONO.drag = 120

	CONO.mass = 10

	CONO.static_friction = 1

	CONO.use_gravity = false



end

 ktLocalScript(KT_TARGET_CONE_CODE, function(req)

local script = 'GUIDModel = "' .. self.getGUID() .. '"\n' .. req.text

CONO.setLuaScript(script)

--CONO.setColorTint(Color.fromString(pc))

--print(self.getGUID())

CONO.setVar("GUIDModel",self.getGUID())

end



)

--self.setLock(true)

--self.interactable = false





end

function agregaConoR()



CONO = nill

DataObjetoCono = 

{

    type = "Custom_Model",

    scale = {1,1,1},

    rotation = {0, 0, 0},

    position = {self.getPosition().x+1, self.getPosition().y, self.getPosition().z}

}

DataModelCono =

{

    mesh = "https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/CONE.obj",

    diffuse = "https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/KTMT%20Diffuse.png",

    collider = "https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/CONE.obj",

    type = 0,

    material = 0,

    specular_intensity = 0,

	specular_sharpness = 7,

	freshnel_strength = 0.4

   

}

if CONO == nill then



        CONO = spawnObject(DataObjetoCono)

	--print(CUBO.getGUID())

        CONO.setCustomObject(DataModelCono)

	CONO.angular_drag = 120

	CONO.bounciness = 0

	CONO.dynamic_friction = 1

	CONO.drag = 120

	CONO.mass = 10

	CONO.static_friction = 1

	CONO.use_gravity = true



end

 WebRequest.get("https://raw.githubusercontent.com/Ixidior/KTMT/refs/heads/main/ScriptConoR", function(req)

local script = req.text

CONO.setLuaScript(script)

--CONO.setColorTint(Color.fromString(pc))

--print(self.getGUID())

CONO.setVar("GUIDModel",self.getGUID())

end



)

--self.setLock(true)

--self.interactable = false





end



-----------------------------------------------

-----------------------------------------------



state = {}



self.max_typed_number=99



ranges = {

  triangle={

    color=Color(0.10,0.10,0.09),

    range=1

  },

  circle={

    color=Color(1,1,1),

    range=2

  },

  square={

    color=Color(0,0.36,0.62),

    range=3

  },

  pentagon={

    color=Color(0.80,0.08,0.09),

    range=6

  }

}



triangle = "(1\")"

circle   = "(2\")"

square   = "(3\")"

pentagon = "(6\")"



function textColorXml( color, text )

  return string.format("<textcolor color=\"#%s\">%s</textcolor>", color, text)

end



function textColorMd( color, text )

  return string.format("[%s]%s[-]", color, text)

end



secrets = {

  "ktcnid-status-hiddenRole"

}



text_subs = {

  ["1&&"]   = textColorXml("000000", triangle),

  ["2&&"]   = textColorXml("ffffff", circle),

  ["3&&"]   = textColorXml("1E87FF", square),

  ["6&&"]   = textColorXml("DA1A18", pentagon),

  ["%(R%)"] = textColorXml("1E87FF", "R"),

  ["%(M%)"] = textColorXml("F4641D", "M")

}



md_subs = {

  ["1&&"]   = textColorMd("000000", triangle),

  ["2&&"]   = textColorMd("ffffff", circle),

  ["3&&"]   = textColorMd("1E87FF", square),

  ["6&&"]   = textColorMd("DA1A18", pentagon),

  ["%(R%)"] = textColorMd("1E87FF", "R"),

  ["%(M%)"] = textColorMd("F4641D", "M")

}



function secretVisibility()

  local p = getOwningPlayer()

  if p == nil then return "" end

  return table.concat( {"Jokers", p.color}, "|" )

end



function hideSecrets()

  local sv = secretVisibility()

  for i,v in ipairs(secrets) do

    self.UI.setAttribute(v, "visibility", sv)

  end

end



modelMeasureLineRadius = 0.05

base                   = {}

baseLineRadius         = 0.0125

baseLineHeight         = 0.2



rangeShown             = false

measureColor           = nil

measureRange           = 0



function onNumberTyped( pc, n )

  local handled = true

  rangeShown = n > 0

  measureColor = Color.fromString(pc)

  measureRange = n



  scaleFactor = 1/self.getScale().x



  if lastRange == measureRange then

    sphereRange = getCircleVectorPoints(measureRange - modelMeasureLineRadius + 0.05, 0.125, 1)[1].x * 2 / scaleFactor

    Physics.cast({

          origin       = self.getPosition(),

          direction    = {0,1,0},

          type         = 2,

          size         = {sphereRange,sphereRange,sphereRange},

          max_distance = 0,

          debug        = true,

    })

    handled = false -- allow other handlers to trigger (eg: state change)

  end

  lastRange = measureRange

  refreshVectors()

  Player[pc].broadcast(string.format("%d\"", measureRange))

  return handled

end



function saveState()

  local old_state = self.script_state

  -- why are we missing attachments?

  if state.attachments == nil then

    state.attachments = {}

  end

  self.script_state = JSON.encode(state)

  if old_state != self.script_state then

    local event = {

      guid = self.getGUID(),

      old_state = old_state,

      cur_state = self.script_state

    }

    local gamelogGuid = "bafa93"

    local _kt_gl = getObjectFromGUID(gamelogGuid)
    if _kt_gl then _kt_gl.call("gameLogAppendOperativeChangedState", event) end

  end

end



function loadState()

  state = JSON.decode(self.script_state)

end



function savePosition(p, r)

  local savePos = {

    position=p or self.getPosition(),

    rotation=r or self.getRotation()

  }

  state.savePos = savePos

  saveState()

  self.highlightOn(Color(0.19, 0.63, 0.87), 0.5)

end



function loadPosition()

  local sp = state.savePos

  local event = {

    id = self.getGUID(),

    operative = self.getName(),

    coords= sp.position,

    old_coords = self.getPosition()

  }

  if sp then

    self.setPositionSmooth(sp.position, false, true)

    self.setRotationSmooth(sp.rotation, false, true)

    self.highlightOn(Color(0.87, 0.43, 0.19), 0.5)

  end

  local gamelog = getObjectFromGUID("bafa93")

  if gamelog then

    gamelog.call("gameLogAppendOperativeMovedEvent", event)

  end

end



-- Nyirsh: a bit redundant with the RefreshUI, maybe we can put these two together

function refreshWounds()



  local w = state.wounds

  local m = state.stats.Wounds



  local uiwstring = function()

    if w == 0 then

      return textColorXml("DA1A18", "DEAD")

    end

    return string.format("%d/%d", w, m)

  end



  local namewstring = function()

    if w == 0 then

      return "{[DA1A18]DEAD[-]}"

    elseif w < m/2 then

      return string.format("{[9A1111]*[-]%d/%d[9A1111]*[-]}", w, m)

    end

    return string.format("{%d/%d}", w, m)

  end





  self.UI.setValue("ktcnid-status-wounds", uiwstring())

  local nname = self.getName()



  if string.find(nname, "%b{}") == nil then

    nname = "{} "..nname

  else

    nname = string.sub(nname, string.find(nname, "%b{}"), 100)

  end



  local norder = "[FF5500]"

  if state.ready == false then

    norder = "[999999]"

  end



  if state.order == "Conceal" then

    norder = norder.."C"

  else

    norder = norder.."E"

  end

  norder = norder.."[-] "



  self.setName(string.gsub(nname, "%b{}", norder..namewstring()))

end



function callback_attachment(player, value, id)

  local attachment = id:gsub("ktcnid[-]status[-]", "")

  local mustRefresh = false

  if state.attachments[attachment].active == false or state.attachments[attachment].removable == false then return end

  if state.attachments[attachment].stackable then

    local stackModifier = -1

    if value == "-1" then stackModifier = 1 end

    state.attachments[attachment].stack = state.attachments[attachment].stack + stackModifier

    if state.attachments[attachment].stack <= 0 then

      state.attachments[attachment].stack = 0

      state.attachments[attachment].active = false

    end

    mustRefresh = true

  else

    if value == "-2" then

      state.attachments[attachment].active = false

      mustRefresh = true

    end

  end



  if mustRefresh then

    saveState()

    refreshUI()

  end

end



function callback_secret(player, value, id)

  local attachment = id:gsub("ktcnid[-]status[-]", "")

  if value == "-1" then

    state.attachments[attachment].active = not state.attachments[attachment].active

  end

  saveState()

  refreshUI()

end



function callback_orders(player, value, id)

  if value == '-1' then

    if state.ready == nil or state.ready then

      state.ready = false

    else

      state.ready = true

    end

    if state.order == "Guard" or state.order == "GuardConceal" then

      state.order = "Engage"

      state.ready = false

    end

  elseif

    state.order == "Guard" or state.order == "GuardConceal" then

      state.order = "Engage"

      state.ready = false

  else

    if state.order == "Engage" then

      state.order = "Conceal"

    else

      state.order = "Engage"

    end

  end

  refreshUI()

  refreshWounds()

  saveState()

end



-- HP Bar ===========================

local function getWoundPanelWidth()

  local wounds = state.stats and state.stats.Wounds or 0

  if wounds <= 7 then

    return 60

  elseif wounds <= 10 then

    return 80

  elseif wounds <= 14 then

    return 100

  elseif wounds <= 18 then

    return 120

  else

    return 140

  end

end



function buildHPBar()

  local maxWounds = state.stats.Wounds or 0

  local currentWounds = state.wounds or 0

  local panelWidth = getWoundPanelWidth()

  local rectHeight = 23

  local filledWidth = 0



  if maxWounds > 0 then

    filledWidth = math.floor(panelWidth * currentWounds / maxWounds)

  end



  local barColor = "#098e00"

  if currentWounds < (maxWounds / 2) then

    barColor = "#FF0000"

  elseif currentWounds < maxWounds then

    barColor = "#e29300"

  else

    barColor = "#098e00"

  end



  return '<Panel width="'..panelWidth..'" height="'..rectHeight..'" color="#000000" outline="#FF5500" outlineSize="2 2" rectAlignment="LowerCenter" raycastTarget="false">'..

           '<Panel width="'..filledWidth..'" height="'..rectHeight..'" color="'..barColor..'" rectAlignment="MiddleLeft" raycastTarget="false" />'..

         '</Panel>'

end



-- ====================================



function refreshUI()

  local sc = self.getScale()

  local scaleFactorX = 1/sc.x

  local scaleFactorY = 1/sc.y

  local scaleFactorZ = 1/sc.z



  local circOffset = function(d, a)

    local ra = math.rad(a)

    return string.format("%d %d", math.cos(ra)*d, math.sin(ra)*d)

  end



  local off_injured = -35

  local off_order = 65

  if state.display_arrows then

    off_injured = -75

    off_order = 95

  end



  local p = getOwningPlayer()

  local wound_color = (p ~= nil and p.color ~= "Red") and "blue" or "red"



  local position = getUIPosition()



  local hpBarXML = '<Panel offsetXY="'..circOffset(0, 90)..'" rectAlignment="UpperCenter">'..buildHPBar()..'</Panel>'



  local woundPanelWidth = getWoundPanelWidth()



  local xmlTable = [[<Defaults>

    <Image class="statusDisplay" hideAnimation="Shrink" showAnimation="Grow" preserveAspect="true" />

   </Defaults>

   <Panel position="]]..position..[[" width="100" height="100" rotation="0 0 ]]..(state.uiAngle or 0)..[[" scale="]]..scaleFactorX..[[ ]]..scaleFactorY..[[ ]]..scaleFactorZ..[[">



    <HorizontalLayout spacing="3" width="@totalSecret" height="20" offsetXY="-30 -10">

      --@EquipmentPlaceholder

      --@SecretsPlaceholder

    </HorizontalLayout>



    ]]..hpBarXML..[[



    <Panel color="#80808000" outline="#FF5500" outlineSize="2 2" width="]]..woundPanelWidth..[[" height="25" offsetXY="]]..circOffset(40, 270)..[[">

      <Text id="ktcnid-status-wounds" text="]]..string.format("%d/%d", state.wounds or 0, state.stats.Wounds or 0)..[[" resizeTextForBestFit="true" color="#ffffff" rectAlignment="UpperCenter" onClick="change_wounds" />

      <Image id="ktcnid-status-injured" image="Wound_]]..wound_color..[[" width="30" height="30" rectAlignment="MiddleLeft" offsetXY="]]..off_injured..[[ 0" active="]]..tostring(isInjured())..[[" />

      <Image id="ktcnid-status-order" image="]]..getCurrentOrder()..[[" rectAlignment="MiddleRight" width="55" height="55" offsetXY="]]..off_order..[[ 0" active="true" onClick="callback_orders" />

    </Panel>



    <HorizontalLayout spacing="3" width="@totalAtt" height="30" offsetXY="]]..circOffset(80, 270)..[[">

      --@AttachmentPlaceholder

    </HorizontalLayout>

  </Panel>]]





  local hasRoles = next(state.roles) ~= nil

  local hiddenRoles = next(state.hiddenRoles) ~= nil

  local holding = state.holding

  local items = next(state.items) ~= nil



  xmlTable = xmlTable:gsub("@items", tostring(items))



  local totalAtt = 0

  local totalStack = 0

  local totalSecrets = 0



  local secretxmlAttachmentFormatted = "--@SecretsPlaceholder"



  if state.attachments == nil then

    -- whyy

    state.attachments = {}

  end

  for _,i in pairs(state.attachments) do

    if i.equipment == true and i.active == true then

      totalSecrets = totalSecrets + 1

      local xmlAttachmentFormatted = [[<Image id="ktcnid-status-]]..i.name..[[" image="]]..i.name..[[" width="30" height="30" preserveAspect="true"]]

      xmlAttachmentFormatted = xmlAttachmentFormatted..[[ active="true" onclick="callback_attachment" /> --@EquipmentPlaceholder]]

      xmlTable = xmlTable:gsub("--@EquipmentPlaceholder", xmlAttachmentFormatted)

    elseif i.secret == false then

      if i.active then

        totalAtt = totalAtt + 1

        local xmlAttachmentFormatted = [[<Image id="ktcnid-status-]]..i.name..[[" image="]]..i.name..[[" width="30" height="30" preserveAspect="true" ]]

        if i.removable then xmlAttachmentFormatted = xmlAttachmentFormatted..[[ onclick="callback_attachment" ]] end

        xmlAttachmentFormatted = xmlAttachmentFormatted..[[ active="true" /> --@AttachmentPlaceholder]]

        if i.stackable and (i.stack or 0) > 0 then

          totalStack = totalStack + 1

          xmlAttachmentFormatted = [[<Panel width="30" height="30"><Text id="ktcnid-status-stack-]]..i.name..[[" text="]]..i.stack..[[x" width="20" rectAlignment="Middle" color="#ffffff" /></Panel> ]]..xmlAttachmentFormatted

        end

        xmlTable = xmlTable:gsub("--@AttachmentPlaceholder", xmlAttachmentFormatted)

      end

    else

      totalSecrets = totalSecrets + 1

      local xmlAttachmentFormatted = [[<Image id="ktcnid-status-]]..i.name..[[" image="]]..i.name..[[" width="30" height="30" preserveAspect="true"]]

      if i.active then

        xmlAttachmentFormatted = xmlAttachmentFormatted..[[ visibility="]]..tostring(sv)..[[" color="#333333DD" ]]

      end

      xmlAttachmentFormatted = xmlAttachmentFormatted..[[ active="true" onclick="callback_secret" /> --@SecretsPlaceholder]]



      if i.active then

        secretxmlAttachmentFormatted = secretxmlAttachmentFormatted:gsub("--@SecretsPlaceholder", xmlAttachmentFormatted)

      else

        xmlTable = xmlTable:gsub("--@SecretsPlaceholder", xmlAttachmentFormatted)

      end

    end

  end

  --xmlTable = xmlTable:gsub("@items", "true")



  xmlTable = xmlTable:gsub("@totalAtt", tostring((totalAtt * 30) + (totalStack * 25)))

  xmlTable = xmlTable:gsub("@totalSecret", tostring((totalSecrets * 30)))

  xmlTable = xmlTable:gsub("--@SecretsPlaceholder", secretxmlAttachmentFormatted)





  self.UI.setXml(xmlTable)

  if state.wounds == 0 then

    Wait.frames(function() refreshWounds() end, 1)

  end

end



function createUI()

  local baseBundle = {

    {name="Engage_ready", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Engage%20Ready.png?v=2]=]},

    {name="Engage_activated", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Engage%20Expended.png?v=2]=]},

    {name="Conceal_ready", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Conceal%20Ready.png?v=2]=]},

    {name="Conceal_activated", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Conceal%20Expended.png?v=3]=]},

    {name="Guard_ready", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Guard.png]=]},

    {name="Guard_activated", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Guard.png]=]},

    {name="GuardConceal_ready", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Guard%20Conceal.png]=]},

    {name="GuardConceal_activated", url=[=[https://raw.githubusercontent.com/xSpaghettyx/KT24-Table-The-Killzone-Mod/refs/heads/main/Guard%20Conceal.png]=]},

    {name="Wound_blue",   url=[=[https://steamusercontent-a.akamaihd.net/ugc/1857171492582455772/CFB7B4D001501AC54B4D0CC7FEE35AF679B73D34/]=]},

	  {name="Wound_red",   url=[=[https://steamusercontent-a.akamaihd.net/ugc/1857171826950614938/C515FF37C3D1D269533C1B5FDA675895F792BC15/]=]},

  }



  for _,i in pairs(state.attachments) do

    table.insert(baseBundle, {name=i.name, url=i.url})

  end

  self.UI.setCustomAssets(baseBundle)

end



function isInjured()

  return state.stats.Wounds and state.wounds < state.stats.Wounds / 2 or false

end



local notifyTimer = nil

local pendingMessage = nil



-- notification logic update ==============================

function notify(pc, message)

  if type(pc) == "userdata" then

    pc = pc.color

  end



  pendingMessage = message



  if notifyTimer then

    Timer.destroy(notifyTimer)

    notifyTimer = nil

  end



  notifyTimer = "notifyTimer_" .. math.random(1000000)

  Timer.create({

    identifier = notifyTimer,

    function_name = "notifyBroadcast",

    delay = 0.7

  })

end

-- ======================================================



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

  local si = isInjured()

  state.wounds = math.max(0, (state.wounds or 0) - 1)

  if not si and isInjured() then

    self.UI.show("ktcnid-status-injured")

  end

  saveState()

  refreshWounds()

  refreshUI()

  notify(pc, string.format("%s took damage", self.getName()))

end



function heal(pc)

  local si = isInjured()

  state.wounds = math.min((state.stats.Wounds or 0), (state.wounds or 0) + 1)

  if si and not isInjured() then

    self.UI.hide("ktcnid-status-injured")

  end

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



function updateStats(pc)

  if getOwningPlayer().color ~= pc then

      notify(pc, "Only the model's owner can update stats")

      return

  end

  notify(pc, "Updating stats from values in description")

  local statsub = {}

  local prevW = state.stats.Wounds or 0

  local wounds = state.wounds or 0

  local desc = self.getDescription() or ""

  local innerUpdate = function(stat)

      local statNames = {

          ["WOUNDS"] = "Wounds",

          ["APL"] = "APL",

          ["MOVE"] = "Move",

          ["SAVE"] = "Save",

      }

      local innerStat = statNames[stat]

      local sstring = "%[84E680%]" .. stat .. "%[%-%]%s*%[ffffff%]%s*(%d+).*%[%-%]"

      for match in string.gmatch(desc, "%b[]") do

          local s = match:match(sstring)

          if s then

              local ss = state.stats[innerStat]

              table.insert(statsub, string.format("%s = %s", stat, s))

              if ss and ss == tonumber(s) then

                  return false

              end

              state.stats[innerStat] = tonumber(s)



              -- notify(pc, string.format("%s set to %s", stat, s))

              return true

          end

      end

      table.insert(statsub, string.format("%s = [ff0000]X[-]", stat))

      return false

  end

  innerUpdate("APL")

  innerUpdate("MOVE")

  innerUpdate("SAVE")

  if innerUpdate("WOUNDS") then

      if wounds == prevW then

          state.wounds = state.stats.Wounds or 0

      else

          state.wounds = min(state.stats.Wounds or 0)

      end

      refreshWounds()

  end

  saveState()

  notify(pc, table.concat(statsub, ", "))

end



function onLoad(ls)

  loadState()



  if not state.stats then

    state.stats = {}

  end



  if state.stats.Wounds == nil and state.stats.W then

      state.stats.Wounds = tonumber(state.stats.W) or 0

  end

  if state.stats.Move == nil and state.stats.M then

      state.stats.Move = tonumber(state.stats.M) or 0

  end

  if state.stats.Save == nil and state.stats.SV then

      state.stats.Save = tonumber(state.stats.SV) or 0

  end



  if state.wounds == nil then

      state.wounds = state.stats.Wounds or 0

  elseif state.wounds > (state.stats.Wounds or 0) then

      state.wounds = state.stats.Wounds or 0

  end



  state.display_arrows = false

  if state.attachments == nil then

    state.attachments = {}

  end



  self.addContextMenuItem("Update stats", updateStats)



  for i, w in ipairs(state.info.weapons) do

    local weaponName = string.sub(w.name,1,21):gsub("%(R%)", "[1E87FF]R[-]"):gsub("%(M%)", "[F4641D]M[-]")

  	if string.len(w.name) > 21 then

  		weaponName = weaponName.."..."

  	end

  end



if state.uiPositionIndex == nil then

        state.uiPositionIndex = 1

    end



    self.addContextMenuItem("Change UI position", function(pc)

        state.uiPositionIndex = state.uiPositionIndex + 1

        if state.uiPositionIndex > 5 then

            state.uiPositionIndex = 1

        end

        refreshUI()

    end, true)





  local taglist = {state.modelid, "Operative"}

  for _,category in pairs(state.info.categories) do

    table.insert(taglist, category)

  end

  self.setTags(taglist)

  self.addTag("KTUIMini")

  createUI()

  refreshUI()

  refreshVectors(true)

  Wait.frames(function() refreshWounds() end, 1)

end



function callback_Attack(i)

    local weaponName = state.info.weapons[i].name:gsub("%(R%)", "[1E87FF]R[-]"):gsub("%(M%)", "[F4641D]M[-]")

    local weaponAttacks = state.info.weapons[i].stats["ATK"]

    local weaponLimit = state.info.weapons[i].stats["HIT"]



	if isInjured() == true then

		weaponLimit = weaponLimit + 1

		print("Attacking with "..weaponName.." "..weaponAttacks.."D6 @ [FF0000]"..weaponLimit.."+[-]")

	else

		print("Attacking with "..weaponName.." "..weaponAttacks.."D6 @ "..weaponLimit)

	end

    local op = getOwningPlayer()

    local roller = nil

    if op == nil then

      return

    end



    for _, obj in ipairs(getAllObjects()) do

      if obj.hasTag("KTUIDiceRoller") then

        roller = obj

      end

    end



    if roller == nil then return end



    Wait.frames(function()

      Player[op.color].clearSelectedObjects()

      roller.call("askSpawn", { player = op, number = weaponAttacks, auto = 1})

    end, 5)

end



function setGuard()

  state.order = "Guard"

  state.ready = true

  refreshUI()

end



function setGuardConceal()

  state.order = "GuardConceal"

  state.ready = true

  refreshUI()

end



function setEngage()

  state.order = "Engage"

  state.ready = true

  refreshUI()

end



function setConceal()

  state.order = "Conceal"

  state.ready = true

  refreshUI()

end



function getCurrentOrder()

  local orderName = state.order or "Engage"

  if state.ready == nil or state.ready then

    return orderName.."_ready"

  else

    return orderName.."_activated"

  end

end



function onPickUp(pc)

  if rangeShown then

    refreshVectors(true)

  end

end



function tryRandomize(playerColor)

    local manager = getObjectFromGUID("efa3fe")

    if not manager then

        return false

    end

    manager.call("onOperativeRandomize", { self, playerColor })



    return false

end



function getOwningPlayer()

  for _, player in ipairs(Player.getPlayers()) do

    if player.steam_id == state.owner then

      return player

    end

  end

  return nil

end



function setOwningPlayer(newOwner)

	state.owner = newOwner

end



function onPlayerChangeColor(color)

  if color ~= "Grey" then

    local p = Player[color]

    if p.steam_id == state.owner then

      refreshVectors()

      hideSecrets()

    end

  end

end



function refreshVectors(norotate)

  local op = getOwningPlayer()

  local circ = {}

  local scaleFactor = 1/self.getScale().x



  local rotation = self.getRotation()



  local newLines = {

    {

      points = getCircleVectorPoints(0 - baseLineRadius, baseLineHeight),

      color = op and Color.fromString(op.color) or {0.5, 0.5, 0.5},

      thickness = baseLineRadius*1*scaleFactor

    }

  }



  if rangeShown then

    if measureRange > 0 then

      table.insert(newLines,{

        points=getCircleVectorPoints(measureRange - modelMeasureLineRadius + 0.05, 0.125),

        color = measureColor,

        thickness = modelMeasureLineRadius*1*scaleFactor,

        rotation = (norotate and {0, 0, 0} or {-rotation.x, 0, -rotation.z})

      })

      end

    end



  self.setVectorLines(newLines)

end



function getCircleVectorPoints(radius, height, segments)

    local bounds = self.getBoundsNormalized()

    local result = {}

    local scaleFactorX = 1/self.getScale().x

    local scaleFactorY = 1/self.getScale().y

    local scaleFactorZ = 1/self.getScale().z

    local steps = segments or 64

    local degrees,sin,cos,toRads = 360/steps, math.sin, math.cos, math.rad

    local modelBase = state.base



    local mtoi = 0.0393701

    local baseX = modelBase.x * 0.5 * mtoi

    local baseZ = modelBase.z * 0.5 * mtoi



    for i = 0,steps do

        table.insert(result,{

            x = cos(toRads(degrees*i))*((radius+baseX)*scaleFactorX),

            z = sin(toRads(degrees*i))*((radius+baseZ)*scaleFactorZ),

            y = height*scaleFactorY

        })

    end



    return result

end



function doAutoSize()

  local nx = state.base.x

  local nz = state.base.z

  local bounds = self.getBoundsNormalized()

  if bounds.size.x == 0 or bounds.size.y == 0 then

      local r = self.getRotation()

      self.setRotation(Vector(0,0,0))

      bounds = self.getBounds()

      self.setRotation(r)

  end

  local scale = self.getScale()

  local xi = nx / 25.4

  local zi = nz / 25.4

  local xs = (xi / bounds.size.x) * scale.x

  local zs = (zi / bounds.size.z) * scale.z



  self.setScale(Vector(xs, (xs + zs) / 2, zs))

  refreshVectors()

end



function setBaseSize( x, z )

  state.base = {x=x, z=z}

  -- state.uiHeight=((x + z)/25)

  saveState()

  refreshVectors()

  refreshUI()

end



function addRole( role, hidden )

  local rg = hidden and state.hiddenRoles or state.roles

  local empty = next(rg) == nil

  table.insert(rg, role)

  if empty then

    self.UI.show(hidden and "ktcnid-status-hiddenRole" or "ktcnid-status-role")

  end

  saveState()

end



function removeRole( role )

  local rri = function( rg, id )

    local nr = {}

    for i,v in ipairs(rg) do

      if v ~= role then table.insert(nr, v) end

    end

    rg = nr

    if next(rg) == nil then

      self.UI.hide(id)

    end

  end

  rri(state.roles, "ktcnid-status-role")

  rri(state.hiddenRoles, "ktcnid-status-hiddenRole")

end



function revealRole( role )

  removeRole(role)

  addRole(role, false)

end



isColliding = false

function onCollisionEnter(a)

  if isColliding == true then

    return

  end



  if a.collision_object.getLock() == true then

    return

  end



  isColliding = true



  local mustRefresh = false

  if a.collision_object.hasTag("KTUITokenOrder") then

    local newState = a.collision_object.getDescription()

    a.collision_object.destruct()

    if newState:startswith("Engage") then state.order = "Engage" else state.order = "Conceal" end

    if newState:endswith("ready") then state.ready = true else state.ready = false end

    mustRefresh = true

  elseif a.collision_object.hasTag("KTUITokenGuard") then

    a.collision_object.destruct()

    state.ready = true

    state.order = "Guard"

    mustRefresh = true

  elseif a.collision_object.hasTag("KTUITokenGuardConceal") then

    a.collision_object.destruct()

    state.ready = true

    state.order = "GuardConceal"

    mustRefresh = true

  elseif a.collision_object.hasTag("KTUITokenSimple") or a.collision_object.hasTag("KTUITokenEquipment") or a.collision_object.hasTag("KTUIStackable") then

    local newState = a.collision_object.getDescription()

    local imageUrl = a.collision_object.getCustomObject().image

    local stackable = a.collision_object.getCustomObject().stackable or a.collision_object.hasTag("KTUIStackable")

    local equipment = a.collision_object.hasTag("KTUITokenEquipment")

    local removable = true

    a.collision_object.destruct()



    if equipment == true then

      stackable = false

      removable = false

    end



    -- If the token is new to the miniature, it adds it to the list of tokens

    if state.attachments[newState] == nil then

      state.attachments[newState] = { name = newState, url = imageUrl, removable = removable, stackable = stackable, secret = false, equipment = equipment, active = true, stack = 1 }

      saveState()

      createUI()

      refreshUI()

    else

      if state.attachments[newState].url ~= imageUrl then

        state.attachments[newState].url = imageUrl

        saveState()

        createUI()

        refreshUI()

      end



      if state.attachments[newState].active == false then

        state.attachments[newState].active = true

        state.attachments[newState].stack = 1

      else

        state.attachments[newState].stack = state.attachments[newState].stack + 1

      end

    end

    mustRefresh = true

  elseif a.collision_object.hasTag("KTUITokenAdvanced") then

    -- The idea is to have the token script itself giving more advanced information on its behaviour

    local newStateClass = a.collision_object.call('KTUI_GetTokenFace')

    a.collision_object.destruct()

    local newState = newStateClass.name

    local imageUrl = newStateClass.url

    local removable = newStateClass.removable

    local stackable = newStateClass.stackable

    local secret = newStateClass.secret

    local equipment = newStateClass.equipment



    if secret == true then

      removable = false

      stackable = false

      equipment = false

    end

    if equipment == true then

      stackable = false

    end



    -- If the token is new to the miniature, it adds it to the list of tokens

    if state.attachments[newState] == nil then

      state.attachments[newState] = { name = newState, url = imageUrl, removable = removable, stackable = stackable, secret = secret, equipment = equipment, active = true, stack = 0 }

      saveState()

      createUI()

      refreshUI()

      mustRefresh = true

    else

      if state.attachments[newState].url ~= imageUrl then

        state.attachments[newState].url = imageUrl

        saveState()

        createUI()

        refreshUI()

        mustRefresh = true

      end



      if state.attachments[newState].active == false then

        state.attachments[newState].active = true

      end

    end

    mustRefresh = true

  end



  if mustRefresh then

    saveState()

    refreshUI()

    Wait.frames(function() isColliding = false self.reload() end, 30)

  end

  Wait.frames(function() isColliding = false end, 40)

end





function KTUI_ReadyOperative()

  if state.order == "Guard" or state.order == "GuardConceal" then

      state.order = "Engage"

      state.ready = true

      refreshUI()

  else 

      state.ready = true

      refreshUI()

  end

end



function KTUI_CleanOperative()

  state.attachments = {}

  refreshUI()

end





function comCheckOwner(t)

  return t[1] == state.owner

end



function comBaseSize()

  return state.base

end



function comSetBase(t)

  setBaseSize(t.x, t.z)

end



function comAutoSize()

  doAutoSize()

  refreshUI()

end



function comSavePosition( t )

  savePosition(t.position, t.rotation)

end



function comLoadPosition()

  loadPosition()

end



function comAddRole( t )

  addRole(t.role, t.hidden)

end



function comRemoveRole( t )

  removeRole(t.role)

end



function comRevealRole( t )

  revealRole(t.role)

end



function comSetUIAngle( t )

  state.uiAngle = t.uiAngle

  saveState()

  refreshUI()

end



string.startswith = function(self, str)

    return self:find('^' .. str) ~= nil

end

string.endswith = function(self, str)

    return self:find(str .. "$") ~= nil

end



function getUIPosition()

    local uiHeight = state.uiHeight or 1

    local zScale = scaleFactorZ or 1



    if state.uiPositionIndex == 1 then

        return "0 30 -" .. tostring(uiHeight * 100 * zScale)

    elseif state.uiPositionIndex == 2 then

        return "0 30 -" .. tostring(uiHeight * 120 * zScale)

    elseif state.uiPositionIndex == 3 then

        return "0 30 -" .. tostring(uiHeight * 140 * zScale)

    elseif state.uiPositionIndex == 4 then

        local yScale = scaleFactorY or 1

        return "0 -" .. tostring(60 * yScale) .. " -" .. tostring(20 * zScale)

    elseif state.uiPositionIndex == 5 then

        return "0 30 -" .. tostring(uiHeight * 80 * zScale)

    end

end
-- END KT_MODELSCRIPT_V1 --

-- START KT_TARGETING_V1 --
KT_TARGET_CONE_CODE = [=[
-- KTUI targeting cone ("Targeting lines" context item on KTUI minis).
-- Derived from "KTMT Target Cone" (KT24 Table / KTMT by xSpaghettyx & Ixidior),
-- which treated every base as a circle of diameter base.x. This version models
-- each base as the oval KTUI draws: base.x wide, base.z long along the model's
-- facing (transform forward, plus kt_front on command-node models). The lines
-- run to the two outermost points of the target base as seen from the origin
-- (the tangents), the cone stays on the origin's base edge, and the range is
-- measured base edge to base edge. Line colour shows the target's cover (orange
-- light, red heavy), a purple arc marks it obscured, and the state is shown in
-- the top-centre HUD.

pickedUp = false
newX = 0
newZ = 0
posY = 0
colorLinea = Color(1,1,1)
mtoi = 0.0393701
estado_cono = 0
ObjMiniTarget = nil
objModel = nil

lockEnabled = true

local SAMPLES = 72
local atan2 = math.atan2 or math.atan

-- Base footprint of a model as an oval: centre, half-width a (side-to-side),
-- half-length b (front-to-back) and heading h (radians, TTS yaw convention:
-- forward = (sin h, cos h)). Non-KTUI objects fall back to a circle from bounds.
local function baseEllipse(obj)
	local pos = obj.getPosition()
	local st = obj.getTable("state")
	local bx, bz
	if type(st) == "table" and type(st.base) == "table" then
		bx = tonumber(st.base.x)
		bz = tonumber(st.base.z) or bx
	end
	if not bx or not bz or bx <= 0 or bz <= 0 then
		local size = obj.getBoundsNormalized().size
		local r = math.max(size.x, size.z) * 0.5
		return { x = pos.x, z = pos.z, a = r, b = r, h = 0 }
	end
	local heading = obj.getRotation().y
	if st.kt_node_ui then heading = heading + (tonumber(st.kt_front) or 0) end
	return { x = pos.x, z = pos.z, a = bx * mtoi * 0.5, b = bz * mtoi * 0.5, h = math.rad(heading) }
end

local function shrink(e, by)
	return { x = e.x, z = e.z, a = math.max(0.01, e.a - by), b = math.max(0.01, e.b - by), h = e.h }
end

local function toLocal(e, wx, wz)
	local dx, dz = wx - e.x, wz - e.z
	local c, s = math.cos(e.h), math.sin(e.h)
	return dx * c - dz * s, dx * s + dz * c
end

local function toWorld(e, u, v)
	local c, s = math.cos(e.h), math.sin(e.h)
	return e.x + u * c + v * s, e.z - u * s + v * c
end

local function pointAt(e, t)
	return toWorld(e, e.a * math.cos(t), e.b * math.sin(t))
end

-- Point on the oval's edge along the ray from its centre towards (wx, wz).
local function edgeToward(e, wx, wz)
	local u, v = toLocal(e, wx, wz)
	local k = math.sqrt((u / e.a) ^ 2 + (v / e.b) ^ 2)
	if k < 1e-9 then return toWorld(e, e.a, 0) end
	return toWorld(e, u / k, v / k)
end

-- The two points of the oval that bound it as seen from (px, pz): the tangent
-- points. Scaling the oval to a unit circle keeps tangency, so solve it there.
local function tangentPoints(e, px, pz)
	local u, v = toLocal(e, px, pz)
	local U, V = u / e.a, v / e.b
	local d = math.sqrt(U * U + V * V)
	if d <= 1 + 1e-6 then
		-- Viewer inside the base: use the extremes across the line of sight.
		local nu, nv = -v, u
		if math.abs(nu) + math.abs(nv) < 1e-9 then nu, nv = 1, 0 end
		local k = math.sqrt(e.a * e.a * nu * nu + e.b * e.b * nv * nv)
		local su, sv = e.a * e.a * nu / k, e.b * e.b * nv / k
		local x1, z1 = toWorld(e, su, sv)
		local x2, z2 = toWorld(e, -su, -sv)
		return x1, z1, x2, z2
	end
	local phi, alpha = atan2(V, U), math.acos(1 / d)
	local x1, z1 = pointAt(e, phi + alpha)
	local x2, z2 = pointAt(e, phi - alpha)
	return x1, z1, x2, z2
end

-- Parameter of the point on the oval closest to (px, pz): start at the point's
-- own angle in the oval's scaled frame (on the near side, so in the right
-- basin), then a shrinking pattern search so the ceil()'d range is exact.
local function closestT(e, px, pz, t0, span)
	local function dist2(t)
		local x, z = pointAt(e, t)
		return (x - px) ^ 2 + (z - pz) ^ 2
	end
	if not t0 then
		local u, v = toLocal(e, px, pz)
		t0, span = atan2(v / e.b, u / e.a), 0.25
	end
	local best, bestD = t0, dist2(t0)
	for _ = 1, 24 do
		local l, r = dist2(best - span), dist2(best + span)
		if l < bestD then best, bestD = best - span, l
		elseif r < bestD then best, bestD = best + span, r
		else span = span * 0.5 end
	end
	return best, math.sqrt(bestD)
end

-- Edge-to-edge gap between two ovals (0 when they touch or overlap).
local function ovalGap(e1, e2)
	local u, v = toLocal(e1, e2.x, e2.z)
	if (u / e1.a) ^ 2 + (v / e1.b) ^ 2 <= 1 then return 0 end
	u, v = toLocal(e2, e1.x, e1.z)
	if (u / e2.a) ^ 2 + (v / e2.b) ^ 2 <= 1 then return 0 end
	for i = 0, SAMPLES - 1 do
		local x, z = pointAt(e1, i * 2 * math.pi / SAMPLES)
		local inU, inV = toLocal(e2, x, z)
		if (inU / e2.a) ^ 2 + (inV / e2.b) ^ 2 <= 1 then return 0 end
	end
	local t1 = closestT(e1, e2.x, e2.z)
	local t2, gap
	for _ = 1, 6 do
		local x1, z1 = pointAt(e1, t1)
		t2 = closestT(e2, x1, z1, t2, 0.2)
		local x2, z2 = pointAt(e2, t2)
		t1, gap = closestT(e1, x2, z2, t1, 0.2)
	end
	return gap
end

local function pointGap(px, pz, e)
	local u, v = toLocal(e, px, pz)
	if (u / e.a) ^ 2 + (v / e.b) ^ 2 <= 1 then return 0 end
	local _, gap = closestT(e, px, pz)
	return gap
end

-- Cover / obscured. Rays fan from the cone tip to points across the facing part
-- of the target base, just above both bases; each is cast both ways so every
-- piece of terrain it crosses yields the stretch of the line inside it (a ray
-- only reports where it enters a collider). Operatives,
-- tokens, tools and mats/boards/tiles are ignored, and so is the terrain the
-- shooter stands on (and the target's, unless the target is shot at from below).
-- Per stretch (so one piece can do both):
--   light/heavy within 1" of the target  -> light/heavy cover (heavy wins),
--                                            none if the bases are within 2"
--   heavy more than 1" from BOTH bases    -> obscured
-- Terrain type comes from the name, else the description's first line, else
-- the whole description ("Light Rubble", "Capillary Tower (Heavy)",
-- "Portable barricade" = light); untyped is heavy.
-- Name lists below are matched against the START of the lower-cased name (so
-- "Heavy, Vantage ... / Ladder: Heavy" is not a ladder). They bridge tables
-- whose terrain isn't tagged yet.
--
-- Vantage (a base more than VANTAGE_HEIGHT above the killzone floor):
--   * Wall above a Vantage floor is a rampart: Light, unless the piece's
--     description says its other parts are Heavy without calling the rampart
--     Light (Volkus stronghold Heavy; large ruin, Octarius "On Top" Light).
--   * Heavy terrain connected to the Vantage either operative is on (the
--     piece under its base) never obscures.
--   * Both on the same piece but the target higher (level 1 -> top of one
--     stronghold): the piece is still the target's Vantage (light cover).
--   * Target on Vantage shot at from below: its Vantage is Light cover where
--     the lines cross it within 1"; walls below its floor aren't visible to it,
--     so don't give cover. Instead lines at the target's floor level find what
--     is above the targeting lines within 1" (its rampart: errata "Fourthly").
local FAN_RAYS = 9
local RAY_LIFT = 0.1             -- sight rays run this far above each base
local SHOOTING_UP = 0.5          -- target this much higher: its own terrain intervenes
local VANTAGE_HEIGHT = 1
local RAMPART_PROBE = 0.3        -- look for a floor this far either side of a wall
local RAMPART_MAX = 2.5          -- a rampart rises at most this far above its floor
-- A rampart (part of the target's Vantage piece the lines cross within 1") lower
-- than this above the target's floor is Insignificant: no cover (e.g. the low lip
-- around the small, one-level Volkus stronghold).
local INSIGNIFICANT_RAMPART = 1
-- Equipment barricades whose feet are Insignificant and Exposed: they only
-- count where the line crosses the panel (top-down, its long centre line).
local BARRICADE_NAMES = { "light barricade", "portable barricade" }
local CONTROL_RANGE = 1
local COVER_DENIED_WITHIN = 2
local ANALYSE_EVERY = 6          -- frames between terrain checks while dragging
local COL_LIGHT = { 1, 0.55, 0 }
local COL_HEAVY = { 0.95, 0.1, 0.1 }
local COL_OBSCURED = { 0.7, 0.3, 1 }
local IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true, Dice = true,
                       Tile = true }
local IGNORE_TAGS = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective" }
-- Board-type objects are terrain unless this wide on their shorter side
-- (game boards/mats; the base table's are >= 14.8", its terrain <= 8.8").
local BOARD_MIN_SIDE = 12
-- Exposed / insignificant pieces: never cover, never obscure.
local NO_COVER_NAMES = { "teleport", "fire step", "razor wire", "ladder" }
-- Real terrain that carries an ignored tag (KT_Objective).
local TERRAIN_NAMES = { "g4: objective marker" }
-- A marker's bounds can be just its flat base disc, so its cylinder is at
-- least this tall.
local MARKER_MIN_HEIGHT = 1
local MARKER_MAX_RADIUS = 20 * 0.0393701
-- Open states whose access point is the outline their terrain script draws
-- under the opening (Tomb World doors/breaches, Gallowdark hatchways). Closed
-- states draw the same outline, hence the names. Without an outline the piece
-- is a plain wall.
local OPENING_NAMES = { "open door", "breached wall", "open hatchway" }

coverState = nil      -- nil | "light" | "heavy"
obscuredState = false
tooCloseState = false -- bases within 2": cover is ignored
activeColor = nil     -- player using the cone (gets the HUD readout)
local dragFrames = 0

local function facingPoints(e, px, pz)
	local u, v = toLocal(e, px, pz)
	local U, V = u / e.a, v / e.b
	local d = math.sqrt(U * U + V * V)
	if d <= 1 + 1e-6 then
		local x1, z1, x2, z2 = tangentPoints(e, px, pz)
		return { { x1, z1 }, { x2, z2 } }
	end
	local phi, alpha = atan2(V, U), math.acos(1 / d)
	local pts = {}
	for i = 0, FAN_RAYS - 1 do
		local x, z = pointAt(e, phi - alpha + 2 * alpha * i / (FAN_RAYS - 1))
		pts[#pts + 1] = { x, z }
	end
	return pts
end

local function nameStarts(obj, list)
	local name = tostring(obj.getName() or ""):lower()
	local first = name:find("%S") or 1
	for _, prefix in ipairs(list) do
		if name:sub(first, first + #prefix - 1) == prefix then return true end
	end
	return false
end

-- First non-blank line of a description, lower-cased. Plain finds only: Lua
-- patterns over long table text can throw "pattern too complex" in TTS.
local function firstLine(obj)
	local text = tostring(obj.getDescription() or ""):lower()
	local start = text:find("%S") or 1
	local stop = text:find("\n", start, true)
	return text:sub(start, stop and stop - 1 or #text)
end

-- Objective markers that are terrain (TERRAIN_NAMES), despite KT_Objective.
local function isTerrainMarker(obj)
	return nameStarts(obj, TERRAIN_NAMES)
end

-- Why an object never counts as terrain (nil = it can).
local function ignoreReason(obj)
	if obj == nil or obj == self or obj == objModel or obj == ObjMiniTarget then return "model/cone" end
	if IGNORE_TYPES[obj.type] then return "type " .. tostring(obj.type) end
	if isTerrainMarker(obj) then return nil end
	if nameStarts(obj, NO_COVER_NAMES) then return "no-cover name" end
	if obj.type == "Board" then
		local size = obj.getBoundsNormalized().size
		if math.min(size.x, size.z) >= BOARD_MIN_SIDE then return "board/mat" end
	end
	for _, tag in ipairs(IGNORE_TAGS) do
		if obj.hasTag(tag) then return "tag " .. tag end
	end
	for _, tag in ipairs(obj.getTags() or {}) do
		if tostring(tag):find("KTUIToken", 1, true) == 1 then return "tag " .. tostring(tag) end
	end
	return nil
end

local function isIgnored(obj)
	return ignoreReason(obj) ~= nil
end

-- Type from the name, else the description's first line (its keyword list,
-- e.g. "Light, Insignificant, Vantage"; later rules text can mention other
-- types), else the whole description. Untyped is heavy.
local function terrainKind(obj)
	local desc = tostring(obj.getDescription() or ""):lower()
	for _, text in ipairs({ tostring(obj.getName() or ""):lower(), firstLine(obj), desc }) do
		if text:find("heavy", 1, true) then return "heavy" end
		if text:find("light", 1, true) or text:find("portable", 1, true) then return "light" end
	end
	return "heavy"
end

-- An open piece's access point: the span along its long side covered by the
-- outline its script draws (first vector line, in local coordinates that
-- compensate for scale; drawn on demand if not shown yet). nil = no opening.
local function openingGeometry(obj)
	if not nameStarts(obj, OPENING_NAMES) then return nil end
	local script = obj.script_code or ""
	if not obj.getVectorLines or not obj.positionToWorld or
		not script:find('__bundle_register("base-board/hatchway"', 1, true) or
		not script:find("function refreshVectors()", 1, true) then return nil end
	local lines = obj.getVectorLines() or {}
	if not lines[1] and obj.call then
		obj.call("refreshVectors")
		lines = obj.getVectorLines() or {}
	end
	local points = lines[1] and lines[1].points
	if not points or #points < 4 then return nil end
	local size = obj.getBoundsNormalized().size
	local c = obj.getBounds().center
	local geometry = { frame = { x = c.x, z = c.z, h = math.rad(obj.getRotation().y) }, alongX = size.x >= size.z }
	local lo, hi = math.huge, -math.huge
	for _, point in ipairs(points) do
		local world = obj.positionToWorld(point)
		local u, v = toLocal(geometry.frame, world.x, world.z)
		local along = geometry.alongX and u or v
		lo, hi = math.min(lo, along), math.max(hi, along)
	end
	if hi <= lo then return nil end
	geometry.lo, geometry.hi = lo, hi
	return geometry
end

local function openingAlong(geometry, x, z)
	local u, v = toLocal(geometry.frame, x, z)
	return geometry.alongX and u or v
end

local function baseBottom(obj)
	local b = obj.getBounds()
	return b.center.y - b.size.y * 0.5
end

local function guidOf(obj)
	return obj.getGUID and obj.getGUID() or tostring(obj)
end

local function addStretch(pieces, obj, s)
	local key = guidOf(obj)
	local piece = pieces[key]
	if piece then
		piece.sIn, piece.sOut = math.min(piece.sIn, s), math.max(piece.sOut, s)
	else
		pieces[key] = { obj = obj, sIn = s, sOut = s }
	end
end

-- What a model stands on (a platform, a floor tile). Never a terrain marker:
-- its collider includes the flat control-range disc models stand in, which
-- isn't standing on the marker itself.
local function supportsOf(model, skip)
	local pos, bottom = model.getPosition(), baseBottom(model)
	local hits = Physics.cast({ origin = { x = pos.x, y = bottom + 0.5, z = pos.z },
		direction = { x = 0, y = -1, z = 0 }, type = 1, max_distance = 1.5 }) or {}
	for _, hit in ipairs(hits) do
		local obj = hit.hit_object
		if not isIgnored(obj) and not isTerrainMarker(obj) then skip[guidOf(obj)] = true end
	end
end

-- How high a model's base is above the floor under it: the highest table,
-- tile or mat/board (>= BOARD_MIN_SIDE on its short side) the downward ray
-- hits. With no floor found, `fallbackFloor` (the lower of the two bases).
local function heightAboveFloor(model, fallbackFloor)
	local pos, bottom = model.getPosition(), baseBottom(model)
	local hits = Physics.cast({ origin = { x = pos.x, y = bottom + 0.05, z = pos.z },
		direction = { x = 0, y = -1, z = 0 }, type = 1, max_distance = 100 }) or {}
	local floor = nil
	for _, hit in ipairs(hits) do
		local obj = hit.hit_object
		if hit.point and obj ~= nil and obj ~= model then
			local isFloor = obj.type == "Surface" or obj.type == "Tile"
			if not isFloor then
				local size = obj.getBoundsNormalized().size
				isFloor = math.min(size.x, size.z) >= BOARD_MIN_SIDE
			end
			if isFloor and (floor == nil or hit.point.y > floor) then floor = hit.point.y end
		end
	end
	floor = floor or fallbackFloor or bottom
	return math.max(0, bottom - floor)
end

-- Rampart type (see the Vantage notes at the top): Light unless the piece says
-- its other parts are Heavy and doesn't call the rampart Light.
local function rampartKind(obj)
	local desc = tostring(obj.getDescription() or ""):lower()
	if desc:find("rampart is light", 1, true) or desc:find("ramparts are light", 1, true) then return "light" end
	if desc:find("other parts of it are heavy", 1, true) then return "heavy" end
	return "light"
end

-- Highest point of `obj` where the ray from `o` (unit u) crosses it (sIn..sOut),
-- probed straight down just inside the entry (a probe ON a side face grazes the
-- edge and can miss), mid-way and near the exit. math.huge if not found, so an
-- unmeasured piece is never mistaken for a low (Insignificant) rampart.
local function rampartTop(obj, o, u, sIn, sOut)
	local top, key = nil, guidOf(obj)
	local span = math.max(0, sOut - sIn)
	for _, s in ipairs({ sIn + 0.02, sIn + 0.06, sIn + 0.15, sIn + span * 0.5, sOut - 0.02 }) do
		local p = { x = o.x + u.x * s, y = o.y + u.y * s + RAMPART_MAX + 1, z = o.z + u.z * s }
		local hits = Physics.cast({ origin = p, direction = { x = 0, y = -1, z = 0 }, type = 1,
			max_distance = 2 * (RAMPART_MAX + 1) }) or {}
		for _, hit in ipairs(hits) do
			if hit.point and hit.hit_object ~= nil and guidOf(hit.hit_object) == key
				and (top == nil or hit.point.y > top) then
				top = hit.point.y
			end
		end
	end
	return top or math.huge
end

-- Whether something can be a floor under a wall: terrain, a tile or board,
-- but not an operative, token or tool.
local function canBeFloor(obj)
	local why = ignoreReason(obj)
	return why == nil or why:sub(1, 5) == "type " or why == "board/mat" or why == "no-cover name"
end

-- Whether the stretch sIn..sOut of the ray from `a` (unit u) runs through a
-- rampart: a floor more than VANTAGE_HEIGHT above the killzone floor (floorY)
-- lies just before or after it, at most RAMPART_MAX below the line.
local function throughRampart(a, u, sIn, sOut, floorY)
	for _, s in ipairs({ sIn - RAMPART_PROBE, sOut + RAMPART_PROBE }) do
		local p = { x = a.x + u.x * s, y = a.y + u.y * s, z = a.z + u.z * s }
		if p.y > floorY + VANTAGE_HEIGHT then
			local hits = Physics.cast({ origin = p, direction = { x = 0, y = -1, z = 0 }, type = 1,
				max_distance = RAMPART_MAX }) or {}
			for _, hit in ipairs(hits) do
				if hit.point and hit.point.y > floorY + VANTAGE_HEIGHT and canBeFloor(hit.hit_object) then
					return true
				end
			end
		end
	end
	return false
end

-- Whether the top-down segment (ax, az)-(bx, bz) crosses obj's long centre
-- line (through its bounds centre, as long as its long side).
local function crossesPanel(obj, ax, az, bx, bz)
	local size = obj.getBoundsNormalized().size
	local c = obj.getBounds().center
	local frame = { x = c.x, z = c.z, h = math.rad(obj.getRotation().y) }
	local u1, v1 = toLocal(frame, ax, az)
	local u2, v2 = toLocal(frame, bx, bz)
	local half = size.x * 0.5
	if size.x < size.z then
		u1, v1, u2, v2, half = v1, u1, v2, u2, size.z * 0.5
	end
	if (v1 > 0) == (v2 > 0) or v1 == v2 then return false end
	local t = v1 / (v1 - v2)
	return math.abs(u1 + (u2 - u1) * t) <= half
end

-- TERRAIN_NAMES pieces are round markers whose colliders the sight rays don't
-- reliably hit (the base table's G4 marker collides with its antenna only), so
-- they are tested as an upright cylinder from their bounds instead.
local markerCache = nil
local function namedMarkers()
	if markerCache == nil then
		markerCache = {}
		for _, obj in ipairs(getAllObjects() or {}) do
			if not IGNORE_TYPES[obj.type] and isTerrainMarker(obj) then markerCache[#markerCache + 1] = obj end
		end
	end
	return markerCache
end

-- Adds the stretch where the segment from `a` (unit direction u, length len)
-- crosses obj's bounds cylinder; true if it does.
local function markerStretch(pieces, obj, a, u, len)
	local b = obj.getBounds()
	-- The bounds can include the 1" control-range decal: cap at a 40mm marker.
	local r = math.min(math.min(b.size.x, b.size.z) * 0.5, MARKER_MAX_RADIUS)
	local ox, oz = a.x - b.center.x, a.z - b.center.z
	local qa = u.x * u.x + u.z * u.z
	if qa < 1e-12 then return false end
	local qb = 2 * (ox * u.x + oz * u.z)
	local disc = qb * qb - 4 * qa * (ox * ox + oz * oz - r * r)
	if disc < 0 then return false end
	local sq = math.sqrt(disc)
	local s1, s2 = math.max(0, (-qb - sq) / (2 * qa)), math.min(len, (-qb + sq) / (2 * qa))
	if s1 > s2 then return false end
	local y1, y2 = a.y + u.y * s1, a.y + u.y * s2
	local bottom = b.center.y - b.size.y * 0.5
	local top = math.max(b.center.y + b.size.y * 0.5, bottom + MARKER_MIN_HEIGHT)
	if math.max(y1, y2) < bottom or math.min(y1, y2) > top then
		return false
	end
	addStretch(pieces, obj, s1)
	addStretch(pieces, obj, s2)
	return true
end

-- Stretches of one ray inside each terrain piece: { [guid] = {obj=, sIn=, sOut=} }
-- with s measured along the ray from `a` (0..len). Exposed pieces it crosses
-- (NO_COVER_NAMES) are added to `exposed` when given, for the key 4 report.
local function rayStretches(a, b, skip, exposed)
	local d = { x = b.x - a.x, y = b.y - a.y, z = b.z - a.z }
	local len = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
	local pieces = {}
	if len < 1e-6 then return pieces, len, d end
	local u = { x = d.x / len, y = d.y / len, z = d.z / len }
	local function record(hits)
		for _, hit in ipairs(hits or {}) do
			local obj = hit.hit_object
			local why = ignoreReason(obj)
			if not why and not skip[guidOf(obj)] and hit.point then
				local p = hit.point
				local s = (p.x - a.x) * u.x + (p.y - a.y) * u.y + (p.z - a.z) * u.z
				addStretch(pieces, obj, math.max(0, math.min(len, s)))
			elseif why == "no-cover name" and exposed then
				exposed[guidOf(obj)] = obj
			end
		end
	end
	record(Physics.cast({ origin = a, direction = d, type = 1, max_distance = len }))
	record(Physics.cast({ origin = b, direction = { x = -d.x, y = -d.y, z = -d.z }, type = 1, max_distance = len }))
	for _, obj in ipairs(namedMarkers()) do
		if obj ~= nil and not skip[guidOf(obj)] then markerStretch(pieces, obj, a, u, len) end
	end
	return pieces, len, d
end

-- Where a ray from (ax, az) with planar step (dx, dz) per unit s enters and
-- leaves the oval grown by `grow` (the 1" zone around a base; exact for round
-- bases, within a few hundredths of an inch for ovals). nil if it misses.
local function rayThroughZone(e, ax, az, dx, dz, grow)
	local A, B = e.a + grow, e.b + grow
	local u0, v0 = toLocal(e, ax, az)
	local c, s = math.cos(e.h), math.sin(e.h)
	local du, dv = dx * c - dz * s, dx * s + dz * c
	local qa = (du / A) ^ 2 + (dv / B) ^ 2
	local qb = 2 * (u0 * du / (A * A) + v0 * dv / (B * B))
	local qc = (u0 / A) ^ 2 + (v0 / B) ^ 2 - 1
	local disc = qb * qb - 4 * qa * qc
	if qa < 1e-12 or disc < 0 then return nil end
	local r = math.sqrt(disc)
	return (-qb - r) / (2 * qa), (-qb + r) / (2 * qa)
end

-- What each crossed piece did in the last analysis, for key 4:
-- { order = {guid...}, pieces = {[guid] = {obj, kind, cover, why, coverDenied, obscures,
--   solid, opening, connected, hidden, rampart}}, exposed = {[guid] = obj} }
local lastReport = { order = {}, pieces = {}, exposed = {} }

-- Sets coverState / obscuredState for the current shooter (objModel, sight
-- lines from the cone at `sp`) and target.
function analyseTerrain(target, sp)
	coverState, obscuredState, tooCloseState = nil, false, false
	lastReport = { order = {}, pieces = {}, exposed = {} }
	local shooterBottom, targetBottom = baseBottom(objModel), baseBottom(ObjMiniTarget)
	local low = math.min(shooterBottom, targetBottom)
	local shooterUp = heightAboveFloor(objModel, low)
	local targetUp = heightAboveFloor(ObjMiniTarget, low)
	local floorY = math.min(shooterBottom - shooterUp, targetBottom - targetUp)
	local targetOnVantage = targetUp > VANTAGE_HEIGHT
	local fromBelow = targetOnVantage and targetBottom > shooterBottom + SHOOTING_UP
	local shooter = baseEllipse(objModel)
	local fullTarget = baseEllipse(ObjMiniTarget)
	local coverAllowed = ovalGap(shooter, fullTarget) > COVER_DENIED_WITHIN
	tooCloseState = not coverAllowed
	local a = { x = sp.x, y = shooterBottom + RAY_LIFT, z = sp.z }
	local ty = targetBottom + RAY_LIFT
	-- The shooter's own terrain never intervenes. The target's Vantage is
	-- judged on its own (targetSupport); off Vantage the target's terrain
	-- intervenes only when the target is higher than the shooter.
	local skip, targetSupport = {}, {}
	supportsOf(objModel, skip)
	if targetOnVantage then
		supportsOf(ObjMiniTarget, targetSupport)
		for key in pairs(skip) do
			-- Both on the SAME piece (e.g. level 1 and the top of one stronghold):
			-- shot at from below, it is still the target's Vantage (light cover);
			-- otherwise it is the shooter's own terrain and never intervenes.
			if fromBelow and targetSupport[key] then skip[key] = nil else targetSupport[key] = nil end
		end
	elseif targetBottom <= shooterBottom + SHOOTING_UP then
		supportsOf(ObjMiniTarget, skip)
	end
	local light, heavy = false, false
	local openings = {}
	local function entryFor(obj)
		local key = guidOf(obj)
		local entry = lastReport.pieces[key]
		if not entry then
			entry = { obj = obj, kind = terrainKind(obj) }
			lastReport.pieces[key] = entry
			lastReport.order[#lastReport.order + 1] = key
		end
		return entry
	end
	local function giveCover(entry, kind, why)
		if not coverAllowed then
			entry.coverDenied = true
		elseif kind == "heavy" then
			heavy, entry.cover, entry.why = true, "heavy", why
		else
			light = true
			if entry.cover ~= "heavy" then entry.cover, entry.why = "light", why end
		end
	end
	-- One solid stretch of a ray (from `o`, unit u). ctx: nearTarget (within 1"
	-- of the target from here on), leaveShooter (more than 1" from the shooter
	-- from here on), level (a line at the target's floor level, all of it
	-- within 1" of the target).
	local function judge(entry, o, u, sIn, sOut, ctx)
		local obj = entry.obj
		if targetSupport[guidOf(obj)] then
			entry.connected = true
			if sOut >= ctx.nearTarget then
				if fromBelow and not ctx.level then
					giveCover(entry, "light", "vantage")
				elseif rampartTop(obj, o, u, sIn, sOut) - targetBottom < INSIGNIFICANT_RAMPART then
					-- A low lip (e.g. the small Volkus stronghold's) is Insignificant.
					entry.lowRampart = true
				else
					entry.rampart = rampartKind(obj)
					giveCover(entry, entry.rampart, "rampart")
				end
			end
			return
		end
		entry.solid = true
		local kind = entry.kind
		local yIn, yOut = o.y + u.y * sIn, o.y + u.y * sOut
		if math.max(yIn, yOut) > floorY + VANTAGE_HEIGHT and throughRampart(o, u, sIn, sOut, floorY) then
			kind = rampartKind(obj)
			entry.rampart = kind
		end
		if sOut >= ctx.nearTarget then
			-- From below, what is under the target's floor isn't visible to it.
			if fromBelow and not ctx.level and math.max(yIn, yOut) < targetBottom - 0.05 then
				entry.hidden = true
			else
				giveCover(entry, kind, entry.rampart and "rampart" or nil)
			end
		end
		if not ctx.level and kind == "heavy" and math.max(sIn, ctx.leaveShooter) < math.min(sOut, ctx.nearTarget) then
			obscuredState, entry.obscures = true, true
		end
	end
	local function walk(o, b, ctx)
		local pieces, len, d = rayStretches(o, b, skip, lastReport.exposed)
		if len < 1e-6 then return end
		local u = { x = d.x / len, y = d.y / len, z = d.z / len }
		for _, piece in pairs(pieces) do
			local obj = piece.obj
			local key = guidOf(obj)
			if nameStarts(obj, BARRICADE_NAMES) and not crossesPanel(obj, o.x, o.z, b.x, b.z) then
				-- Only the feet are crossed: Insignificant and Exposed.
				lastReport.exposed[key] = obj
			else
				local entry = entryFor(obj)
				if openings[key] == nil then openings[key] = openingGeometry(obj) or false end
				local opening = openings[key]
				if opening then
					local start = openingAlong(opening, o.x, o.z)
					local slope = openingAlong(opening, o.x + u.x, o.z + u.z) - start
					if math.abs(slope) < 1e-9 then
						if start > opening.lo and start < opening.hi then entry.opening = true
						else judge(entry, o, u, piece.sIn, piece.sOut, ctx) end
					else
						local s1 = (opening.lo - start) / slope
						local s2 = (opening.hi - start) / slope
						local openIn = math.max(piece.sIn, math.min(s1, s2))
						local openOut = math.min(piece.sOut, math.max(s1, s2))
						if openIn < openOut then
							entry.opening = true
							if openIn > piece.sIn then judge(entry, o, u, piece.sIn, openIn, ctx) end
							if openOut < piece.sOut then judge(entry, o, u, openOut, piece.sOut, ctx) end
						else
							judge(entry, o, u, piece.sIn, piece.sOut, ctx)
						end
					end
				else
					judge(entry, o, u, piece.sIn, piece.sOut, ctx)
				end
			end
		end
	end
	for _, p in ipairs(facingPoints(target, sp.x, sp.z)) do
		local b = { x = p[1], y = ty, z = p[2] }
		local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
		local len = math.sqrt(dx * dx + dy * dy + dz * dz)
		if len > 1e-6 then
			dx, dz = dx / len, dz / len
			local tIn = rayThroughZone(fullTarget, a.x, a.z, dx, dz, CONTROL_RANGE)
			local _, sOut = rayThroughZone(shooter, a.x, a.z, dx, dz, CONTROL_RANGE)
			local nearTarget = tIn and math.max(0, tIn) or len
			walk(a, b, { nearTarget = nearTarget, leaveShooter = sOut and math.max(0, sOut) or 0 })
			if fromBelow and nearTarget < len then
				local o = { x = a.x + dx * nearTarget, y = ty, z = a.z + dz * nearTarget }
				walk(o, b, { nearTarget = 0, leaveShooter = math.huge, level = true })
			end
		end
	end
	coverState = heavy and "heavy" or (light and "light" or nil)
end

-- Cover/obscured readout in the shared top-centre HUD the move tools use
-- (ktmove_hud in the Global UI), shown to the player using the cone.
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }
local hudColor, hudText = nil, nil

-- Returns true when it had to CREATE the HUD. Global.UI.setXml only takes effect
-- a few frames later, so setAttribute/setValue calls made right after it are
-- lost -- which hid the very first readout on each table.
local function ensureHud()
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find("ktmove_hud", 1, true) then return false end
	local rows = ""
	for _, c in ipairs(HUD_COLORS) do
		local col = Color.fromString(c):lerp(Color.White, 0.25)
		rows = rows .. string.format(
			'<Text id="ktmove_txt_%s" active="false" color="#%s" fontSize="26" '
			.. 'fontStyle="Bold" alignment="Center" preferredHeight="32" '
			.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false"> </Text>', c, col:toHex(false))
	end
	pcall(function() Global.UI.setXml(cur
		.. '<Panel id="ktmove_hud" active="true" rectAlignment="UpperCenter" '
		.. 'width="600" height="120" offsetXY="0 -80" color="#00000000" raycastTarget="false">'
		.. '<VerticalLayout childAlignment="UpperCenter" childForceExpandWidth="true" '
		.. 'childForceExpandHeight="false" spacing="2" raycastTarget="false">'
		.. rows .. '</VerticalLayout></Panel>') end)
	return true
end

local function hudApply(color, text)
	pcall(function()
		Global.UI.setAttribute("ktmove_txt_" .. color, "active", "true")
		Global.UI.setValue("ktmove_txt_" .. color, text)
	end)
end

local function hudSet(color, text)
	if hudColor and (color ~= hudColor or not text) then
		local old = hudColor
		pcall(function()
			Global.UI.setAttribute("ktmove_txt_" .. old, "active", "false")
			Global.UI.setValue("ktmove_txt_" .. old, " ")
		end)
		hudColor, hudText = nil, nil
	end
	if not color or not text or text == hudText then return end
	local created = (not hudColor) and ensureHud()
	hudColor, hudText = color, text
	hudApply(color, text)
	if created then
		-- Re-apply once the new HUD XML has loaded (if it is still current).
		Wait.frames(function()
			if hudColor == color and hudText then hudApply(color, hudText) end
		end, 5)
	end
end

local function stateText()
	local text = coverState == "heavy" and "Heavy cover" or (coverState == "light" and "Light cover" or "No cover")
	if tooCloseState then text = "Target within 2\" - all cover is ignored" end
	if obscuredState then text = text .. "  +  Obscured" end
	return text
end

-- Key 4: the result plus what each terrain piece on the sight lines does.
local REPORT_COLORS = { heavy = COL_HEAVY, light = COL_LIGHT, obscures = COL_OBSCURED, none = { 0.8, 0.8, 0.8 } }

local COVER_WHY = { vantage = " (the Vantage the target is on)", rampart = " (rampart)" }

local function pieceText(entry)
	local parts = {}
	if entry.cover then parts[#parts + 1] = entry.cover .. " cover" .. (COVER_WHY[entry.why] or "") end
	if entry.obscures then parts[#parts + 1] = "obscures the target" end
	if #parts > 0 then return table.concat(parts, ", "), entry.cover or "obscures" end
	if entry.coverDenied then return "no cover, the target is within 2\"", "none" end
	if entry.lowRampart then
		return string.format("no cover (rampart under %g\" high: Insignificant)", INSIGNIFICANT_RAMPART), "none"
	end
	if entry.connected then return "no effect (part of the target's Vantage terrain)", "none" end
	if entry.hidden then return "no cover (below the target's Vantage, not visible to it)", "none" end
	if entry.solid then
		return entry.kind .. " terrain, no effect (not within 1\" of the target"
			.. (entry.kind == "heavy" and " and within 1\" of the shooter)" or ")"), "none"
	end
	return "no cover, the line goes through the open doorway", "none"
end

function explainTerrain(pc)
	if estado_cono ~= 2 or ObjMiniTarget == nil or objModel == nil then
		printToColor("Targeting: select a target first (key 1).", pc, { 1, 1, 1 })
		return
	end
	analyseTerrain(shrink(baseEllipse(ObjMiniTarget), 0.02), self.getPosition())
	printToColor("Targeting: " .. stateText(), pc, { 1, 1, 1 })
	local function name(obj)
		local n = tostring(obj.getName() or "")
		return n:find("%S") and n or "Unnamed terrain"
	end
	for _, key in ipairs(lastReport.order) do
		local entry = lastReport.pieces[key]
		local text, tone = pieceText(entry)
		printToColor("  " .. name(entry.obj) .. ": " .. text, pc, REPORT_COLORS[tone])
	end
	for key, obj in pairs(lastReport.exposed) do
		if not lastReport.pieces[key] then
			printToColor("  " .. name(obj) .. ": no cover (exposed terrain)", pc, REPORT_COLORS.none)
		end
	end
	if #lastReport.order == 0 and next(lastReport.exposed) == nil then
		printToColor("  No terrain on the sight lines.", pc, REPORT_COLORS.none)
	end
end

function onPickUp(cp)
	activeColor = cp
	pickedUp = true
	startLuaCoroutine(self, "movModel")
end

function movModel()
	while (pickedUp == true) do
		posicionLock()
		coroutine.yield(0)
	end
	return 1
end

function posicionLock(forceAnalysis)
	objModel = getObjectFromGUID(GUIDModel)
	posY = objModel.getPosition().y + 0.5
	local mouse = self.getPosition()
	newX, newZ = mouse.x, mouse.z

	if lockEnabled then
		newX, newZ = edgeToward(baseEllipse(objModel), mouse.x, mouse.z)
		self.setPosition({x=newX, y=posY, z=newZ})
	else
		self.setPosition({x=newX, y=mouse.y, z=newZ})
	end

	self.setVelocity({0,0,0})
	self.setAngularVelocity({0,0,0})
	self.setRotation({0,0,0})
	refrescaVectores(forceAnalysis)
end

function onDropped(cp)
	if pickedUp == true then
		pickedUp = false

		if lockEnabled then
			self.setPosition({x=newX, y=posY, z=newZ})
		else
			local mouseY = self.getPosition().y
			self.setPosition({x=newX, y=mouseY, z=newZ})
		end

		self.setVelocity({0,0,0})
		self.setAngularVelocity({0,0,0})
		self.setRotation({0,0,0})
		refrescaVectores()
	end
end

function refrescaVectores(forceAnalysis)
	if estado_cono ~= 2 then return end
	local lambda = 1
	local ancho_linea = 0.04
	local sp = self.getPosition()
	local target = shrink(baseEllipse(ObjMiniTarget), ancho_linea * 0.5)
	local pY = ObjMiniTarget.getPosition().y - sp.y + 0.05
	local x1, z1, x2, z2 = tangentPoints(target, sp.x, sp.z)

	-- Line points are local to the cone (unrotated, unit scale); each line runs
	-- from the cone tip (0, -0.45, 0) past its tangent point by `lambda`.
	local function extended(wx, wz)
		local sX, sZ = wx - sp.x, wz - sp.z
		local Cy = pY + 0.45
		local mag = math.sqrt(sX * sX + Cy * Cy + sZ * sZ)
		return { x = sX + lambda * sX / mag, y = pY + lambda * Cy / mag, z = sZ + lambda * sZ / mag }
	end

	dragFrames = pickedUp and dragFrames + 1 or 0
	if forceAnalysis or dragFrames % ANALYSE_EVERY == 0 then
		analyseTerrain(target, sp)
		hudSet(activeColor, stateText())
		refrescaTextoRango()
	end
	local lineColor = colorLinea
	if coverState == "heavy" then lineColor = COL_HEAVY elseif coverState == "light" then lineColor = COL_LIGHT end
	local vectorLines = {{
		points = { extended(x1, z1), { x = 0, y = -0.45, z = 0 }, extended(x2, z2) },
		color = lineColor,
		thickness = ancho_linea,
		rotation = {0, 0, 0},
	}}
	if obscuredState then
		local arc = {}
		for _, p in ipairs(facingPoints(target, sp.x, sp.z)) do
			arc[#arc + 1] = { x = p[1] - sp.x, y = pY + 0.05, z = p[2] - sp.z }
		end
		vectorLines[2] = { points = arc, color = COL_OBSCURED, thickness = 0.12, rotation = {0, 0, 0} }
	end
	self.setVectorLines(vectorLines)
end

function onNumberTyped( pc, n )
	if n == 1 then
		estado_cono = 1
		broadcastToColor("Select Target", pc, {r=1, g=1, b=1})
	elseif n == 2 then
		lockEnabled = not lockEnabled
		if lockEnabled then
			broadcastToColor("Targeting Tool locked to base", pc, {1,1,1})
		else
			broadcastToColor("Targeting Tool unlocked", pc, {1,1,1})
		end
	elseif n == 3 then
		hudSet(nil)
		self.destruct()
	elseif n == 4 then
		explainTerrain(pc)
	end
	return true
end

function onDestroy()
	hudSet(nil)
end

function onLoad(ls)
	self.setName(
	"Hover over and press these buttons:\n" ..
	"- 1 to select a target\n" ..
	"- 2 to unlock or lock to base\n" ..
	"- 3 to finish\n" ..
	"- 4 to explain terrain"
	)
	self.max_typed_number=9
	self.clearButtons()
	local rango = {['function_owner'] = self, ['click_function'] = 'gg', ['label'] = "0''", ['position'] = {0, 0.5, 0}, ['rotation'] =  {0,0,0}, ['width'] = 5, ['height'] = 5, ['font_size'] = 150, ['font_color'] = {1,1,1}}
	self.createButton(rango)
	self.setVectorLines(nil)
	self.setTags({"KTUI_ToolActive"})
	posicionLock()
end

function refrescaTextoRango()
	local target = baseEllipse(ObjMiniTarget)
	local lhip, cat3
	if lockEnabled then
		lhip = ovalGap(baseEllipse(objModel), target)
		cat3 = objModel.getPosition().y - objModel.getBounds().offset.y
			- ObjMiniTarget.getPosition().y - ObjMiniTarget.getBounds().offset.y
	else
		local sp = self.getPosition()
		lhip = pointGap(sp.x, sp.z, target)
		cat3 = ObjMiniTarget.getPosition().y - ObjMiniTarget.getBounds().offset.y
			- sp.y - self.getBounds().offset.y
	end
	local hip = math.ceil(math.sqrt((lhip * lhip) + (cat3 * cat3)))
	self.editButton({index=0, label=hip.."''"})
end

function onObjectPickUp(selfpc, targetObj)
	if estado_cono == 1 then
		ObjMiniTarget = targetObj
		activeColor = selfpc
		estado_cono = 2
		markerCache = nil
		posicionLock(true)
	end
end
]=]

function ktLocalScript(code, callback)
    Wait.frames(function() callback({text = code}) end, 1)
end
-- END KT_TARGETING_V1 --

-- KT model-side extension (appended AFTER the healed KTUI extender script).
-- This is OUR code that rides on top of the real extender model script, composed
-- into the single KTUI_MODELSCRIPT our cards stamp onto a model.
--
-- Append-safety relies on the composer healing getWoundPanelWidth first.
-- Slot for future model-side hooks (move/sprint/callout). When adding code, chain
-- onLoad: `local prev = onLoad; function onLoad(...) if prev then pcall(prev, ...) end ... end`.

-- START KT_EXTENSION_V1 --
local extenderGetUIPosition = getUIPosition

function getUIPosition()
	local position = extenderGetUIPosition()
	if not state.kt_node_ui or not position then return position end
	local horizontal, vertical, depth = position:match("^(%S+)%s+(%S+)%s+(%S+)$")
	horizontal, vertical = tonumber(horizontal), tonumber(vertical)
	local scale = self.getScale()
	local angle = math.rad(state.uiAngle or 0)
	local worldHorizontal = horizontal * scale.x
	local worldVertical = vertical * scale.z
	return string.format("%.6f %.6f %s",
		(worldHorizontal * math.cos(angle) - worldVertical * math.sin(angle)) / scale.x,
		(worldHorizontal * math.sin(angle) + worldVertical * math.cos(angle)) / scale.z,
		depth)
end
-- END KT_EXTENSION_V1 --

-- START KT_NODE_OVAL_V1 --
local nodeGetCircleVectorPoints = getCircleVectorPoints

function getCircleVectorPoints(...)
    local points = nodeGetCircleVectorPoints(...)
    if not state.kt_node_ui or not state.base or state.base.x == state.base.z then return points end
    local scale = self.getScale()
    local angle = math.rad(tonumber(state.kt_front) or 0)
    local cosine, sine = math.cos(angle), math.sin(angle)
    for _, point in ipairs(points) do
        local horizontal, depth = point.x * scale.x, point.z * scale.z
        point.x = (horizontal * cosine + depth * sine) / scale.x
        point.z = (-horizontal * sine + depth * cosine) / scale.z
    end
    return points
end
-- END KT_NODE_OVAL_V1 --
]==]

MOVE_TOOL_CODE = [=[--[[ ============================================================================
  MOVE TOOL  (Proof of Concept, v1)
  A general Kill Team "Normal Move" helper for any operative.

  What a move is
  --------------
  Unlike the Exodite sprint (locked facing + a single pivot), a normal move is a
  FREE PATH: you travel up to your Move stat in as many straight legs as you
  like, changing direction at each leg. Each leg's distance rounds UP to the
  whole inch when spent (so a 1.5" leg costs 2"). Movement is measured in full
  3D, so climbing or dropping onto terrain automatically costs distance.

  Controls
  --------
  While a move is active, for the driving player:
    1 = -1" to the max move   (injured, difficult terrain, etc.)
    2 = +1" to the max move   (charge, terrain bonus, etc.)
    3 = toggle AUTO / FREE    (see "Auto and Free" below)
    9 = finish (commits the current leg, applies the move)
    0 = cancel the whole move
  Mouse (via an invisible click catcher over the reach area, shown ONLY to the
  driving player -- the opponent clicks straight through it):
    LEFT-click  = commit the current leg and start the next one
    RIGHT-click = undo the last leg (or cancel from the first leg)
  The number ROW reaches the model only while it is HOVERED. Over the catch area
  (object UI) no object counts as hovered, so a small invisible button on the
  model follows the driver's cursor (see CURSOR_CATCHER_IN): hovering it counts
  as hovering the model, so 1/2/3/9/0 work wherever you aim. The numpad
  (scripting keys) and the bindable "KT: Move ..." game keys work from anywhere.
  You aim with your pointer the whole time; the ghost follows the cursor,
  clamped to the remaining budget. Hovering the ghost over a building places it
  on top (the pointer already returns the surface under the cursor).

  Terrain on the path
  -------------------
  The corridor's three lines (both base edges + centre) turn ORANGE where they
  run into terrain at foot level (cast level at both the start and end height).
  What the lines cross is grouped into obstacles in path order; EACH obstacle is
  its own climb and drop, charged automatically (AUTO_PENALTY): climb =
  ceil(vertical), min 2"; drop = first 2" free, the rest rounded down. The
  readout shows them separately, e.g. 6.0" / 6" (+2" climb +2" drop). Moving
  over razor wire (name or first description line "razor wire") costs +1" more
  per piece (+1" razor wire). A Dash
  can't climb: those lines turn RED and the step is refused (dropping is fine).
  Close Quarters (Gallowdark, Tomb World): walls ("Wall..." descriptions, Wall
  terrain such as closed doors/breachable walls, closed hatchways) can't be
  crossed (RED, refused). An open door / breached wall / open hatchway can be
  moved through when the base's CENTRE crosses its halfway line within the open
  span (the outline the targeting lines use): Accessible, +1" (+1" access).
  Rays also run 0.5" up, so walls floating slightly above the board still block.
  Climbs/drops are drawn horizontal + vertical, never diagonal through terrain: a
  drop walks level, then goes straight down above the destination (that column
  must be clear: no dropping through a roof -- RED, refused); a climb walks level
  to the piece it climbs, straight up, then level.
  Enemy control range: a Move/Dash can't pass or end within 1" of an ENEMY
  operative (a KTUI mini whose script_state.owner differs from this model's
  owner -- works in mirror matchups; unowned minis are ignored). Their 1" rings
  are drawn red. Charge (Move + 2") may go in -- rings orange -- and the readout
  warns when it doesn't end in control range of an enemy. A Move that STARTS in
  control range is a Fall Back: it may move through control range (rings
  orange), the readout and the finish message say "Fall Back", and it warns
  when it would end in control range. (A Dash starting there stays blocked.)
  A step the budget can't cover (distance + penalty) is refused. Use 1/2 to
  hand-apply any other rule-based cost (and to correct the automatic one).

  Auto and Free
  -------------
  Every move starts in AUTO: everything in "Terrain on the path" above is
  applied, and an INJURED operative (fewer than half its starting wounds, read
  from KTUI) gets -2" on a Move/Charge, but not below a 4" Move (a Dash stays
  3"); the readout shows (injured -2"). Key 3 switches to FREE for situations the automation gets wrong
  (odd terrain, house rules): no terrain costs, walls, roofs, Dash climb limit,
  enemy control range or Injured -- just the distance, with 1/2 for any cost by hand.
  The readout shows [FREE]; 3 again returns to AUTO. Legs already committed
  keep the cost they were committed with.

  Preview
  -------
  A grey circle shows the remaining reach from the current point. Committed legs
  are drawn dim; the active leg is green; a cyan ghost of the base (with a front
  marker) shows where the model lands. The model itself stays put until the move
  FINISHES (like the sprint tool): a dim ghost marks the last committed point,
  undo just moves that back, and cancel leaves the model where it started. The
  circle + committed legs + that ghost are drawn on the catcher helper and only
  re-sent when a step changes them; only the active leg + ghost follow the cursor.

  Injection-safe loading
  -----------------------
  Can be APPENDED to a model that already has its own script:
    * onLoad / onPickUp / onDestroy / onScriptingButtonDown / onNumberTyped are CHAINED.
    * It never WRITES self.script_state (only reads it to size the base ghost).
    * The click catcher lives on its OWN tiny, hidden, non-interactable helper
      object (per-player XML UI), so it never touches the model's self.UI (owned
      by KTUI) or its buttons. The legacy "button" mode only removes its own
      button, so it never calls clearButtons().
    * Globals it adds are uniquely named (setupMoveTool, moveOnPickUp,
      moveCatcherClick, moveScriptingButton + chained handlers).

  Assumes 1 TTS unit = 1 inch. Change UNITS_PER_INCH if your table scale differs.
============================================================================ ]]

-- The whole tool runs in its own function: Lua allows only 200 locals per
-- function, and this block is appended to the (local-heavy) model script.
-- Its entry points are plain globals, so they still reach TTS and other blocks.
-- (The leading ";" keeps it from being read as a call on the previous block's last expression.)
;(function()

-- ------------------------------------------------------------------ tuning ---
local MOVE_DEFAULT   = 6        -- fallback Move stat when none can be read (inches)
local DASH_INCHES    = 3        -- Dash action always starts from this budget (inches)
local CHARGE_BONUS   = 2        -- Charge = Move stat + this (inches)
local UNITS_PER_INCH = 1        -- world units per inch (KT-UI table = 1)

-- Click-catcher: covers the CURRENT leg's REMAINING reach + a margin (centred on
-- curPos). As budget is spent (or the 1/2 keys change it) it re-centres and
-- shrinks (resizeCatcher) to what's left.
--   "player_ui" -- a transparent XML UI square on a tiny hidden helper object,
--                  with visibility = the driving player. It is INACTIVE for
--                  everyone else, so opponents click straight through it.
--   "button"    -- legacy: a transparent button on the model. Hovering it counts
--                  as hovering the model (number row works), but buttons are
--                  shared, so it blocks that area of the table for EVERY player.
local CATCHER_MODE         = "player_ui"
local CATCHER_MARGIN_IN    = 0.25        -- inches of catch area past the grey reach circle
local CATCHER_MIN_REACH_IN = 1.5         -- smallest catch radius (to click "finish" when spent)
-- "player_ui" mode shape: "round" = a stack of horizontal strips following the
-- reach circle; "square" = one square covering it (known-good fallback).
local CATCHER_SHAPE        = "round"
local CATCHER_STRIPS       = 12
local CATCHER_LIFT_IN      = 0.6         -- catcher height above the current point
-- "button" mode: button-units per inch. TUNING KNOB: raise = bigger, lower = smaller.
-- (14000/9 rendered ~2-3x too wide -- 40" for an 8" move; ~450 targets it.)
local CATCHER_UNITS_PER_IN = 450
-- "player_ui" mode: the helper is a locked, non-interactable BlockSquare this
-- small (invisible under the base); its UI is scaled back up by 1/scale.
local CATCHER_HELPER_SCALE = 0.4
-- In-game the object UI was CLIPPED to a fixed square (~5.5" on a 0.05-scale
-- helper), whatever the element size; the clip appears to grow with the helper's
-- scale (~110" per unit of scale), so 0.4 leaves ~44" of room. A BlockSquare is
-- big: at 0.4 it is ~5" across (seen in-game as black boxes poking through the
-- table and blocking models when sunk only 1"). So the helper is sunk this far
-- BELOW the current point (it is locked, so it stays put) to sit entirely under
-- the table; the UI is lifted back above the table.
local CATCHER_HELPER_SINK_IN = 6.0
-- "player_ui" mode: the catch area is ONE square Panel (the KTUI model script's
-- proven pattern: a top-level Panel with width/height + scale = 1/object scale).
-- UI units per inch of Panel size. TUNING KNOB: raise = bigger area.
local CATCHER_UI_UNITS_PER_IN = 100
local CATCHER_HELPER_TAG   = "KTMoveCatcher"
-- "player_ui" mode: number-row keys only reach the HOVERED object, and the UI
-- area is no object. So a small invisible button on the MODEL follows the
-- driver's cursor: hovering a model's button counts as hovering the model, so
-- 1/2/3/9/0 work wherever you aim. It only blocks the opponent on that small
-- spot. It is re-placed only when the cursor drifts CURSOR_RECENTER_IN from its
-- centre, at most once per CURSOR_MIN_INTERVAL s (buttons sync to every client).
local CURSOR_CATCHER_IN   = 2.0
local CURSOR_RECENTER_IN  = 0.6
local CURSOR_MIN_INTERVAL = 0.1
local CATCHER_TOOLTIP      = "Left click: step (click again = finish)\nRight click: undo\n1: -1\"   2: +1\"\n3: auto / free move\n9: finish   0: cancel"

-- Debug overrides, read from Global vars at move start (the dev test node toggles
-- them), so catcher variants can be compared in-game without rebuilding:
--   KT_MOVE_CATCHER_MODE         "button" | "player_ui"  (overrides CATCHER_MODE)
--   KT_MOVE_CATCHER_DEBUG        true -> catcher lightly visible + helper tinted red
--   KT_MOVE_HELPER_INTERACTABLE  true -> helper object stays interactable
local function catcherModeNow()
	local m = Global.getVar("KT_MOVE_CATCHER_MODE")
	if m == "button" or m == "player_ui" then return m end
	return CATCHER_MODE
end
local function catcherDebug() return Global.getVar("KT_MOVE_CATCHER_DEBUG") == true end

-- Network smoothing. Global vector lines are re-sent to EVERY client on each
-- change and rebuilt there, so a stream of tiny updates flickers for the other
-- players. Redraw only when the pointer moved at least VECTOR_GRID_IN, and at
-- most once every DRAW_EVERY_N_TICKS ticks (30 Hz / 2 = ~15 updates/s).
local VECTOR_GRID_IN     = 0.05
local DRAW_EVERY_N_TICKS = 2

-- Default base footprint (mm); used only when a model exposes no base metadata.
local DEF_BASE_MM_LONG = 32
local DEF_BASE_MM_WIDE = 32
local BASE_MM_LONG   = DEF_BASE_MM_LONG
local BASE_MM_WIDE   = DEF_BASE_MM_WIDE
local MM_TO_INCH     = 0.0393701

-- KTUI minis face the OPPOSITE way to their transform "forward"; offset the
-- ghost facing by this when a KTUI base is detected (see refreshBaseDims).
local KTUI_FACING_OFFSET = 180

-- Drawing
local PREVIEW_HZ     = 30
local LINE_HEIGHT    = 0.20
local LINE_THICKNESS = 0.12
local COL_LEG        = { 0.20, 0.85, 0.30 }  -- active leg (green)
local COL_LEG_DONE   = { 0.12, 0.45, 0.18 }  -- committed legs (dim green)
local COL_RANGE      = { 0.55, 0.55, 0.55 }  -- grey remaining-reach circle
local COL_GHOST      = { 0.30, 0.90, 1.00 }  -- cyan destination footprint
local COL_TOUCH      = { 1.00, 0.55, 0.00 }  -- a path line that runs into terrain (orange)
local COL_BLOCKED    = { 0.95, 0.10, 0.10 }  -- ... that would climb on a Dash (red: not allowed)

-- Terrain along the path. Each corridor line (both base edges + centre) is ray-
-- cast at foot level (PATH_LIFT_IN above its ends); a line that runs into
-- terrain is drawn COL_TOUCH. The tops of what it runs into give the climb:
--   climb = highest top - start height: costs ceil(climb), minimum CLIMB_MIN_COST
--   drop  = highest point - end height: the first DROP_FREE_IN is free, the rest
--           rounded DOWN
-- Rises under CLIMB_IGNORE_IN are bumps (mats, decals), not climbs. Rays run at
-- foot level, so walking UNDER an overhang is not a climb. AUTO_PENALTY = false
-- keeps the colouring but leaves the cost to the 1/2 keys.
local AUTO_PENALTY    = true
local PATH_LIFTS_IN   = { 0.1, 0.5 }   -- foot-level ray heights (0.5: some Tomb World walls float above the board)
local CLIMB_IGNORE_IN = 0.25
local CLIMB_MIN_COST  = 2
local DROP_FREE_IN    = 2
local TOP_PROBE_IN    = 12      -- look for a hit terrain's top from this far above
-- Close Quarters (Gallowdark, Tomb World): walls block movement outright. An
-- open access point (open door, breached wall, open hatchway -- the outline its
-- script draws, as used by the targeting lines) can be moved through when part
-- of the base crosses its halfway line within the open span; it is Accessible:
-- +ACCESS_COST. Crossing the halfway line outside the span is through the wall.
local ACCESS_COST     = 1
local RAZOR_WIRE_COST = 1       -- extra inches for each razor wire obstacle moved over
local OPENING_NAMES   = { "open door", "breached wall", "open hatchway" }
local WALL_NAMES      = { "closed door", "breachable wall", "closed hatchway", "hatchway closed" }
local PATH_IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
                            Dice = true, Tile = true }
local PATH_IGNORE_TAGS  = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective", "KTMoveCatcher" }
local PATH_BOARD_MIN_SIDE = 12  -- Board-type objects this wide are mats/boards, not terrain

local READOUT_FONT   = 70       -- font size of the live readout text

-- Ignore a 2nd left-click within this many seconds of the previous accepted one:
-- a jittery mouse can fire a stray double-click that commits an extra step (+1").
-- Real clicks -- stepping, and the same-spot finish click -- are always well over
-- this apart, so only accidental double-clicks are swallowed.
local CLICK_DEBOUNCE_SEC = 0.2

-- A leg shorter than this (inches) counts as "no move" -> finish, not a step, and
-- the readout shows 0 additional. This is the "cancel" window: bring the ghost back
-- within this of the model to zero the next leg. Kept small (0.05") so the 0.05-0.1"
-- band is still available as a 0.1" step; also absorbs the same-spot finish residual
-- (sub-pixel / parallax off the catcher plane, ~0.000x").
local FINISH_EPS_IN = 0.05

-- --------------------------------------------------------------- constants ---
local PHASE_IDLE = "idle"
local PHASE_MOVE = "move"

-- ------------------------------------------------------------------- state ---
local phase        = PHASE_IDLE
local controlColor = nil

local baseMove     = MOVE_DEFAULT   -- the model's Move stat (inches)
local injuredCut   = 0              -- inches the Injured rule takes off (AUTO only; see injuredMoveCut)
local modifier     = 0              -- +/- inches from the 1/2 keys
local adjustQueue  = 0              -- queued 1/2 presses, applied in the tick loop
local usedInches   = 0              -- budget already spent (rounded up per leg)
local baseHeading  = 0              -- ghost facing (degrees; movement doesn't turn)
local facingOffset = 0
local startPos     = nil            -- Vector, where the move began
local curPos       = nil            -- Vector, current committed point (3D)
local committedLegs = {}            -- { {a=,b=}, ... }
local history      = {}
local autoMode     = true           -- AUTO: terrain/enemy rules applied; FREE (key 3): distance only
local lastLeftClickAt = -1          -- os.clock() of the last accepted left-click (debounce)

-- live preview cache
local prevRaw      = 0              -- inches of the active leg
local prevEndPos   = nil            -- Vector end of the active leg
local prevTerrain  = nil            -- legTerrain() of the active leg
local dashMode     = false          -- this is a Dash (no climbing allowed)
local chargeMode   = false          -- this is a Charge (Move + 2", may enter enemy control range)
local fallbackMode = false          -- a Move that STARTS in enemy control range: a Fall Back

local loopHandle    = nil
local catcherActive = false
local catcherHelper = nil       -- "player_ui" mode: the spawned helper object
local catcherSpawning = false   -- helper spawn in flight (spawnObject is async)
local activeCatcherMode = nil   -- catcher mode fixed for the current move
local lastMoveKey   = nil       -- guard: only edit the catcher when the reach/centre changes
local resizeCatcher  -- fwd decl; defined with the catcher, called from tick()
local followCursor   -- fwd decl; cursor-following number-key button, called from tick()

-- readout
local readoutText = nil
local lastSig     = nil             -- last draw signature (skip identical frames)
local ticksSinceDraw = 0            -- draw throttle (see DRAW_EVERY_N_TICKS)
local hudText     = nil             -- last HUD text sent (skip identical updates)
local lastAreaKey = nil             -- last area drawn on the helper (see areaLines)
local lastAreaOnHelper = false      -- whether the area is drawn on the helper

-- --------------------------------------------------------------- utilities ---
local function toUnits(inches) return inches * UNITS_PER_INCH end
local function toInches(units) return units / UNITS_PER_INCH end

-- Ceil inches to the 1-decimal precision the HUD shows. Both the readout and the
-- whole-inch charge are CEILINGS -- just at different accuracy (1 vs 0 decimals) --
-- so they always agree and never grant free movement (round-to-nearest would
-- shave up to ~0.05"). The tiny epsilon only absorbs float noise on a clean whole.
local function ceilToShown(inches) return math.ceil((inches - 1e-6) * 10) / 10 end

local function headingOf(x, z) return math.deg(math.atan2(x, z)) end
local function dirFromHeading(h)
	local r = math.rad(h)
	return { x = math.sin(r), z = math.cos(r) }
end

local function msg(pc, text, col)
	if pc and Player[pc] then Player[pc].broadcast(text, col or { 1, 1, 1 }) end
end

-- Active-move registry: one Global var per player color holding the GUID of the
-- model that player is currently moving (or "" for none), so the global
-- +1"/-1"/finish/cancel game-keys can reach that model even when the cursor is
-- aimed away from it (past the click-catcher).
--
-- IMPORTANT: use PRIMITIVE string vars, never a shared table. A table stored via
-- Global.setVar is OWNED by the script that created it; another model's script
-- (or the same model after a reload()) crashes with "Attempt to perform
-- operations with resources owned by different scripts" when it re-stores it.
-- Strings are copied across scripts, so they are safe to share.
local function setActiveMove(pc, on)
	if not pc then return end
	local key = "KT_MOVE_ACTIVE_" .. pc
	if on then
		Global.setVar(key, self.getGUID())
	elseif Global.getVar(key) == self.getGUID() then
		Global.setVar(key, "")
	end
end

-- ---------------------------------------------------------------- base dims --
local function parseBaseString(s)
	local a, b = tostring(s):match("(%d+%.?%d*)%s*[xX]%s*(%d+%.?%d*)")
	if a and b then return tonumber(a), tonumber(b) end
	local n = tonumber(s)
	if n then return n, n end
	return nil, nil
end

local function refreshBaseDims()
	BASE_MM_LONG, BASE_MM_WIDE = DEF_BASE_MM_LONG, DEF_BASE_MM_WIDE
	facingOffset = 0

	local ss = self.script_state
	if ss and ss ~= "" then
		local ok, data = pcall(function() return JSON.decode(ss) end)
		if ok and type(data) == "table" and type(data.base) == "table" then
			local bx = tonumber(data.base.x)
			local bz = tonumber(data.base.z)
			if bx and bx > 0 and bz and bz > 0 then
				BASE_MM_WIDE, BASE_MM_LONG = bx, bz
				facingOffset = KTUI_FACING_OFFSET
				return
			end
		end
	end

	local gmOk, gm = pcall(function() return self.getGMNotes() end)
	if gmOk and gm and gm ~= "" then
		local ok, data = pcall(function() return JSON.decode(gm) end)
		if ok and type(data) == "table" and data.Base ~= nil then
			local L, W = parseBaseString(data.Base)
			if L and W and L > 0 and W > 0 then
				BASE_MM_LONG, BASE_MM_WIDE = L, W
				return
			end
		end
	end

	local bOk, b = pcall(function() return self.getBoundsNormalized() end)
	if bOk and b and b.size and b.size.x > 0 and b.size.z > 0 then
		local wmm = b.size.x / MM_TO_INCH
		local lmm = b.size.z / MM_TO_INCH
		-- Reject a polluted read: getBoundsNormalized can balloon to the whole
		-- reach area if a leftover click-catcher BUTTON is counted in the bounds
		-- (seen on blank models). A real base -- even a winged/oval model -- is
		-- well under 120mm, so anything bigger keeps the sane default instead of
		-- an area-sized ghost.
		if wmm <= 120 and lmm <= 120 then
			BASE_MM_WIDE, BASE_MM_LONG = wmm, lmm
		end
	end
end

local function halfLong() return (BASE_MM_LONG * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function halfWide() return (BASE_MM_WIDE * 0.5) * MM_TO_INCH * UNITS_PER_INCH end

-- Read the operative's Move stat: KTUI live state first (script_state.stats.Move),
-- then datacard GMNotes (stats.Move), else the default. This is why teams don't
-- need to set a move per operative - it comes from the datacard stat.
local function readMoveStat()
	-- 1) KTUI live state.
	local ss = self.script_state
	if ss and ss ~= "" then
		local ok, data = pcall(function() return JSON.decode(ss) end)
		if ok and type(data) == "table" and type(data.stats) == "table" then
			local v = data.stats.Move or data.stats.MOVE or data.stats.M
			local n = v and tonumber(tostring(v):match("%d+%.?%d*"))
			if n and n > 0 then return n end
		end
	end
	-- 2) datacard GMNotes.
	local gmOk, gm = pcall(function() return self.getGMNotes() end)
	if gmOk and gm and gm ~= "" then
		local ok, data = pcall(function() return JSON.decode(gm) end)
		if ok and type(data) == "table" and type(data.stats) == "table" then
			for _, key in ipairs({ "Move", "MOVE", "M", "Movement" }) do
				local v = data.stats[key]
				if v ~= nil then
					local n = tonumber(tostring(v):match("%d+%.?%d*"))
					if n and n > 0 then return n end
				end
			end
		end
	end
	return MOVE_DEFAULT
end

-- Injured (fewer than half its starting wounds, as KTUI shows it): -2" Move,
-- but not below 4". Read from KTUI's live `state` (same script), else the saved
-- script_state. Returns the inches to take off a Move/Charge budget.
local INJURED_MOVE_CUT = 2
local INJURED_MOVE_MIN = 4
local function injuredMoveCut(moveStat)
	local s = state
	if type(s) ~= "table" then
		local ss = self.script_state
		if not ss or ss == "" then return 0 end
		local ok, data = pcall(function() return JSON.decode(ss) end)
		s = ok and data or nil
	end
	if type(s) ~= "table" or type(s.stats) ~= "table" then return 0 end
	local maxW = tonumber(s.stats.Wounds or s.stats.W)
	local w = tonumber(s.wounds)
	if not (maxW and w and maxW > 0 and w < maxW / 2) then return 0 end
	return math.min(INJURED_MOVE_CUT, math.max(0, moveStat - INJURED_MOVE_MIN))
end

-- --------------------------------------------------------------- geometry ----
local function maxInches() return math.max(0, baseMove + modifier - (autoMode and injuredCut or 0)) end
local function remainingInches() return math.max(0, maxInches() - usedInches) end

-- True surface height at world (x, z): a downward physics ray that ignores the
-- moving model itself, so it sees the real table/terrain/building surface even
-- when the cursor is over the (non-collider) click-catcher. When an `aimY` is
-- given (the cursor's reported height, lifted ~0.6 by the catcher) the ray picks
-- the surface NEAREST that level, so a landing point UNDER an overhang stays on
-- the lower floor instead of snapping to the overhang's top; only when aimY is
-- omitted does it keep the legacy "highest surface" pick. Only called when the
-- cursor moves (tick's signature gate), so the cast rate stays low.
local function surfaceY(x, z, fallbackY, aimY)
	local base = (curPos and curPos.y) or self.getPosition().y
	local hits = Physics.cast({
		origin       = { x = x, y = base + 25, z = z },
		direction    = { 0, -1, 0 },
		type         = 1,   -- ray
		max_distance = 60,
	})
	local best = nil
	for _, h in ipairs(hits or {}) do
		if h.hit_object ~= self and h.hit_object ~= catcherHelper and h.point then
			if aimY == nil then
				if best == nil or h.point.y > best then best = h.point.y end
			elseif best == nil or math.abs(h.point.y - aimY) < math.abs(best - aimY) then
				best = h.point.y
			end
		end
	end
	return best or fallbackY
end

-- Active leg preview: HORIZONTAL (2D) distance from curPos toward the pointer,
-- clamped to the remaining budget. Kill Team measures the move in 2D; a vertical
-- climb/drop is a separate penalty the player applies with the 1/2 keys. The
-- ghost sits on the ACTUAL surface under its landing point (via surfaceY), so it
-- tracks terrain/buildings instead of floating on the click-catcher's plane.
local function legPreview(pointer)
	-- No budget left: freeze the ghost exactly at the current point so it doesn't
	-- bob up/down with the cursor's surface height (there is nowhere left to go).
	if remainingInches() <= 1e-6 then
		return 0, { x = curPos.x, y = curPos.y, z = curPos.z }
	end
	local dx = pointer.x - curPos.x
	local dz = pointer.z - curPos.z
	local horiz = math.sqrt(dx * dx + dz * dz)
	if horiz < 1e-6 then
		return 0, { x = curPos.x, y = surfaceY(curPos.x, curPos.z, curPos.y, curPos.y), z = curPos.z }
	end
	local d = math.min(horiz, toUnits(remainingInches()))
	local s = d / horiz
	local ex = curPos.x + dx * s
	local ez = curPos.z + dz * s
	local endPos = { x = ex, y = surfaceY(ex, ez, curPos.y, pointer.y), z = ez }
	return toInches(d), endPos
end

-- ------------------------------------------------------ terrain on the path --
-- Whether a ray hit is terrain the base runs into (not an operative, token,
-- objective, mat/board, table, our own model or catcher helper).
local function isPathTerrain(obj)
	if obj == nil or obj == self or obj == catcherHelper then return false end
	if PATH_IGNORE_TYPES[obj.type] then return false end
	if obj.type == "Board" then
		local ok, b = pcall(obj.getBoundsNormalized)
		if ok and b and math.min(b.size.x, b.size.z) >= PATH_BOARD_MIN_SIDE then return false end
	end
	for _, tag in ipairs(PATH_IGNORE_TAGS) do
		if obj.hasTag(tag) then return false end
	end
	for _, tag in ipairs(obj.getTags() or {}) do
		if tostring(tag):find("KTUIToken", 1, true) == 1 then return false end
	end
	return true
end

-- Whether two hit objects are the same piece (by reference or GUID: separate
-- Physics.cast calls may hand back different references to one object).
local function samePiece(a, b)
	if a == b then return true end
	local ok1, g1 = pcall(function() return a.getGUID() end)
	local ok2, g2 = pcall(function() return b.getGUID() end)
	return ok1 and ok2 and g1 ~= nil and g1 == g2
end

-- Top of `obj` at (x, z): the first hit on it of a ray straight down from well
-- above `fromY`. nil if the ray doesn't find it.
local function topOf(obj, x, z, fromY)
	local hits = Physics.cast({ origin = { x = x, y = fromY + toUnits(TOP_PROBE_IN), z = z },
		direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(TOP_PROBE_IN) * 2 })
	local best = nil
	for _, h in ipairs(hits or {}) do
		if h.point and samePiece(h.hit_object, obj) and (best == nil or h.point.y > best) then best = h.point.y end
	end
	return best
end

-- How far past a path ray's entry point the top is probed. The entry point is
-- ON the piece's side face, where a straight-down ray grazes the edge and hits
-- or misses at random (seen in-game: the climb came and went while the path
-- stayed orange); a little further in, the probe lands on the piece's top.
local TOP_PROBE_STEPS_IN = { 0.02, 0.06, 0.15, 0.3, 0.6 }

-- ------------------------------------------------- walls and access points ---
local function nameStarts(obj, list)
	local name = tostring(obj.getName() or ""):lower()
	local first = name:find("%S") or 1
	for _, prefix in ipairs(list) do
		if name:sub(first, first + #prefix - 1) == prefix then return true end
	end
	return false
end

-- First non-blank description line, lower-cased (plain finds only: Lua patterns
-- over long table text can throw "pattern too complex" in TTS).
local function firstLine(obj)
	local text = tostring(obj.getDescription() or ""):lower()
	local start = text:find("%S") or 1
	local stop = text:find("\n", start, true)
	return text:sub(start, stop and stop - 1 or #text)
end

-- Frame helpers (same convention as the targeting cone).
local function toLocalFrame(f, wx, wz)
	local dx, dz = wx - f.x, wz - f.z
	local c, s = math.cos(f.h), math.sin(f.h)
	return dx * c - dz * s, dx * s + dz * c
end

-- An open access point's geometry (same as the targeting cone's): the span
-- along its long side covered by the outline its script draws. nil = not an
-- open access point (or no outline: then it's a plain wall).
local function openingGeometry(obj)
	if not nameStarts(obj, OPENING_NAMES) then return nil end
	local script = obj.script_code or ""
	if not obj.getVectorLines or not obj.positionToWorld or
		not script:find('__bundle_register("base-board/hatchway"', 1, true) or
		not script:find("function refreshVectors()", 1, true) then return nil end
	local lines = obj.getVectorLines() or {}
	if not lines[1] and obj.call then
		obj.call("refreshVectors")
		lines = obj.getVectorLines() or {}
	end
	local points = lines[1] and lines[1].points
	if not points or #points < 4 then return nil end
	local size = obj.getBoundsNormalized().size
	local c = obj.getBounds().center
	local g = { frame = { x = c.x, z = c.z, h = math.rad(obj.getRotation().y) }, alongX = size.x >= size.z }
	g.halfLen = (g.alongX and size.x or size.z) * 0.5
	local lo, hi = math.huge, -math.huge
	for _, point in ipairs(points) do
		local world = obj.positionToWorld(point)
		local u, v = toLocalFrame(g.frame, world.x, world.z)
		local along = g.alongX and u or v
		lo, hi = math.min(lo, along), math.max(hi, along)
	end
	if hi <= lo then return nil end
	g.lo, g.hi = lo, hi
	return g
end

-- Open access points on the table, found once per move (beginMove):
-- { [guid] = geometry }; openingKeys[guid] marks ray hits to leave to them.
local openings, openingKeys = {}, {}
local function guidKey(obj)
	local ok, g = pcall(function() return obj.getGUID() end)
	return (ok and g) or tostring(obj)
end

local function scanOpenings()
	openings, openingKeys = {}, {}
	for _, obj in ipairs(getAllObjects() or {}) do
		if nameStarts(obj, OPENING_NAMES) then
			local g = openingGeometry(obj)
			if g then
				openings[guidKey(obj)] = g
				openingKeys[guidKey(obj)] = true
			end
		end
	end
end

-- Insignificant terrain (fire steps, teleport pads, ...) is climbed onto and
-- over for free. Its name or first description line says so, or its
-- description does without "all other parts" (that is a whole feature, e.g. a
-- Stronghold whose description lists its Insignificant fire steps).
local function isInsignificant(obj)
	if obj == nil then return false end
	if tostring(obj.getName() or ""):lower():find("insignificant", 1, true) then return true end
	if firstLine(obj):find("insignificant", 1, true) then return true end
	local desc = tostring(obj.getDescription() or ""):lower()
	return desc:find("insignificant", 1, true) ~= nil and not desc:find("all other parts", 1, true)
end

-- Razor wire: moving over it costs +RAZOR_WIRE_COST on top of the climb. Its
-- name or first description line says "razor wire" / "razorwire".
local function isRazorWire(obj)
	if obj == nil then return false end
	for _, text in ipairs({ tostring(obj.getName() or ""):lower(), firstLine(obj) }) do
		if text:find("razor wire", 1, true) or text:find("razorwire", 1, true) then return true end
	end
	return false
end

-- Wall terrain (blocks movement): "Wall..." descriptions (wall, wall column, wall
-- end, pillar), anything described as Wall terrain (closed doors, breachable
-- walls), closed hatchways, and an "open" piece with no outline to go through.
local function isWall(obj)
	if openingKeys[guidKey(obj)] then return false end
	local line = firstLine(obj)
	if line:sub(1, 4) == "wall" then return true end
	if tostring(obj.getDescription() or ""):lower():find("wall terrain", 1, true) then return true end
	return nameStarts(obj, WALL_NAMES) or nameStarts(obj, OPENING_NAMES)
end

-- The leg a -> b (centre line) against every open access point: the base's
-- CENTRE crossing its halfway line within the open span is a way through
-- (+ACCESS_COST each); crossing it elsewhere along the piece is through its
-- wall. Returns accessCount, blocked.
local function crossOpenings(a, b, hw)
	local count, blocked = 0, false
	for _, g in pairs(openings) do
		local ua, va = toLocalFrame(g.frame, a.x, a.z)
		local ub, vb = toLocalFrame(g.frame, b.x, b.z)
		local alA, acA = g.alongX and ua or va, g.alongX and va or ua
		local alB, acB = g.alongX and ub or vb, g.alongX and vb or ub
		if (acA > 0) ~= (acB > 0) and math.abs(acA - acB) > 1e-9 then
			local t = acA / (acA - acB)
			local along = alA + (alB - alA) * t
			if math.abs(along) <= g.halfLen + hw then
				if along >= g.lo and along <= g.hi then
					count = count + 1
				else
					blocked = true
				end
			end
		end
	end
	return count, blocked
end

-- One corridor line a -> b at foot level. A base walks LEVEL and then climbs or
-- drops, so the line is cast horizontally at the start height (a rampart on a
-- Vantage edge) and at the end height (terrain at the destination) -- a straight
-- a->b line dives under a rampart when dropping off a platform. Each is cast
-- BOTH ways (a ray reports where it ENTERS a collider; starting inside one
-- reports nothing). Returns the pieces it runs into:
-- { [key] = { tIn, tOut, top } } with t the fraction along the leg (a forward
-- hit is where the line enters a piece, a backward hit where it leaves; a side
-- never hit means the line starts/ends inside it).
local function lineTerrain(a, b)
	local pieces, wall = {}, false
	local function scan(origin, dir, len, forward)
		local hits = Physics.cast({ origin = origin, direction = dir, type = 1, max_distance = len })
		local hl = math.sqrt(dir.x * dir.x + dir.z * dir.z)
		local ux, uz = 0, 0
		if hl > 1e-9 then ux, uz = dir.x / hl, dir.z / hl end
		for _, h in ipairs(hits or {}) do
			local obj = h.hit_object
			if h.point and isPathTerrain(obj) and not openingKeys[guidKey(obj)] and isWall(obj) then
				wall = true
			elseif h.point and isPathTerrain(obj) and not openingKeys[guidKey(obj)] then
				local top = nil
				for _, k in ipairs(TOP_PROBE_STEPS_IN) do
					local t = topOf(obj, h.point.x + ux * toUnits(k), h.point.z + uz * toUnits(k), h.point.y)
					if t and (top == nil or t > top) then top = t end
				end
				top = top or h.point.y
				local dx, dz = h.point.x - origin.x, h.point.z - origin.z
				local t = math.min(1, math.sqrt(dx * dx + dz * dz) / len)
				if not forward then t = 1 - t end
				local ok, g = pcall(function() return obj.getGUID() end)
				local key = (ok and g) or tostring(obj)
				local p = pieces[key]
				if not p then
					p = { top = top, insig = isInsignificant(obj), razor = isRazorWire(obj) }
					pieces[key] = p
				end
				if top > p.top then p.top = top end
				if forward then p.tIn = math.min(p.tIn or t, t) else p.tOut = math.max(p.tOut or t, t) end
			end
		end
	end
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1e-6 then return pieces, false end
	local levels = { a.y }
	if math.abs(b.y - a.y) > toUnits(0.05) then levels[2] = b.y end
	for _, y in ipairs(levels) do
		for _, liftIn in ipairs(PATH_LIFTS_IN) do
			local lift = toUnits(liftIn)
			local p1 = { x = a.x, y = y + lift, z = a.z }
			local p2 = { x = b.x, y = y + lift, z = b.z }
			scan(p1, { x = dx, y = 0, z = dz }, len, true)
			scan(p2, { x = -dx, y = 0, z = -dz }, len, false)
		end
	end
	for _, p in pairs(pieces) do
		p.tIn, p.tOut = p.tIn or 0, p.tOut or 1
	end
	return pieces, wall
end

-- Climb cost of one rise (inches) and drop cost of one fall.
local function climbCost(rise)
	if rise < CLIMB_IGNORE_IN then return 0 end
	return math.max(CLIMB_MIN_COST, math.ceil(rise - 1e-6))
end
local function dropCost(fall)
	if fall <= DROP_FREE_IN then return 0 end
	return math.floor(fall - DROP_FREE_IN + 1e-6)
end

-- ------------------------------------------------- enemy control range -------
-- A Move/Dash may not go within control range (1") of an ENEMY operative; a
-- Charge may (and should end there). Enemies are KTUI minis whose owner
-- (script_state.owner, the owning player's Steam id) is set and differs from
-- this model's owner -- so mirror matchups work. Unowned models are ignored
-- (can't tell whose they are). Taken once at move start (they don't move then).
local CONTROL_RANGE_IN = 1
local ENEMY_SAMPLE_IN  = 0.25    -- path sampling step for the control-range check
local ENEMY_VERTICAL_IN = 1      -- enemies further apart vertically than this don't count
local enemies = {}

local function ownerOf(obj)
	local ss = obj.script_state
	if type(ss) ~= "string" or ss == "" then return nil end
	local ok, data = pcall(function() return JSON.decode(ss) end)
	if ok and type(data) == "table" and data.owner ~= nil and data.owner ~= "" then
		return tostring(data.owner), data
	end
	return nil, (ok and type(data) == "table") and data or nil
end

local function scanEnemies(pc)
	enemies = {}
	local mine = ownerOf(self)
	if mine == nil and pc and Player[pc] and Player[pc].steam_id then mine = tostring(Player[pc].steam_id) end
	if mine == nil then return end
	for _, obj in ipairs(getAllObjects() or {}) do
		if obj ~= self and obj.hasTag and obj.hasTag("KTUIMini") then
			local owner, data = ownerOf(obj)
			if owner and owner ~= mine then
				local wide, long = DEF_BASE_MM_WIDE, DEF_BASE_MM_LONG
				if data and type(data.base) == "table" and tonumber(data.base.x) and tonumber(data.base.z) then
					wide, long = tonumber(data.base.x), tonumber(data.base.z)
				end
				local p, f = obj.getPosition(), obj.getTransformForward()
				local h = headingOf(f.x, f.z)
				enemies[#enemies + 1] = {
					x = p.x, y = p.y, z = p.z,
					fdir = dirFromHeading(h), sdir = dirFromHeading(h + 90),
					-- semi-axes grown by the control range
					a = toUnits(long * 0.5 * MM_TO_INCH + CONTROL_RANGE_IN),
					b = toUnits(wide * 0.5 * MM_TO_INCH + CONTROL_RANGE_IN),
				}
			end
		end
	end
end

-- Whether our base, centred at (x, y, z), is within control range of an enemy:
-- any point of its outline (centre + 12 around the oval) inside an enemy base
-- grown by 1" (exact for round bases, close for ovals).
local function inEnemyRange(x, y, z)
	if #enemies == 0 then return false end
	local fdir, sdir = dirFromHeading(baseHeading), dirFromHeading(baseHeading + 90)
	local hl, hw = halfLong(), halfWide()
	for _, e in ipairs(enemies) do
		if math.abs(e.y - y) <= toUnits(ENEMY_VERTICAL_IN) then
			for i = 0, 12 do
				local px, pz = x, z
				if i > 0 then
					local t = (i - 1) / 12 * 2 * math.pi
					local fl, sl = hl * math.cos(t), hw * math.sin(t)
					px, pz = x + fdir.x * fl + sdir.x * sl, z + fdir.z * fl + sdir.z * sl
				end
				local dx, dz = px - e.x, pz - e.z
				local u = dx * e.fdir.x + dz * e.fdir.z
				local v = dx * e.sdir.x + dz * e.sdir.z
				if (u / e.a) ^ 2 + (v / e.b) ^ 2 < 1 then return true end
			end
		end
	end
	return false
end

-- Whether the leg a -> b passes within control range of an enemy anywhere
-- (sampled every ENEMY_SAMPLE_IN, start point excluded unless it is the only one).
local function legNearEnemy(a, b)
	if #enemies == 0 then return false end
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	local n = math.max(1, math.ceil(len / toUnits(ENEMY_SAMPLE_IN)))
	for i = 1, n do
		local t = i / n
		if inEnemyRange(a.x + dx * t, a.y + (b.y - a.y) * t, a.z + dz * t) then return true end
	end
	return false
end

-- Terrain for a whole leg: which of its lines touch terrain, and the vertical
-- penalty. The pieces the three lines cross are merged into OBSTACLES in path
-- order (pieces that overlap or nearly touch count as one); each obstacle is its
-- own climb (from where the base stands before it) and drop (to the floor after
-- it), so a barricade then rubble is two climbs.
local OBSTACLE_GAP_IN = 0.3       -- pieces closer than this along the path are one obstacle
local function legTerrain(a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	local result = { left = false, centre = false, right = false,
		climbs = 0, climbCost = 0, dropCost = 0, accessCost = 0, razorCost = 0, penalty = 0 }
	if len < 1e-6 or not autoMode then return result end
	local sx, sz = -dz / len * halfWide(), dx / len * halfWide()
	local all, wall = {}, false
	local function probe(key, ox, oz)
		local pieces, hitWall = lineTerrain({ x = a.x + ox, y = a.y, z = a.z + oz }, { x = b.x + ox, y = b.y, z = b.z + oz })
		if hitWall then
			result[key], wall = true, true
		end
		for k, p in pairs(pieces) do
			result[key] = true
			local q = all[k]
			if not q then
				all[k] = { tIn = p.tIn, tOut = p.tOut, top = p.top, insig = p.insig, razor = p.razor }
			else
				q.tIn, q.tOut, q.top = math.min(q.tIn, p.tIn), math.max(q.tOut, p.tOut), math.max(q.top, p.top)
			end
		end
	end
	probe("left", sx, sz)
	probe("centre", 0, 0)
	probe("right", -sx, -sz)

	local list = {}
	-- Insignificant pieces are crossed for free: they are no obstacle.
	for _, p in pairs(all) do
		if not p.insig then list[#list + 1] = p end
	end
	table.sort(list, function(p, q) return p.tIn < q.tIn end)
	local obstacles, gapT = {}, toUnits(OBSTACLE_GAP_IN) / len
	for _, p in ipairs(list) do
		local last = obstacles[#obstacles]
		if last and p.tIn <= last.tOut + gapT then
			last.tOut, last.top = math.max(last.tOut, p.tOut), math.max(last.top, p.top)
			last.razor = last.razor or p.razor
		else
			obstacles[#obstacles + 1] = { tIn = p.tIn, tOut = p.tOut, top = p.top, razor = p.razor }
		end
	end
	for _, o in ipairs(obstacles) do
		if o.razor then result.razorCost = result.razorCost + RAZOR_WIRE_COST end
	end

	-- Walk the path: start level, each obstacle's top, the floor after it (the
	-- end point after the last; between obstacles, the line's own height there).
	local function floorAt(t) return a.y + (b.y - a.y) * t end
	local level = a.y
	for i, o in ipairs(obstacles) do
		local after = (i < #obstacles) and floorAt((o.tOut + obstacles[i + 1].tIn) * 0.5) or b.y
		local rise = toInches(o.top - level)
		local c = climbCost(rise)
		if c > 0 then result.climbs = result.climbs + 1 end
		result.climbCost = result.climbCost + c
		result.dropCost  = result.dropCost + dropCost(toInches(math.max(o.top, level) - after))
		level = after
	end
	-- Climbing onto / dropping off something the rays didn't run into. Climbing
	-- onto Insignificant terrain (a fire step) is free.
	local c = climbCost(toInches(b.y - level))
	if c > 0 then
		local hits = Physics.cast({ origin = { x = b.x, y = b.y + toUnits(0.3), z = b.z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(0.6) })
		local best, under = nil, nil
		for _, h in ipairs(hits or {}) do
			if h.point and h.hit_object ~= self and h.hit_object ~= catcherHelper
				and (best == nil or h.point.y > best) then
				best, under = h.point.y, h.hit_object
			end
		end
		if under and isInsignificant(under) then c = 0 end
	end
	if c > 0 then result.climbs = result.climbs + 1 end
	result.climbCost = result.climbCost + c
	if #obstacles == 0 then result.dropCost = result.dropCost + dropCost(toInches(a.y - b.y)) end

	-- Close Quarters access points: through the open span = Accessible (+1"
	-- each); across the halfway line beside it = through the wall.
	local access, throughWall = crossOpenings(a, b, halfWide())
	result.accessCost = access * ACCESS_COST

	if AUTO_PENALTY then result.penalty = result.climbCost + result.dropCost + result.accessCost + result.razorCost end

	-- The base's outline (centre + 12 points around the oval, shrunk a hair so a
	-- base touching an edge or wall doesn't count as over/inside it).
	local fdir, sdir = dirFromHeading(baseHeading), dirFromHeading(baseHeading + 90)
	local hl, hw2 = math.max(0, halfLong() - toUnits(0.02)), math.max(0, halfWide() - toUnits(0.02))
	local offs = { { 0, 0 } }
	for i = 0, 11 do
		local t = i / 12 * 2 * math.pi
		local fl, sl = hl * math.cos(t), hw2 * math.sin(t)
		offs[#offs + 1] = { fdir.x * fl + sdir.x * sl, fdir.z * fl + sdir.z * sl }
	end
	local function solidHit(h)
		return h.point and isPathTerrain(h.hit_object) and not openingKeys[guidKey(h.hit_object)]
	end

	-- A climb goes straight up where the base meets the piece it ends on (the
	-- last obstacle; the start point when the rays found none, e.g. standing
	-- under a Vantage), its front touching that piece. That column must be clear
	-- for the WHOLE base: no climbing up THROUGH a roof / floor.
	local roof = false
	if b.y - a.y > toUnits(CLIMB_IGNORE_IN) then
		local t = (#obstacles > 0) and obstacles[#obstacles].tIn or 0
		t = math.max(0, t - (halfLong() + toUnits(0.05)) / len)
		result.climbAt = t
		local cx, cz = a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
		for _, off in ipairs(offs) do
			local hits = Physics.cast({ origin = { x = cx + off[1], y = a.y + toUnits(PATH_LIFTS_IN[1]), z = cz + off[2] },
				direction = { 0, 1, 0 }, type = 1, max_distance = b.y - a.y })
			for _, h in ipairs(hits or {}) do
				if solidHit(h) and h.point.y < b.y - toUnits(CLIMB_IGNORE_IN) then roof = "ceiling" end
			end
		end
		-- Also look DOWN the climb column from just above the landing height: a
		-- legal climb goes up beside the piece (nothing there); from under a
		-- Vantage it finds the platform's top. This catches floors whose mesh has
		-- no underside for the upward rays to hit. The base may overhang where it
		-- lands (its centre is on the surface by construction).
		if not roof then
			for _, off in ipairs(offs) do
				local hits = Physics.cast({ origin = { x = cx + off[1], y = b.y + toUnits(0.3), z = cz + off[2] },
					direction = { 0, -1, 0 }, type = 1, max_distance = (b.y - a.y) + toUnits(0.3) - toUnits(CLIMB_IGNORE_IN) })
				for _, h in ipairs(hits or {}) do
					if solidHit(h) and h.point.y > a.y + toUnits(CLIMB_IGNORE_IN) then roof = "ceiling" end
				end
			end
		end
	end

	-- A drop goes straight down above the destination: that column must be
	-- clear for the WHOLE base (no moving down THROUGH a roof / floor, and the
	-- base must fully clear the edge it drops off).
	if a.y - b.y > toUnits(CLIMB_IGNORE_IN) then
		for _, off in ipairs(offs) do
			local hits = Physics.cast({ origin = { x = b.x + off[1], y = a.y + toUnits(PATH_LIFTS_IN[1]), z = b.z + off[2] },
				direction = { 0, -1, 0 }, type = 1, max_distance = a.y - b.y })
			for _, h in ipairs(hits or {}) do
				if solidHit(h) and h.point.y > b.y + toUnits(CLIMB_IGNORE_IN) then roof = "roof" end
			end
		end
	end

	-- Walls can't be crossed; a Dash can't climb (dropping is fine).
	if wall or throughWall then
		result.blocked, result.blockReason = true, "wall"
		if throughWall then result.left, result.centre, result.right = true, true, true end
	elseif roof then
		result.blocked, result.blockReason = true, roof
		result.left, result.centre, result.right = true, true, true
	elseif dashMode and result.climbs > 0 then
		result.blocked, result.blockReason = true, "dash"
	elseif not chargeMode and not fallbackMode and legNearEnemy(a, b) then
		result.blocked, result.blockReason = true, "enemy"
		result.left, result.centre, result.right = true, true, true
	end
	-- A Charge must end within control range of an enemy (shown, not enforced).
	result.chargeShort = chargeMode and #enemies > 0 and not inEnemyRange(b.x, b.y, b.z)
	-- A Fall Back may pass through control range but not finish in it (shown, not enforced).
	result.fallbackInRange = fallbackMode and inEnemyRange(b.x, b.y, b.z)
	return result
end

-- ----------------------------------------------------------------- drawing ---
local function line(a, b, color, thick)
	return {
		points    = { { a.x, a.y + LINE_HEIGHT, a.z }, { b.x, b.y + LINE_HEIGHT, b.z } },
		color     = color,
		thickness = thick or LINE_THICKNESS,
	}
end

-- Grey remaining-reach circle on the plane of the current point.
local function appendCircle(out, centre, radiusInches, color)
	local r = toUnits(radiusInches)
	if r <= 0 then return end
	local pts, steps = {}, 48
	for i = 0, steps do
		local t = (i / steps) * 2 * math.pi
		pts[#pts + 1] = { centre.x + math.cos(t) * r, centre.y + LINE_HEIGHT, centre.z + math.sin(t) * r }
	end
	table.insert(out, { points = pts, color = color, thickness = LINE_THICKNESS * 0.6 })
end

-- Corridor for one leg: centre line + two parallel edges offset by half the base
-- width, so the path shows the swept SIDES of the base (not just the centre).
-- `touch` (legTerrain) turns the lines that run into terrain COL_TOUCH.
-- Movement is horizontal + vertical, never diagonal through terrain: a drop
-- walks LEVEL at the start height to above the destination, then goes straight
-- down; a climb walks level to where it climbs (touch.climbAt, the fraction
-- along the leg), goes straight up, then walks level at the end height.
local function profilePoints(a, b, climbAt)
	local eps = toUnits(0.05)
	if b.y < a.y - eps then
		return { a, { x = b.x, y = a.y, z = b.z }, b }
	elseif b.y > a.y + eps then
		local t = climbAt or 0
		local m = { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t }
		return { a, { x = m.x, y = a.y, z = m.z }, { x = m.x, y = b.y, z = m.z }, b }
	end
	return { a, b }
end

local function appendProfile(out, a, b, climbAt, color, thick)
	local pts = profilePoints(a, b, climbAt)
	for i = 1, #pts - 1 do
		local p, q = pts[i], pts[i + 1]
		if math.abs(p.x - q.x) + math.abs(p.y - q.y) + math.abs(p.z - q.z) > 1e-6 then
			table.insert(out, line(p, q, color, thick))
		end
	end
end

local function appendLegCorridor(out, a, b, color, touch)
	touch = touch or {}
	local hitCol = touch.blocked and COL_BLOCKED or COL_TOUCH
	local at = touch.climbAt
	appendProfile(out, a, b, at, touch.centre and hitCol or color)
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1e-6 then return end
	local sx, sz = -dz / len, dx / len          -- unit perpendicular
	local hw = halfWide()
	local aL = { x = a.x + sx * hw, y = a.y, z = a.z + sz * hw }
	local bL = { x = b.x + sx * hw, y = b.y, z = b.z + sz * hw }
	local aR = { x = a.x - sx * hw, y = a.y, z = a.z - sz * hw }
	local bR = { x = b.x - sx * hw, y = b.y, z = b.z - sz * hw }
	appendProfile(out, aL, bL, at, touch.left and hitCol or color, LINE_THICKNESS * 0.7)
	appendProfile(out, aR, bR, at, touch.right and hitCol or color, LINE_THICKNESS * 0.7)
end

-- Closed oval base outline centred at (cx,cy,cz). No facing marker - a normal
-- move doesn't care about rotation.
local function appendGhost(out, cx, cy, cz, heading, color)
	local aLong = halfLong()
	local bWide = halfWide()
	local fdir  = dirFromHeading(heading)
	local sdir  = dirFromHeading(heading + 90)
	local pts, steps = {}, 40
	for i = 0, steps do
		local t  = (i / steps) * 2 * math.pi
		local fl = aLong * math.cos(t)
		local sl = bWide * math.sin(t)
		table.insert(pts, {
			cx + fdir.x * fl + sdir.x * sl,
			cy + LINE_HEIGHT,
			cz + fdir.z * fl + sdir.z * sl,
		})
	end
	table.insert(out, { points = pts, color = color or COL_GHOST, thickness = LINE_THICKNESS * 0.8 })
end

-- The static "area": the remaining-reach circle plus the committed legs. It only
-- changes when a step commits / is undone, the 1/2 keys change the budget or 3
-- toggles AUTO/FREE -- not when the cursor moves.
-- Range shows where the base EDGE can reach: the centre's travel budget plus the
-- base half-length, so the ring lands at the operative's max footprint.
local function areaLines()
	local lines = {}
	for _, leg in ipairs(committedLegs) do
		appendLegCorridor(lines, leg.a, leg.b, COL_LEG_DONE, leg.terrain)
	end
	appendCircle(lines, curPos, remainingInches() + toInches(halfLong()), COL_RANGE)
	-- The model only moves when the move finishes: mark the committed point
	-- (where the model will be) with a dim ghost base.
	if #committedLegs > 0 then
		appendGhost(lines, curPos.x, curPos.y, curPos.z, baseHeading, COL_LEG_DONE)
	end
	-- Enemy control ranges: no-go for a Move/Dash, the target for a Charge.
	for _, e in ipairs(autoMode and enemies or {}) do
		local pts = {}
		for i = 0, 40 do
			local t = i / 40 * 2 * math.pi
			local fl, sl = e.a * math.cos(t), e.b * math.sin(t)
			pts[#pts + 1] = { e.x + e.fdir.x * fl + e.sdir.x * sl, e.y + LINE_HEIGHT, e.z + e.fdir.z * fl + e.sdir.z * sl }
		end
		table.insert(lines, { points = pts, color = (chargeMode or fallbackMode) and COL_TOUCH or COL_BLOCKED, thickness = LINE_THICKNESS * 0.6 })
	end
	return lines
end

-- Draw world-space lines as the helper object's OWN vector lines. Object lines
-- are in the object's local (scaled) space, so points and thickness are divided
-- by the helper scale (it is never rotated). Only re-sent when the area changes,
-- so other players don't receive the whole range circle / 3D column every time
-- the driver's cursor moves.
local function drawAreaOnHelper(helper, lines)
	local p   = helper.getPosition()
	local inv = 1 / CATCHER_HELPER_SCALE
	local out = {}
	for _, l in ipairs(lines) do
		local pts = {}
		for i, q in ipairs(l.points) do
			pts[i] = { (q[1] - p.x) * inv, (q[2] - p.y) * inv, (q[3] - p.z) * inv }
		end
		out[#out + 1] = { points = pts, color = l.color, thickness = (l.thickness or LINE_THICKNESS) * inv }
	end
	helper.setVectorLines(out)
end

-- Global lines carry only what follows the cursor (active leg + ghost), plus the
-- area when it can't live on the helper (button mode / helper still spawning).
local function redraw(active, endPos, includeArea)
	local lines = includeArea and areaLines() or {}
	for _, l in ipairs(active or {}) do table.insert(lines, l) end
	if endPos then
		appendGhost(lines, endPos.x, endPos.y, endPos.z, baseHeading)
	end
	Global.setVectorLines(lines)
end

local function clearPreview() Global.setVectorLines({}) end

-- --------------------------------------------------- distance readout (HUD) --
-- A screen-space, top-centre readout via Global.UI. Unlike a world 3DText it is
-- NEVER hidden by terrain and is NOT written to chat. One row per player colour,
-- coloured to that player, so simultaneous moves stack (blue + red, ...) and
-- every player can read them.
--
-- Global.UI is shared, and setXml REPLACES it wholesale; another feature
-- (Chapter Tactics' fr_info_panel) also uses it. So we APPEND our container to
-- whatever UI already exists (never clobber it) and re-append if it goes
-- missing. Per-row updates use setAttribute/setValue, which don't replace the UI.
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }

local function hudColorHex(c)
	local col = Color.fromString(c)
	if not col then return "#FFFFFF" end
	-- Lighten toward white so darker player colours stay readable via the outline.
	col = col:lerp(Color.White, 0.25)
	return "#" .. col:toHex(false)
end

local function buildHudXml()
	-- Bare outlined text per colour (no background box, so it hugs the value and
	-- can't stretch). A strong black outline keeps it readable over any terrain.
	-- The layout forces each text to the container width and centres it, so it
	-- always renders (a width-less Text can collapse to nothing in a layout).
	local rows = ""
	for _, c in ipairs(HUD_COLORS) do
		rows = rows .. string.format(
			'<Text id="ktmove_txt_%s" active="false" color="%s" fontSize="26" '
			.. 'fontStyle="Bold" alignment="Center" preferredHeight="32" '
			.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false"> </Text>', c, hudColorHex(c))
	end
	return '<Panel id="ktmove_hud" active="true" rectAlignment="UpperCenter" '
		.. 'width="600" height="120" offsetXY="0 -80" color="#00000000" raycastTarget="false">'
		.. '<VerticalLayout childAlignment="UpperCenter" childForceExpandWidth="true" '
		.. 'childForceExpandHeight="false" spacing="2" raycastTarget="false">'
		.. rows
		.. '</VerticalLayout></Panel>'
end

-- Ensure our HUD container exists in the (possibly shared) Global UI WITHOUT
-- wiping anything else already there. Called at move start (once), not per frame.
local function ensureHud()
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find("ktmove_hud", 1, true) then return end
	pcall(function() Global.UI.setXml(cur .. buildHudXml()) end)
	-- The new XML loads a few frames later; updates sent before then are lost,
	-- so re-apply the current readout once it is there.
	Wait.frames(function()
		if controlColor and hudText then
			local c, t = controlColor, hudText
			pcall(function()
				Global.UI.setAttribute("ktmove_txt_" .. c, "active", "true")
				Global.UI.setValue("ktmove_txt_" .. c, t)
			end)
		end
	end, 5)
end

-- Show/update this player's HUD row. Global UI changes are synced to every
-- client, so only push when the text changed -- re-sending identical attributes
-- every tick made the HUD flicker remotely. "active" is re-asserted with each
-- change: a freshly appended HUD (ensureHud) only loads a few frames later, so a
-- one-off activation could be lost and leave the row hidden.
local function hudShow(color, text)
	if not color then return end
	text = text or " "
	if text == hudText then return end
	hudText = text
	pcall(function()
		Global.UI.setAttribute("ktmove_txt_" .. color, "active", "true")
		Global.UI.setValue("ktmove_txt_" .. color, text)
	end)
end

local function hudHide(color)
	hudText = nil
	if not color then return end
	pcall(function()
		Global.UI.setAttribute("ktmove_txt_" .. color, "active", "false")
		Global.UI.setValue("ktmove_txt_" .. color, " ")
	end)
end

-- ------------------------------------------------------------- update loop ---
local function tick()
	if phase ~= PHASE_MOVE or not controlColor then return end

	-- Drain queued 1/2 budget presses. The key handler only ADDS to the queue
	-- (cheapest possible), so no press is ever lost even when hit faster than the
	-- frame rate; here we apply the whole accumulated total at once.
	if adjustQueue ~= 0 then
		local applied = adjustQueue
		if maxInches() + applied < usedInches then
			applied = usedInches - maxInches()
		end
		modifier = modifier + applied
		adjustQueue = 0
	end

	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	resizeCatcher()   -- match the catch area to the CURRENT leg's remaining reach (no-op unless it changed)
	followCursor(pointer)

	-- The area lives on the helper and is redrawn only when it changes. When it
	-- moves on/off the helper (spawn finished), force a Global redraw so it isn't
	-- drawn twice or dropped.
	local areaOnHelper = (catcherHelper ~= nil)
	if areaOnHelper then
		local areaKey = string.format("%.3f_%.3f_%.3f_%d_%d_%s_%d",
			curPos.x, curPos.y, curPos.z, usedInches, modifier, tostring(autoMode), #committedLegs)
		if areaKey ~= lastAreaKey then
			lastAreaKey = areaKey
			drawAreaOnHelper(catcherHelper, areaLines())
		end
	end
	if areaOnHelper ~= lastAreaOnHelper then
		lastAreaOnHelper = areaOnHelper
		lastSig = nil
	end

	-- Skip the whole rebuild when nothing that affects the drawing changed
	-- (pointer still + no budget / leg / mode change). This keeps the tool light
	-- instead of re-sending all vector lines and text every frame.
	-- With no budget left the ghost is frozen at curPos (see legPreview), so drop
	-- the pointer from the signature: roaming the cursor over terrain of different
	-- heights must NOT rebuild the draw or make the ghost bob up/down.
	local px, py, pz = pointer.x, pointer.y, pointer.z
	if remainingInches() <= 1e-6 then px, py, pz = 0, 0, 0 end
	-- Snap the pointer to a coarse grid so sub-grid jitter doesn't re-send lines.
	local g = toUnits(VECTOR_GRID_IN)
	local sig = string.format("%d_%d_%d_%d_%d_%s_%d",
		math.floor(px / g + 0.5), math.floor(py / g + 0.5), math.floor(pz / g + 0.5),
		usedInches, modifier, tostring(autoMode), #committedLegs)
	ticksSinceDraw = ticksSinceDraw + 1
	if sig == lastSig then return end
	-- Throttle: leave lastSig untouched so the change is drawn on a later tick.
	if lastSig ~= nil and ticksSinceDraw < DRAW_EVERY_N_TICKS then return end
	lastSig = sig
	ticksSinceDraw = 0

	local active = {}
	readoutText = nil

	local raw, e = legPreview(pointer)
	prevRaw, prevEndPos = raw, e
	local terrain = legTerrain(curPos, e)
	prevTerrain = terrain
	appendLegCorridor(active, curPos, e, COL_LEG, terrain)
	-- A drop: also show the base where it steps off (start height, straight
	-- above the landing spot), so you can see it clears the edge.
	if e.y < curPos.y - toUnits(CLIMB_IGNORE_IN) then
		appendGhost(active, e.x, curPos.y, e.z, baseHeading, terrain.blocked and COL_BLOCKED or COL_GHOST)
	end

	-- Live total shows the distance CEIL'd to one decimal (committed whole inches +
	-- the current leg). A leg below FINISH_EPS_IN reads as 0 here because a click
	-- there FINISHES (no step), so a sub-threshold hover doesn't look like it costs
	-- the next whole inch -- you can bring the ghost back onto the committed point to cancel.
	local legShown = (raw < FINISH_EPS_IN) and 0 or ceilToShown(raw)
	local penalty  = (raw < FINISH_EPS_IN) and 0 or terrain.penalty
	local liveTotal = usedInches + legShown + penalty
	local costs = {}
	if penalty > 0 and terrain.climbCost > 0 then costs[#costs + 1] = string.format('+%d" climb', terrain.climbCost) end
	if penalty > 0 and terrain.dropCost > 0 then costs[#costs + 1] = string.format('+%d" drop', terrain.dropCost) end
	if penalty > 0 and terrain.accessCost > 0 then costs[#costs + 1] = string.format('+%d" access', terrain.accessCost) end
	if penalty > 0 and terrain.razorCost > 0 then costs[#costs + 1] = string.format('+%d" razor wire', terrain.razorCost) end
	local blockText = nil
	if raw >= FINISH_EPS_IN and terrain.blocked then
		blockText = (terrain.blockReason == "wall") and "  - blocked by a wall"
			or (terrain.blockReason == "roof") and "  - can't drop through terrain"
			or (terrain.blockReason == "ceiling") and "  - can't climb through terrain"
			or (terrain.blockReason == "enemy") and "  - within 1\" of an enemy"
			or "  - no climbing on a Dash"
	end
	readoutText = (autoMode and "" or "[FREE] ") .. ((autoMode and fallbackMode) and "(Fall Back) " or "")
		.. string.format('%.1f" / %d"', liveTotal, maxInches())
		.. (#costs > 0 and ("  (" .. table.concat(costs, " ") .. ")") or "")
		.. (modifier ~= 0 and string.format(" (%+d)", modifier) or "")
		.. ((autoMode and injuredCut > 0) and string.format(' (injured -%d")', injuredCut) or "")
		.. (blockText or (liveTotal > maxInches() + 1e-6 and "  - too far" or ""))
		.. ((not blockText and raw >= FINISH_EPS_IN and terrain.chargeShort) and "  - not in control range of an enemy" or "")
		.. ((not blockText and raw >= FINISH_EPS_IN and terrain.fallbackInRange) and "  - must end outside enemy control range" or "")

	redraw(active, e, not areaOnHelper)
	hudShow(controlColor, readoutText)
end

local function startLoop()
	if loopHandle then return end
	loopHandle = Wait.time(tick, 1 / PREVIEW_HZ, -1)
end

local function stopLoop()
	if loopHandle then
		Wait.stop(loopHandle)
		loopHandle = nil
	end
end

-- --------------------------------------------------------- click catcher ----
-- An invisible catch area over the CURRENT leg's reach (a square of half-size =
-- REMAINING budget + margin, centred on curPos). LEFT-click = step, RIGHT-click =
-- undo. As you spend budget it re-centres on the new point and shrinks to what's
-- left, so it never claims more than needed. See CATCHER_MODE for the two kinds.

-- Half-reach (inches) of the catch area for the CURRENT leg: the same radius as
-- the grey reach circle (remaining budget + base half-length) plus a small
-- margin, floored so a nearly-spent move still has a clickable area to finish.
local function catcherReachIn()
	local r = remainingInches() + toInches(halfLong()) + CATCHER_MARGIN_IN
	return (r < CATCHER_MIN_REACH_IN) and CATCHER_MIN_REACH_IN or r
end

local function catcherKey()
	if not curPos then return "none" end
	return string.format("%.2f:%.2f:%.2f", curPos.x, curPos.z, catcherReachIn())
end

-- Remove every catcher/follower button currently on the model. Collect indices
-- first and remove high->low: removeButton(index) reshuffles the remaining
-- indices, so removing while iterating by index can skip a button (leaving a
-- stale catcher). Also clears a stale button left by an older version.
local function clearCatcherButtons()
	local idx = {}
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "moveCatcherClick" or b.click_function == "moveFollowerClick" then
			idx[#idx + 1] = b.index
		end
	end
	table.sort(idx, function(a, b) return a > b end)
	for _, i in ipairs(idx) do self.removeButton(i) end
end

-- "button" mode: (re)create the catcher as a FRESH square button centred on the
-- current committed point (curPos -- the model itself only moves on finish).
-- We remove+recreate rather than editButton because editing a button's
-- size/position does not reliably rebuild its invisible click hitbox in TTS.
-- hover/press colours are fully transparent too: the defaults tint the area
-- whenever ANY player's mouse passes over it, which reads as flicker for the
-- opponent.
local function placeCatcherButton()
	clearCatcherButtons()
	local sc   = self.getScale()
	local span = 2 * catcherReachIn() * CATCHER_UNITS_PER_IN
	-- Debug: a light green tint shows the exact catch area (visible to everyone --
	-- buttons can't be per-player).
	local col  = catcherDebug() and { 0.2, 1, 0.2, 0.25 } or { 0, 0, 0, 0 }
	local lp   = self.positionToLocal({ curPos.x, curPos.y + toUnits(CATCHER_LIFT_IN), curPos.z })
	self.createButton({
		click_function = "moveCatcherClick",
		function_owner = self,
		label          = "",
		-- Button positions mirror x vs positionToLocal (see followCursor).
		position       = { -lp.x, lp.y, lp.z },
		rotation       = { 0, 0, 0 },
		width          = span / (sc.x ~= 0 and sc.x or 1),
		height         = span / (sc.z ~= 0 and sc.z or 1),
		font_size      = 100,
		color          = col,
		hover_color    = col,
		press_color    = col,
		tooltip        = CATCHER_TOOLTIP,
	})
end

-- "player_ui" mode: the catch area is object XML UI on a helper object, scale =
-- 1/helper scale (UI units per inch: CATCHER_UI_UNITS_PER_IN). "square": one
-- Panel covering the reach circle. "round": CATCHER_STRIPS horizontal Panels,
-- each as wide as the circle at its widest point within the strip, so the whole
-- circle is covered with only small steps past its edge (strips overlap a
-- little: no gaps). A resize re-sends the XML. visibility = the driving player
-- makes it INACTIVE (no raycast) for everyone else. onClick is routed to THIS
-- model's script via the "GUID/function" prefix.
local function catcherRects(r)
	if CATCHER_SHAPE ~= "round" then
		return { { z = 0, width = 2 * r, depth = 2 * r } }
	end
	local n, out = CATCHER_STRIPS, {}
	local h = 2 * r / n
	for i = 0, n - 1 do
		local y0, y1 = -r + i * h, -r + (i + 1) * h
		local ym = (y0 <= 0 and y1 >= 0) and 0 or math.min(math.abs(y0), math.abs(y1))
		out[#out + 1] = {
			z     = (y0 + y1) / 2,
			width = 2 * math.sqrt(math.max(0, r * r - ym * ym)),
			depth = h * 1.04,
		}
	end
	return out
end

local function catcherUiXml()
	local inv  = 1 / CATCHER_HELPER_SCALE
	local u    = CATCHER_UI_UNITS_PER_IN
	local col  = catcherDebug() and "#33FF3340" or "#00000001"
	-- Negative z = up; lift from the sunk helper to CATCHER_LIFT_IN above the point.
	local lift = -toUnits(CATCHER_HELPER_SINK_IN + CATCHER_LIFT_IN) * u * inv
	local parts = {}
	for i, s in ipairs(catcherRects(catcherReachIn())) do
		parts[#parts + 1] = string.format(
			'<Panel id="ktMoveCatcher%d" visibility="%s" color="%s" raycastTarget="true" '
			.. 'width="%d" height="%d" position="0 %.1f %.1f" rotation="0 0 0" scale="%.4f %.4f %.4f" '
			.. 'onClick="%s/moveCatcherUIClick" tooltip="%s"></Panel>',
			i, controlColor or "", col,
			math.floor(toUnits(s.width) * u + 0.5), math.floor(toUnits(s.depth) * u + 0.5),
			toUnits(s.z) * u * inv, lift, inv, inv, inv, self.getGUID(),
			(CATCHER_TOOLTIP:gsub('"', "&quot;"):gsub("\n", "&#10;")))
	end
	return table.concat(parts)
end

-- Destroy stray helpers: any tagged helper that isn't the one this model is using
-- AND whose owner (memo = owner GUID) isn't moving right now (per the
-- KT_MOVE_ACTIVE_<color> registry). Catches helpers left by a save/reload
-- mid-move or by a model that was respawned with a new GUID.
local function destroyOwnHelpers()
	local ok, list = pcall(getObjectsWithTag, CATCHER_HELPER_TAG)
	if not ok or type(list) ~= "table" then return end
	local me, active = self.getGUID(), {}
	for _, c in ipairs(HUD_COLORS) do
		local g = Global.getVar("KT_MOVE_ACTIVE_" .. c)
		if type(g) == "string" and g ~= "" then active[g] = true end
	end
	for _, o in ipairs(list) do
		if o ~= nil and o ~= catcherHelper then
			local owner = o.getMemo()
			if owner == me or not active[owner] then o.destruct() end
		end
	end
end

-- Where the helper sits: under the current point, sunk below the surface.
local function helperSpot()
	return { curPos.x, curPos.y - toUnits(CATCHER_HELPER_SINK_IN), curPos.z }
end

local function placeCatcherHelper()
	if catcherHelper ~= nil then
		catcherHelper.setPosition(helperSpot())
		catcherHelper.UI.setXml(catcherUiXml())
		return
	end
	if catcherSpawning then return end
	catcherSpawning = true
	local s   = CATCHER_HELPER_SCALE
	local pos = helperSpot()
	spawnObjectData({
		data = {
			Name      = "BlockSquare",
			Transform = { posX = pos[1], posY = pos[2], posZ = pos[3], rotX = 0, rotY = 0, rotZ = 0,
			              scaleX = s, scaleY = s, scaleZ = s },
			Nickname  = "KT move catcher",
			Memo      = self.getGUID(),
			Tags      = { CATCHER_HELPER_TAG },
			Locked    = true,
			Tooltip   = false,
			DragSelectable = false,
		},
		callback_function = function(o)
			catcherSpawning = false
			-- The move ended while the spawn was in flight: don't leave it behind.
			if not catcherActive or not curPos then o.destruct(); return end
			o.setLock(true)
			local debug = catcherDebug()
			o.interactable = (Global.getVar("KT_MOVE_HELPER_INTERACTABLE") == true)
			o.setColorTint(debug and { 1, 0.1, 0.1, 0.8 } or { 0, 0, 0, 0 })
			o.setName("KT move catcher")
			o.setMemo(self.getGUID())
			o.addTag(CATCHER_HELPER_TAG)
			catcherHelper = o
			-- A leg may have been committed while spawning: use the CURRENT point.
			o.setPosition(helperSpot())
			o.UI.setXml(catcherUiXml())
			if debug then
				local hp = o.getPosition()
				msg(controlColor, string.format(
					"[move debug] helper %s at %.2f, %.2f, %.2f  scale %.2f  interactable=%s  catch %.1f\" wide",
					o.getGUID(), hp.x, hp.y, hp.z, CATCHER_HELPER_SCALE, tostring(o.interactable),
					2 * catcherReachIn()), { 0.6, 1, 0.6 })
			end
		end,
	})
end

local function placeCatcher()
	if activeCatcherMode == "button" then
		placeCatcherButton()
	else
		placeCatcherHelper()
	end
end

local function createCatcher()
	if catcherActive then return end
	catcherActive = true
	activeCatcherMode = catcherModeNow()
	clearCatcherButtons()
	destroyOwnHelpers()
	if catcherDebug() then
		msg(controlColor, "[move debug] catcher mode: " .. activeCatcherMode, { 0.6, 1, 0.6 })
	end
	placeCatcher()
	lastMoveKey   = catcherKey()
end

-- Re-centre + resize the catcher to the CURRENT leg's reachable area (remaining
-- budget around curPos). Guarded so it only rebuilds when the reach/centre
-- actually changes (a leg commits, a 1/2 budget change, or a step-back), never
-- per frame -- so there is no cursor-follow lag. Assigns the forward-declared
-- upvalue so tick() (defined earlier) can call it.
resizeCatcher = function()
	if not catcherActive or not curPos then return end
	local key = catcherKey()
	if key == lastMoveKey then return end   -- nothing changed -> no rebuild (no lag)
	lastMoveKey = key
	placeCatcher()
	if catcherDebug() then
		msg(controlColor, string.format("[move debug] catch area should now be %.1f\" wide", 2 * catcherReachIn()), { 0.6, 1, 0.6 })
	end
end

-- Cursor follower (player_ui mode only; see CURSOR_CATCHER_IN). Created ONCE
-- per move and then only MOVED with editButton: removing + recreating it each
-- time left a trail of stale buttons for the other players (the removals reach
-- them late), blocking those spots of the table. Its click does the same
-- step/undo as the catcher. It carries the key-help tooltip: it is always under
-- the cursor, so the help pops up just like it did on the old shared button.
local followerAt, followerKey, followerTime = nil, nil, -1

local function followerIndex()
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "moveFollowerClick" then return b.index end
	end
	return nil
end

local function clearFollower()
	followerAt, followerKey = nil, nil
	clearCatcherButtons()
end

followCursor = function(pointer)
	if not catcherActive or activeCatcherMode == "button" or not pointer then return end
	local key = catcherKey()   -- the committed point changes on commit/undo: re-place
	if followerAt and key == followerKey then
		local dx, dz = pointer.x - followerAt.x, pointer.z - followerAt.z
		if dx * dx + dz * dz < toUnits(CURSOR_RECENTER_IN) ^ 2 then return end
	end
	local now = os.clock()
	if followerAt and key == followerKey and now - followerTime < CURSOR_MIN_INTERVAL then return end
	followerTime = now
	followerAt   = { x = pointer.x, z = pointer.z }
	followerKey  = key
	local lp  = self.positionToLocal({ pointer.x, pointer.y + toUnits(CATCHER_LIFT_IN + 0.1), pointer.z })
	-- Button positions use a MIRRORED x axis vs positionToLocal (seen in-game:
	-- unflipped, the follower moved away from the cursor sideways).
	local pos = { -lp.x, lp.y, lp.z }
	local idx = followerIndex()
	if idx then
		self.editButton({ index = idx, position = pos })
		return
	end
	local sc   = self.getScale()
	local span = CURSOR_CATCHER_IN * CATCHER_UNITS_PER_IN
	local col  = catcherDebug() and { 0.2, 0.5, 1, 0.35 } or { 0, 0, 0, 0 }
	self.createButton({
		click_function = "moveFollowerClick",
		function_owner = self,
		label          = "",
		position       = pos,
		rotation       = { 0, 0, 0 },
		width          = span / ((sc.x ~= 0) and sc.x or 1),
		height         = span / ((sc.z ~= 0) and sc.z or 1),
		font_size      = 100,
		color          = col,
		hover_color    = col,
		press_color    = col,
		tooltip        = CATCHER_TOOLTIP,
	})
end

local function removeCatcher()
	if not catcherActive then return end
	catcherActive = false
	clearFollower()
	if catcherHelper ~= nil then catcherHelper.destruct() end
	catcherHelper = nil
end

-- ------------------------------------------------------------ history/undo ---
local function pushHistory()
	table.insert(history, {
		pos      = { x = curPos.x, y = curPos.y, z = curPos.z },
		used     = usedInches,
		modifier = modifier,
		legs     = #committedLegs,
	})
end

local function restoreFrom(s)
	curPos      = { x = s.pos.x, y = s.pos.y, z = s.pos.z }
	usedInches  = s.used
	modifier    = s.modifier
	while #committedLegs > s.legs do table.remove(committedLegs) end
end

-- ------------------------------------------------------------ state changes --
local function applyToModel()
	local r = self.getRotation()
	self.setPosition({ curPos.x, curPos.y, curPos.z })
	self.setRotation({ r.x, r.y, r.z })   -- movement doesn't change facing
end

local function finishMove(pc, text)
	stopLoop()
	clearPreview()
	removeCatcher()
	hudHide(pc or controlColor)
	setActiveMove(pc or controlColor, false)
	applyToModel()
	msg(pc, text or string.format('%s complete: %d" used.',
		(autoMode and fallbackMode) and "Fall Back" or "Move", usedInches), COL_LEG)
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
end

local function cancelMove(pc)
	stopLoop()
	clearPreview()
	removeCatcher()
	hudHide(pc or controlColor)
	setActiveMove(pc or controlColor, false)
	-- The model never left its start point (only the ghost moved): nothing to undo.
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
	if pc then msg(pc, "Move cancelled.", COL_RANGE) end
end

-- A quiet teardown for when the player physically PICKS UP the model mid-move:
-- stop the preview, drop the HUD/catcher and clear the active flag, but DON'T
-- snap the model back and DON'T broadcast a "cancelled" message -- the pickup is
-- a deliberate manual reposition, not a cancel, so it shouldn't give false
-- "Move cancelled" feedback.
local function abortMove()
	stopLoop()
	clearPreview()
	removeCatcher()
	hudHide(controlColor)
	setActiveMove(controlColor, false)
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
end

local function beginMove(pc, forcedBase, mode)
	refreshBaseDims()
	controlColor = pc
	local p      = self.getPosition()
	startPos     = { x = p.x, y = p.y, z = p.z }
	curPos       = { x = p.x, y = p.y, z = p.z }
	local fwd    = self.getTransformForward()
	baseHeading  = headingOf(fwd.x, fwd.z) + facingOffset
	chargeMode   = (mode == "charge")
	dashMode     = (not chargeMode) and (forcedBase ~= nil)
	local moveStat = readMoveStat()
	baseMove     = forcedBase or (moveStat + (chargeMode and CHARGE_BONUS or 0))
	-- A Dash is a fixed 3": Injured only shortens Move and Charge.
	injuredCut   = forcedBase and 0 or injuredMoveCut(moveStat)
	scanOpenings()
	scanEnemies(pc)
	-- Starting in enemy control range, a Move can only be a Fall Back: it may
	-- move through control range (a Dash can't be done there at all).
	fallbackMode = (mode == nil) and (forcedBase == nil) and inEnemyRange(p.x, p.y, p.z)
	modifier     = 0
	adjustQueue  = 0
	usedInches   = 0
	autoMode     = true
	committedLegs = {}
	history      = {}
	lastSig      = nil
	ticksSinceDraw = 0
	hudText      = nil
	lastAreaKey  = nil
	lastAreaOnHelper = false
	lastLeftClickAt = -1
	phase        = PHASE_MOVE
	startLoop()
	createCatcher()
	ensureHud()
	setActiveMove(pc, true)
end

local function commitLeg(rawIn, endPos, terrain)
	if rawIn <= 1e-6 then return false end
	terrain = terrain or legTerrain(curPos, endPos)
	if terrain.blocked then
		local why = {
			wall = "Walls can't be crossed: go through an open door, breach or hatchway.",
			roof = "Can't move down through terrain: go around it (drop off an edge to a clear spot).",
			ceiling = "Can't climb up through terrain: go around it (climb at an edge with nothing above).",
			enemy = "A Move or Dash can't go within 1\" of an enemy operative (use Charge to get into control range).",
			dash = "A Dash can't climb: pick a path that doesn't climb over terrain (dropping down is fine).",
		}
		msg(controlColor, why[terrain.blockReason] or why.dash, COL_BLOCKED)
		return false
	end
	local cost = math.ceil(ceilToShown(rawIn) - 1e-6) + terrain.penalty
	-- The ghost is clamped to the distance budget, but a climb/drop can push the
	-- step past it: refuse instead of overspending.
	if usedInches + cost > maxInches() then
		msg(controlColor, string.format('That step costs %d" (with +%d" terrain): only %d" left.',
			cost, terrain.penalty, remainingInches()), COL_TOUCH)
		return false
	end
	pushHistory()
	table.insert(committedLegs, {
		a = { x = curPos.x, y = curPos.y, z = curPos.z },
		b = { x = endPos.x, y = endPos.y, z = endPos.z },
		terrain = terrain,
	})
	usedInches = usedInches + cost
	curPos     = { x = endPos.x, y = endPos.y, z = endPos.z }
	-- The model itself stays put until the move finishes (applyToModel); a ghost
	-- marks the committed point (areaLines) and the catcher follows curPos.
	return true
end

-- LEFT-click: commit the current leg and start the next. A click that would
-- commit a ZERO-length leg finishes the move instead - this happens when the
-- budget is spent (ghost can't advance) or when you click again without moving
-- the cursor (a "double-click" to confirm). Recompute from the live pointer so a
-- double-click faster than a tick still reads the true leg length.
local function advance(pc)
	local pointer = Player[pc] and Player[pc].getPointerPosition()
	if pointer then
		local raw, e = legPreview(pointer)
		prevRaw, prevEndPos = raw, e
		prevTerrain = nil   -- recomputed by commitLeg for this exact end point
	end
	if not prevEndPos then return end
	if prevRaw < FINISH_EPS_IN then
		-- Finish only if we've already moved or the budget is spent; otherwise
		-- ignore, so a stray click at the very start doesn't end the move instantly.
		if #committedLegs > 0 or remainingInches() <= 0 then
			finishMove(pc)
		end
		return
	end
	commitLeg(prevRaw, prevEndPos, prevTerrain)
end

-- RIGHT-click: undo the last leg (or cancel from the first).
local function stepBack(pc)
	if #history == 0 then
		cancelMove(pc)
		return
	end
	local s = table.remove(history)
	restoreFrom(s)
	msg(pc, "Stepped back.", COL_LEG)
end

-- Key 9: commit the current leg (if any) and finish.
local function finishNow(pc)
	if prevEndPos and prevRaw >= FINISH_EPS_IN and not commitLeg(prevRaw, prevEndPos, prevTerrain) then
		return   -- unaffordable step: stay in the move (commitLeg explained why)
	end
	finishMove(pc)
end

-- Key 3: switch between AUTO (terrain + enemy rules) and FREE (distance only).
local function toggleAutoMode(pc)
	autoMode = not autoMode
	prevTerrain = nil
	if autoMode then
		msg(pc, "Auto move: terrain costs, walls and enemy control range are applied.", COL_LEG)
	else
		msg(pc, "Free move: no terrain or enemy rules, distance only. Use 1/2 for any cost by hand. Press 3 for auto.", COL_TOUCH)
	end
end

-- Handle a number key. IMPORTANT: TTS can merge rapid same-key presses on the
-- number row into a single multi-digit number (two quick 1s arrive as 11), so
-- for the budget keys we DECOMPOSE the number into its digits and queue each one
-- (11 -> two -1; 12 -> -1 then +1). The tick loop applies the summed total, so
-- no press is lost no matter how fast you tap. 1 = -1", 2 = +1".
local function handleDigit(pc, number)
	if phase ~= PHASE_MOVE then return false end
	if controlColor and pc ~= controlColor then return false end
	-- Deliberate single-press commands.
	if number == 3 then
		toggleAutoMode(pc)
		return true
	elseif number == 9 then
		finishNow(pc)
		return true
	elseif number == 0 then
		cancelMove(pc)
		return true
	end
	local matched = false
	for d in tostring(number):gmatch("%d") do
		if d == "1" then adjustQueue = adjustQueue - 1; matched = true
		elseif d == "2" then adjustQueue = adjustQueue + 1; matched = true end
	end
	return matched
end

-- ----------------------------------------------------------------- wiring ----
-- Invisible catcher handler. altClick == true means a right-click (undo).
function moveCatcherClick(_, playerColor, altClick)
	if phase ~= PHASE_MOVE then return end
	if controlColor and playerColor ~= controlColor then return end
	if altClick then
		stepBack(playerColor)
	else
		-- Debounce accidental double-clicks (jittery mice): swallow a left-click that
		-- lands within CLICK_DEBOUNCE_SEC of the last accepted one so it can't eat an
		-- extra step. Intentional step/finish clicks are always well over this apart.
		local now = os.clock()
		if now - lastLeftClickAt < CLICK_DEBOUNCE_SEC then return end
		lastLeftClickAt = now
		advance(playerColor)
	end
end

-- Per-player XML catcher handler ("player_ui" mode). UI events pass (player,
-- mouseButton, id): "-1" left = step, "-2" right = undo, "-3" middle = ignored.
function moveCatcherUIClick(player, mouseButton, _id)
	if mouseButton == "-3" then return end
	moveCatcherClick(nil, player and player.color, mouseButton == "-2")
end

-- Cursor-follower button click (see followCursor): same as the catcher.
function moveFollowerClick(obj, playerColor, altClick)
	moveCatcherClick(obj, playerColor, altClick)
end

function moveScriptingButton(index, playerColor)
	handleDigit(playerColor, index == 10 and 0 or index)
end

-- Hotkey entry point (called on the HOVERED model by the global hotkey below).
function moveHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color) end
end

-- Dash is identical to Move but always starts from a fixed DASH_INCHES budget
-- instead of the model's Move stat.
function dashHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color, DASH_INCHES) end
end

-- Charge: Move stat + CHARGE_BONUS, may move within enemy control range.
function chargeHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color, nil, "charge") end
end

-- Per-action entry points for the global game-keys, called on the active-move
-- model. The +/-1" nudges only ADD to the per-tick queue (like the number keys),
-- so presses are coalesced and applied once per tick (no redraw-per-press cost),
-- yet each press is captured instantly (no number-row multi-digit input wait).
function moveAdjustPlus(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	adjustQueue = adjustQueue + 1
end

function moveAdjustMinus(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	adjustQueue = adjustQueue - 1
end

function moveFinishHotkey(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	finishNow(pc)
end

function moveCancelHotkey(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	cancelMove(pc)
end

function moveToggleRangeHotkey(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	toggleAutoMode(pc or controlColor)
end

-- Resolve the model a player is currently moving: prefer the active-move
-- registry (works even when the cursor is aimed away from it), fall back to the
-- hovered object.
local function moveAdjustDispatch(color, hovered, fn)
	local obj = nil
	local guid = Global.getVar("KT_MOVE_ACTIVE_" .. color)
	if type(guid) == "string" and guid ~= "" then obj = getObjectFromGUID(guid) end
	if obj == nil and hovered ~= nil and hovered.call ~= nil then obj = hovered end
	if obj ~= nil and obj.call ~= nil then obj.call(fn, { color = color }) end
end

function setupMoveTool()
	destroyOwnHelpers()
	self.addContextMenuItem("Move", function(pc)
		if phase == PHASE_IDLE then beginMove(pc) end
	end, false)
	self.addContextMenuItem("Dash", function(pc)
		if phase == PHASE_IDLE then beginMove(pc, DASH_INCHES) end
	end, false)
	self.addContextMenuItem("Charge", function(pc)
		if phase == PHASE_IDLE then beginMove(pc, nil, "charge") end
	end, false)
	-- Optional keyboard shortcuts. Registered ONCE globally (guarded via Global
	-- vars) so they aren't re-registered by every model; each callback starts the
	-- action on whatever model the player is HOVERING. Bind keys under
	-- Options -> Controls -> Game Keys ("KT: Move/Dash (hovered model)").
	if Global.getVar("KT_MOVE_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_HOTKEY", true)
		addHotkey("KT: Move (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("moveHotkeyTrigger", { color = color })
			end
		end, false)
	end
	if Global.getVar("KT_DASH_HOTKEY") ~= true then
		Global.setVar("KT_DASH_HOTKEY", true)
		addHotkey("KT: Dash (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("dashHotkeyTrigger", { color = color })
			end
		end, false)
	end
	if Global.getVar("KT_CHARGE_HOTKEY") ~= true then
		Global.setVar("KT_CHARGE_HOTKEY", true)
		addHotkey("KT: Charge (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("chargeHotkeyTrigger", { color = color })
			end
		end, false)
	end
	-- Per-action game-keys (instant, rebindable). They feed the SAME per-tick queue
	-- as the number keys and reach the active-move model via the registry, so
	-- binding them sidesteps the number row's built-in multi-digit input wait.
	if Global.getVar("KT_MOVE_PLUS_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_PLUS_HOTKEY", true)
		addHotkey("KT: Move +1 inch", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveAdjustPlus")
		end, false)
	end
	if Global.getVar("KT_MOVE_MINUS_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_MINUS_HOTKEY", true)
		addHotkey("KT: Move -1 inch", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveAdjustMinus")
		end, false)
	end
	if Global.getVar("KT_MOVE_FINISH_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_FINISH_HOTKEY", true)
		addHotkey("KT: Move finish", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveFinishHotkey")
		end, false)
	end
	if Global.getVar("KT_MOVE_CANCEL_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_CANCEL_HOTKEY", true)
		addHotkey("KT: Move cancel", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveCancelHotkey")
		end, false)
	end
	if Global.getVar("KT_MOVE_RANGE_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_RANGE_HOTKEY", true)
		addHotkey("KT: Move toggle auto / free", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveToggleRangeHotkey")
		end, false)
	end
end

function moveOnPickUp(playerColor)
	-- A manual pickup is NOT a cancel: tear down the preview/HUD/catcher quietly
	-- and leave the model where the player drops it (no snap-back, no callout).
	if phase ~= PHASE_IDLE then abortMove() end
end

local _move_prev_onLoad = onLoad
function onLoad(...)
	-- pcall-guard the host's onLoad: a broken host extender (e.g. a third-party
	-- KTUI / Command Node extender that errors inside its own refreshUI) must not
	-- abort loading and drop the Move tool. Our setup always runs; the host keeps
	-- whatever it managed to complete before the error.
	if _move_prev_onLoad then pcall(_move_prev_onLoad, ...) end
	setupMoveTool()
end

local _move_prev_onPickUp = onPickUp
function onPickUp(...)
	if _move_prev_onPickUp then _move_prev_onPickUp(...) end
	moveOnPickUp(...)
end

local _move_prev_onDestroy = onDestroy
function onDestroy(...)
	if _move_prev_onDestroy then pcall(_move_prev_onDestroy, ...) end
	-- Deleting the model mid-move: take the helper (and HUD row) with it.
	if phase ~= PHASE_IDLE then abortMove() end
end

local _move_prev_onScriptingButtonDown = onScriptingButtonDown
function onScriptingButtonDown(...)
	if _move_prev_onScriptingButtonDown then _move_prev_onScriptingButtonDown(...) end
	moveScriptingButton(...)
end

local _move_prev_onNumberTyped = onNumberTyped
function onNumberTyped(playerColor, number, alt)
	if phase ~= PHASE_IDLE and (not controlColor or playerColor == controlColor) then
		handleDigit(playerColor, number)
		return true
	end
	if _move_prev_onNumberTyped then return _move_prev_onNumberTyped(playerColor, number, alt) end
end

end)()
]=]

SPRINT_TOOL_CODE = [=[--[[ ============================================================================
  SPRINT MOVEMENT TOOL  (Proof of Concept, v2)
  For the Exodite Dragon Masters (Draconic Steeds) team.

  What a sprint is
  ----------------
  A sprint is up to two STRAIGHT legs with a SINGLE pivot between (or before)
  them. The straight distance travelled is capped at 9" total; pivots are free
  and limited to +/-45 degrees. Unlike the standard KT move tool, direction is
  locked to the model's facing and turns only happen at the one allowed pivot.

  Legal shapes
  ------------
    * move                      (one straight leg, < 9", no pivot)
    * move -> pivot -> move      (classic: turn once mid-sprint)
    * move -> pivot              (first leg used 8-9", no budget left to move on)
    * pivot -> move              (pivot BEFORE moving, then up to 9" straight)
  Only ONE pivot is ever allowed. Straight legs count toward the 9" budget
  (each rounded UP to the whole inch when spent); pivots cost nothing.

  Controls
  --------
  Number input works two ways, with NO key binding needed either way:
    * NUMPAD - TTS "scripting buttons" (which default to the numpad); these
      fire anywhere, even while aiming at the table.
    * Number ROW - via onNumberTyped, which fires while your pointer is over
      the model. During a sprint the invisible click catcher covers the travel
      corridor, so the row registers anywhere the model could move.
  While a sprint is active, for the driving player:
    1 = straight move            (first step only)
    2 = pivot from FRONT of base
    3 = pivot from CENTRE of base
    4 = pivot from BACK of base
    9 = confirm / finish straight, no (further) pivot
    0 = cancel the whole sprint  (any step)
  (9 and 0 are used for finish/cancel - kept apart from the 1-4 mode keys so
   they aren't hit by accident, matching the standard move tool.)
  Mouse (via an invisible click catcher pinned to the model):
    LEFT-click  = apply / commit the current step (and advance)
    RIGHT-click = step back one (undo), or cancel from the first step
  You aim with your pointer the whole time; the click is captured at your
  current aim point so the distance/angle you see is what you get.

  Straight steps support BACKWARD movement: drag the line behind the model to
  reverse. Backward is capped at 3" total for the whole sprint (forward still
  uses the separate 9" budget). Per the errata a sprint can't move BOTH forward
  and backward: the first straight leg that moves locks the direction, so if it
  went backward the second leg can only go backward (and vice versa).

  The model itself does NOT move mid-sprint: committed legs/pivots are shown as
  corridors + a ghost and the model lands in one go when the sprint finishes.
  So it can pivot "through" other models/terrain between the legs (Exodite FAQ)
  without having to be physically placed at the pivot point.

  Step flow
  ---------
    idle --Begin--> S1 --(straight)--> PIVOT --(pivot)--> S2 --(straight)--> done
                       \--(pivot first)------------------> S2 --------------> done
  * S1  : default straight; press 2/3/4 to make it a pivot, 1 to go back to
          straight. Left-click commits. If committed straight -> PIVOT step.
          If committed as a pivot (pivot-first) -> jumps straight to S2.
  * PIVOT: press 2/3/4 to choose the pivot anchor, drag to turn (+/-45deg).
          Left-click commits -> S2 (or finishes if <1" budget remains).
          Press 9 here to finish with NO pivot (just the first leg) - e.g. a
          short 2" straight shuffle and done.
  * S2  : straight only. Left-click (or 9) finishes. Right-click backs up.

  Preview
  -------
  Each straight leg is drawn as a corridor: a centre line plus two parallel
  edge lines offset by half the base width, showing the swept path of the base.
  A cyan ghost of the base (oval) is drawn at the destination, oriented to the
  final heading, so you can see exactly where the model lands.

  Injection-safe loading
  -----------------------
  This file can be APPENDED to a model that already has its own script (e.g. a
  KTUI mini) without breaking it:
    * onLoad / onPickUp / onScriptingButtonDown / onNumberTyped are CHAINED
      (host runs first).
    * It never WRITES self.script_state, so saved state (wounds, roles, base,
      etc.) is untouched. It only READS script_state to size the base ghost.
    * The click catcher is a transparent button pinned to the model, sized to
      just past the reach (not the whole table), and removed by its own
      click_function so it never calls clearButtons().
    * Globals it adds are uniquely named (setupSprintTool, sprintOnPickUp,
      sprintCatcherClick, sprintScriptingButton + chained handlers).

  Assumes 1 TTS unit = 1 inch (KT-UI table convention). Change UNITS_PER_INCH
  if your table scale differs. POC: uses Global vector lines, so run one sprint
  at a time.
============================================================================ ]]

-- ------------------------------------------------------------------ tuning ---
local MAX_INCHES     = 9        -- total straight distance cap
local MAX_PIVOT_DEG  = 45       -- max single turn, left or right
local MAX_BACK_INCHES = 3       -- total BACKWARD straight distance cap
local UNITS_PER_INCH = 1        -- world units per inch (KT-UI table = 1)

-- Click-catcher: a transparent button pinned to the model, covering ONLY the area
-- the model can actually travel this step -- a NARROW rectangle aligned to the
-- model's facing that runs the forward budget (+ margin) ahead and the backward
-- budget (+ margin) behind, base-width wide, centred on the committed sprint
-- point (the model itself stays put until the end). Because it is a button ON
-- the model, hovering it counts as hovering the model, so the number ROW
-- (onNumberTyped) works across the reach with NO key binding. It locks only
-- this slim corridor, not a big disc over the whole table. It is rebuilt ONLY
-- when the reach/committed point changes (a leg is committed or a step-back
-- happens), NOT every frame -- so no lag.
local CATCHER_MARGIN_IN    = 2           -- inches of catch area past the reach (~1" felt short at 1)
local CATCHER_SIDE_MARGIN_IN = 2.5       -- inches of catch area either side of the base (corridor width)
-- button-units per inch. TUNING KNOB: raise = bigger catcher, lower = smaller.
-- (14000/9 rendered ~2-3x too wide -- 30" for a ~10" reach; ~450 targets it.)
local CATCHER_UNITS_PER_IN = 450

-- Leap (Exodite special move): reposition the base freely by aiming, with FREE
-- 360 rotation, clamped so ANY part of the base stays within MAX_LEAP_INCHES of
-- ANY part of the original footprint (edge-to-edge gap). Rotation is STEPPED:
-- each tap of 1/2 (numpad OR number row) turns the base LEAP_ROT_STEP degrees.
-- Taps are BATCHED: every tap adds/subtracts one step to a pending counter that
-- is flushed to curHeading on the next preview tick, so rapid taps within a
-- frame all count (n taps = n steps) instead of being swallowed. This keeps the
-- turn smooth regardless of how fast you tap.
local MAX_LEAP_INCHES   = 1     -- max edge-to-edge gap from the original base
local LEAP_ROT_STEP     = 5     -- degrees turned per 1/2 tap (numpad or number row)
local LEAP_STEPS        = 32    -- oval perimeter samples for the gap clamp

-- Pivot/Turn aiming: how far past +/-45deg the pointer may stray before the
-- ghost hides (so aiming behind the model doesn't snap to a weird 45deg turn).
local PIVOT_AIM_TOL = 22        -- degrees of tolerance outside the turn cone

-- Live distance/angle readout drawn as a 3DText object near the ghost.
local READOUT_FONT  = 70        -- font size of the readout text

-- Default base footprint (mm), used only when a model exposes NO base metadata.
-- Long axis (z) runs along the model's facing. The tool prefers each model's
-- ACTUAL base: KTUI script_state.base, then datacard GMNotes "Base", then the
-- physical footprint (so models with different base sizes all work).
local DEF_BASE_MM_LONG = 75     -- oval length (front-to-back), mm
local DEF_BASE_MM_WIDE = 42     -- oval width (side-to-side), mm
local BASE_MM_LONG   = DEF_BASE_MM_LONG
local BASE_MM_WIDE   = DEF_BASE_MM_WIDE
local MM_TO_INCH     = 0.0393701

-- Baseline facing offset (degrees) added to a KTUI mini's transform-forward.
-- The common/correct Exodite sculpts run head-first at 0, so the default is 0.
-- Mirrored/alternate models come out reversed -- the player flips them with the
-- "Rotate base 90" menu item, which stores a per-model kt_front (e.g. 180) that
-- is ADDED to this. Plain objects (no KTUI base) always use 0.
local KTUI_FACING_OFFSET = 0

-- Drawing
local PREVIEW_HZ     = 60       -- preview / rotation refresh rate (Hz)
local LINE_HEIGHT    = 0.20     -- how high above the base to draw the preview
local LINE_THICKNESS = 0.12
local COL_LEG        = { 0.20, 0.85, 0.30 }  -- active leg / corridor (green)
local COL_LEG_DONE   = { 0.12, 0.45, 0.18 }  -- already-committed legs (dim)
local COL_PIVOT      = { 1.00, 0.75, 0.10 }  -- amber pivot marker / prompts
local COL_LIMIT      = { 0.55, 0.55, 0.55 }  -- grey +/-45 guide lines
local COL_GHOST      = { 0.30, 0.90, 1.00 }  -- cyan destination footprint
local COL_ORIG       = { 0.55, 0.55, 0.55 }  -- grey original footprint (Leap)

-- --------------------------------------------------------------- constants ---
local PHASE_IDLE  = "idle"
local PHASE_S1    = "s1"        -- first step: straight OR pivot (mode-selectable)
local PHASE_PIVOT = "pivot"     -- middle step: pivot only
local PHASE_S2    = "s2"        -- last step: straight only
local PHASE_LEAP  = "leap"      -- Exodite Leap: free reposition + free rotate

-- ------------------------------------------------------------------- state ---
local phase        = PHASE_IDLE
local controlColor = nil        -- player driving the current sprint

-- committed cumulative transform (updated as each step is applied)
local startY       = 0          -- model Y (kept constant)
local startPos     = nil        -- where the sprint began (for cancel restore)
local startHeading = nil        -- visual heading at the start (for cancel restore)
local curPos       = nil        -- Vector, committed planar position
local curHeading   = 0          -- committed heading (degrees)
local spentInches  = 0          -- straight budget already used (rounded up)
local backSpent    = 0          -- BACKWARD straight distance used (raw inches)
local rawStraight  = 0          -- exact straight distance travelled (for readout)
local facingOffset = 0          -- deg added to transform-forward -> visual facing
local committedLegs = {}         -- { {a=,b=,heading=}, ... } straight corridors
local legDir       = 0          -- direction lock: 0 = none yet, 1 = forward only, -1 = backward only

-- current step's selected mode
--   S1:    "straight" | "pivotFront" | "pivotCenter" | "pivotBack"
--   PIVOT: pivotOrigin is used instead ("front" | "center" | "back")
local s1Mode       = "straight"
local pivotOrigin  = "center"
local turnOnly     = false      -- "Turn" action: a single pivot, no movement
local history      = {}

-- Leap state (Exodite special move)
local leapOrig        = nil     -- original planar centre {x,z} (fixed anchor)
local leapOrigHeading = 0       -- original heading (the footprint doesn't turn)
local leapOrigPts     = nil     -- cached original oval perimeter points
local leapPendingRot  = 0       -- net rotation steps tapped since the last tick
                                -- (+ = clockwise, - = anticlockwise); flushed in tick()

-- Live readout (distance/angle) shown as a screen-space HUD (Global.UI), shared
-- with the Move tool via the same ktmove_hud container, so it never occludes
-- terrain and always renders top-centre in the driving player's colour.
local readoutText    = nil      -- text to show this tick (nil = hide)
local readoutPos     = nil      -- world {x,z} of the measurement (unused by the HUD)

-- live preview cache (refreshed every tick; used by commit/confirm)
local prevStraight = 0          -- signed inches of the active straight leg
local prevEndPos   = nil        -- Vector end of the active preview
local prevHeading  = 0          -- heading at the end of the active preview

local loopHandle    = nil
local lastReport    = nil
local catcherActive = false
local catcherTooltip = nil       -- tooltip for the current catcher (varies by Sprint/Turn/Leap)
local lastCatcherKey = nil       -- guard: only rebuild the catcher when its shape/placement changes
local syncCatcher                -- fwd decl; defined with the catcher, called from tick()
local applyToModel               -- fwd decl; places the model at the final sprint result

-- --------------------------------------------------------------- utilities ---
local function toUnits(inches) return inches * UNITS_PER_INCH end
local function toInches(units) return units / UNITS_PER_INCH end

-- Ceil inches to the 1-decimal precision the HUD shows. The readout and the
-- whole-inch charge (spentInches ceil) are both CEILINGS -- just at different
-- accuracy (1 vs 0 decimals) -- so they always agree and never grant free
-- movement. The tiny epsilon only absorbs float noise on a clean whole value.
-- (Backward travel is raw-tracked/capped, so it keeps its raw readout.)
local function ceilToShown(inches) return math.ceil((inches - 1e-6) * 10) / 10 end

-- Heading (degrees) of a planar vector, matching TTS yaw: forward = (sin,0,cos)
local function headingOf(x, z) return math.deg(math.atan2(x, z)) end

-- Unit planar direction for a given heading (degrees)
local function dirFromHeading(h)
	local r = math.rad(h)
	return { x = math.sin(r), z = math.cos(r) }
end

-- Normalise an angle difference into [-180, 180]
local function wrap180(a) return (a + 180) % 360 - 180 end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local function msg(pc, text, col)
	if pc and Player[pc] then Player[pc].broadcast(text, col or { 1, 1, 1 }) end
end

-- Active-sprint registry: one Global var per player colour holding the GUID of
-- the model that player is currently sprinting (or "" for none), so the mode /
-- rotate / finish / cancel game-keys can reach that model even when the cursor
-- is aimed at the table, past the click catcher. PRIMITIVE strings only (a table
-- stored via Global.setVar is owned by the creating script and crashes another
-- model's script on re-store); strings copy safely across scripts.
local function setActiveSprint(pc, on)
	if not pc then return end
	local key = "KT_SPRINT_ACTIVE_" .. pc
	if on then
		Global.setVar(key, self.getGUID())
	elseif Global.getVar(key) == self.getGUID() then
		Global.setVar(key, "")
	end
end

-- Is this player currently acting on THIS model? (used to gate "Begin")
local function isTargeted(playerColor, hoveredObject)
	if hoveredObject == self then return true end
	local p = Player[playerColor]
	if not p then return false end
	for _, o in ipairs(p.getSelectedObjects() or {}) do
		if o == self then return true end
	end
	return false
end

-- ---------------------------------------------------------------- base dims --
-- Figure out the model's ACTUAL base so the ghost + corridor match it (and so
-- future models with different bases just work). Tries, in order:
--   1) KTUI live state:  script_state.base = { x = width, z = length } (mm)
--   2) datacard GMNotes: "Base" = "LxW" (oval) or a number (round), in mm
--   3) physical footprint: getBoundsNormalized() (world inches -> mm)
--   4) the DEF_BASE_MM_* fallback.
-- Only KTUI state (1) also applies the mesh-facing offset (see above).
local function parseBaseString(s)
	-- "75x42" / "75 x 42" -> length 75, width 42 ; a lone number -> round base.
	local a, b = tostring(s):match("(%d+%.?%d*)%s*[xX]%s*(%d+%.?%d*)")
	if a and b then return tonumber(a), tonumber(b) end
	local n = tonumber(s)
	if n then return n, n end
	return nil, nil
end

local function refreshBaseDims()
	BASE_MM_LONG, BASE_MM_WIDE = DEF_BASE_MM_LONG, DEF_BASE_MM_WIDE
	facingOffset = 0

	-- 1) KTUI live state.
	local ss = self.script_state
	if ss and ss ~= "" then
		local ok, data = pcall(function() return JSON.decode(ss) end)
		if ok and type(data) == "table" and type(data.base) == "table" then
			local bx = tonumber(data.base.x)   -- width  (side-to-side)
			local bz = tonumber(data.base.z)   -- length (front-to-back)
			if bx and bx > 0 and bz and bz > 0 then
				BASE_MM_WIDE, BASE_MM_LONG = math.min(bx, bz), math.max(bx, bz)
				-- Facing = transform-forward + KTUI_FACING_OFFSET (default 0, i.e.
				-- correct sculpts run head-first) + a per-model kt_front offset
				-- (0/90/180/270, cycled by the "Rotate base 90" menu item) that
				-- corrects mirrored/alternate sculpts so Sprint/Turn/Leap don't run
				-- tail-first. Absent kt_front = 0 = no change.
				local ktf = tonumber(data.kt_front) or 0
				facingOffset = KTUI_FACING_OFFSET + ktf
				-- The ghost + corridor always run long-along-heading (an oval's
				-- front is on its long axis), so LONG/WIDE come from max/min rather
				-- than x/z: "Rotate base 90" swaps x/z in state, while the command
				-- node sets an arbitrary kt_front from its own heading without
				-- swapping, so x/z can't tell which one runs along the front.
				return
			end
		end
	end

	-- 2) datacard GMNotes "Base".
	local gmOk, gm = pcall(function() return self.getGMNotes() end)
	if gmOk and gm and gm ~= "" then
		local ok, data = pcall(function() return JSON.decode(gm) end)
		if ok and type(data) == "table" and data.Base ~= nil then
			local L, W = parseBaseString(data.Base)
			if L and W and L > 0 and W > 0 then
				BASE_MM_LONG, BASE_MM_WIDE = L, W
				return
			end
		end
	end

	-- 3) physical footprint (adapts to any model's real size).
	local bOk, b = pcall(function() return self.getBoundsNormalized() end)
	if bOk and b and b.size and b.size.x > 0 and b.size.z > 0 then
		BASE_MM_WIDE = b.size.x / MM_TO_INCH
		BASE_MM_LONG = b.size.z / MM_TO_INCH
	end
end

local function halfLong() return (BASE_MM_LONG * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function halfWide() return (BASE_MM_WIDE * 0.5) * MM_TO_INCH * UNITS_PER_INCH end

-- --------------------------------------------------------------- geometry ----
local function remainingInches() return math.max(0, MAX_INCHES - spentInches) end

-- Remaining budget usable in each direction, honouring the errata lock: a
-- sprint can't mix forward and backward legs, so once a straight leg has moved
-- one way the other direction's budget is 0.
local function fwdAvail()
	if legDir < 0 then return 0 end
	return remainingInches()
end
local function backAvail()
	if legDir > 0 then return 0 end
	return math.max(0, MAX_BACK_INCHES - backSpent)
end

-- Straight leg preview from curPos along curHeading toward the pointer. Allows
-- BACKWARD movement (negative projection); magnitude clamped to the remaining
-- budget in the allowed direction(s). Returns signed inches, the end Vector,
-- and the (unchanged) heading.
local function straightPreview(pointer)
	local fdir  = dirFromHeading(curHeading)
	local px, pz = pointer.x - curPos.x, pointer.z - curPos.z
	local proj  = px * fdir.x + pz * fdir.z          -- signed world units
	local remFwdU  = toUnits(fwdAvail())
	local remBackU = toUnits(backAvail())
	local d        = clamp(proj, -remBackU, remFwdU)
	local endPos = { x = curPos.x + fdir.x * d, y = curPos.y, z = curPos.z + fdir.z * d }
	return toInches(d), endPos, curHeading
end

-- The fixed anchor point of a pivot for a given origin, at (pos, heading).
local function pivotAnchor(origin, pos, heading)
	local fdir = dirFromHeading(heading)
	local hl   = halfLong()
	if origin == "front" then
		return { x = pos.x + fdir.x * hl, z = pos.z + fdir.z * hl }
	elseif origin == "back" then
		return { x = pos.x - fdir.x * hl, z = pos.z - fdir.z * hl }
	end
	return { x = pos.x, z = pos.z }                  -- centre
end

-- Pivot preview: turn the facing toward the pointer, clamped to +/-45deg,
-- rotating about the chosen anchor. Aiming works in TWO cones: the FRONT cone
-- aims the front of the base at the pointer (normal turn); the BACK cone aims
-- the REAR of the base at the pointer (inverse turn), so pointing behind the
-- model turns it toward you instead of snapping to max. Between the cones (the
-- sides) there is no valid aim. Returns new heading, new centre Vector, the
-- anchor point, the signed turn delta, and whether the aim is valid.
local function pivotPreview(pointer, origin, pos, heading)
	local anchor  = pivotAnchor(origin, pos, heading)
	local desired = headingOf(pointer.x - anchor.x, pointer.z - anchor.z)
	local raw     = wrap180(desired - heading)          -- front-aim angle
	local rawBack = wrap180(raw - 180)                  -- rear-aim angle
	local base, valid
	if math.abs(raw) <= MAX_PIVOT_DEG + PIVOT_AIM_TOL then
		base, valid = raw, true                         -- front cone: aim the front
	elseif math.abs(rawBack) <= MAX_PIVOT_DEG + PIVOT_AIM_TOL then
		base, valid = rawBack, true                     -- back cone: aim the rear (inverse)
	else
		base, valid = 0, false                          -- side dead zone: no aim
	end
	local delta   = clamp(base, -MAX_PIVOT_DEG, MAX_PIVOT_DEG)
	local newH    = heading + delta
	local nfd     = dirFromHeading(newH)
	local hl      = halfLong()
	local newPos
	if origin == "front" then
		newPos = { x = anchor.x - nfd.x * hl, y = pos.y, z = anchor.z - nfd.z * hl }
	elseif origin == "back" then
		newPos = { x = anchor.x + nfd.x * hl, y = pos.y, z = anchor.z + nfd.z * hl }
	else
		newPos = { x = pos.x, y = pos.y, z = pos.z }
	end
	return newH, newPos, anchor, delta, valid
end

-- --------------------------------------------------------------------- leap ---
-- Sample the model's oval base perimeter (planar {x,z}) at a centre/heading.
-- Used to measure the edge-to-edge gap for the Leap clamp.
local function ovalPerimeter(cx, cz, heading, steps)
	local aLong = halfLong()
	local bWide = halfWide()
	local fdir  = dirFromHeading(heading)
	local sdir  = dirFromHeading(heading + 90)
	local pts = {}
	for i = 0, steps - 1 do
		local t  = (i / steps) * 2 * math.pi
		local fl = aLong * math.cos(t)
		local sl = bWide * math.sin(t)
		pts[#pts + 1] = {
			x = cx + fdir.x * fl + sdir.x * sl,
			z = cz + fdir.z * fl + sdir.z * sl,
		}
	end
	return pts
end

-- Smallest distance between two sampled perimeters (world units). Once the two
-- ovals separate this equals the edge-to-edge gap; while overlapping it stays
-- near zero, which is fine for the clamp (overlap is always a legal Leap).
local function minPerimeterGap(ptsA, ptsB)
	local best = math.huge
	for _, a in ipairs(ptsA) do
		for _, b in ipairs(ptsB) do
			local dx, dz = a.x - b.x, a.z - b.z
			local d2 = dx * dx + dz * dz
			if d2 < best then best = d2 end
		end
	end
	return math.sqrt(best)
end

-- Clamp a desired Leap centre so the base's edge stays within MAX_LEAP_INCHES of
-- the original footprint. The ghost slides along the original->pointer line: if
-- the far end is legal it's used as-is, otherwise a binary search finds the
-- furthest legal point on that line for the current (ghost) heading.
local function clampLeapPos(desired, heading)
	local dx = desired.x - leapOrig.x
	local dz = desired.z - leapOrig.z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 1e-6 then
		return { x = leapOrig.x, y = startY, z = leapOrig.z }
	end
	local ux, uz = dx / dist, dz / dist
	local maxGapU = toUnits(MAX_LEAP_INCHES)
	local function gapAt(d)
		local cx, cz = leapOrig.x + ux * d, leapOrig.z + uz * d
		return minPerimeterGap(leapOrigPts, ovalPerimeter(cx, cz, heading, LEAP_STEPS))
	end
	if gapAt(dist) <= maxGapU then
		return { x = desired.x, y = startY, z = desired.z }
	end
	local lo, hi = 0, dist
	for _ = 1, 24 do
		local mid = (lo + hi) * 0.5
		if gapAt(mid) <= maxGapU then lo = mid else hi = mid end
	end
	return { x = leapOrig.x + ux * lo, y = startY, z = leapOrig.z + uz * lo }
end

-- ----------------------------------------------------------------- drawing ---
local function line(a, b, color, thick)
	local ay = (a.y or curPos.y) + LINE_HEIGHT
	local by = (b.y or curPos.y) + LINE_HEIGHT
	return {
		points    = { { a.x, ay, a.z }, { b.x, by, b.z } },
		color     = color,
		thickness = thick or LINE_THICKNESS,
	}
end

-- Corridor for a straight leg: centre line + two parallel edges offset by half
-- the base width, showing the swept path of the base.
local function appendCorridor(out, a, b, heading, color)
	local side = dirFromHeading(heading + 90)
	local hw   = halfWide()
	local aL = { x = a.x + side.x * hw, y = a.y, z = a.z + side.z * hw }
	local bL = { x = b.x + side.x * hw, y = b.y, z = b.z + side.z * hw }
	local aR = { x = a.x - side.x * hw, y = a.y, z = a.z - side.z * hw }
	local bR = { x = b.x - side.x * hw, y = b.y, z = b.z - side.z * hw }
	table.insert(out, line(a, b, color))
	table.insert(out, line(aL, bL, color, LINE_THICKNESS * 0.7))
	table.insert(out, line(aR, bR, color, LINE_THICKNESS * 0.7))
end

-- Grey full-range straight guide: the swept corridor of the base over the whole
-- reachable straight distance - the two base SIDES (no centre line) plus a
-- half-oval cap of the base at EACH end (forward tip and backward tip), so you
-- can see exactly how far the base reaches either way.
local function appendRangeGuide(out, pos, heading, fwdInches, backInches, color)
	local fdir = dirFromHeading(heading)
	local side = dirFromHeading(heading + 90)
	local hw   = halfWide()
	local aL   = halfLong()
	local f    = toUnits(fwdInches)
	local b    = toUnits(backInches)
	local cf   = { x = pos.x + fdir.x * f, z = pos.z + fdir.z * f }   -- centre at max forward
	local cb   = { x = pos.x - fdir.x * b, z = pos.z - fdir.z * b }   -- centre at max backward
	local thin = LINE_THICKNESS * 0.6
	local y    = pos.y + LINE_HEIGHT
	-- Left / right swept edges (base sides).
	table.insert(out, line({ x = cb.x + side.x * hw, y = pos.y, z = cb.z + side.z * hw },
	                       { x = cf.x + side.x * hw, y = pos.y, z = cf.z + side.z * hw }, color, thin))
	table.insert(out, line({ x = cb.x - side.x * hw, y = pos.y, z = cb.z - side.z * hw },
	                       { x = cf.x - side.x * hw, y = pos.y, z = cf.z - side.z * hw }, color, thin))
	-- Half-oval cap of the base at each end (t sweeps 180deg through the tip).
	local steps = 20
	local function cap(centre, tStart)
		local pts = {}
		for i = 0, steps do
			local t  = tStart + (i / steps) * math.pi
			local fl = aL * math.cos(t)
			local sl = hw * math.sin(t)
			pts[#pts + 1] = { centre.x + fdir.x * fl + side.x * sl, y, centre.z + fdir.z * fl + side.z * sl }
		end
		table.insert(out, { points = pts, color = color, thickness = thin })
	end
	if f > 1e-3 then cap(cf, -math.pi / 2) end   -- forward half (front tip)
	if b > 1e-3 then cap(cb,  math.pi / 2) end   -- rear half (back tip)
end

-- Grey reachable cone (a "range map"): the sector the base's front tip can reach
-- by pivoting up to +/-spanDeg and then spending the remaining straight budget.
-- Drawn as an outer arc plus the two side edges from the model centre.
local function appendReachCone(out, pos, heading, spanDeg, radiusInches, color)
	local r = toUnits(radiusInches)
	local y = (pos.y or curPos.y) + LINE_HEIGHT
	local steps = 28
	local arc = {}
	for i = 0, steps do
		local h = heading - spanDeg + (2 * spanDeg) * (i / steps)
		local d = dirFromHeading(h)
		arc[#arc + 1] = { pos.x + d.x * r, y, pos.z + d.z * r }
	end
	table.insert(out, { points = arc, color = color, thickness = LINE_THICKNESS * 0.6 })
	local dL = dirFromHeading(heading - spanDeg)
	local dR = dirFromHeading(heading + spanDeg)
	table.insert(out, { points = { { pos.x, y, pos.z }, { pos.x + dL.x * r, y, pos.z + dL.z * r } }, color = color, thickness = LINE_THICKNESS * 0.6 })
	table.insert(out, { points = { { pos.x, y, pos.z }, { pos.x + dR.x * r, y, pos.z + dR.z * r } }, color = color, thickness = LINE_THICKNESS * 0.6 })
end

-- Pivot helper: a small cross drawn at the pivot anchor point. (The allowed
-- turn range is shown separately by the grey reach cone.)
local function appendPivotGuides(out, anchor, heading, y)
	local m = 0.35
	table.insert(out, line({ x = anchor.x - m, y = y, z = anchor.z }, { x = anchor.x + m, y = y, z = anchor.z }, COL_PIVOT))
	table.insert(out, line({ x = anchor.x, y = y, z = anchor.z - m }, { x = anchor.x, y = y, z = anchor.z + m }, COL_PIVOT))
end

-- Closed oval outline (the base) centred at (cx,cy,cz), long axis along heading.
local function appendGhost(out, cx, cy, cz, heading, color)
	local aLong = halfLong()
	local bWide = halfWide()
	local fdir  = dirFromHeading(heading)
	local sdir  = dirFromHeading(heading + 90)
	local pts, steps = {}, 40
	for i = 0, steps do
		local t  = (i / steps) * 2 * math.pi
		local fl = aLong * math.cos(t)
		local sl = bWide * math.sin(t)
		table.insert(pts, {
			cx + fdir.x * fl + sdir.x * sl,
			cy + LINE_HEIGHT,
			cz + fdir.z * fl + sdir.z * sl,
		})
	end
	table.insert(out, { points = pts, color = color or COL_GHOST, thickness = LINE_THICKNESS * 0.8 })

	-- Front marker: a small chevron ">" at the front edge, pointing along the
	-- heading, so the model's facing (and any rotation) is easy to read.
	local col = color or COL_GHOST
	local m   = math.max(0.18, math.min(aLong, bWide) * 0.55)
	local fex = cx + fdir.x * aLong           -- centre of the front edge
	local fez = cz + fdir.z * aLong
	local y   = cy + LINE_HEIGHT
	local apex  = { fex + fdir.x * m, y, fez + fdir.z * m }
	local barbL = { fex + sdir.x * m * 0.8, y, fez + sdir.z * m * 0.8 }
	local barbR = { fex - sdir.x * m * 0.8, y, fez - sdir.z * m * 0.8 }
	table.insert(out, { points = { barbL, apex, barbR }, color = col, thickness = LINE_THICKNESS })
end

-- Draw everything: committed legs (dim) + the active preview + the end ghost.
local function redraw(active, endPos, endHeading)
	local lines = {}
	for _, leg in ipairs(committedLegs) do
		appendCorridor(lines, leg.a, leg.b, leg.heading, COL_LEG_DONE)
	end
	-- The model stays at its start until the sprint ends, so mark the committed
	-- mid-sprint footprint (where the pivot / second leg starts from).
	if (phase == PHASE_PIVOT or phase == PHASE_S2) and not turnOnly then
		appendGhost(lines, curPos.x, curPos.y, curPos.z, curHeading, COL_LEG_DONE)
	end
	for _, l in ipairs(active or {}) do table.insert(lines, l) end
	if endPos then
		appendGhost(lines, endPos.x, endPos.y or curPos.y, endPos.z, endHeading)
	end
	Global.setVectorLines(lines)
end

local function clearPreview() Global.setVectorLines({}) end

-- --------------------------------------------------------- distance readout --
-- The live distance/angle is shown as a screen-space HUD in the Global UI
-- instead of a world-space 3DText, so terrain never hides it. The Global UI is
-- SHARED (Chapter Tactics' fr_info_panel, the Move tool's HUD, etc.), so we
-- APPEND our container (id ktmove_hud) to whatever UI already exists and reuse
-- it if present -- we never clobber the rest. The Move tool builds the EXACT
-- same container, so the two tools share one HUD. Per-row updates use
-- setAttribute/setValue, which don't replace the UI.
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }

local function hudColorHex(c)
	local col = Color.fromString(c)
	if not col then return "#FFFFFF" end
	-- Lighten toward white so darker player colours stay readable via the outline.
	col = col:lerp(Color.White, 0.25)
	return "#" .. col:toHex(false)
end

local function buildHudXml()
	-- Bare outlined text per colour (no background box, so it hugs the value and
	-- can't stretch). The layout forces each text to the container width and
	-- centres it, so it always renders (a width-less Text can collapse to nothing).
	local rows = ""
	for _, c in ipairs(HUD_COLORS) do
		rows = rows .. string.format(
			'<Text id="ktmove_txt_%s" active="false" color="%s" fontSize="26" '
			.. 'fontStyle="Bold" alignment="Center" preferredHeight="32" '
			.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false"> </Text>', c, hudColorHex(c))
	end
	return '<Panel id="ktmove_hud" active="true" rectAlignment="UpperCenter" '
		.. 'width="600" height="120" offsetXY="0 -80" color="#00000000" raycastTarget="false">'
		.. '<VerticalLayout childAlignment="UpperCenter" childForceExpandWidth="true" '
		.. 'childForceExpandHeight="false" spacing="2" raycastTarget="false">'
		.. rows
		.. '</VerticalLayout></Panel>'
end

-- Ensure our HUD container exists in the (possibly shared) Global UI WITHOUT
-- wiping anything else already there. Called on begin (once), not per frame.
local function ensureHud()
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find("ktmove_hud", 1, true) then return end
	pcall(function() Global.UI.setXml(cur .. buildHudXml()) end)
end

local function hudShow(color, text)
	if not color then return end
	pcall(function()
		Global.UI.setAttribute("ktmove_txt_" .. color, "active", "true")
		Global.UI.setValue("ktmove_txt_" .. color, text or " ")
	end)
end

local function hudHide(color)
	if not color then return end
	pcall(function()
		Global.UI.setAttribute("ktmove_txt_" .. color, "active", "false")
		Global.UI.setValue("ktmove_txt_" .. color, " ")
	end)
end

-- Injection-safe wrappers so the begin/finish/cancel call sites read the same as
-- before but now drive the shared screen-space HUD.
local function ensureDistText()
	ensureHud()
end

local function updateDistText()
	if readoutText then
		hudShow(controlColor, readoutText)
	else
		hudHide(controlColor)
	end
end

local function destroyDistText()
	hudHide(controlColor)
end

-- ------------------------------------------------------------- update loop ---
-- Grey reach cones from a pivot anchor: pivot +/-45, then spend the remaining
-- straight budget forward and/or backward. A direction the lock has ruled out
-- (or with no budget left) gets no cone.
local function appendPivotReach(out, anchor)
	local fdir = dirFromHeading(curHeading)
	local anchorFwdU = (anchor.x - curPos.x) * fdir.x + (anchor.z - curPos.z) * fdir.z
	local fwd, back = fwdAvail(), backAvail()
	if fwd > 0 then
		appendReachCone(out, anchor, curHeading, MAX_PIVOT_DEG,
			fwd + toInches(halfLong() - anchorFwdU), COL_LIMIT)
	end
	if back > 0 then
		appendReachCone(out, anchor, curHeading + 180, MAX_PIVOT_DEG,
			back + toInches(halfLong() + anchorFwdU), COL_LIMIT)
	end
end
local function s1Origin()
	if s1Mode == "pivotFront" then return "front" end
	if s1Mode == "pivotBack" then return "back" end
	return "center"
end

local function tick()
	if phase == PHASE_IDLE or not controlColor then return end
	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	syncCatcher()   -- match the catch area to the current step's reach (no-op unless it changed)

	local active = {}
	local endPos, endHeading
	readoutText, readoutPos = nil, nil

	if phase == PHASE_S1 and s1Mode == "straight" then
		-- Grey full-range guide: the whole straight budget you could still spend.
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		local d, e, h = straightPreview(pointer)
		prevStraight, prevEndPos, prevHeading = d, e, h
		appendCorridor(active, curPos, e, h, COL_LEG)
		endPos, endHeading = e, h
		readoutText = string.format('%.1f"', (d >= 0) and ceilToShown(d) or math.abs(d)) .. (d < 0 and " back" or "")
		readoutPos  = { x = (curPos.x + e.x) * 0.5, y = curPos.y, z = (curPos.z + e.z) * 0.5 }

	elseif phase == PHASE_S1 then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, s1Origin(), curPos, curHeading)
		-- Grey reachable cones from the pivot anchor (moves with the mode): pivot
		-- +/-45, then spend the straight budget FORWARD or BACKWARD.
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
		else
			prevEndPos = nil   -- side dead zone: hide ghost, block commit
		end

	elseif phase == PHASE_PIVOT then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, pivotOrigin, curPos, curHeading)
		-- Reach cones from the pivot anchor (moves with the chosen mode): forward
		-- and/or backward, only in the direction(s) the lock still allows.
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
		else
			prevEndPos = nil   -- side dead zone: hide ghost, block commit
		end

	elseif phase == PHASE_S2 then
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		local d, e, h = straightPreview(pointer)
		prevStraight, prevEndPos, prevHeading = d, e, h
		appendCorridor(active, curPos, e, h, COL_LEG)
		endPos, endHeading = e, h
		readoutText = string.format('%.1f"', (d >= 0) and ceilToShown(d) or math.abs(d)) .. (d < 0 and " back" or "")
		readoutPos  = { x = (curPos.x + e.x) * 0.5, y = curPos.y, z = (curPos.z + e.z) * 0.5 }

	elseif phase == PHASE_LEAP then
		-- Rotation is STEPPED and BATCHED: handleDigit only accumulates taps into
		-- leapPendingRot; we flush the whole batch to curHeading ONCE here so any
		-- number of taps landing between two ticks all register (n taps = n steps).
		if leapPendingRot ~= 0 then
			curHeading = curHeading + leapPendingRot * LEAP_ROT_STEP
			leapPendingRot = 0
		end
		-- Here we just clamp the aimed position to the current heading and preview.
		local pos = clampLeapPos(pointer, curHeading)
		prevStraight, prevEndPos, prevHeading = 0, pos, curHeading
		-- Grey ghost = original footprint (the 1" anchor); cyan = destination.
		appendGhost(active, leapOrig.x, startY, leapOrig.z, leapOrigHeading, COL_ORIG)
		endPos, endHeading = pos, curHeading
	end

	redraw(active, endPos, endHeading)
	updateDistText()
end

local function startLoop()
	if loopHandle then return end
	loopHandle = Wait.time(tick, 1 / PREVIEW_HZ, -1)
end

local function stopLoop()
	if loopHandle then
		Wait.stop(loopHandle)
		loopHandle = nil
	end
end

-- --------------------------------------------------------- click catcher ----
-- A static transparent RECTANGLE button on the model, aligned to the sprint's
-- CURRENT heading and sized to the area the base can actually travel THIS step:
-- the forward budget (+ margin) ahead and the backward budget (+ margin) behind,
-- only a base-width-ish corridor wide (pivot steps use a square over the swing).
-- LEFT-click = apply, RIGHT-click = back. Because it is a button ON the model,
-- hovering it counts as hovering the model, so the number ROW works with no
-- binding. It is rebuilt only when the reach or the sprint's committed position/
-- heading changes (a leg commits / step-back), never per frame -- so no lag.
--
-- The model itself stays put until the sprint finishes (so it can "pivot
-- through" other models/terrain mid-sprint). The button therefore can't simply
-- ride along at the model's origin: it is placed at the committed sprint point
-- (curPos/curHeading) via TTS's own positionToLocal, and its rotation is derived
-- from the SAME conversion, so position and rotation always agree on the local
-- frame (no hand-rolled axis math that can come out mirrored).

-- Remove every catcher button currently on the model (high->low: removeButton
-- reshuffles indices, so removing while iterating by index can skip one).
local function clearCatcherButtons()
	local idx = {}
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "sprintCatcherClick" then idx[#idx + 1] = b.index end
	end
	table.sort(idx, function(a, b) return a > b end)
	for _, i in ipairs(idx) do self.removeButton(i) end
end

-- Forward / backward reach (inches) of the catch rectangle for a STRAIGHT step:
-- the remaining forward / backward budget (honouring the direction lock) +
-- margin, each floored so a nearly-spent sprint still has a clickable area.
local function catcherReach()
	local fwd  = fwdAvail() + CATCHER_MARGIN_IN
	local back = backAvail() + CATCHER_MARGIN_IN
	if fwd  < 3 then fwd  = 3 end
	if back < 2 then back = 2 end
	return fwd, back
end

-- Does the CURRENT step aim a PIVOT (needs the wide +/-45 front/rear swing area)
-- rather than a straight leg (narrow forward/back corridor)? True for the pivot
-- step and for step 1 when its mode is a pivot.
local function catcherIsPivot()
	if phase == PHASE_PIVOT then return true end
	if phase == PHASE_S1 and s1Mode ~= "straight" then return true end
	return false
end

-- Half-span (inches) of the centred square used while aiming a pivot: the
-- larger remaining budget (+ margin) plus a base half-length, so the +/-45 cones
-- and the base tips all stay inside the clickable area. Floored so a spent
-- sprint still has room to click.
local function catcherPivotReach()
	local r = math.max(fwdAvail(), backAvail()) + CATCHER_MARGIN_IN + toInches(halfLong())
	return (r < 4) and 4 or r
end

-- The world point / heading the catcher is centred on. Leap keeps the catcher
-- on the original footprint (its aim is relative to that, and rotate taps must
-- not rebuild it); Sprint/Turn use the committed sprint point.
local function catcherAnchor()
	if phase == PHASE_LEAP then return startPos.x, startPos.z, startHeading end
	return curPos.x, curPos.z, curHeading
end

-- Convert a world point + heading into the model's LOCAL button frame. The
-- rotation is measured by converting a second point one inch along the heading,
-- so it is expressed in exactly the same (possibly mirrored) frame as the
-- position. Scale is multiplied back out of the direction so a non-unit model
-- scale doesn't skew the angle.
local function toButtonFrame(wx, wz, heading)
	local sc = self.getScale()
	local d  = dirFromHeading(heading)
	local lp = self.positionToLocal(Vector(wx, startY, wz))
	local lq = self.positionToLocal(Vector(wx + d.x, startY, wz + d.z))
	local dx = (lq.x - lp.x) * sc.x
	local dz = (lq.z - lp.z) * sc.z
	return lp, headingOf(dx, dz)
end

-- (Re)create the catcher as a FRESH button sized to the CURRENT step:
--   * straight leg -> a NARROW rectangle aligned to the sprint's current heading,
--     shifted so it runs `fwd` inches ahead and `back` inches behind the
--     committed point -- covering only the travel corridor.
--   * pivot/turn   -> a square centred on the committed point covering the full
--     +/-45 swing, so you can click anywhere in the front OR rear cone.
-- remove+recreate because editing a button does not reliably rebuild its
-- invisible click hitbox in TTS.
local function placeCatcher()
	clearCatcherButtons()
	local sc     = self.getScale()
	local sx     = (sc.x ~= 0 and sc.x or 1)
	local sy     = (sc.y ~= 0 and sc.y or 1)
	local sz     = (sc.z ~= 0 and sc.z or 1)
	local uPerIn = CATCHER_UNITS_PER_IN
	local ax, az, heading = catcherAnchor()
	local widthIn, depthIn, offIn
	if catcherIsPivot() then
		local r = catcherPivotReach()
		widthIn, depthIn, offIn = 2 * r, 2 * r, 0
	else
		local fwd, back = catcherReach()
		widthIn = 2 * halfWide() + 2 * CATCHER_SIDE_MARGIN_IN   -- side-to-side corridor
		depthIn = fwd + back                                    -- front-to-back run
		offIn   = (fwd - back) * 0.5                            -- shift forward of centre
	end
	-- Centre of the hitbox in WORLD space, then into the model's local frame.
	-- NB: button POSITION is in the object's local units (positionToLocal already
	-- divides out scale), but WIDTH/HEIGHT use a separate UI scale (hence
	-- CATCHER_UNITS_PER_IN), so the shift must NOT be multiplied by uPerIn.
	local fdir = dirFromHeading(heading)
	local lp, rotY = toButtonFrame(ax + fdir.x * toUnits(offIn), az + fdir.z * toUnits(offIn), heading)
	self.createButton({
		click_function = "sprintCatcherClick",
		function_owner = self,
		label          = "",
		position       = { lp.x, 0.6 / sy, lp.z },
		rotation       = { 0, rotY, 0 },
		width          = (widthIn * uPerIn) / sx,
		height         = (depthIn * uPerIn) / sz,
		font_size      = 100,
		color          = { 0, 0, 0, 0 },
		tooltip        = catcherTooltip,
	})
end

-- Signature of everything the catcher's shape/placement depends on; the catcher
-- is only rebuilt when this changes.
local function catcherKey()
	local fwd, back = catcherReach()
	local ax, az, heading = catcherAnchor()
	return string.format("%s|%.3f|%.3f|%.3f|%.3f|%.2f",
		tostring(catcherIsPivot()), fwd, back, ax, az, heading)
end

local function createCatcher(tooltip)
	if catcherActive then return end
	catcherTooltip = tooltip or "Left: apply   Right: back   1/2/3/4: mode   9: finish   0: cancel"
	placeCatcher()
	catcherActive  = true
	lastCatcherKey = catcherKey()
end

-- Resize/reshape/re-place the catcher for the current step. Guarded so it only
-- rebuilds when the reach, the shape (straight corridor vs pivot swing) or the
-- committed sprint point actually changes -- e.g. a leg commits, a step-back,
-- or switching to/from a pivot mode -- never per frame, so there is no lag.
syncCatcher = function()
	if not catcherActive then return end
	local key = catcherKey()
	if key == lastCatcherKey then return end
	lastCatcherKey = key
	placeCatcher()
end

local function removeCatcher()
	if not catcherActive then return end
	clearCatcherButtons()
	catcherActive = false
end

-- ------------------------------------------------------------ history/undo ---
local function pushHistory()
	table.insert(history, {
		phase       = phase,
		pos         = { x = curPos.x, y = curPos.y, z = curPos.z },
		heading     = curHeading,
		spent       = spentInches,
		back        = backSpent,
		raw         = rawStraight,
		legs        = #committedLegs,
		legDir      = legDir,
		s1Mode      = s1Mode,
		pivotOrigin = pivotOrigin,
	})
end

local function restoreFrom(s)
	curPos      = { x = s.pos.x, y = s.pos.y, z = s.pos.z }
	curHeading  = s.heading
	spentInches = s.spent
	backSpent   = s.back
	rawStraight = s.raw
	legDir      = s.legDir
	while #committedLegs > s.legs do table.remove(committedLegs) end
	phase        = s.phase
	s1Mode       = s.s1Mode
	pivotOrigin  = s.pivotOrigin
end

-- ------------------------------------------------------------ state changes --
-- Only called when the action FINISHES: mid-sprint the model never moves (the
-- ghost/corridors show the committed path), so it can pivot "through" other
-- models or terrain and continue, and lands in one go at the end.
applyToModel = function()
	local r = self.getRotation()
	self.setPosition({ curPos.x, startY, curPos.z })
	-- curHeading is the VISUAL facing; convert back to the model's transform
	-- rotation (undo the KTUI mesh offset) so the mini doesn't spin 180.
	self.setRotation({ r.x, curHeading - facingOffset, r.z })
end

local function finishSprint(pc, text)
	stopLoop()
	clearPreview()
	removeCatcher()
	destroyDistText()
	setActiveSprint(pc or controlColor, false)
	applyToModel()
	msg(pc, text or "Sprint complete.", COL_LEG)
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
end

local function cancelSprint(pc)
	stopLoop()
	clearPreview()
	removeCatcher()
	destroyDistText()
	setActiveSprint(pc or controlColor, false)
	-- the model never moved mid-sprint, but restore defensively (e.g. physics nudge)
	if startPos then
		local r = self.getRotation()
		self.setPosition({ startPos.x, startY, startPos.z })
		self.setRotation({ r.x, (startHeading or curHeading) - facingOffset, r.z })
	end
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
	if pc then msg(pc, "Sprint cancelled.", COL_LIMIT) end
end

local function beginSprint(pc)
	refreshBaseDims()
	controlColor = pc
	local p      = self.getPosition()
	startY       = p.y
	curPos       = { x = p.x, y = p.y, z = p.z }
	local fwd    = self.getTransformForward()
	curHeading   = headingOf(fwd.x, fwd.z) + facingOffset
	startPos     = { x = p.x, z = p.z }
	startHeading = curHeading
	spentInches  = 0
	backSpent    = 0
	rawStraight  = 0
	committedLegs = {}
	legDir       = 0
	history      = {}
	s1Mode       = "straight"
	pivotOrigin  = "center"
	turnOnly     = false
	phase        = PHASE_S1
	lastReport   = nil
	startLoop()
	createCatcher()
	ensureDistText()
	setActiveSprint(pc, true)
	msg(pc, "Sprint: drag to aim. 1=straight, 2/3/4=pivot front/centre/back. "
		.. "Left=apply, right=back, 9=finish straight, 0=cancel.", COL_PIVOT)
end

-- "Turn": a single pivot only (no movement). Starts straight in the pivot step;
-- 2/3/4 pick the anchor, drag to turn (+/-45deg), left-click applies & finishes.
local function beginTurn(pc)
	refreshBaseDims()
	controlColor = pc
	local p      = self.getPosition()
	startY       = p.y
	curPos       = { x = p.x, y = p.y, z = p.z }
	local fwd    = self.getTransformForward()
	curHeading   = headingOf(fwd.x, fwd.z) + facingOffset
	startPos     = { x = p.x, z = p.z }
	startHeading = curHeading
	spentInches  = 0
	backSpent    = 0
	rawStraight  = 0
	committedLegs = {}
	legDir       = 0
	history      = {}
	s1Mode       = "straight"
	pivotOrigin  = "center"
	turnOnly     = true
	phase        = PHASE_PIVOT
	lastReport   = nil
	startLoop()
	createCatcher("Left: apply   Right: cancel   2/3/4: pivot point   0: cancel")
	ensureDistText()
	setActiveSprint(pc, true)
	msg(pc, "Turn: 2/3/4 = pivot from front/centre/back, drag to turn (+/-45deg). "
		.. "Left=apply, right/0=cancel.", COL_PIVOT)
end

-- "Leap" (Exodite special move): reposition the base freely by aiming, clamped
-- so any part of the base stays within 1" of any part of the original footprint,
-- with 360 rotation via STEPPED taps of 1/2 (numpad or number row), each turning
-- LEAP_ROT_STEP degrees. Left-click applies; right-click / 0 cancels.
local function beginLeap(pc)
	refreshBaseDims()
	controlColor = pc
	local p      = self.getPosition()
	startY       = p.y
	curPos       = { x = p.x, y = p.y, z = p.z }
	local fwd    = self.getTransformForward()
	curHeading   = headingOf(fwd.x, fwd.z) + facingOffset
	startPos     = { x = p.x, z = p.z }
	startHeading = curHeading
	leapOrig        = { x = p.x, z = p.z }
	leapOrigHeading = curHeading
	leapOrigPts     = ovalPerimeter(p.x, p.z, curHeading, LEAP_STEPS)
	leapPendingRot  = 0
	spentInches  = 0
	backSpent    = 0
	rawStraight  = 0
	committedLegs = {}
	legDir       = 0
	history      = {}
	phase        = PHASE_LEAP
	lastReport   = nil
	startLoop()
	createCatcher("Left: apply   Right: cancel   1/2: rotate   0: cancel")
	ensureDistText()
	setActiveSprint(pc, true)
	msg(pc, 'Leap: aim to move (auto-clamped to 1").  Tap 1/2 = rotate '
		.. string.format('%d', LEAP_ROT_STEP) .. "deg.  Left=apply, right/0=cancel.", COL_PIVOT)
end

local function commitStraight(d, endPos)
	table.insert(committedLegs, {
		a = { x = curPos.x, y = curPos.y, z = curPos.z },
		b = { x = endPos.x, y = curPos.y, z = endPos.z },
		heading = curHeading,
	})
	curPos      = { x = endPos.x, y = curPos.y, z = endPos.z }
	rawStraight = rawStraight + math.abs(d)
	if d < 0 then
		backSpent = backSpent + math.abs(d)
	else
		spentInches = spentInches + math.ceil(math.abs(d) - 1e-6)
	end
	-- Errata: a sprint can't move both forward and backward. The first leg that
	-- actually moves locks the direction for the rest of the sprint.
	if legDir == 0 and math.abs(d) > 1e-3 then
		legDir = (d < 0) and -1 or 1
	end
end

local function commitPivot(newHeading, newPos)
	curPos     = { x = newPos.x, y = curPos.y, z = newPos.z }
	curHeading = newHeading
end

-- LEFT-click: apply the current step and advance.
local function advance(pc)
	if phase == PHASE_S1 then
		if s1Mode == "straight" then
			if not prevEndPos then return end
			pushHistory()
			local moved = math.abs(prevStraight)
			commitStraight(prevStraight, prevEndPos)
			phase       = PHASE_PIVOT
			pivotOrigin = "center"
			lastReport  = nil
			-- Callout: distance moved only (the next step is the pivot).
			msg(pc, string.format('Moved: %.1f"%s.', moved, prevStraight < 0 and " back" or ""), COL_LEG)
		else
			-- pivot-first: this pivot IS the single pivot; jump to the final
			-- leg. No callout - the pivot angle isn't useful info.
			if not prevEndPos then return end
			pushHistory()
			commitPivot(prevHeading, prevEndPos)
			phase      = PHASE_S2
			lastReport = nil
		end

	elseif phase == PHASE_PIVOT then
		-- Applying the pivot: no callout (angle isn't useful info).
		if not prevEndPos then return end
		pushHistory()
		commitPivot(prevHeading, prevEndPos)
		lastReport = nil
		if turnOnly then
			finishSprint(pc, "Turn complete.")
		elseif fwdAvail() < 1 and backAvail() < 0.1 then
			-- nothing left to move in the allowed direction
			finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))
		else
			phase = PHASE_S2
		end

	elseif phase == PHASE_S2 then
		if prevEndPos then commitStraight(prevStraight, prevEndPos) end
		finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))

	elseif phase == PHASE_LEAP then
		if prevEndPos then
			curPos     = { x = prevEndPos.x, y = curPos.y, z = prevEndPos.z }
			curHeading = prevHeading
		end
		finishSprint(pc, "Leap complete.")
	end
end

-- RIGHT-click: undo one step (or cancel from the first step).
local function stepBack(pc)
	if #history == 0 then
		cancelSprint(pc)
		return
	end
	local s = table.remove(history)
	restoreFrom(s)
	lastReport = nil
	msg(pc, "Stepped back.", COL_PIVOT)
end

-- Key 9: lock in the current step and finish. In a straight step it commits the
-- current straight move (so a short "2" and stop" needs no exact end aim). In
-- the pivot step it APPLIES the current pivot and finishes (skips the final
-- straight leg) - i.e. "apply this rotation and stop here".
local function finishStraightNoPivot(pc)
	if phase == PHASE_PIVOT then
		if prevEndPos then commitPivot(prevHeading, prevEndPos) end
		finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))
		return
	end
	if phase == PHASE_S1 or phase == PHASE_S2 then
		local pointer = Player[pc] and Player[pc].getPointerPosition()
		if pointer then
			local d, e = straightPreview(pointer)
			commitStraight(d, e)
		end
		finishSprint(pc, string.format('Sprint complete: %.1f".', rawStraight))
	end
end

-- Number-key mode selection for the current step.
local function selectMode(pc, key)
	if phase == PHASE_S1 then
		if key == 1 then s1Mode = "straight"
		elseif key == 2 then s1Mode = "pivotFront"
		elseif key == 3 then s1Mode = "pivotCenter"
		elseif key == 4 then s1Mode = "pivotBack"
		else return end
		lastReport = nil
		msg(pc, "Step 1 mode: " .. s1Mode, COL_PIVOT)
	elseif phase == PHASE_PIVOT then
		if key == 2 then pivotOrigin = "front"
		elseif key == 3 then pivotOrigin = "center"
		elseif key == 4 then pivotOrigin = "back"
		else return end
		lastReport = nil
		msg(pc, "Pivot anchor: " .. pivotOrigin, COL_PIVOT)
	end
	-- PHASE_S2 is straight-only: number keys 1-4 do nothing.
end

-- Unified digit handler (0-9), shared by the numpad scripting buttons and the
-- number ROW (onNumberTyped). Returns true if it consumed the digit.
local function handleDigit(pc, digit)
	if phase == PHASE_IDLE then return false end
	if controlColor and pc ~= controlColor then return false end
	if phase == PHASE_LEAP then
		-- Deliberate single-press commands first: 9 = apply, 0 = cancel.
		if digit == 9 then advance(pc); return true
		elseif digit == 0 then cancelSprint(pc); return true end
		-- Stepped + BATCHED rotation. CRITICAL: TTS merges rapid same-key presses
		-- on the number ROW into ONE multi-digit number (three quick 1s arrive as
		-- 111, not three 1s), so an exact `digit == 1` test DROPS fast taps -- which
		-- is why they "didn't register". We DECOMPOSE the number into its digits and
		-- queue each one: every 1 = -1 step, every 2 = +1 step (11 -> two -1;
		-- 12 -> -1 then +1). The tick loop applies the summed total, so no tap is
		-- lost no matter how fast you tap.
		local matched = false
		for d in tostring(digit):gmatch("%d") do
			if d == "1" then leapPendingRot = leapPendingRot - 1; matched = true
			elseif d == "2" then leapPendingRot = leapPendingRot + 1; matched = true end
		end
		return matched
	end
	if digit >= 1 and digit <= 4 then
		selectMode(pc, digit)
	elseif digit == 9 then
		finishStraightNoPivot(pc)
	elseif digit == 0 then
		cancelSprint(pc)
	else
		return false
	end
	return true
end

-- ----------------------------------------------------------------- wiring ----

-- Invisible catcher handler. altClick == true means a right-click.
function sprintCatcherClick(_, playerColor, altClick)
	if phase == PHASE_IDLE then return end
	if controlColor and playerColor ~= controlColor then return end
	if altClick then stepBack(playerColor) else advance(playerColor) end
end

-- TTS scripting buttons = the NUMPAD by default (index 10 == the "0" key). No
-- hover needed, so this works while aiming at the table. Every digit (incl. the
-- Leap 1/2 rotate) is a discrete TAP routed straight to handleDigit -- there is
-- no held-key state, so a press always registers.
function sprintScriptingButton(index, playerColor)
	local digit = index == 10 and 0 or index
	handleDigit(playerColor, digit)
end

-- Release handler kept as a harmless no-op: the numpad rotate keys are now
-- stepped taps (see sprintScriptingButton), so nothing needs to happen on key-up.
function sprintScriptingButtonUp(index, playerColor)
end

-- Hotkey entry points, called on the HOVERED model by the global hotkeys in
-- setupSprintTool. Each begins its action only when idle. Mirrors the Move/Dash
-- hotkeys in move-tool.lua.
function sprintHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginSprint((params or {}).color) end
end
function turnHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginTurn((params or {}).color) end
end
function leapHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginLeap((params or {}).color) end
end

-- Named-hotkey entry points on the model for the in-action controls (mode /
-- rotate / finish / cancel). They mirror the number-row / numpad inputs but as
-- rebindable game keys, and are phase-guarded so each only fires when its step
-- is live: mode keys during a Sprint/Turn step, rotate keys during a Leap.
function sprintKeyMode(params)
	local p = params or {}
	if phase == PHASE_IDLE or phase == PHASE_LEAP then return end
	if controlColor and p.color and p.color ~= controlColor then return end
	selectMode(p.color, p.key)
end

function sprintKeyRotate(params)
	local p = params or {}
	if phase ~= PHASE_LEAP then return end
	if controlColor and p.color and p.color ~= controlColor then return end
	leapPendingRot = leapPendingRot + (p.dir or 0)
end

function sprintKeyFinish(params)
	handleDigit((params or {}).color, 9)
end

function sprintKeyCancel(params)
	handleDigit((params or {}).color, 0)
end

-- Resolve the model a player is currently sprinting: prefer the active-sprint
-- registry (works even when the cursor is aimed away, past the catcher), fall
-- back to the hovered object. Then call fn on it with { color = ..., ...extra }.
local function sprintKeyDispatch(color, hovered, fn, extra)
	local obj = nil
	local guid = Global.getVar("KT_SPRINT_ACTIVE_" .. color)
	if type(guid) == "string" and guid ~= "" then obj = getObjectFromGUID(guid) end
	if obj == nil and hovered ~= nil and hovered.call ~= nil then obj = hovered end
	if obj == nil or obj.call == nil then return end
	local params = { color = color }
	if extra then for k, v in pairs(extra) do params[k] = v end end
	obj.call(fn, params)
end

-- Registers the context-menu items plus optional keyboard shortcuts. Advancing/
-- cancelling happen via clicks and number keys, so only the entry points live in
-- the menu.
function setupSprintTool()
	self.addContextMenuItem("Sprint", function(pc)
		if phase == PHASE_IDLE then beginSprint(pc) end
	end, false)
	self.addContextMenuItem("Turn", function(pc)
		if phase == PHASE_IDLE then beginTurn(pc) end
	end, false)
	self.addContextMenuItem("Leap", function(pc)
		if phase == PHASE_IDLE then beginLeap(pc) end
	end, false)
	-- Optional keyboard shortcuts. Registered ONCE globally (guarded via Global
	-- vars) so they aren't re-registered by every model; each callback starts the
	-- action on whatever model the player is HOVERING. Bind keys under
	-- Options -> Controls -> Game Keys ("KT: Sprint/Turn/Leap (hovered model)").
	-- Sprint/Turn/Leap only exist on MOUNTED operatives, so these keys only act on
	-- models that carry this tool.
	if Global.getVar("KT_SPRINT_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_HOTKEY", true)
		addHotkey("KT: Sprint (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("sprintHotkeyTrigger", { color = color })
			end
		end, false)
	end
	if Global.getVar("KT_TURN_HOTKEY") ~= true then
		Global.setVar("KT_TURN_HOTKEY", true)
		addHotkey("KT: Turn (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("turnHotkeyTrigger", { color = color })
			end
		end, false)
	end
	if Global.getVar("KT_LEAP_HOTKEY") ~= true then
		Global.setVar("KT_LEAP_HOTKEY", true)
		addHotkey("KT: Leap (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("leapHotkeyTrigger", { color = color })
			end
		end, false)
	end
	-- In-action controls as rebindable game keys (mode / rotate / finish / cancel),
	-- routed to the ACTIVE sprint model via the registry so they work while the
	-- cursor is aimed at the table. Bind under Options -> Controls -> Game Keys.
	if Global.getVar("KT_SPRINT_MODE1_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_MODE1_HOTKEY", true)
		addHotkey("KT: Sprint/Turn straight (mode 1)", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyMode", { key = 1 })
		end, false)
	end
	if Global.getVar("KT_SPRINT_MODE2_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_MODE2_HOTKEY", true)
		addHotkey("KT: Sprint/Turn pivot from front (mode 2)", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyMode", { key = 2 })
		end, false)
	end
	if Global.getVar("KT_SPRINT_MODE3_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_MODE3_HOTKEY", true)
		addHotkey("KT: Sprint/Turn pivot from centre (mode 3)", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyMode", { key = 3 })
		end, false)
	end
	if Global.getVar("KT_SPRINT_MODE4_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_MODE4_HOTKEY", true)
		addHotkey("KT: Sprint/Turn pivot from back (mode 4)", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyMode", { key = 4 })
		end, false)
	end
	if Global.getVar("KT_LEAP_ROTL_HOTKEY") ~= true then
		Global.setVar("KT_LEAP_ROTL_HOTKEY", true)
		addHotkey("KT: Leap rotate left", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyRotate", { dir = -1 })
		end, false)
	end
	if Global.getVar("KT_LEAP_ROTR_HOTKEY") ~= true then
		Global.setVar("KT_LEAP_ROTR_HOTKEY", true)
		addHotkey("KT: Leap rotate right", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyRotate", { dir = 1 })
		end, false)
	end
	if Global.getVar("KT_SPRINT_FINISH_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_FINISH_HOTKEY", true)
		addHotkey("KT: Sprint finish", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyFinish")
		end, false)
	end
	if Global.getVar("KT_SPRINT_CANCEL_HOTKEY") ~= true then
		Global.setVar("KT_SPRINT_CANCEL_HOTKEY", true)
		addHotkey("KT: Sprint cancel", function(color, hovered)
			sprintKeyDispatch(color, hovered, "sprintKeyCancel")
		end, false)
	end
end

-- A quiet teardown for when the player physically PICKS UP the model mid-sprint:
-- stop the preview, drop the HUD/catcher, but DON'T snap the model back and
-- DON'T broadcast a "cancelled" message -- the pickup is a deliberate manual
-- reposition, not a cancel, so it shouldn't give false "Sprint cancelled" feedback.
local function abortSprint()
	stopLoop()
	clearPreview()
	removeCatcher()
	destroyDistText()
	setActiveSprint(controlColor, false)
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
end

-- A manual pickup is NOT a cancel: tear down the preview/HUD/catcher quietly and
-- leave the model where the player drops it (no snap-back, no callout).
function sprintOnPickUp(playerColor)
	if phase ~= PHASE_IDLE then abortSprint() end
end

-- onLoad / onPickUp / onScriptingButtonDown are CHAINED: any pre-existing
-- handler runs first, then ours. Standalone the previous handler is nil, so
-- only ours runs. Appended onto a host model (e.g. a KTUI mini) the host's
-- handlers still run, so nothing is lost. This is why the tool is injection-safe.
local _sprint_prev_onLoad = onLoad
function onLoad(...)
	-- pcall-guard the host's onLoad: a broken host extender (e.g. a third-party
	-- KTUI / Command Node extender that errors inside its own refreshUI) must not
	-- abort loading and drop the Sprint tool. Our setup always runs; the host keeps
	-- whatever it managed to complete before the error.
	if _sprint_prev_onLoad then pcall(_sprint_prev_onLoad, ...) end
	setupSprintTool()
end

local _sprint_prev_onPickUp = onPickUp
function onPickUp(...)
	if _sprint_prev_onPickUp then _sprint_prev_onPickUp(...) end
	sprintOnPickUp(...)
end

local _sprint_prev_onScriptingButtonDown = onScriptingButtonDown
function onScriptingButtonDown(...)
	if _sprint_prev_onScriptingButtonDown then _sprint_prev_onScriptingButtonDown(...) end
	sprintScriptingButton(...)
end

local _sprint_prev_onScriptingButtonUp = onScriptingButtonUp
function onScriptingButtonUp(...)
	if _sprint_prev_onScriptingButtonUp then _sprint_prev_onScriptingButtonUp(...) end
	sprintScriptingButtonUp(...)
end

-- Number ROW typed while hovering the model (no binding needed). The catcher is
-- a transparent button pinned to the model sized to the reach, so hovering
-- anywhere in it counts as hovering the model and the number ROW works across
-- the whole reach. We consume the row here and return true so the host's default
-- (e.g. setting wounds) is suppressed; when idle we defer to the host.
local _sprint_prev_onNumberTyped = onNumberTyped
function onNumberTyped(playerColor, number, alt)
	if phase ~= PHASE_IDLE and (not controlColor or playerColor == controlColor) then
		handleDigit(playerColor, number)
		return true
	end
	if _sprint_prev_onNumberTyped then return _sprint_prev_onNumberTyped(playerColor, number, alt) end
end
]=]

-- kt-datacards: Load Stats to Model
-- Card stores operative data in GMNotes (JSON).
-- Context menu "Load stats" finds a KTUIMini on top,
-- shows a weapon selection popup (if multiple weapons),
-- compares current vs new, reports diffs, and applies changes.

-- Persistent state for selection flow
local pendingData = nil
local pendingModel = nil
local pendingPlayerColor = nil
local selectionData = nil
local groupSelections = {}
local exclusiveSets = {}
local activeSet = 1

-- Faction-rule "Choose upgrades" flow. Mounted operatives pick N of the
-- <archetype> UPGRADE options embedded in GMNotes.upgrades = {select, options}.
local upgradeOptions = nil
local upgradeChosen = {}
local upgradeSelect = 2
local upgradeModel = nil
local upgradeData = nil
local upgradePlayerColor = nil

-- Context menu order (TTS shows items top -> bottom in REGISTRATION order):
--   1. Update card        reserved top slot (self-update lives in the updater
--                          tools; not wired here yet -- see TODO).
--   2. Load everything    one button: stats (+loadout) -> faction upgrades ->
--                          operative counters -> movement. Excludes Rotate base.
--   3. Load stats          stats + weapons; ALWAYS forces the loadout popup when present.
--   4. Movement           Move (non-mounted) or Sprint/Turn/Leap (mounted).
--   5. Faction specifics   e.g. Choose upgrades (chapter tactics / gore tank / counters).
--   6. Special            low-frequency extras (Rotate base 90), always last.
function onLoad()
    -- 1. TODO: "Update card" self-update item belongs here, at the very top.

    -- 2. One-button setup: stats + loadout + faction rules + movement.
    self.addContextMenuItem("Load everything", loadEverything)

    -- 3. Stats only. Always prompts the loadout selection when the operative has
    --    one (there is no silent "apply all" anymore).
    self.addContextMenuItem("Load stats", loadStatsToModel)

    -- 4. Movement action for the model on top (keyword-gated by embedded code).
    if type(SPRINT_TOOL_CODE) == "string" and hasKeyword("MOUNTED") then
        self.addContextMenuItem("Add sprint action", addSprintAction)
    end
    if type(MOVE_TOOL_CODE) == "string" and not hasKeyword("MOUNTED") then
        self.addContextMenuItem("Add Move Action", addMoveAction)
    end

    -- 5. Faction specifics.
    if hasUpgrades() then
        self.addContextMenuItem("Choose upgrades", chooseUpgrades)
    end

    -- 6. Special (always last).
    if hasOvalBase() then
        self.addContextMenuItem("Special: Rotate base 90", rotateBase90)
    end
end

-- helpers

-- Object types we accept as a "model" that can receive stats. Any of these can
-- be turned into a KTUI extender mini on the fly.
local MODEL_TYPES = {
    Custom_Model      = true,
    Figurine_Custom   = true,
    Custom_Assetbundle= true,
    Figurine          = true,
}

function isModelLike(obj)
    return obj ~= nil and MODEL_TYPES[obj.type] == true
end

function findModelOnCard()
    local pos = self.getPosition()
    local hits = Physics.cast({
        origin       = Vector(pos.x, pos.y + 1.5, pos.z),
        direction    = {0, -1, 0},
        type         = 2,
        size         = {2, 2, 2},
        max_distance = 3,
    })
    for _, hit in ipairs(hits) do
        local obj = hit.hit_object
        if obj and obj ~= self and obj.hasTag("KTUIMini") then return obj end
    end
    for _, hit in ipairs(hits) do
        local obj = hit.hit_object
        if obj and obj ~= self and isModelLike(obj) then return obj end
    end
    return nil
end

function trunc(s, n)
    if s == nil then return "" end
    s = tostring(s)
    if #s <= n then return s end
    return s:sub(1, n) .. "..."
end

function valEq(a, b)
    return tostring(a) == tostring(b)
end

-- Parse a base-size stat into (x, z) millimetres. Round bases are a single
-- number (e.g. 32 -> 32,32); oval bases are "AxB" (e.g. "75x42" -> 75,42). The
-- KTUI extender draws base.x and base.z independently, so an oval base ring/mesh
-- falls out for free once the two dimensions are split. Returns nil,nil on junk.
function parseBaseSize(raw)
    if type(raw) == "number" then
        return raw, raw
    end
    if type(raw) == "string" then
        local a, b = string.match(raw, "^%s*(%d+%.?%d*)%s*[xX]%s*(%d+%.?%d*)%s*$")
        if a and b then
            return tonumber(a), tonumber(b)
        end
        local n = tonumber(raw)
        if n then return n, n end
    end
    return nil, nil
end

function tableEq(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return valEq(a, b) end
    if #a ~= #b then return false end
    for i = 1, #a do
        if not tableEq(a[i], b[i]) then return false end
    end
    for k, v in pairs(a) do
        if not tableEq(v, b[k]) then return false end
    end
    for k, v in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

function rebuildDescription(data)
    local lines = {}
    table.insert(lines, string.format(
        "[D36B3E][[84E680]APL[-] [ffffff]%s[-]] [[84E680]MOVE[-] [ffffff]%s\"[-]]",
        tostring(data.stats.APL), tostring(data.stats.Move)))
    table.insert(lines, string.format(
        "[[84E680]SAVE[-] [ffffff]%s+[-]] [[84E680]WOUNDS[-] [ffffff]%s[-]][-]",
        tostring(data.stats.Save), tostring(data.stats.Wounds)))
    if data.keywords then
        table.insert(lines, "[C5C5C5]" .. table.concat(data.keywords, ", ") .. "[-]")
    end
    table.insert(lines, "[31B32B]Weapons[-]")
    if data.weapons then
        for _, w in ipairs(data.weapons) do
            table.insert(lines, w.name or "?")
            local s = w.stats or {}
            table.insert(lines, string.format("[84E680]ATK[-] %s [84E680]HIT[-] %s [84E680]DMG[-] %s",
                s.ATK or "?", s.HIT or "?", s.DMG or "?"))
            if s.WR and s.WR ~= "" then
                table.insert(lines, "[84E680]WR[-]: " .. s.WR)
            end
            table.insert(lines, "")
        end
    end
    if data.abilities and #data.abilities > 0 then
        table.insert(lines, "---")
        table.insert(lines, "[31B32B]Abilities[-]")
        for _, ab in ipairs(data.abilities) do
            table.insert(lines, "- [EF8450]" .. (ab.name or "?") .. "[-]")
        end
    end
    if data.actions and #data.actions > 0 then
        table.insert(lines, "[31B32B]Actions[-]")
        for _, ac in ipairs(data.actions) do
            table.insert(lines, "- [D46D6C]" .. (ac.name or "?") .. "[-]")
        end
    end
    return table.concat(lines, "\n")
end

-- weapon selection popup

function findSetForGroup(g)
    for s, set in ipairs(exclusiveSets) do
        for _, sg in ipairs(set) do
            if sg == g then return s end
        end
    end
    return 1
end

function isGroupInActiveSet(g)
    if #exclusiveSets == 0 then return true end
    for _, sg in ipairs(exclusiveSets[activeSet] or {}) do
        if sg == g then return true end
    end
    return false
end

function buildSelectionPanelXml(selection)
    local rows = ""
    local totalOptions = 0
    local orDividers = 0

    -- Track which groups start a new exclusive set (for OR dividers)
    local setStartGroups = {}
    if #exclusiveSets > 1 then
        for s = 2, #exclusiveSets do
            local firstGroup = exclusiveSets[s][1]
            setStartGroups[firstGroup] = true
        end
    end

    for g, group in ipairs(selection.groups) do
        local inActive = isGroupInActiveSet(g)

        -- OR divider between exclusive sets
        if setStartGroups[g] then
            rows = rows .. '<Text id="or_div" fontSize="10" fontStyle="Bold" color="#FF6600" '
                .. 'preferredHeight="20" alignment="MiddleCenter">---- OR ----</Text>\n'
            orDividers = orDividers + 1
        elseif g > 1 then
            rows = rows .. '<Image color="rgba(255,255,255,0.15)" preferredHeight="1" />\n'
        end
        if #selection.groups > 1 then
            local headerColor = inActive and "#AAAAAA" or "#555555"
            rows = rows .. string.format(
                '<Text id="hdr_%d" fontSize="10" fontStyle="Bold" color="%s" '
                .. 'preferredHeight="18" alignment="MiddleLeft">Choose one:</Text>\n',
                g, headerColor)
        end
        for o, option in ipairs(group) do
            local isOn = (inActive and o == 1) and "true" or "false"
            local textColor = inActive and "#FFFFFF" or "#666666"
            local label = option.label or ("Option " .. o)
            -- Swap the "; " separator to " + " BEFORE XML-escaping. If escaping runs
            -- first, an escaped entity like "&amp; " contains "; " and the separator
            -- pass mangles it into "&amp + ", breaking the entity and the whole panel
            -- XML (e.g. loadouts such as "dominator maul & assault shield").
            label = label:gsub("; ", " + ")
            label = label:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")

            rows = rows .. string.format(
                '<Toggle id="sel_%d_%d" isOn="%s" '
                .. 'onValueChanged="onSelectionToggle" '
                .. 'fontSize="10" textColor="%s" colors="#444444|#666666|#333333|#222222" '
                .. 'toggleWidth="16" toggleHeight="16">'
                .. '%s</Toggle>\n',
                g, o, isOn, textColor, label
            )
            totalOptions = totalOptions + 1
        end
    end

    local headerText = #selection.groups > 1 and "Select Loadout" or "Select Weapon"

    return string.format([[
<Panel id="selectionPanel" active="true"
       width="224" height="%d"
       color="rgba(0,0,0,0.92)"
       padding="6 6 6 6"
       position="0 0 -50"
       rotation="0 0 180"
       allowDragging="true">
  <VerticalLayout spacing="2" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="12" fontStyle="Bold" color="#FF9900"
          alignment="MiddleCenter" preferredHeight="20">%s</Text>
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    %s
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    <HorizontalLayout spacing="4" preferredHeight="24">
      <Button id="btnApply" onClick="onApplySelection"
              fontSize="10" fontStyle="Bold"
              colors="#2E7D32|#388E3C|#1B5E20|#555555"
              textColor="#FFFFFF">Apply</Button>
      <Button id="btnCancel" onClick="onCancelSelection"
              fontSize="10"
              colors="#C62828|#D32F2F|#B71C1C|#555555"
              textColor="#FFFFFF">Cancel</Button>
    </HorizontalLayout>
  </VerticalLayout>
</Panel>
]], 64 + totalOptions * 22 + #selection.groups * 20 + orDividers * 22, headerText, rows)
end

function onSelectionToggle(player, value, id)
    local g, o = id:match("sel_(%d+)_(%d+)")
    g, o = tonumber(g), tonumber(o)
    if not g or not o then return end

    -- Handle exclusive set switching
    if #exclusiveSets > 1 and value == "True" then
        local clickedSet = findSetForGroup(g)
        if clickedSet ~= activeSet then
            activeSet = clickedSet
            -- Deselect and dim toggles in other sets; brighten active set
            for s, set in ipairs(exclusiveSets) do
                if s ~= activeSet then
                    for _, sg in ipairs(set) do
                        groupSelections[sg] = nil
                        self.UI.setAttribute("hdr_" .. sg, "color", "#555555")
                        for i = 1, #selectionData.groups[sg] do
                            self.UI.setAttribute("sel_" .. sg .. "_" .. i, "isOn", "false")
                            self.UI.setAttribute("sel_" .. sg .. "_" .. i, "textColor", "#666666")
                        end
                    end
                else
                    for _, sg in ipairs(set) do
                        self.UI.setAttribute("hdr_" .. sg, "color", "#AAAAAA")
                        for i = 1, #selectionData.groups[sg] do
                            self.UI.setAttribute("sel_" .. sg .. "_" .. i, "textColor", "#FFFFFF")
                        end
                        if not groupSelections[sg] and sg ~= g then
                            groupSelections[sg] = 1
                            self.UI.setAttribute("sel_" .. sg .. "_1", "isOn", "true")
                        end
                    end
                end
            end
        end
    end

    if value == "True" then
        groupSelections[g] = o
        -- Radio behavior: turn off other options in same group
        if selectionData and selectionData.groups and selectionData.groups[g] then
            for i = 1, #selectionData.groups[g] do
                if i ~= o then
                    self.UI.setAttribute("sel_" .. g .. "_" .. i, "isOn", "false")
                end
            end
        end
    else
        -- Prevent deselecting the current selection (radio: always one selected)
        if groupSelections[g] == o then
            self.UI.setAttribute(id, "isOn", "true")
        end
    end
end

function onApplySelection(player, value, id)
    self.UI.setXml("")
    if not pendingData or not pendingModel or not selectionData then return end

    -- Collect weapon indices from selections + fixed weapons
    local weaponSet = {}

    if selectionData.fixed then
        for _, idx in ipairs(selectionData.fixed) do
            weaponSet[idx + 1] = true  -- Convert 0-based to Lua 1-based
        end
    end

    -- Determine which groups to include (active set only, or all if no exclusive sets)
    local activeGroups = {}
    if #exclusiveSets > 0 then
        for _, g in ipairs(exclusiveSets[activeSet] or {}) do
            activeGroups[g] = true
        end
    else
        for g = 1, #selectionData.groups do
            activeGroups[g] = true
        end
    end

    for g, group in ipairs(selectionData.groups) do
        if activeGroups[g] then
            local sel = groupSelections[g] or 1
            local option = group[sel]
            if option and option.weapons then
                for _, idx in ipairs(option.weapons) do
                    weaponSet[idx + 1] = true
                end
            end
        end
    end

    -- Filter weapons to selected set
    local selectedWeapons = {}
    for i, w in ipairs(pendingData.weapons) do
        if weaponSet[i] then
            table.insert(selectedWeapons, w)
        end
    end
    pendingData.weapons = selectedWeapons

    -- Rebuild description with filtered weapons
    pendingData.description = rebuildDescription(pendingData)

    local changes = diffAndApply(pendingModel, pendingData, pendingPlayerColor)

    if #changes == 0 then
        broadcastToColor("Already up to date.", pendingPlayerColor, Color.White)
    elseif #changes == 1 then
        broadcastToColor("Updated: " .. changes[1], pendingPlayerColor, Color.Green)
    else
        local msg = "Updated:\n"
        for _, c in ipairs(changes) do
            msg = msg .. " - " .. c .. "\n"
        end
        broadcastToColor(msg, pendingPlayerColor, Color.Green)
    end

    local pc = pendingPlayerColor
    pendingData = nil
    pendingModel = nil
    pendingPlayerColor = nil
    selectionData = nil
    -- Advance the "Load everything" chain (no-op unless active).
    if loadEverythingActive then afterStatsLoaded(pc) end
end

function onCancelSelection(player, value, id)
    self.UI.setXml("")
    cancelLoadEverything()
    broadcastToColor("Selection cancelled.", pendingPlayerColor or player.color, Color.White)
    pendingData = nil
    pendingModel = nil
    pendingPlayerColor = nil
    selectionData = nil
end

-- diff and apply

-- Backfill the minimal state that the KTUI extender model script expects so a
-- plain model becomes KTUI-compatible after loading stats. This only fills
-- missing fields, so it never overwrites an existing extender mini's data.
-- Only the bare basics needed by the extender (onLoad / refreshUI /
-- refreshVectors) are set here -- not the full Command Node feature set.
function ensureKtuiState(ms, data)
    ms.stats = ms.stats or {}
    ms.info  = ms.info or {}
    ms.info.categories = ms.info.categories or {}
    ms.info.weapons    = ms.info.weapons or {}
    ms.info.special    = ms.info.special or {}
    ms.info.psychic    = ms.info.psychic or {}
    ms.info.abilities  = ms.info.abilities or {}
    ms.info.actions    = ms.info.actions or {}
    ms.info.upgrades   = ms.info.upgrades or {}
    if ms.roles         == nil then ms.roles = {} end
    if ms.hiddenRoles   == nil then ms.hiddenRoles = {} end
    if ms.items         == nil then ms.items = {} end
    if ms.attachments   == nil then ms.attachments = {} end
    if ms.holding       == nil then ms.holding = false end
    -- uiHeight/uiAngle are read unguarded by the real KT UI extender's refreshUI
    -- (e.g. `"0 0 -"..tostring(state.uiHeight*100)`). A nil or non-number here is
    -- the classic "attempt to concatenate a nil value at refreshUI" crash, so we
    -- force them to valid numbers on every apply -- never leave them as-is.
    if type(ms.uiHeight) ~= "number" or ms.uiHeight <= 0 then ms.uiHeight = 2 end
    if type(ms.uiAngle)  ~= "number" then ms.uiAngle = 0 end
    -- getUIPosition() returns nil for an out-of-range index -> the same refreshUI
    -- concat crash when the in-place refresh runs without onLoad's default.
    if type(ms.uiPositionIndex) ~= "number" then ms.uiPositionIndex = 1 end
    if ms.display_arrows == nil then ms.display_arrows = false end
    if ms.base          == nil then
        local bx, bz = parseBaseSize(data.stats and data.stats.Base)
        ms.base = { x = bx or 25, z = bz or 25 }
    end
    if ms.modelid == nil or ms.modelid == "" then
        local slug = tostring(data.name or "operative"):lower():gsub("[^%w]+", "-")
        slug = slug:gsub("^%-+", ""):gsub("%-+$", "")
        if slug == "" then slug = "operative" end
        ms.modelid = "ktui-" .. slug
    end
    -- owner is assigned in diffAndApply (baked into script_state) so the table
    -- Save/Load Positions + Ready Operatives can find the model.
end

function diffAndApply(model, data, playerColor, replaceScript, modelScript)
    local changes = {}

    local msRaw = model.script_state
    local ms = {}
    if msRaw and msRaw ~= "" then
        local ok, parsed = pcall(function() return JSON.decode(msRaw) end)
        if ok and parsed then ms = parsed end
    end

    -- What kind of model is this?
    --  * isKtui    : already a KTUI mini of ANY kind (ours OR the original
    --                KT UI extender's).
    --  * isManaged : specifically OUR mini (we tag those "KTUIMiniDatacard").
    -- Plain models and original-extender minis get our script installed; our own
    -- mini is only re-stamped when its script version is out of date.
    local isKtui    = model.hasTag("KTUIMini")
    local isManaged = model.hasTag("KTUIMiniDatacard")
    local ktuiOutdated = false
    if isManaged and type(KTUI_MODELSCRIPT_VERSION) == "string" then
        local modelVer
        pcall(function() modelVer = model.getVar("KT_MODELSCRIPT_VERSION") end)
        ktuiOutdated = modelVer ~= KTUI_MODELSCRIPT_VERSION
    end

    ms.stats = ms.stats or {}
    ms.info  = ms.info or {}

    ensureKtuiState(ms, data)

    -- 1. Core stats
    local oldMaxWounds = ms.stats["Wounds"]
    local statMap = {
        { key = "APL",    src = data.stats.APL    },
        { key = "Move",   src = data.stats.Move   },
        { key = "Save",   src = data.stats.Save   },
        { key = "Wounds", src = data.stats.Wounds },
    }
    for _, s in ipairs(statMap) do
        local old = ms.stats[s.key]
        local new = s.src
        if not valEq(old, new) then
            table.insert(changes, string.format("%s: %s -> %s", s.key, tostring(old or "-"), tostring(new)))
            ms.stats[s.key] = new
        end
    end

    -- Base size: physical base diameter (mm) used for the extender's base ring.
    -- Update it on every apply so swapping operatives resizes the ring.
    if data.stats and data.stats.Base ~= nil then
        local bx, bz = parseBaseSize(data.stats.Base)
        if bx then
            local function baseStr(x, z)
                if x == nil then return "-" end
                if valEq(x, z) then return tostring(x) end
                return string.format("%sx%s", tostring(x), tostring(z))
            end
            -- Store the long dimension on Z (front-back). "Rotate base 90" can
            -- later swap x/z to put the long axis left-right instead. Round bases
            -- (bx==bz) are orientation-independent.
            if not valEq(bx, bz) then
                bx, bz = math.min(bx, bz), math.max(bx, bz)
            end
            local oldX = (type(ms.base) == "table") and tonumber(ms.base.x) or nil
            local oldZ = (type(ms.base) == "table") and tonumber(ms.base.z) or nil
            local oldStr, newStr = baseStr(oldX, oldZ), baseStr(bx, bz)
            if oldStr ~= newStr then
                table.insert(changes, string.format("Base: %smm -> %smm", oldStr, newStr))
            end
            ms.base = { x = bx, z = bz }
            ms.stats.Base = data.stats.Base
        end
    end

    -- Always reset wounds to full when loading stats
    if data.stats.Wounds then
        ms.wounds = data.stats.Wounds
        -- The real KT UI extender reads MAX wounds from the abbreviated key
        -- `state.stats.W` (not `Wounds`). Keep it in sync so switching operatives
        -- updates the fancy wound bar instead of showing the previous op's max.
        ms.stats.W = data.stats.Wounds
    end

    -- 2. Name
    if data.name and ms.info.name ~= data.name then
        table.insert(changes, string.format("Name: %s -> %s", trunc(ms.info.name, 30), data.name))
        ms.info.name = data.name
        ms.info.modelType = data.name
    end

    -- 3. Keywords
    if data.keywords and not tableEq(ms.info.categories, data.keywords) then
        table.insert(changes, "Keywords updated")
        ms.info.categories = data.keywords
    end

    -- 4. Weapons (always clear and replace)
    if data.weapons then
        local weaponNames = {}
        for _, w in ipairs(data.weapons) do
            table.insert(weaponNames, w.plain_name or "?")
        end
        table.insert(changes, string.format("Weapons: %s", table.concat(weaponNames, ", ")))

        ms.info.weapons = data.weapons

        local ups = {}
        for _, w in ipairs(data.weapons) do
            table.insert(ups, w.plain_name or w.name)
        end
        ms.info.upgrades = ups

        if data.weapon_rules then
            ms.info.rules = data.weapon_rules
        else
            ms.info.rules = {}
        end
    end

    -- 5. Abilities
    if data.abilities then
        local oldA = ms.info.abilities or {}
        if not tableEq(oldA, data.abilities) then
            for _, ab in ipairs(data.abilities) do
                table.insert(changes, string.format("Ability: %s", ab.name or "?"))
            end
            ms.info.abilities = data.abilities
        end
    end

    -- 6. Actions
    if data.actions then
        local oldAc = ms.info.actions or {}
        if not tableEq(oldAc, data.actions) then
            for _, ac in ipairs(data.actions) do
                table.insert(changes, string.format("Action: %s", ac.name or "?"))
            end
            ms.info.actions = data.actions
        end
    end

    -- 7. Description
    if data.description then
        local oldDesc = model.getDescription()
        if oldDesc ~= data.description then
            model.setDescription(data.description)
            if #changes == 0 then
                table.insert(changes, "Description updated")
            end
        end
    end

    -- 8. Nickname (order + wounds + name)
    if data.stats and data.stats.Wounds then
        local w = data.stats.Wounds
        local cur = model.getName()
        local wStr = string.format("{%d/%d}", w, w)
        -- Extract order prefix (e.g. "[FF5500]E[-] ") if present
        local prefix = cur:match("^(%[%x+%].-%[%-%]%s*)") or ""
        cur = prefix .. wStr .. " " .. (data.name or cur)
        model.setName(cur)
    end

    -- Write back
    -- A plain model (no KTUI tag), a model scripted by the ORIGINAL extender
    -- (KTUIMini without our KTUIMiniDatacard tag) or our OWN managed mini on an
    -- old version gets the current composed script + this card's movement block
    -- (re)installed, so "Load stats" alone fully scripts a model. Our script is a
    -- superset of the original extender's. Command-node replacement always
    -- reinstalls. playerColor (optional) assigns the KTUI owner on a (re)stamp.
    local installedScript = modelScript or withMovementBlock(KTUI_MODELSCRIPT)
    local isForeign = isKtui and not isManaged
    local needsScript = (replaceScript or (not isKtui) or isForeign or ktuiOutdated)
        and installedScript ~= nil and installedScript ~= ""
    if #changes > 0 or needsScript then
        -- Bake the KTUI owner into the persisted state (never a post-reload call).
        -- The table-level Save/Load Positions + Ready Operatives SKIP any model whose
        -- getOwningPlayer() is nil, so state.owner must be a seated player's steam_id
        -- AND must survive every reload in the chain. Keep an existing owner, else
        -- assign the loader; loadState restores it, so it persists (no race).
        if not ms.owner or ms.owner == "" then
            local prev
            if isKtui then pcall(function() prev = model.call("getOwningPlayer") end) end
            if prev and prev.steam_id and prev.steam_id ~= "" then
                ms.owner = prev.steam_id
            elseif playerColor and Player[playerColor] and Player[playerColor].steam_id ~= "" then
                ms.owner = Player[playerColor].steam_id
            end
        end
        model.script_state = JSON.encode(ms)
        if needsScript then
            -- Install (plain model) or upgrade (our managed mini on an old version)
            -- the composed KTUI script + tags, then reload. State (owner/wounds) is
            -- preserved via the script_state we just wrote.
            model.setLuaScript(installedScript)
            if not model.hasTag("KTUIMini") then model.addTag("KTUIMini") end
            model.addTag("KTUIMiniDatacard")
            table.insert(changes, replaceScript and "Installed command-node model script"
                or ((ktuiOutdated or isForeign) and "Upgraded KTUI script" or "Prepared model for KTUI extender"))
            model.reload()
        else
            -- Already a KTUI mini (ours OR the real extender): refresh in place so
            -- the existing script/UI is preserved.
            --
            -- First heal the real extender's malformed getWoundPanelWidth (see
            -- healExtenderScript). If we detect it, patch this model's OWN copy of
            -- the script (never the extender object) and reload so the corrected
            -- chunk re-parses; onLoad rebuilds the fancy UI from the script_state we
            -- just wrote. This is what makes repeat loads consistent.
            local healed, didHeal = healExtenderScript(model.getLuaScript() or "")
            if didHeal then
                model.setLuaScript(healed)
                pcall(function() model.reload() end)
                table.insert(changes, "Patched extender UI script")
            else
                -- Redraw the base ring (refreshVectors) AND the status UI
                -- (refreshUI). Each is guarded so one failure can't halt the apply.
                -- Fall back to a full reload() only if the in-place refresh throws;
                -- reload re-runs the extender's onLoad -> loadState, which re-reads
                -- the valid script_state we just wrote (uiHeight etc. guaranteed
                -- present), rebuilding the fancy UI cleanly.
                local ok = pcall(function()
                    model.call("loadState")
                    pcall(function() model.call("refreshVectors") end)
                    model.call("refreshUI")
                end)
                if not ok then
                    pcall(function() model.reload() end)
                end
            end
        end
    end

    return changes
end

-- main entry

function reportChanges(changes, playerColor)
    if #changes == 0 then
        broadcastToColor("Already up to date.", playerColor, Color.White)
    elseif #changes == 1 then
        broadcastToColor("Updated: " .. changes[1], playerColor, Color.Green)
    else
        local msg = "Updated:\n"
        for _, c in ipairs(changes) do
            msg = msg .. " - " .. c .. "\n"
        end
        broadcastToColor(msg, playerColor, Color.Green)
    end
end

function showSelectionPanel(data, model, playerColor)
    pendingData = data
    pendingModel = model
    pendingPlayerColor = playerColor
    selectionData = data.selection

    -- Initialize exclusive sets (convert 0-based to 1-based)
    exclusiveSets = {}
    if data.selection.exclusive_sets then
        for _, set in ipairs(data.selection.exclusive_sets) do
            local luaSet = {}
            for _, idx in ipairs(set) do
                table.insert(luaSet, idx + 1)
            end
            table.insert(exclusiveSets, luaSet)
        end
    end
    activeSet = 1

    -- Pre-select first option in each group of the active set
    groupSelections = {}
    if #exclusiveSets > 0 then
        for _, g in ipairs(exclusiveSets[activeSet]) do
            groupSelections[g] = 1
        end
    else
        for g = 1, #data.selection.groups do
            groupSelections[g] = 1
        end
    end

    self.UI.setXml(buildSelectionPanelXml(data.selection))
    broadcastToColor("Choose options, then click Apply.", playerColor, Color.Yellow)
end

-- True only when this card's operative has faction-rule upgrade choices in its
-- GMNotes. Operatives without upgrades get no "Choose upgrades" context item.
function hasUpgrades()
    local ok, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
    if not ok or type(data) ~= "table" then return false end
    local up = data.upgrades
    return up ~= nil and type(up.options) == "table" and #up.options > 0
end

-- True when this card's operative has the given keyword (e.g. "MOUNTED"),
-- read from GMNotes.keywords. Used to gate the "Add sprint action" item.
function hasKeyword(kw)
    local ok, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
    if not ok or type(data) ~= "table" or type(data.keywords) ~= "table" then return false end
    kw = tostring(kw):upper()
    for _, k in ipairs(data.keywords) do
        if tostring(k):upper() == kw then return true end
    end
    return false
end

-- The card's model script plus its movement block (Sprint/Turn/Leap for
-- MOUNTED operatives, else Move/Dash), as stamped by "Load stats".
function withMovementBlock(script)
    if type(script) ~= "string" or script == "" then return script end
    local movement = (hasKeyword("MOUNTED") and SPRINT_TOOL_CODE) or MOVE_TOOL_CODE
    if type(movement) ~= "string" or movement == "" then return script end
    return script .. "\n\n" .. movement
end

-- Generic in-place injector/updater for a TAGGED block of Lua on a MODEL.
-- Strips any existing block delimited by `startMarker` .. `endMarker` (any
-- version) and appends the current `code`. When the tag is ABSENT (an older
-- model, or a first install) it simply appends -- so it works as both installer
-- and updater, and still overwrites/extends models that predate the tags. The
-- host script and script_state are left intact. Returns true if a block existed
-- (i.e. this was an update rather than a fresh install).
-- Convention going forward: wrap every injectable function block in the model
-- source with `-- START KT_<NAME> --` / `-- END KT_<NAME> --` so it can be
-- find/replaced in place with an improved version.

-- Heal a known defect in the third-party "KT Command Node UI Extender" script
-- that the extender object stamps onto models. Its getWoundPanelWidth() is
-- written with bare `if` where it needs `elseif`:
--     if wounds <= 7 then  return 60
--     if wounds <= 10 then return 80      -- should be elseif
--     if wounds <= 14 then return 100     -- should be elseif
--     elseif wounds <= 18 then return 120
--     else return 140 end
--     end
-- Those two bare ifs nest instead of chaining, so the function is 2 `end`s short.
-- On its own the missing ends are tolerated at end-of-file, but as soon as we
-- append our movement tool the deficit swallows the start of the appended code
-- and a callee inside refreshUI resolves to nil ("attempt to call a nil value"
-- -- the model loads once, then breaks the next time it is loaded).
--
-- We cannot edit the extender object, but every model carries its OWN copy of the
-- script, so we patch that copy: converting the two bare ifs to `elseif` makes the
-- two existing `end`s correctly close the if-chain and the function. Returns the
-- (possibly healed) code plus a boolean telling whether anything changed.
function healExtenderScript(code)
    if type(code) ~= "string" or code == "" then return code, false end
    if not code:find("getWoundPanelWidth", 1, true) then return code, false end
    local healed, a, b = code, 0, 0
    healed, a = healed:gsub("(return%s+60%s+)if(%s+wounds%s*<=%s*10%s+then)", "%1elseif%2")
    healed, b = healed:gsub("(return%s+80%s+)if(%s+wounds%s*<=%s*14%s+then)", "%1elseif%2")
    return healed, (a + b) > 0
end

function injectBlock(model, startMarker, endMarker, code)
    local lua = model.getLuaScript() or ""
    local existed = false
    -- 1) Remove EVERY current-format block (startMarker..endMarker). Looping so
    --    that several stacked copies (from older always-append builds) all go.
    while true do
        local s = lua:find(startMarker, 1, true)
        if not s then break end
        existed = true
        local e = lua:find(endMarker, s, true)
        if e then
            local nl = lua:find("\n", e, true)
            lua = nl and (lua:sub(1, s - 1) .. lua:sub(nl + 1)) or lua:sub(1, s - 1)
        else
            lua = lua:sub(1, s - 1)
            break
        end
    end
    -- 2) Remove any LEGACY bare-marker block. Older builds appended the tool with
    --    just "-- KT_<NAME>_V1" and no END marker, always at the END of the
    --    script, so strip from the first legacy marker to the end (this clears
    --    however many copies accumulated). Derived from startMarker:
    --    "-- START KT_SPRINT_TOOL_" -> "-- KT_SPRINT_TOOL_V1".
    local legacyMarker = startMarker:gsub("START ", "") .. "V1"
    local ls = lua:find(legacyMarker, 1, true)
    if ls then
        existed = true
        lua = lua:sub(1, ls - 1)
    end
    lua = lua:gsub("%s+$", "")
    -- Heal a malformed foreign extender script (see healExtenderScript) BEFORE
    -- appending so the extender's missing `end`s can't swallow our code.
    lua = healExtenderScript(lua)
    model.setLuaScript(lua .. "\n\n" .. code)
    Wait.frames(function() if model ~= nil then model.reload() end end, 10)
    return existed
end

-- Append the movement tool (SPRINT_TOOL_CODE, embedded on mounted cards) to the
-- model on top, adding "Sprint", "Turn" and "Leap" context items to it.
-- Injection-safe: the tool chains onLoad/onPickUp and never writes script_state.
function addSprintAction(playerColor)
    if type(SPRINT_TOOL_CODE) ~= "string" or SPRINT_TOOL_CODE == "" then
        broadcastToColor("Sprint tool code missing - regenerate the cards.", playerColor, Color.Orange)
        return
    end
    local model = findModelOnCard()
    if not model then
        broadcastToColor("Place the model on this card first.", playerColor, Color.Orange)
        return
    end
    -- Re-running installs the CURRENT version (doubles as an updater).
    local updating = injectBlock(model, "-- START KT_SPRINT_TOOL_", "-- END KT_SPRINT_TOOL_", SPRINT_TOOL_CODE)
    if updating then
        broadcastToColor("Sprint action updated to the latest version.", playerColor, {0.2, 0.85, 0.3})
    else
        broadcastToColor("Sprint action added. Right-click the model -> Sprint / Turn / Leap.", playerColor, {0.2, 0.85, 0.3})
    end
end

-- Append the Move tool (MOVE_TOOL_CODE, embedded on non-mounted cards) to the
-- model on top, adding a "Move" context item to it. Injection-safe: the tool
-- chains onLoad/onPickUp and never writes script_state.
function addMoveAction(playerColor)
    if type(MOVE_TOOL_CODE) ~= "string" or MOVE_TOOL_CODE == "" then
        broadcastToColor("Move tool code missing - regenerate the cards.", playerColor, Color.Orange)
        return
    end
    local model = findModelOnCard()
    if not model then
        broadcastToColor("Place the model on this card first.", playerColor, Color.Orange)
        return
    end
    -- Re-running installs the CURRENT version (doubles as an updater).
    local updating = injectBlock(model, "-- START KT_MOVE_TOOL_", "-- END KT_MOVE_TOOL_", MOVE_TOOL_CODE)
    if updating then
        broadcastToColor("Move action updated to the latest version.", playerColor, {0.2, 0.85, 0.3})
    else
        broadcastToColor("Move action added. Right-click the model -> Move.", playerColor, {0.2, 0.85, 0.3})
    end
end

-- True only when this card's operative uses an oval base (two different base
-- dimensions). Round-base operatives get no "Rotate base 90" context item.
function hasOvalBase()
    local ok, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
    if not ok or type(data) ~= "table" then return false end
    local bx, bz = parseBaseSize(data.stats and data.stats.Base)
    return bx ~= nil and bz ~= nil and not valEq(bx, bz)
end

-- Rotate the oval base 90 degrees (KT UI compatible). The KT UI extender stores
-- base = { x, z } (axis-aligned, no rotation field), so swapping x<->z is the only
-- orientation it can render. We patch the model's OWN state and reload its OWN
-- script -- never setLuaScript -- so the KT UI extender is preserved.
function rotateBase90(playerColor)
    local model = findModelOnCard()
    if not model then
        broadcastToColor("Place the model on this card first.", playerColor, Color.Orange)
        return
    end
    local okd, ms = pcall(function() return JSON.decode(model.script_state or "") end)
    if not okd or type(ms) ~= "table" then
        broadcastToColor("Load stats to this model first.", playerColor, Color.Orange)
        return
    end
    local bx = ms.base and tonumber(ms.base.x)
    local bz = ms.base and tonumber(ms.base.z)
    if not (bx and bz) then
        local ok2, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
        if ok2 and data then bx, bz = parseBaseSize(data.stats and data.stats.Base) end
    end
    if not (bx and bz) or valEq(bx, bz) then
        broadcastToColor("This operative has a round base -- nothing to rotate.", playerColor, Color.Orange)
        return
    end
    ms.base = { x = bz, z = bx }   -- swap = rotate the oval RING 90 degrees
    -- Also rotate the operative FRONT: Sprint/Turn/Leap derive their heading from
    -- the transform + a per-model kt_front offset (0/90/180/270). Bumping it here
    -- keeps the movement direction aligned with the (now-rotated) long axis and
    -- lets players correct sculpts that otherwise run tail-first. KTUI ignores
    -- this key but preserves it (loadState/saveState round-trip the whole table).
    ms.kt_front = ((tonumber(ms.kt_front) or 0) + 90) % 360
    model.script_state = JSON.encode(ms)
    model.reload()
    broadcastToColor(string.format("Base rotated 90 (now %sx%s, front +%d).", tostring(bz), tostring(bx), ms.kt_front), playerColor, Color.Green)
end

function proceedLoad(playerColor, data, model, ignoreWeapons)
    if (not ignoreWeapons) and data.selection and data.selection.groups and #data.selection.groups > 0 then
        showSelectionPanel(data, model, playerColor)
    else
        local changes = diffAndApply(model, data, playerColor)
        reportChanges(changes, playerColor)
        pendingData = nil
        pendingModel = nil
        pendingPlayerColor = nil
        -- No loadout popup: the stats step finished synchronously, so advance the
        -- "Load everything" chain now (no-op unless it is active).
        if loadEverythingActive then afterStatsLoaded(playerColor) end
    end
end

-- ===== "Load everything" orchestrator =====
-- One click runs the full setup IN ORDER: load stats (forcing the loadout popup
-- when the operative has one) -> apply faction upgrades if any -> faction-rule
-- popup if any (chapter tactics / gore tanks) -> operative counters if any ->
-- movement. The stats, upgrade and faction-rule steps use ASYNC selection
-- popups, so the chain is advanced from their Apply handlers, guarded by this
-- flag; the counters + movement steps are synchronous. Any Cancel aborts the
-- chain. The individual menu items still work standalone. (Rotate base excluded.)
--
-- Each stats/counters/movement step rewrites the model's Lua and reload()s it
-- (~10 frames later). Reloads that stack in the same frame make TTS leave TWO
-- overlapping copies of the model, so between every mutate+reload step we WAIT a
-- short window for the previous reload to settle. Each step re-acquires the
-- model via findModelOnCard(), so it always works on the freshly reloaded object.
loadEverythingActive = false
local LOAD_EVERYTHING_STEP_FRAMES = 45   -- window between mutate+reload steps (the composed KTUI script is large -> reload needs longer to settle)

-- Run nextFn(playerColor) after a short settle window, if the chain is still active.
function loadEverythingWait(nextFn, playerColor)
    if not loadEverythingActive then return end
    Wait.frames(function()
        if loadEverythingActive then nextFn(playerColor) end
    end, LOAD_EVERYTHING_STEP_FRAMES)
end

function loadEverything(playerColor)
    loadEverythingActive = true
    loadStatsToModel(playerColor)          -- continues via afterStatsLoaded(...)
end

-- After the STATS step (called from onApplySelection and the sync path above).
function afterStatsLoaded(playerColor)
    if not loadEverythingActive then return end
    if hasUpgrades() then
        chooseUpgrades(playerColor)        -- async -> continues via afterUpgradesLoaded
    else
        -- Stats just reloaded the model; settle before the next step.
        loadEverythingWait(afterFactionRuleStep, playerColor)
    end
end

-- After the UPGRADES step (Exodite <archetype> UPGRADE picks). Continue to the
-- faction-rule popup step.
function afterUpgradesLoaded(playerColor)
    if not loadEverythingActive then return end
    -- Upgrades just refreshed/reloaded the model; settle before the next step.
    loadEverythingWait(afterFactionRuleStep, playerColor)
end

-- Faction-rule popup step (e.g. AoD "Chapter Tactics", Goremongers "Gore Tanks"),
-- generated as applyFactionRule() on teams that use the select-1/2 popup. It is
-- an ASYNC popup: its Apply handler resumes via afterFactionRuleLoaded and its
-- Cancel aborts the chain. Cards without a popup skip straight ahead.
function afterFactionRuleStep(playerColor)
    if not loadEverythingActive then return end
    if type(applyFactionRule) == "function" then
        applyFactionRule(playerColor)      -- async -> continues via afterFactionRuleLoaded
    else
        afterFactionRuleLoaded(playerColor)
    end
end

-- After the FACTION-RULE popup (or when there is none). Continue to counters.
function afterFactionRuleLoaded(playerColor)
    if not loadEverythingActive then return end
    loadEverythingWait(afterCountersStep, playerColor)
end

-- Operative counters are injected by an APPENDED feature block. A card may have
-- the MULTI counter menu (addOperativeCountersToModel, e.g. Exodite) OR the
-- SINGLE counter (addOperativeCounterToModel, e.g. Goremongers "Gore Tank") --
-- run whichever exists. Both are synchronous (model rewrite + reload), so settle
-- before movement; when neither exists, go straight to movement.
function afterCountersStep(playerColor)
    if not loadEverythingActive then return end
    local didCounter = false
    if type(addOperativeCountersToModel) == "function" then
        addOperativeCountersToModel(playerColor)
        didCounter = true
    end
    if type(addOperativeCounterToModel) == "function" then
        addOperativeCounterToModel(playerColor)
        didCounter = true
    end
    if didCounter then
        loadEverythingWait(afterCountersLoaded, playerColor)
    else
        afterCountersLoaded(playerColor)
    end
end

-- After the COUNTERS step. Adds the movement action (the final step) and ends.
function afterCountersLoaded(playerColor)
    if not loadEverythingActive then return end
    loadEverythingActive = false
    if type(SPRINT_TOOL_CODE) == "string" and hasKeyword("MOUNTED") then
        addSprintAction(playerColor)
    elseif type(MOVE_TOOL_CODE) == "string" then
        addMoveAction(playerColor)
    end
end

-- Abort the chain (called from the Cancel handlers of either popup).
function cancelLoadEverything()
    loadEverythingActive = false
end

-- ===== Faction-rule upgrades (mounted operatives pick N of M) =====

function chooseUpgrades(playerColor)
    local raw = self.getGMNotes()
    local ok, data = pcall(function() return JSON.decode(raw or "") end)
    if not ok or not data then
        broadcastToColor("No stat data on this card.", playerColor, Color.Red)
        return
    end
    local up = data.upgrades
    if not up or not up.options or #up.options == 0 then
        broadcastToColor("This datacard has no upgrade choices.", playerColor, Color.Orange)
        return
    end
    local model = findModelOnCard()
    if not model then
        broadcastToColor("Place the model on this card first.", playerColor, Color.Orange)
        return
    end
    upgradeOptions = up.options
    upgradeSelect = tonumber(up.select) or 2
    upgradeChosen = {}
    upgradeModel = model
    upgradeData = data
    upgradePlayerColor = playerColor
    self.UI.setXml(buildUpgradePanelXml(up.options, upgradeSelect))
    broadcastToColor(string.format("Select %d upgrades, then click Apply.", upgradeSelect), playerColor, Color.Yellow)
end

function buildUpgradePanelXml(options, selectN)
    local rows = ""
    for i, opt in ipairs(options) do
        local label = opt.name or ("Upgrade " .. i)
        label = label:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")
        rows = rows .. string.format(
            '<Toggle id="upg_%d" isOn="false" onValueChanged="onUpgradeToggle" '
            .. 'fontSize="11" textColor="#FFFFFF" colors="#444444|#666666|#333333|#222222" '
            .. 'toggleWidth="18" toggleHeight="18">%s</Toggle>\n', i, label)
    end
    local h = 74 + #options * 26
    return string.format([[
<Panel id="upgradePanel" active="true" width="264" height="%d"
       color="rgba(0,0,0,0.92)" padding="6 6 6 6" position="0 0 -50"
       rotation="0 0 180" allowDragging="true">
  <VerticalLayout spacing="3" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="12" fontStyle="Bold" color="#FF9900" alignment="MiddleCenter" preferredHeight="20">Choose %d Upgrades</Text>
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    %s
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    <HorizontalLayout spacing="4" preferredHeight="24">
      <Button id="btnUpgApply" onClick="onApplyUpgrades" fontSize="10" fontStyle="Bold" colors="#2E7D32|#388E3C|#1B5E20|#555555" textColor="#FFFFFF">Apply</Button>
      <Button id="btnUpgCancel" onClick="onCancelUpgrades" fontSize="10" colors="#C62828|#D32F2F|#B71C1C|#555555" textColor="#FFFFFF">Cancel</Button>
    </HorizontalLayout>
  </VerticalLayout>
</Panel>
]], h, selectN, rows)
end

function _upgradeCount()
    local n = 0
    for _ in pairs(upgradeChosen) do n = n + 1 end
    return n
end

function onUpgradeToggle(player, value, id)
    local i = tonumber(id:match("upg_(%d+)"))
    if not i then return end
    if value == "True" then
        if _upgradeCount() >= upgradeSelect then
            -- Enforce the limit: bounce this toggle back off.
            self.UI.setAttribute(id, "isOn", "false")
            broadcastToColor(string.format("Pick exactly %d -- deselect one first.", upgradeSelect), upgradePlayerColor, Color.Orange)
            return
        end
        upgradeChosen[i] = true
    else
        upgradeChosen[i] = nil
    end
end

function onApplyUpgrades(player, value, id)
    if _upgradeCount() ~= upgradeSelect then
        broadcastToColor(string.format("Select exactly %d upgrades.", upgradeSelect), upgradePlayerColor, Color.Orange)
        return
    end
    self.UI.setXml("")
    if not upgradeData or not upgradeModel or not upgradeOptions then return end
    local data = upgradeData
    data.abilities = data.abilities or {}
    local chosenNames = {}
    for i in pairs(upgradeChosen) do
        local opt = upgradeOptions[i]
        if opt then
            table.insert(data.abilities, { name = opt.name, text = opt.text })
            table.insert(chosenNames, opt.name)
        end
    end
    local changes = diffAndApply(upgradeModel, data, nil)
    broadcastToColor("Upgrades applied: " .. table.concat(chosenNames, ", "), upgradePlayerColor, Color.Green)
    local pc = upgradePlayerColor
    upgradeChosen = {}
    upgradeModel = nil
    upgradeData = nil
    upgradeOptions = nil
    -- Advance the "Load everything" chain to the movement step (no-op unless active).
    if loadEverythingActive then afterUpgradesLoaded(pc) end
end

function onCancelUpgrades(player, value, id)
    self.UI.setXml("")
    cancelLoadEverything()
    broadcastToColor("Upgrade selection cancelled.", upgradePlayerColor or (player and player.color) or "White", Color.White)
    upgradeChosen = {}
    upgradeModel = nil
    upgradeData = nil
    upgradeOptions = nil
end

function loadStatsToModelAll(playerColor)
    local raw = self.getGMNotes()
    if raw == nil or raw == "" then
        broadcastToColor("No stat data on this card.", playerColor, Color.Red)
        return
    end

    local ok, data = pcall(function() return JSON.decode(raw) end)
    if not ok or data == nil then
        broadcastToColor("Failed to parse card data.", playerColor, Color.Red)
        return
    end

    -- Base (incl. oval) applies in its default orientation; use "Rotate base 90"
    -- afterwards if a mesh needs the oval turned.
    local modelAll = findModelOnCard()
    if modelAll == nil then
        broadcastToColor("Place a model on this card first.", playerColor, Color.Orange)
        return
    end
    proceedLoad(playerColor, data, modelAll, true)
end

function loadStatsToModel(playerColor)
    local raw = self.getGMNotes()
    if raw == nil or raw == "" then
        broadcastToColor("No stat data on this card.", playerColor, Color.Red)
        return
    end

    local ok, data = pcall(function() return JSON.decode(raw) end)
    if not ok or data == nil then
        broadcastToColor("Failed to parse card data.", playerColor, Color.Red)
        return
    end

    -- Base (incl. oval) applies in its default orientation; use "Rotate base 90"
    -- afterwards if a mesh needs the oval turned.
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a model on this card first.", playerColor, Color.Orange)
        return
    end
    proceedLoad(playerColor, data, model, false)
end

NODE_COUNTER_SETUP = [====[{"goremongers": {"name": "Gore Tank", "kind": "counter"}, "exodite-dragon-masters": {"name": "Exodite Counters", "kind": "counter"}, "angels-of-death": {"name": "Chapter Tactics", "select": 2, "options": [{"name": "Aggressive"}, {"name": "Dueller"}, {"name": "Resolute"}, {"name": "Stealthy"}, {"name": "Mobile"}, {"name": "Hardy"}, {"name": "Sharpshooter"}, {"name": "Siege Specialist"}], "kind": "choice"}, "chaos-cult": {"name": "Accursed Gifts", "select": 1, "applies_to": ["MUTANT", "TORMENT"], "operative_select_count": {"MUTANT": 1, "TORMENT": 2}, "options": [{"name": "Deformed Wings"}, {"name": "Fleet"}, {"name": "Chitinous"}, {"name": "Horned"}, {"name": "Sinewed"}, {"name": "Barbed"}], "kind": "choice"}, "legionaries": {"name": "Marks of Chaos", "select": 1, "options": [{"name": "Khorne"}, {"name": "Nurgle"}, {"name": "Slaanesh"}, {"name": "Tzeentch"}, {"name": "Undivided"}], "kind": "choice"}}]====]

function ktCommandNodeAddCounters(params)
    local findModelOnCard = function() return params.model end
    if params.team == "goremongers" then


-- ===== OPERATIVE COUNTER: GORE TANK =====

OC_NAME = "Gore Tank"
OC_INIT_VALUE = 0
OC_MIN_VAL = 0
OC_MAX_VAL = 2

OC_HELPER_FUNCS = [==[
--OC1_HELP:START

-- Gore Tank Counter (auto-injected)
function getOperativeCounterImage()
  if not state or not state.operative_counter then return "oc_asset_0" end
  local v = state.operative_counter.current or 0
  local assets = {[0]="oc_asset_0", [1]="oc_asset_1", [2]="oc_asset_2"}
  return assets[v] or "oc_asset_0"
end

function change_operative_counter(player, value, id)
  if not state.operative_counter then return end
  local current = state.operative_counter.current or 0
  local maxv = state.operative_counter.max or 2
  local minv = state.operative_counter.min or 0
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.operative_counter.current = current
  if refreshUI then refreshUI() end
  local labels = {[0]="Empty", [1]="Half", [2]="Full"}
  broadcastToColor("Gore Tank: " .. (labels[current] or "?"), player.color, Color.Yellow)
end

--OC1_HELP:END
]==]

OC_ASSET_LINES = [==[
    {name="oc_asset_0", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/goremongers/tokens/goremongers-gore-tank-empty.png]=]},
    {name="oc_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/goremongers/tokens/goremongers-gore-tank-half.png]=]},
    {name="oc_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/goremongers/tokens/goremongers-gore-tank-full.png]=]},
]==]

OC_PANEL_XML = "\n    <Panel color=\"#80808000\" outline=\"#FFFF00\" outlineSize=\"3 3\" width=\"45\" height=\"45\" offsetXY=\"0 -10\">"
    .. "\n      <Image id=\"ktcnid-status-operative-counter\" image=\""
    .. "]]..getOperativeCounterImage()..[["
    .. "\" preserveAspect=\"true\" rectAlignment=\"MiddleCenter\" onClick=\"change_operative_counter\" />"
    .. "\n    </Panel>"

-- Strip helpers so re-applying UPDATES in place (mirrors the sprint/move and
-- multi-counter behaviour) instead of bailing with "already has".
function ocStrip1(s, a, b)
    while true do
        local i = s:find(a, 1, true)
        if not i then break end
        local j = s:find(b, i, true)
        if not j then return s:sub(1, i - 1) end
        s = s:sub(1, i - 1) .. s:sub(j + #b)
    end
    return s
end

function ocStripPanelById1(s, id)
    while true do
        local idpos = s:find(id, 1, true)
        if not idpos then break end
        local ps, from = nil, 1
        while true do
            local p = s:find("<Panel", from, true)
            if not p or p > idpos then break end
            ps, from = p, p + 1
        end
        local pe = s:find("</Panel>", idpos, true)
        if not ps or not pe then break end
        s = s:sub(1, ps - 1) .. s:sub(pe + 8)
    end
    return s
end

function ocStripLines1(s, sub)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not line:find(sub, 1, true) then out[#out + 1] = line end
    end
    return table.concat(out, "\n")
end

function addOperativeCounterToModel(playerColor)
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a KTUIMini model on this card first.", playerColor, Color.Orange)
        return
    end

    local modelLua = model.getLuaScript() or ""
    if modelLua == "" then
        broadcastToColor("Model has no Lua script (not a KTUI model?).", playerColor, Color.Red)
        return
    end

    local existed = modelLua:find("ktcnid%-status%-operative%-counter") ~= nil

    -- Remove any prior copy (old OR new) then (re)inject.
    modelLua = ocStripPanelById1(modelLua, 'id="ktcnid-status-operative-counter"')
    modelLua = ocStripLines1(modelLua, 'name="oc_asset_')
    modelLua = ocStrip1(modelLua, "--OC1_HELP:START", "--OC1_HELP:END")

    local xmlPattern = "(<HorizontalLayout spacing=\"3\" width=\"@totalAtt\")"
    if modelLua:find(xmlPattern) then
        modelLua = modelLua:gsub(xmlPattern, OC_PANEL_XML .. "\n    %1")
    else
        broadcastToColor("Could not find attachment layout in model.", playerColor, Color.Red)
        return
    end

    local bundlePattern = "({name=\"Wound_red\"[^\n]+)"
    if modelLua:find(bundlePattern) then
        modelLua = modelLua:gsub(bundlePattern, "%1" .. OC_ASSET_LINES)
    end

    modelLua = modelLua .. OC_HELPER_FUNCS

    local modelState = model.script_state or "{}"
    local ok, mState = pcall(function() return JSON.decode(modelState) end)
    if not ok or not mState then mState = {} end
    local prev = mState.operative_counter
    local cur = (prev and prev.current) or OC_INIT_VALUE
    if cur < OC_MIN_VAL then cur = OC_MIN_VAL end
    if cur > OC_MAX_VAL then cur = OC_MAX_VAL end
    mState.operative_counter = { name = OC_NAME, current = cur, min = OC_MIN_VAL, max = OC_MAX_VAL }
    model.script_state = JSON.encode(mState)

    model.setLuaScript(modelLua)
    Wait.frames(function() model.reload() end, 10)

    if existed then
        broadcastToColor("Updated " .. OC_NAME .. " counter.", playerColor, Color.Green)
    else
        broadcastToColor("Added " .. OC_NAME .. " counter to model!", playerColor, Color.Green)
    end
end

local ocBaseOnLoad = onLoad
function onLoad()
    if ocBaseOnLoad then ocBaseOnLoad() end
    self.addContextMenuItem("Add " .. OC_NAME, addOperativeCounterToModel)
end

-- ===== END OPERATIVE COUNTER =====

        addOperativeCounterToModel(params.playerColor)
        return true
    end
    if params.team == "exodite-dragon-masters" then


-- ===== OPERATIVE COUNTERS =====

MOC_MENU_LABEL = "Add Exodite Counters"

-- Remove every region delimited by markers a..b (inclusive) from s. Used to
-- strip a previously-injected counter so re-adding UPDATES in place instead of
-- being skipped -- mirrors the sprint/move injectBlock behaviour.
function mocStrip(s, a, b)
    while true do
        local i = s:find(a, 1, true)
        if not i then break end
        local j = s:find(b, i, true)
        if not j then return s:sub(1, i - 1) end
        s = s:sub(1, i - 1) .. s:sub(j + #b)
    end
    return s
end

-- Remove a whole <Panel>...</Panel> that contains the given (plain) image id.
-- Works on OLD unmarked injections too, so updates never leave a duplicate id
-- (which would break the UI rebuild). Loops to clear stacked duplicates.
function mocStripPanelById(s, id)
    while true do
        local idpos = s:find(id, 1, true)
        if not idpos then break end
        local ps, from = nil, 1
        while true do
            local p = s:find("<Panel", from, true)
            if not p or p > idpos then break end
            ps, from = p, p + 1
        end
        local pe = s:find("</Panel>", idpos, true)
        if not ps or not pe then break end
        s = s:sub(1, ps - 1) .. s:sub(pe + 8)   -- 8 = #"</Panel>"
    end
    return s
end

-- Remove any asset-bundle line containing the given (plain) name prefix, so old
-- token entries don't pile up in the bundle when a counter is updated.
function mocStripAssetsByName(s, namePrefix)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not line:find(namePrefix, 1, true) then out[#out + 1] = line end
    end
    return table.concat(out, "\n")
end

function addOperativeCountersToModel(playerColor)
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a KTUIMini model on this card first.", playerColor, Color.Orange)
        return
    end
    local modelLua = model.getLuaScript() or ""
    if modelLua == "" then
        broadcastToColor("Model has no Lua script (not a KTUI model?).", playerColor, Color.Red)
        return
    end
    local modelState = model.script_state or "{}"
    local okS, mState = pcall(function() return JSON.decode(modelState) end)
    if not okS or not mState then mState = {} end
    local added = {}
    local updated = false
    local xmlPattern = '(<HorizontalLayout spacing="3" width="@totalAtt")'
    local bundlePattern = '({name="Wound_red"[^\n]+)'

    local counterCount, counterPosition = 0, 0

    local counterEnabled_movement_remaining = false
    for _, keyword in ipairs((mState.info or {}).categories or {}) do
        if keyword:upper() == "MOUNTED" then counterEnabled_movement_remaining = true end
    end
    if counterEnabled_movement_remaining then counterCount = counterCount + 1 end

    local counterEnabled_speed = true
    for _, keyword in ipairs((mState.info or {}).categories or {}) do
        if true then counterEnabled_speed = true end
    end
    if counterEnabled_speed then counterCount = counterCount + 1 end

    local counterEnabled_remaining_actions = false
    for _, keyword in ipairs((mState.info or {}).categories or {}) do
        if keyword:upper() == "MOUNTED" then counterEnabled_remaining_actions = true end
    end
    if counterEnabled_remaining_actions then counterCount = counterCount + 1 end

    local panelXml_movement_remaining = [==[

    <Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="-50 -10">
      <Image id="ktcnid-status-oc-movement_remaining" image="]]..getOperativeCounterImage_movement_remaining()..[[" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_movement_remaining" />
    </Panel>]==]
    local assetLines_movement_remaining = [==[

    {name="oc_movement_remaining_asset_0", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-0.png]=]},
    {name="oc_movement_remaining_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-1.png]=]},
    {name="oc_movement_remaining_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-2.png]=]},
    {name="oc_movement_remaining_asset_3", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-3.png]=]},
    {name="oc_movement_remaining_asset_4", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-4.png]=]},
    {name="oc_movement_remaining_asset_5", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-5.png]=]},
    {name="oc_movement_remaining_asset_6", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-6.png]=]},
    {name="oc_movement_remaining_asset_7", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-7.png]=]},
    {name="oc_movement_remaining_asset_8", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-8.png]=]},
    {name="oc_movement_remaining_asset_9", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-9.png]=]},
    {name="oc_movement_remaining_asset_10", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-10.png]=]},
    {name="oc_movement_remaining_asset_11", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-11.png]=]},
    {name="oc_movement_remaining_asset_12", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/counters/movement_remaining-12.png]=]},
]==]
    local helperFuncs_movement_remaining = [==[
--OC_HELP:movement_remaining:START

-- Movement Remaining Counter (auto-injected)
function getOperativeCounterImage_movement_remaining()
  if not state or not state.operative_counter_movement_remaining then return "oc_movement_remaining_asset_12" end
  local v = state.operative_counter_movement_remaining.current or 12
  local assets = {[0]="oc_movement_remaining_asset_0", [1]="oc_movement_remaining_asset_1", [2]="oc_movement_remaining_asset_2", [3]="oc_movement_remaining_asset_3", [4]="oc_movement_remaining_asset_4", [5]="oc_movement_remaining_asset_5", [6]="oc_movement_remaining_asset_6", [7]="oc_movement_remaining_asset_7", [8]="oc_movement_remaining_asset_8", [9]="oc_movement_remaining_asset_9", [10]="oc_movement_remaining_asset_10", [11]="oc_movement_remaining_asset_11", [12]="oc_movement_remaining_asset_12"}
  return assets[v] or "oc_movement_remaining_asset_12"
end

function change_operative_counter_movement_remaining(player, value, id)
  if not state.operative_counter_movement_remaining then return end
  local current = state.operative_counter_movement_remaining.current or 12
  local maxv = state.operative_counter_movement_remaining.max or 12
  local minv = state.operative_counter_movement_remaining.min or 0
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.operative_counter_movement_remaining.current = current
  if refreshUI then refreshUI() end
  local labels = {[0]="0", [1]="1", [2]="2", [3]="3", [4]="4", [5]="5", [6]="6", [7]="7", [8]="8", [9]="9", [10]="10", [11]="11", [12]="12"}
  broadcastToColor("Movement Remaining: " .. (labels[current] or "?"), player.color, Color.Yellow)
end

--OC_HELP:movement_remaining:END
]==]

    local panelXml_speed = [==[

    <Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="0 -10">
      <Image id="ktcnid-status-oc-speed" image="]]..getOperativeCounterImage_speed()..[[" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_speed" />
    </Panel>]==]
    local assetLines_speed = [==[

    {name="oc_speed_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-speed-3.png]=]},
    {name="oc_speed_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-speed-4.png]=]},
    {name="oc_speed_asset_3", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-speed-7.png]=]},
]==]
    local helperFuncs_speed = [==[
--OC_HELP:speed:START

-- Speed Counter (auto-injected)
function getOperativeCounterImage_speed()
  if not state or not state.operative_counter_speed then return "oc_speed_asset_1" end
  local v = state.operative_counter_speed.current or 1
  local assets = {[1]="oc_speed_asset_1", [2]="oc_speed_asset_2", [3]="oc_speed_asset_3"}
  return assets[v] or "oc_speed_asset_1"
end

function change_operative_counter_speed(player, value, id)
  if not state.operative_counter_speed then return end
  local current = state.operative_counter_speed.current or 1
  local maxv = state.operative_counter_speed.max or 3
  local minv = state.operative_counter_speed.min or 1
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.operative_counter_speed.current = current
  if refreshUI then refreshUI() end
  local labels = {[1]="SPEED 3-", [2]="SPEED 4+", [3]="SPEED 7+"}
  broadcastToColor("Speed: " .. (labels[current] or "?"), player.color, Color.Yellow)
end

--OC_HELP:speed:END
]==]

    local panelXml_remaining_actions = [==[

    <Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="50 -10">
      <Image id="ktcnid-status-oc-remaining_actions" image="]]..getOperativeCounterImage_remaining_actions()..[[" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_remaining_actions" />
    </Panel>]==]
    local assetLines_remaining_actions = [==[

    {name="oc_remaining_actions_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-1.png]=]},
    {name="oc_remaining_actions_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-2.png]=]},
    {name="oc_remaining_actions_asset_3", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-3.png]=]},
    {name="oc_remaining_actions_asset_4", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-4.png]=]},
]==]
    local helperFuncs_remaining_actions = [==[
--OC_HELP:remaining_actions:START

-- Remaining Actions Counter (auto-injected)
function getOperativeCounterImage_remaining_actions()
  if not state or not state.operative_counter_remaining_actions then return "oc_remaining_actions_asset_4" end
  local v = state.operative_counter_remaining_actions.current or 4
  local assets = {[1]="oc_remaining_actions_asset_1", [2]="oc_remaining_actions_asset_2", [3]="oc_remaining_actions_asset_3", [4]="oc_remaining_actions_asset_4"}
  return assets[v] or "oc_remaining_actions_asset_4"
end

function change_operative_counter_remaining_actions(player, value, id)
  if not state.operative_counter_remaining_actions then return end
  local current = state.operative_counter_remaining_actions.current or 4
  local maxv = state.operative_counter_remaining_actions.max or 4
  local minv = state.operative_counter_remaining_actions.min or 1
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.operative_counter_remaining_actions.current = current
  if refreshUI then refreshUI() end
  local labels = {[1]="1 Action", [2]="2 Actions", [3]="3 Actions", [4]="4 Actions"}
  broadcastToColor("Remaining Actions: " .. (labels[current] or "?"), player.color, Color.Yellow)
end

--OC_HELP:remaining_actions:END
]==]

    if counterEnabled_movement_remaining then
        panelXml_movement_remaining = panelXml_movement_remaining:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Movement Remaining: remove any prior copy (old OR new) then (re)inject.
    if mState.operative_counter_movement_remaining ~= nil or modelLua:find('id="ktcnid-status-oc-movement_remaining"', 1, true) then updated = true end
    modelLua = mocStripPanelById(modelLua, 'id="ktcnid-status-oc-movement_remaining"')
    modelLua = mocStripAssetsByName(modelLua, 'name="oc_movement_remaining_asset_')
    modelLua = mocStrip(modelLua, "--OC_HELP:movement_remaining:START", "--OC_HELP:movement_remaining:END")
    if modelLua:find(xmlPattern) then
        modelLua = modelLua:gsub(xmlPattern, panelXml_movement_remaining .. "\n    %1", 1)
    end
    if modelLua:find(bundlePattern) then
        modelLua = modelLua:gsub(bundlePattern, "%1" .. assetLines_movement_remaining, 1)
    end
    modelLua = modelLua .. helperFuncs_movement_remaining
    do
        local prev = mState.operative_counter_movement_remaining
        local cur = (prev and prev.current) or 12
        if cur < 0 then cur = 0 end
        if cur > 12 then cur = 12 end
        mState.operative_counter_movement_remaining = {name="Movement Remaining", current=cur, min=0, max=12}
    end
    table.insert(added, "Movement Remaining")
    end

    if counterEnabled_speed then
        panelXml_speed = panelXml_speed:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Speed: remove any prior copy (old OR new) then (re)inject.
    if mState.operative_counter_speed ~= nil or modelLua:find('id="ktcnid-status-oc-speed"', 1, true) then updated = true end
    modelLua = mocStripPanelById(modelLua, 'id="ktcnid-status-oc-speed"')
    modelLua = mocStripAssetsByName(modelLua, 'name="oc_speed_asset_')
    modelLua = mocStrip(modelLua, "--OC_HELP:speed:START", "--OC_HELP:speed:END")
    if modelLua:find(xmlPattern) then
        modelLua = modelLua:gsub(xmlPattern, panelXml_speed .. "\n    %1", 1)
    end
    if modelLua:find(bundlePattern) then
        modelLua = modelLua:gsub(bundlePattern, "%1" .. assetLines_speed, 1)
    end
    modelLua = modelLua .. helperFuncs_speed
    do
        local prev = mState.operative_counter_speed
        local cur = (prev and prev.current) or 1
        if cur < 1 then cur = 1 end
        if cur > 3 then cur = 3 end
        mState.operative_counter_speed = {name="Speed", current=cur, min=1, max=3}
    end
    table.insert(added, "Speed")
    end

    if counterEnabled_remaining_actions then
        panelXml_remaining_actions = panelXml_remaining_actions:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Remaining Actions: remove any prior copy (old OR new) then (re)inject.
    if mState.operative_counter_remaining_actions ~= nil or modelLua:find('id="ktcnid-status-oc-remaining_actions"', 1, true) then updated = true end
    modelLua = mocStripPanelById(modelLua, 'id="ktcnid-status-oc-remaining_actions"')
    modelLua = mocStripAssetsByName(modelLua, 'name="oc_remaining_actions_asset_')
    modelLua = mocStrip(modelLua, "--OC_HELP:remaining_actions:START", "--OC_HELP:remaining_actions:END")
    if modelLua:find(xmlPattern) then
        modelLua = modelLua:gsub(xmlPattern, panelXml_remaining_actions .. "\n    %1", 1)
    end
    if modelLua:find(bundlePattern) then
        modelLua = modelLua:gsub(bundlePattern, "%1" .. assetLines_remaining_actions, 1)
    end
    modelLua = modelLua .. helperFuncs_remaining_actions
    do
        local prev = mState.operative_counter_remaining_actions
        local cur = (prev and prev.current) or 4
        if cur < 1 then cur = 1 end
        if cur > 4 then cur = 4 end
        mState.operative_counter_remaining_actions = {name="Remaining Actions", current=cur, min=1, max=4}
    end
    table.insert(added, "Remaining Actions")
    end

    if #added == 0 then
        broadcastToColor("No counters to apply for this operative.", playerColor, Color.White)
        return
    end
    model.script_state = JSON.encode(mState)
    model.setLuaScript(modelLua)
    Wait.frames(function() model.reload() end, 10)
    local verb = updated and "Updated: " or "Added: "
    broadcastToColor(verb .. table.concat(added, ", "), playerColor, Color.Green)
end

local mocBaseOnLoad = onLoad
function onLoad()
    if mocBaseOnLoad then mocBaseOnLoad() end
    self.addContextMenuItem(MOC_MENU_LABEL, addOperativeCountersToModel)
end

-- ===== END OPERATIVE COUNTERS =====

        addOperativeCountersToModel(params.playerColor)
        return true
    end
    return false
end
