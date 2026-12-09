KT_MODELSCRIPT_VERSION = "90e0606ba681"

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





  self.UI.setXml(ktUiXml(xmlTable))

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

  self.UI.setCustomAssets(ktUiAssets(baseBundle))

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
-- END KTUI_EXTENDER_BASE --

-- START KT_TARGETING_LINES --
KT_TARGET_CONE_CODE = [=[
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
	local heading = obj.getRotation().y + (tonumber(st.kt_front) or 0)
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
local function edgeToward(e, wx, wz)
	local u, v = toLocal(e, wx, wz)
	local k = math.sqrt((u / e.a) ^ 2 + (v / e.b) ^ 2)
	if k < 1e-9 then return toWorld(e, e.a, 0) end
	return toWorld(e, u / k, v / k)
end
local function tangentPoints(e, px, pz)
	local u, v = toLocal(e, px, pz)
	local U, V = u / e.a, v / e.b
	local d = math.sqrt(U * U + V * V)
	if d <= 1 + 1e-6 then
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
local FAN_RAYS = 9
local RAY_LIFT = 0.1
local SHOOTING_UP = 0.5
local VANTAGE_HEIGHT = 1
local RAMPART_PROBE = 0.3
local RAMPART_MAX = 2.5
local INSIGNIFICANT_RAMPART = 1
local BARRICADE_NAMES = { "light barricade", "portable barricade" }
local CONTROL_RANGE = 1
local COVER_DENIED_WITHIN = 2
local ANALYSE_EVERY = 6
local COL_LIGHT = { 1, 0.55, 0 }
local COL_HEAVY = { 0.95, 0.1, 0.1 }
local COL_OBSCURED = { 0.7, 0.3, 1 }
local IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true, Dice = true,
                       Tile = true }
local IGNORE_TAGS = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective" }
local BOARD_MIN_SIDE = 12
local NO_COVER_NAMES = { "teleport", "fire step", "razor wire", "ladder" }
local TERRAIN_NAMES = { "g4: objective marker" }
local MARKER_MIN_HEIGHT = 1
local MARKER_MAX_RADIUS = 20 * 0.0393701
local OPENING_NAMES = { "open door", "breached wall", "open hatchway" }
coverState = nil
obscuredState = false
tooCloseState = false
activeColor = nil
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
local function firstLine(obj)
	local text = tostring(obj.getDescription() or ""):lower()
	local start = text:find("%S") or 1
	local stop = text:find("\n", start, true)
	return text:sub(start, stop and stop - 1 or #text)
end
local function isTerrainMarker(obj)
	return nameStarts(obj, TERRAIN_NAMES)
end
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
local function terrainKind(obj)
	local desc = tostring(obj.getDescription() or ""):lower()
	for _, text in ipairs({ tostring(obj.getName() or ""):lower(), firstLine(obj), desc }) do
		if text:find("heavy", 1, true) then return "heavy" end
		if text:find("light", 1, true) or text:find("portable", 1, true) then return "light" end
	end
	return "heavy"
end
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
local function supportsOf(model, skip)
	local pos, bottom = model.getPosition(), baseBottom(model)
	local hits = Physics.cast({ origin = { x = pos.x, y = bottom + 0.5, z = pos.z },
		direction = { x = 0, y = -1, z = 0 }, type = 1, max_distance = 1.5 }) or {}
	for _, hit in ipairs(hits) do
		local obj = hit.hit_object
		if not isIgnored(obj) and not isTerrainMarker(obj) then skip[guidOf(obj)] = true end
	end
end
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
local function rampartKind(obj)
	local desc = tostring(obj.getDescription() or ""):lower()
	if desc:find("rampart is light", 1, true) or desc:find("ramparts are light", 1, true) then return "light" end
	if desc:find("other parts of it are heavy", 1, true) then return "heavy" end
	return "light"
end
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
local function canBeFloor(obj)
	local why = ignoreReason(obj)
	return why == nil or why:sub(1, 5) == "type " or why == "board/mat" or why == "no-cover name"
end
local function throughRampart(a, u, sIn, sOut, floorY, obj)
	for _, s in ipairs({ sIn - RAMPART_PROBE, sOut + RAMPART_PROBE }) do
		local p = { x = a.x + u.x * s, y = a.y + u.y * s, z = a.z + u.z * s }
		if p.y > floorY + VANTAGE_HEIGHT then
			local hits = Physics.cast({ origin = p, direction = { x = 0, y = -1, z = 0 }, type = 1,
				max_distance = RAMPART_MAX }) or {}
			for _, hit in ipairs(hits) do
				if hit.point and hit.point.y > floorY + VANTAGE_HEIGHT and hit.hit_object == obj
					and canBeFloor(hit.hit_object) then
					return true
				end
			end
		end
	end
	return false
end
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
local Gantry = { cache = nil }
function Gantry.list()
	if Gantry.cache == nil then
		Gantry.cache = {}
		for _, obj in ipairs(getAllObjects() or {}) do
			if not IGNORE_TYPES[obj.type]
				and (tostring(obj.getName() or ""):lower():find("gantry", 1, true) or firstLine(obj):find("gantry", 1, true)) then
				Gantry.cache[#Gantry.cache + 1] = obj
			end
		end
	end
	return Gantry.cache
end
function Gantry.footprint(obj)
	local size, c = obj.getBoundsNormalized().size, obj.getBounds().center
	return { x = c.x, z = c.z, h = math.rad(obj.getRotation().y), hx = size.x * 0.5, hz = size.z * 0.5 }
end
function Gantry.inside(f, x, z)
	local u, v = toLocal(f, x, z)
	return math.abs(u) <= f.hx and math.abs(v) <= f.hz
end
function Gantry.crosses(f, ax, az, bx, bz)
	local u1, v1 = toLocal(f, ax, az)
	local u2, v2 = toLocal(f, bx, bz)
	local t0, t1 = 0, 1
	for _, s in ipairs({ { u1, u2 - u1, f.hx }, { v1, v2 - v1, f.hz } }) do
		local p, d, half = s[1], s[2], s[3]
		if math.abs(d) < 1e-12 then
			if math.abs(p) > half then return false end
		else
			local ta, tb = (-half - p) / d, (half - p) / d
			if ta > tb then ta, tb = tb, ta end
			t0, t1 = math.max(t0, ta), math.min(t1, tb)
			if t0 > t1 then return false end
		end
	end
	return true
end
function Gantry.blocking(target, sp)
	local s, t = objModel.getPosition(), ObjMiniTarget.getPosition()
	for _, obj in ipairs(Gantry.list()) do
		local f = Gantry.footprint(obj)
		if not Gantry.inside(f, s.x, s.z) and not Gantry.inside(f, t.x, t.z) then
			for _, p in ipairs(facingPoints(target, sp.x, sp.z)) do
				if Gantry.crosses(f, sp.x, sp.z, p[1], p[2]) then return obj end
			end
		end
	end
	return nil
end
local function markerStretch(pieces, obj, a, u, len)
	local b = obj.getBounds()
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
local lastReport = { order = {}, pieces = {}, exposed = {} }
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
	local skip, targetSupport = {}, {}
	supportsOf(objModel, skip)
	if targetOnVantage then
		supportsOf(ObjMiniTarget, targetSupport)
		for key in pairs(skip) do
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
	local function judge(entry, o, u, sIn, sOut, ctx)
		local obj = entry.obj
		if targetSupport[guidOf(obj)] then
			entry.connected = true
			if sOut >= ctx.nearTarget then
				if fromBelow and not ctx.level then
					giveCover(entry, "light", "vantage")
				elseif rampartTop(obj, o, u, sIn, sOut) - targetBottom < INSIGNIFICANT_RAMPART then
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
		if math.max(yIn, yOut) > floorY + VANTAGE_HEIGHT and throughRampart(o, u, sIn, sOut, floorY, obj) then
			kind = rampartKind(obj)
			entry.rampart = kind
		end
		if sOut >= ctx.nearTarget then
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
	restrictedBy = nil
	if (shooterUp > VANTAGE_HEIGHT) ~= targetOnVantage then restrictedBy = Gantry.blocking(target, sp) end
end
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }
local hudColor, hudText = nil, nil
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
local function hudSet(color, text, notes)
	if ktHud then
		if hudColor and (color ~= hudColor or not text) then ktHudHide(hudColor, true) end
		hudColor = text and color or nil
		if color and text then ktHud(color, { type = "Shoot", text = text, notes = notes, shared = true }) end
		return
	end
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
		Wait.frames(function()
			if hudColor == color and hudText then hudApply(color, hudText) end
		end, 5)
	end
end
local function stateText(rich)
	local text = coverState == "heavy" and "Heavy cover" or (coverState == "light" and "Light cover" or "No cover")
	if tooCloseState then text = "Target within 2\" - all cover is ignored" end
	if obscuredState then text = text .. "  +  Obscured" end
	if restrictedBy and rich then text = text .. "  <color=#FF9F1A>(Not a valid target)</color>" end
	return text
end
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
	if restrictedBy then
		printToColor("  Not a valid target: the lines cross the footprint of a gantry (" .. tostring(restrictedBy.getName() or "")
			.. ") between Vantage and the killzone floor (Bheta-Decima restricted targeting).",
			pc, REPORT_COLORS.light)
	end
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
	local function extended(wx, wz)
		local sX, sZ = wx - sp.x, wz - sp.z
		local Cy = pY + 0.45
		local mag = math.sqrt(sX * sX + Cy * Cy + sZ * sZ)
		return { x = sX + lambda * sX / mag, y = pY + lambda * Cy / mag, z = sZ + lambda * sZ / mag }
	end
	dragFrames = pickedUp and dragFrames + 1 or 0
	if forceAnalysis or dragFrames % ANALYSE_EVERY == 0 then
		analyseTerrain(target, sp)
		if ktHud then
			hudSet(activeColor, stateText(false), restrictedBy and { { text = "- Not a valid target", color = "FF9F1A" } })
		else
			hudSet(activeColor, stateText(true))
		end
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
		hudSet(pc, "Select a target: pick up the operative to shoot")
	elseif n == 2 then
		lockEnabled = not lockEnabled
		hudSet(pc, lockEnabled and "Targeting tool locked to base" or "Targeting tool unlocked")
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
	if type(KT_TARGET_GUID) == "string" then
		local target = getObjectFromGUID(KT_TARGET_GUID)
		if target then
			ObjMiniTarget = target
			activeColor = KT_TARGET_COLOR
			estado_cono = 2
		end
	end
	posicionLock(estado_cono == 2)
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
		if targetObj == self then return end
		if targetObj.getGUID() == GUIDModel then
			hudSet(selfpc, "Can't target yourself: pick up another operative")
			return
		end
		ObjMiniTarget = targetObj
		activeColor = selfpc
		estado_cono = 2
		markerCache = nil
		Gantry.cache = nil
		posicionLock(true)
	end
end
]=]

function ktLocalScript(code, callback)
    Wait.frames(function() callback({text = code}) end, 1)
end

-- The Attack button (KT_ACTION_BUTTONS) starts the model's own cone.
KT_ATTACK_START = function(color)
    agregaCono()
    if ktHudNotice then ktHudNotice(color, "Hover the cone and press 1, then pick up the target", 6) end
end
-- END KT_TARGETING_LINES --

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
local KT_HUD_VERSION = "ktmove_hud_v3"
local KT_TIP_VERSION = "kttip_hud_v2"
local KT_HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                        "Green", "Teal", "Blue", "Purple", "Pink" }
local function ktHudXml()
	local rows = ""
	for _, c in ipairs(KT_HUD_COLORS) do
		local col = Color.fromString(c)
		local hex = col and ("#" .. col:lerp(Color.White, 0.25):toHex(false)) or "#FFFFFF"
		rows = rows .. string.format(
			'<Text id="ktmove_txt_%s" active="false" color="%s" fontSize="26" '
			.. 'horizontalOverflow="Wrap" verticalOverflow="Overflow" '
			.. 'fontStyle="Bold" alignment="UpperCenter" preferredHeight="130" '
			.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false"> </Text>', c, hex)
	end
	return '<Panel id="ktmove_hud" class="' .. KT_HUD_VERSION .. '" active="true" rectAlignment="UpperCenter" '
		.. 'width="1000" height="260" offsetXY="0 -80" color="#00000000" raycastTarget="false">'
		.. '<VerticalLayout childAlignment="UpperCenter" childForceExpandWidth="true" '
		.. 'childForceExpandHeight="false" spacing="2" raycastTarget="false">'
		.. rows .. '</VerticalLayout></Panel>'
end
local function ktHudEnsure()
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find(KT_HUD_VERSION, 1, true) then return false end
	local s = cur:find('<Panel id="ktmove_hud"', 1, true)
	if s then
		local e = cur:find("</VerticalLayout></Panel>", s, true)
		cur = cur:sub(1, s - 1) .. (e and cur:sub(e + #"</VerticalLayout></Panel>") or "")
	end
	pcall(function() Global.UI.setXml(cur .. ktHudXml()) end)
	return true
end
local function ktTipXml()
	local rows = ""
	for _, c in ipairs(KT_HUD_COLORS) do
		local col = Color.fromString(c)
		local hex = col and ("#" .. col:lerp(Color.White, 0.25):toHex(false)) or "#FFFFFF"
		rows = rows .. string.format(
			'<Text id="kttip_txt_%s" visibility="%s" active="false" color="%s" fontSize="26" '
			.. 'horizontalOverflow="Wrap" verticalOverflow="Overflow" '
			.. 'fontStyle="Bold" alignment="UpperCenter" preferredHeight="130" '
			.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false"> </Text>', c, c, hex)
	end
	return '<Panel id="kttip_hud" class="' .. KT_TIP_VERSION .. '" active="true" rectAlignment="UpperCenter" '
		.. 'width="1000" height="260" offsetXY="0 -80" color="#00000000" raycastTarget="false">'
		.. '<VerticalLayout childAlignment="UpperCenter" childForceExpandWidth="true" '
		.. 'childForceExpandHeight="false" spacing="2" raycastTarget="false">'
		.. rows .. '</VerticalLayout></Panel>'
end
local function ktTipEnsure()
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find(KT_TIP_VERSION, 1, true) then return false end
	local s = cur:find('<Panel id="kttip_hud"', 1, true)
	if s then
		local _, e = cur:find("</Panel>", s, true)
		cur = cur:sub(1, s - 1) .. (e and cur:sub(e + 1) or "")
	end
	pcall(function() Global.UI.setXml(cur .. ktTipXml()) end)
	return true
end
local function ktHudSet(id, text)
	pcall(function()
		Global.UI.setAttribute(id, "active", "true")
		Global.UI.setValue(id, text)
	end)
end
local function ktHudRow(color, shared)
	return (shared and "ktmove_txt_" or "kttip_txt_") .. color
end
local ktHudReady = {}
local ktHudSent = {}
function ktHudFormat(color, kind, text, notes)
	local lines = {}
	if type(kind) == "string" and kind ~= "" then
		local col = type(color) == "string" and Color.fromString(color) or nil
		local hex = col and col:lerp(Color.White, 0.25):toHex(false) or "FFFFFF"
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
	pcall(function()
		Global.UI.setAttribute(id, "active", "false")
		Global.UI.setValue(id, " ")
	end)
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
		if created then
			Wait.frames(function() if ktHudSent[id] == text then ktHudSet(id, text) end end, 5)
		end
	end
	if callout.seconds then
		Wait.time(function()
			local ok, shown = pcall(function() return Global.UI.getValue(id) end)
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
