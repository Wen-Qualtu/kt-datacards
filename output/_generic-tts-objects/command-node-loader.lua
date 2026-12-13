KTUI_MODELSCRIPT_VERSION = "86c82e3408bc"

KTUI_MODELSCRIPT = [==[KT_MODELSCRIPT_VERSION = "86c82e3408bc"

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
coverRuleNote = nil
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
local coverRuleCache = nil
local function hasCoverRule(obj)
	if obj == nil then return false end
	local key = guidOf(obj)
	if coverRuleCache and coverRuleCache.key == key then return coverRuleCache.on end
	local ok, on = pcall(function() return obj.getVar("KT_TARGET_COVER_RULE") end)
	coverRuleCache = { key = key, on = ok and on == true }
	return coverRuleCache.on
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
	local ruled = hasCoverRule(ObjMiniTarget)
	coverRuleNote = nil
	local shooterBottom, targetBottom = baseBottom(objModel), baseBottom(ObjMiniTarget)
	local low = math.min(shooterBottom, targetBottom)
	local shooterUp = heightAboveFloor(objModel, low)
	local targetUp = heightAboveFloor(ObjMiniTarget, low)
	local floorY = math.min(shooterBottom - shooterUp, targetBottom - targetUp)
	local targetOnVantage = targetUp > VANTAGE_HEIGHT
	local fromBelow = targetOnVantage and targetBottom > shooterBottom + SHOOTING_UP
	local shooter = baseEllipse(objModel)
	local fullTarget = baseEllipse(ObjMiniTarget)
	local flatGap = math.max(0, ovalGap(shooter, fullTarget))
	local rise = shooterBottom - targetBottom
	local coverAllowed = math.sqrt(flatGap * flatGap + rise * rise) > COVER_DENIED_WITHIN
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
	local function qualify(entry, kind, o, u, sIn, sOut, ctx)
		if not ruled then return end
		local height = rampartTop(entry.obj, o, u, sIn, sOut) - floorY
		if height == math.huge then height = 99 end
		entry.rays = entry.rays or {}
		local r = entry.rays[ctx.ray] or { heavy = false, height = 0 }
		entry.rays[ctx.ray] = r
		if kind == "heavy" then
			r.heavy = true
			if height > r.height then r.height = height end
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
					qualify(entry, entry.rampart, o, u, sIn, sOut, ctx)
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
		qualify(entry, kind, o, u, sIn, sOut, ctx)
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
	local rays = facingPoints(target, sp.x, sp.z)
	for ray, p in ipairs(rays) do
		local b = { x = p[1], y = ty, z = p[2] }
		local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
		local len = math.sqrt(dx * dx + dy * dy + dz * dz)
		if len > 1e-6 then
			dx, dz = dx / len, dz / len
			local tIn = rayThroughZone(fullTarget, a.x, a.z, dx, dz, CONTROL_RANGE)
			local _, sOut = rayThroughZone(shooter, a.x, a.z, dx, dz, CONTROL_RANGE)
			local nearTarget = tIn and math.max(0, tIn) or len
			walk(a, b, { nearTarget = nearTarget, leaveShooter = sOut and math.max(0, sOut) or 0, ray = ray })
			if fromBelow and nearTarget < len then
				local o = { x = a.x + dx * nearTarget, y = ty, z = a.z + dz * nearTarget }
				walk(o, b, { nearTarget = 0, leaveShooter = math.huge, level = true, ray = ray })
			end
		end
	end
	if ruled then
		local list = {}
		for _, key in ipairs(lastReport.order) do
			local entry = lastReport.pieces[key]
			if entry.cover or entry.obscures then
				local per = {}
				for ray = 1, #rays do
					local r = entry.rays and entry.rays[ray]
					per[ray] = { heavy = r ~= nil and r.heavy, height = r and r.height or 0 }
				end
				list[#list + 1] = { key = key, cover = entry.cover, obscures = entry.obscures == true, rays = per }
			end
		end
		local ok, verdict = pcall(function()
			return ObjMiniTarget.call("ktTargetCover", { rays = #rays, pieces = list })
		end)
		if ok and type(verdict) == "table" and verdict.apply then
			coverRuleNote = type(verdict.note) == "string" and verdict.note or nil
			for _, ig in ipairs(type(verdict.ignore) == "table" and verdict.ignore or {}) do
				local entry = type(ig) == "table" and lastReport.pieces[ig.key]
				if entry then
					entry.ignoredWhy = tostring(ig.why or "the target's rule")
					entry.cover, entry.obscures = nil, nil
				end
			end
			light, heavy, obscuredState = false, false, false
			for _, key in ipairs(lastReport.order) do
				local entry = lastReport.pieces[key]
				if entry.cover == "heavy" then heavy = true elseif entry.cover == "light" then light = true end
				if entry.obscures then obscuredState = true end
			end
		end
	end
	coverState = heavy and "heavy" or (light and "light" or nil)
	restrictedBy = nil
	if (shooterUp > VANTAGE_HEIGHT) ~= targetOnVantage then restrictedBy = Gantry.blocking(target, sp) end
end
local hudColor = nil
local function hudSet(color, text, notes)
	if not ktHud then return end
	if hudColor and (color ~= hudColor or not text) then ktHudHide(hudColor, true) end
	hudColor = text and color or nil
	if color and text then ktHud(color, { type = "Shoot", text = text, notes = notes, shared = true }) end
end
local function stateText()
	local text = coverState == "heavy" and "Heavy cover" or (coverState == "light" and "Light cover" or "No cover")
	if tooCloseState then text = "Target within 2\" - all cover is ignored" end
	if obscuredState then text = text .. "  +  Obscured" end
	return text
end
local REPORT_COLORS = { heavy = COL_HEAVY, light = COL_LIGHT, obscures = COL_OBSCURED, none = { 0.8, 0.8, 0.8 } }
local COVER_WHY = { vantage = " (the Vantage the target is on)", rampart = " (rampart)" }
local function pieceText(entry)
	if entry.ignoredWhy then return "ignored (" .. entry.ignoredWhy .. ")", "none" end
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
	if coverRuleNote then printToColor("  " .. coverRuleNote, pc, { 1, 1, 1 }) end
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
		local notes = {}
		if restrictedBy then notes[#notes + 1] = { text = "- Not a valid target", color = "FF9F1A" } end
		if coverRuleNote then notes[#notes + 1] = coverRuleNote end
		hudSet(activeColor, stateText(), #notes > 0 and notes or nil)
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
		coverRuleCache = nil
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
]==]

MOVE_TOOL_CODE = [=[;(function()
local MOVE_DEFAULT   = 6
local DASH_INCHES    = 3
local CHARGE_BONUS   = 2
local UNITS_PER_INCH = 1
local CATCHER_MODE         = "player_ui"
local CATCHER_MARGIN_IN    = 0.25
local CATCHER_MIN_REACH_IN = 1.5
local CATCHER_SHAPE        = "round"
local CATCHER_STRIPS       = 12
local CATCHER_LIFT_IN      = 0.6
local CATCHER_UNITS_PER_IN = 450
local CATCHER_HELPER_SCALE = 0.4
local CATCHER_HELPER_SINK_IN = 6.0
local CATCHER_UI_UNITS_PER_IN = 100
local CATCHER_HELPER_TAG   = "KTMoveCatcher"
local CURSOR_CATCHER_IN   = 2.0
local CURSOR_RECENTER_IN  = 0.6
local CURSOR_MIN_INTERVAL = 0.1
local CATCHER_TOOLTIP      = "Left click: step (click again = finish)\nRight click: undo\n1: -1\"   2: +1\"\n3: auto / free move\n9: finish   0: cancel"
local function catcherModeNow()
	local m = Global.getVar("KT_MOVE_CATCHER_MODE")
	if m == "button" or m == "player_ui" then return m end
	return CATCHER_MODE
end
local function catcherDebug() return Global.getVar("KT_MOVE_CATCHER_DEBUG") == true end
local VECTOR_GRID_IN     = 0.05
local DRAW_EVERY_N_TICKS = 2
local DEF_BASE_MM_LONG = 32
local DEF_BASE_MM_WIDE = 32
local BASE_MM_LONG   = DEF_BASE_MM_LONG
local BASE_MM_WIDE   = DEF_BASE_MM_WIDE
local MM_TO_INCH     = 0.0393701
local KTUI_FACING_OFFSET = 180
local PREVIEW_HZ     = 30
local LINE_HEIGHT    = 0.20
local LINE_THICKNESS = 0.12
local COL_LEG        = { 0.20, 0.85, 0.30 }
local COL_LEG_DONE   = { 0.12, 0.45, 0.18 }
local COL_RANGE      = { 0.55, 0.55, 0.55 }
local COL_GHOST      = { 0.30, 0.90, 1.00 }
local COL_TOUCH      = { 1.00, 0.55, 0.00 }
local COL_BLOCKED    = { 0.95, 0.10, 0.10 }
local COL_DOOR       = { 0.25, 0.55, 1.00 }
local AUTO_PENALTY    = true
local PATH_LIFTS_IN   = { 0.1, 0.5 }
local CLIMB_IGNORE_IN = 0.25
local CLIMB_MIN_COST  = 2
local DROP_FREE_IN    = 2
local TOP_PROBE_IN    = 12
local ACCESS_COST     = 1
local RAZOR_WIRE_COST = 1
local OPENING_NAMES   = { "open door", "breached wall", "open hatchway" }
local WALL_NAMES      = { "closed door", "breachable wall", "closed hatchway", "hatchway closed" }
local PATH_IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
                            Dice = true, Tile = true }
local PATH_IGNORE_TAGS  = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective", "KTMoveCatcher", "KTSprintCatcher" }
local PATH_BOARD_MIN_SIDE = 12
local CLICK_DEBOUNCE_SEC = 0.2
local FINISH_EPS_IN = 0.05
local PHASE_IDLE = "idle"
local PHASE_MOVE = "move"
local phase        = PHASE_IDLE
local controlColor = nil
local baseMove     = MOVE_DEFAULT
local injuredCut   = 0
local modifier     = 0
local adjustQueue  = 0
local usedInches   = 0
local baseHeading  = 0
local facingOffset = 0
local startPos     = nil
local curPos       = nil
local committedLegs = {}
local history      = {}
local autoMode     = true
local lastLeftClickAt = -1
local prevRaw      = 0
local prevEndPos   = nil
local prevTerrain  = nil
local dashMode     = false
local chargeMode   = false
local fallbackMode = false
local loopHandle    = nil
local catcherActive = false
local catcherHelper = nil
local catcherSpawning = false
local activeCatcherMode = nil
local lastMoveKey   = nil
local resizeCatcher
local followCursor
local readoutText = nil
local lastSig     = nil
local ticksSinceDraw = 0
local hudText     = nil
local lastAreaKey = nil
local lastAreaOnHelper = false
local function toUnits(inches) return inches * UNITS_PER_INCH end
local function toInches(units) return units / UNITS_PER_INCH end
local function ceilToShown(inches) return math.ceil((inches - 1e-6) * 10) / 10 end
local function headingOf(x, z) return math.deg(math.atan2(x, z)) end
local function dirFromHeading(h)
	local r = math.rad(h)
	return { x = math.sin(r), z = math.cos(r) }
end
local function msg(pc, text, col)
	if pc and Player[pc] then Player[pc].broadcast(text, col or { 1, 1, 1 }) end
end
local function setActiveMove(pc, on)
	if not pc then return end
	local key = "KT_MOVE_ACTIVE_" .. pc
	if on then
		Global.setVar(key, self.getGUID())
	elseif Global.getVar(key) == self.getGUID() then
		Global.setVar(key, "")
	end
end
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
				facingOffset = KTUI_FACING_OFFSET + (tonumber(data.kt_front) or 0)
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
		if wmm <= 120 and lmm <= 120 then
			BASE_MM_WIDE, BASE_MM_LONG = wmm, lmm
		end
	end
end
local function halfLong() return (BASE_MM_LONG * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function halfWide() return (BASE_MM_WIDE * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function readMoveStat()
	local ss = self.script_state
	if ss and ss ~= "" then
		local ok, data = pcall(function() return JSON.decode(ss) end)
		if ok and type(data) == "table" and type(data.stats) == "table" then
			local v = data.stats.Move or data.stats.MOVE or data.stats.M
			local n = v and tonumber(tostring(v):match("%d+%.?%d*"))
			if n and n > 0 then return n end
		end
	end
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
local function maxInches() return math.max(0, baseMove + modifier - (autoMode and injuredCut or 0)) end
local function remainingInches() return math.max(0, maxInches() - usedInches) end
local function surfaceY(x, z, fallbackY, aimY)
	local base = (curPos and curPos.y) or self.getPosition().y
	local hits = Physics.cast({
		origin       = { x = x, y = base + 25, z = z },
		direction    = { 0, -1, 0 },
		type         = 1,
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
local function legPreview(pointer)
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
local Ladders = { cache = {} }
function Ladders.isLadder(o)
	if not (o and o.getName) then return false end
	local hit = Ladders.cache[o]
	if hit == nil then
		local name = tostring(o.getName() or ""):lower():gsub("^%s+", "")
		local desc = o.getDescription and tostring(o.getDescription() or ""):lower():gsub("^%s+", "") or ""
		hit = name:sub(1, 6) == "ladder" or desc:sub(1, 6) == "ladder"
		Ladders.cache[o] = hit
	end
	return hit
end
local function isPathTerrain(obj)
	if obj == nil or obj == self or obj == catcherHelper or Ladders.isLadder(obj) then return false end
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
local function samePiece(a, b)
	if a == b then return true end
	local ok1, g1 = pcall(function() return a.getGUID() end)
	local ok2, g2 = pcall(function() return b.getGUID() end)
	return ok1 and ok2 and g1 ~= nil and g1 == g2
end
local function topOf(obj, x, z, fromY)
	local hits = Physics.cast({ origin = { x = x, y = fromY + toUnits(TOP_PROBE_IN), z = z },
		direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(TOP_PROBE_IN) * 2 })
	local best = nil
	for _, h in ipairs(hits or {}) do
		if h.point and samePiece(h.hit_object, obj) and (best == nil or h.point.y > best) then best = h.point.y end
	end
	return best
end
local TOP_PROBE_STEPS_IN = { 0.02, 0.06, 0.15, 0.3, 0.6 }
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
local function toLocalFrame(f, wx, wz)
	local dx, dz = wx - f.x, wz - f.z
	local c, s = math.cos(f.h), math.sin(f.h)
	return dx * c - dz * s, dx * s + dz * c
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
local function isInsignificant(obj)
	if obj == nil then return false end
	if tostring(obj.getName() or ""):lower():find("insignificant", 1, true) then return true end
	if firstLine(obj):find("insignificant", 1, true) then return true end
	local desc = tostring(obj.getDescription() or ""):lower()
	return desc:find("insignificant", 1, true) ~= nil and not desc:find("all other parts", 1, true)
end
local function isRazorWire(obj)
	if obj == nil then return false end
	for _, text in ipairs({ tostring(obj.getName() or ""):lower(), firstLine(obj) }) do
		if text:find("razor wire", 1, true) or text:find("razorwire", 1, true) then return true end
	end
	return false
end
local function isWall(obj)
	if openingKeys[guidKey(obj)] then return false end
	local line = firstLine(obj)
	if line:sub(1, 4) == "wall" then return true end
	if tostring(obj.getDescription() or ""):lower():find("wall terrain", 1, true) then return true end
	return nameStarts(obj, WALL_NAMES) or nameStarts(obj, OPENING_NAMES)
end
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
local Doors = (function()
	local D = { segs = {} }
	local DOOR_LEVEL_IN = 0.6
	local MESH_DOORS = {
		["AD671DAAEC50D82C1A73515931A59AADFE3AB5A2"] = { { 0.35, -3.40, 1.48, -3.40, 0 } },
		["8751201E85CFFF5A52FC0377CBEB9D46D0A30182"] = {
			{ 3.74, -0.37, 3.74, 0.51, 0 },
			{ 3.74, -0.30, 3.74, 0.45, 2.90 },
		},
		["4D04F0ACACDB65108880718A329CEBBDF7CA55AE"] = { { -0.38, -2.20, 0.65, -2.20, 0 } },
		["DE502F598CA96040DFE03B564D2F38A31D165FA8"] = { { -0.96, 1.88, 0.45, 1.88, 0 } },
		["AB485627B5B6A87F6CBFDF62C3FAE711DF8D8EB3"] = { { -1.20, 0.90, 0.04, 0.90, 0 } },
		["C2D85719F06A5F3F0E5FC0276D54AB8DDE12A753"] = { { 0.19, 1.30, 0.90, 1.30, 0 } },
	}
	local function meshKey(obj)
		local ok, c = pcall(function() return obj.getCustomObject() end)
		local url = ok and type(c) == "table" and c.mesh or nil
		if type(url) ~= "string" then return nil end
		return (url:match("(%x+)/?$") or ""):upper()
	end
	function D.scan()
		D.segs = {}
		local mx = (Global.getVar("KT_MOVE_DOOR_MIRROR") == false) and 1 or -1
		for _, obj in ipairs(getAllObjects() or {}) do
			if obj.getCustomObject and obj.positionToWorld then
				local doors = MESH_DOORS[meshKey(obj) or ""]
				for _, d in ipairs(doors or {}) do
					local p = obj.positionToWorld({ mx * d[1], d[5] or 0, d[2] })
					local q = obj.positionToWorld({ mx * d[3], d[5] or 0, d[4] })
					D.segs[#D.segs + 1] = { ax = p.x, az = p.z, bx = q.x, bz = q.z, y = math.min(p.y, q.y), key = guidKey(obj) }
				end
			end
		end
	end
	function D.cross(a, b)
		local count, through = 0, {}
		if b.y > a.y + toUnits(CLIMB_IGNORE_IN) then return count, through end
		local rx, rz = b.x - a.x, b.z - a.z
		for _, s in ipairs(D.segs) do
			local sx, sz = s.bx - s.ax, s.bz - s.az
			local den = rx * sz - rz * sx
			if math.abs(den) > 1e-9 and math.abs(a.y - s.y) <= toUnits(DOOR_LEVEL_IN) then
				local qx, qz = s.ax - a.x, s.az - a.z
				local t = (qx * sz - qz * sx) / den
				local u = (qx * rz - qz * rx) / den
				if t >= 0 and t <= 1 and u >= 0 and u <= 1 then
					count = count + 1
					through[s.key] = true
				end
			end
		end
		return count, through
	end
	return D
end)()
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
local Rules = (function()
	local R = {}
	R.STEP_IGNORE_IN     = 0.5
	local JUMP_MIN_HEIGHT_IN = 2.1
	local JUMP_MAX_GAP_IN    = 4.05
	R.JUMP_IGNORE_IN     = 1
	local GAP_SAMPLE_IN      = 0.2
	local FLOOR_TYPES = { Surface = true, Board = true, Tile = true }
	local function hasText(obj, words)
		local name, line = tostring(obj.getName() or ""):lower(), firstLine(obj)
		for _, w in ipairs(words) do
			if name:find(w, 1, true) or line:find(w, 1, true) then return true end
		end
		return false
	end
	function R.isAccessibleFloor(obj)
		if obj == nil or openingKeys[guidKey(obj)] then return false end
		return hasText(obj, { "gantry", "condenser", "thermometric", "accessible" })
	end
	function R.freeDropLeft()
		local used = 0
		for _, leg in ipairs(committedLegs) do
			used = used + ((leg.terrain and leg.terrain.dropFreeUsed) or 0)
		end
		return math.max(0, DROP_FREE_IN - used)
	end
	function R.standingOn(p)
		local hits = Physics.cast({ origin = { x = p.x, y = p.y + toUnits(0.3), z = p.z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(0.6) })
		local best, under = nil, nil
		for _, h in ipairs(hits or {}) do
			if h.point and h.hit_object ~= self and h.hit_object ~= catcherHelper
				and (best == nil or h.point.y > best) then
				best, under = h.point.y, h.hit_object
			end
		end
		return under
	end
	local function isFloor(obj)
		if obj == nil then return true end
		if not FLOOR_TYPES[obj.type] then return false end
		if obj.type == "Surface" then return true end
		local ok, b = pcall(obj.getBoundsNormalized)
		return ok and b and math.min(b.size.x, b.size.z) >= PATH_BOARD_MIN_SIDE
	end
	local function surface(x, z, fromY)
		local hits = Physics.cast({ origin = { x = x, y = fromY, z = z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(40) })
		local top, floor = nil, nil
		for _, h in ipairs(hits or {}) do
			local obj = h.hit_object
			if h.point and obj ~= self and obj ~= catcherHelper then
				if isFloor(obj) then
					if floor == nil or h.point.y > floor then floor = h.point.y end
					if top == nil or h.point.y > top then top = h.point.y end
				elseif isPathTerrain(obj) and (top == nil or h.point.y > top) then
					top = h.point.y
				end
			end
		end
		return top, floor
	end
	local function reach(ux, uz)
		local f = dirFromHeading(baseHeading)
		local c = ux * f.x + uz * f.z
		local s = math.sqrt(math.max(0, 1 - c * c))
		return math.sqrt((halfLong() * c) ^ 2 + (halfWide() * s) ^ 2)
	end
	R.reach = reach
	R.near = {}
	function R.scanNear(c)
		R.near = {}
		local lim = toUnits(40)
		for _, ob in ipairs(getAllObjects() or {}) do
			if isPathTerrain(ob) then
				local ok, bb = pcall(function() return ob.getBounds() end)
				if ok and bb and bb.size and bb.center then
					local hx, hz = bb.size.x * 0.5, bb.size.z * 0.5
					if math.abs(bb.center.x - c.x) <= lim + hx and math.abs(bb.center.z - c.z) <= lim + hz then
						R.near[#R.near + 1] = { x0 = bb.center.x - hx, x1 = bb.center.x + hx,
							z0 = bb.center.z - hz, z1 = bb.center.z + hz }
					end
				else
					R.near[#R.near + 1] = { anywhere = true }
				end
			end
		end
	end
	function R.openGround(a, b)
		local m = math.max(halfLong(), halfWide()) + toUnits(0.3)
		local dx, dz = b.x - a.x, b.z - a.z
		for _, r in ipairs(R.near) do
			if r.anywhere then return false end
			local t0, t1, hit = 0, 1, true
			for _, ax in ipairs({ { a.x, dx, r.x0 - m, r.x1 + m }, { a.z, dz, r.z0 - m, r.z1 + m } }) do
				local p, d, lo, hi = ax[1], ax[2], ax[3], ax[4]
				if math.abs(d) < 1e-9 then
					if p < lo or p > hi then hit = false; break end
				else
					local u0, u1 = (lo - p) / d, (hi - p) / d
					if u0 > u1 then u0, u1 = u1, u0 end
					t0, t1 = math.max(t0, u0), math.min(t1, u1)
					if t0 > t1 then hit = false; break end
				end
			end
			if hit then return false end
		end
		return true
	end
	function R.gaps(a, b)
		local out = {}
		local dx, dz = b.x - a.x, b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 1e-6 then return out end
		local fromY = math.max(a.y, b.y) + toUnits(0.3)
		local n = math.max(2, math.ceil(len / toUnits(GAP_SAMPLE_IN)))
		local function at(t) return surface(a.x + dx * t, a.z + dz * t, fromY) end
		local s, f = {}, {}
		for i = 0, n do s[i], f[i] = at(i / n) end
		local step, landIn = toUnits(R.STEP_IGNORE_IN), toUnits(R.JUMP_IGNORE_IN)
		local minWidth = 2 * reach(dx / len, dz / len)
		local function edge(k, ok, want)
			local lo, hi = (k - 1) / n, k / n
			for _ = 1, 5 do
				local mid = (lo + hi) * 0.5
				if (ok(at(mid)) == want) then lo = mid else hi = mid end
			end
			return (lo + hi) * 0.5
		end
		local cur = a.y
		local i = 1
		while i <= n do
			local y = s[i]
			if y == nil or y >= cur - step then
				if y then cur = y end
				i = i + 1
			else
				local lip = cur
				local function landing(v) return v ~= nil and v >= lip - landIn end
				local j = i
				while j <= n and not landing(s[j]) do j = j + 1 end
				if j > n then
					cur = y
					i = i + 1
				else
					local t0 = edge(i, function(v) return v ~= nil and v >= lip - step end, true)
					local t1 = edge(j, landing, false)
					local carried = s[j] > lip + step and (t1 - t0) * len <= minWidth + toUnits(1)
					if not carried and (t1 - t0) * len >= minWidth then
						local bottom, floor = math.huge, nil
						for k = i, j - 1 do
							if s[k] and s[k] < bottom then bottom, floor = s[k], f[k] end
						end
						if bottom == math.huge then bottom = lip end
						floor = floor or bottom
						out[#out + 1] = { t0 = t0, t1 = t1, lip = lip, land = s[j], bottom = bottom,
							jump = toInches(lip - floor) > JUMP_MIN_HEIGHT_IN
								and toInches((t1 - t0) * len) <= JUMP_MAX_GAP_IN }
					end
					cur = s[j]
					i = j + 1
				end
			end
		end
		return out
	end
	return R
end)()
local function climbCost(rise)
	if rise < Rules.STEP_IGNORE_IN then return 0 end
	return math.max(CLIMB_MIN_COST, math.ceil(rise - 1e-6))
end
local function dropCost(fall, budget)
	if fall < Rules.STEP_IGNORE_IN then return 0 end
	local free = math.min(budget.free, fall)
	budget.free, budget.used = budget.free - free, budget.used + free
	return math.max(0, math.ceil(fall - free - 0.05))
end
do
	local L = Ladders
	L.CLIMB_IN = 1
	L.list, L.byFeature = {}, {}
	local RANGE_IN, FEATURE_MIN_IN = 1, 1.9
	local EQUIPMENT = { "barricade", "razor wire", "razorwire", "ladder", "mines" }
	local function rect(o)
		local ok, bb = pcall(function() return o.getBounds() end)
		if not (ok and bb and bb.size and bb.center) then return nil end
		local c, s = bb.center, bb.size
		return { x0 = c.x - s.x * 0.5, x1 = c.x + s.x * 0.5, z0 = c.z - s.z * 0.5, z1 = c.z + s.z * 0.5,
			y0 = c.y - s.y * 0.5, y1 = c.y + s.y * 0.5 }
	end
	local function isEquipment(o)
		local name, line = tostring(o.getName() or ""):lower(), firstLine(o)
		for _, w in ipairs(EQUIPMENT) do
			if name:find(w, 1, true) or line:find(w, 1, true) then return true end
		end
		return false
	end
	local function gap(r, x, z)
		local dx, dz = math.max(r.x0 - x, 0, x - r.x1), math.max(r.z0 - z, 0, z - r.z1)
		return math.sqrt(dx * dx + dz * dz)
	end
	local function anyOnBase(cx, cz, test)
		if test(cx, cz) then return true end
		local fdir, sdir = dirFromHeading(baseHeading), dirFromHeading(baseHeading + 90)
		local hl, hw = halfLong(), halfWide()
		for i = 0, 23 do
			local t = i / 24 * 2 * math.pi
			local fl, sl = hl * math.cos(t), hw * math.sin(t)
			if test(cx + fdir.x * fl + sdir.x * sl, cz + fdir.z * fl + sdir.z * sl) then return true end
		end
		return false
	end
	function L.scan()
		L.list, L.byFeature, L.cache = {}, {}, {}
		local all = getAllObjects() or {}
		for _, o in ipairs(all) do
			local r = L.isLadder(o) and rect(o)
			if r then L.list[#L.list + 1] = r end
		end
		if #L.list == 0 then return end
		for _, o in ipairs(all) do
			local r = isPathTerrain(o) and not isEquipment(o) and rect(o)
			for _, lad in ipairs(r and L.list or {}) do
				local dx = math.max(r.x0 - lad.x1, 0, lad.x0 - r.x1)
				local dz = math.max(r.z0 - lad.z1, 0, lad.z0 - r.z1)
				if math.sqrt(dx * dx + dz * dz) <= toUnits(RANGE_IN + 0.05) and r.y1 - lad.y0 >= toUnits(FEATURE_MIN_IN) then
					local k = guidKey(o)
					L.byFeature[k] = L.byFeature[k] or {}
					table.insert(L.byFeature[k], lad)
				end
			end
		end
	end
	function L.inRange(ladders, cx, cz, topY)
		for _, lad in ipairs(ladders or {}) do
			if topY <= lad.y1 + toUnits(RANGE_IN + 0.05) and anyOnBase(cx, cz, function(x, z) return gap(lad, x, z) <= toUnits(RANGE_IN + 0.02) end) then return true end
		end
		return false
	end
	function L.free()
		for _, leg in ipairs(committedLegs) do
			if leg.terrain and leg.terrain.ladderUsed then return false end
		end
		return true
	end
	function L.cost(a, b, len, o, level, top)
		if #L.list == 0 then return nil end
		local ux, uz = (b.x - a.x) / len, (b.z - a.z) / len
		local back = (Rules.reach(ux, uz) + toUnits(0.05)) / len
		local highest = -math.huge
		for _, p in ipairs(o.parts) do highest = math.max(highest, p.top) end
		for _, p in ipairs(o.parts) do
			local lads = L.byFeature[p.key]
			local t = math.max(0, p.tIn - back)
			local pTop = (p.top >= highest) and top or p.top
			if lads and L.inRange(lads, a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t, pTop) then
				local from = level
				for _, q in ipairs(o.parts) do
					if q.tIn < p.tIn then from = math.max(from, q.top) end
				end
				if toInches(pTop - from) >= Rules.STEP_IGNORE_IN then
					return climbCost(toInches(from - level)) + L.CLIMB_IN + climbCost(toInches(top - pTop))
				end
			end
		end
		return nil
	end
	function L.costAt(under, a, topY)
		local lads = under and L.byFeature[guidKey(under)]
		if lads and L.inRange(lads, a.x, a.z, topY) then return L.CLIMB_IN end
		return nil
	end
	function L.endsOn(b)
		for _, lad in ipairs(L.list) do
			if b.y < lad.y1 - toUnits(0.5) and anyOnBase(b.x, b.z, function(x, z) return gap(lad, x, z) <= 0 end) then
				return true
			end
		end
		return false
	end
end
local CONTROL_RANGE_IN = 1
local ENEMY_SAMPLE_IN  = 0.25
local ENEMY_VERTICAL_IN = 1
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
	local function teamOf(data)
		local cats = type(data) == "table" and type(data.info) == "table" and data.info.categories
		for _, k in ipairs(type(cats) == "table" and cats or {}) do
			local key = tostring(k):upper()
			if key ~= "OPERATIVE" then return key end
		end
		return nil
	end
	local mine, myData = ownerOf(self)
	if mine == nil and pc and Player[pc] and Player[pc].steam_id then mine = tostring(Player[pc].steam_id) end
	local myTeam = teamOf(myData)
	if mine == nil and myTeam == nil then return end
	for _, obj in ipairs(getAllObjects() or {}) do
		if obj ~= self and obj.hasTag and obj.hasTag("KTUIMini") then
			local owner, data = ownerOf(obj)
			local team = teamOf(data)
			local enemy
			if myTeam and team and team ~= myTeam then
				enemy = true
			else
				enemy = owner ~= nil and mine ~= nil and owner ~= mine
			end
			if enemy then
				local wide, long = DEF_BASE_MM_WIDE, DEF_BASE_MM_LONG
				if data and type(data.base) == "table" and tonumber(data.base.x) and tonumber(data.base.z) then
					wide, long = tonumber(data.base.x), tonumber(data.base.z)
				end
				local p, f = obj.getPosition(), obj.getTransformForward()
				local h = headingOf(f.x, f.z) + (data and tonumber(data.kt_front) or 0)
				enemies[#enemies + 1] = {
					x = p.x, y = p.y, z = p.z,
					fdir = dirFromHeading(h), sdir = dirFromHeading(h + 90),
					a = toUnits(long * 0.5 * MM_TO_INCH + CONTROL_RANGE_IN),
					b = toUnits(wide * 0.5 * MM_TO_INCH + CONTROL_RANGE_IN),
				}
			end
		end
	end
end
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
local OBSTACLE_GAP_IN = 1
local function legTerrain(a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	local result = { left = false, centre = false, right = false,
		climbs = 0, climbCost = 0, dropCost = 0, accessCost = 0, razorCost = 0, penalty = 0,
		jumps = 0, dropFreeUsed = 0 }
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
				all[k] = { tIn = p.tIn, tOut = p.tOut, top = p.top, insig = p.insig, razor = p.razor, key = k }
			else
				q.tIn, q.tOut, q.top = math.min(q.tIn, p.tIn), math.max(q.tOut, p.tOut), math.max(q.top, p.top)
			end
		end
	end
	local open = Rules.openGround(a, b)
	if not open then
		probe("left", sx, sz)
		probe("centre", 0, 0)
		probe("right", -sx, -sz)
	end
	local doorCount, doorThrough = Doors.cross(a, b)
	for k in pairs(doorThrough) do all[k] = nil end
	local list = {}
	local endOn = Rules.standingOn(b)
	local endKey = endOn and guidKey(endOn)
	for k, p in pairs(all) do
		if k == endKey and b.y > p.top then p.top = b.y end
		if not p.insig then
			list[#list + 1] = p
			if p.razor then result.razorCost = result.razorCost + RAZOR_WIRE_COST end
		end
	end
	table.sort(list, function(p, q) return p.tIn < q.tIn end)
	local obstacles, gapT = {}, toUnits(OBSTACLE_GAP_IN) / len
	local carryT = gapT + 2 * Rules.reach(dx / len, dz / len) / len
	for _, p in ipairs(list) do
		local last = obstacles[#obstacles]
		if last and (p.tIn <= last.tOut + gapT or (p.top > last.top and p.tIn <= last.tOut + carryT)) then
			last.lastIn, last.from = p.tIn, math.max(last.from, last.top)
			last.tOut, last.top = math.max(last.tOut, p.tOut), math.max(last.top, p.top)
			last.parts[#last.parts + 1] = p
		else
			obstacles[#obstacles + 1] = { tIn = p.tIn, tOut = p.tOut, top = p.top, lastIn = p.tIn, from = a.y, parts = { p } }
		end
	end
	local function floorAt(t) return a.y + (b.y - a.y) * t end
	local fullWall = false
	local function underRoof(t, floorY, top)
		if t <= 0 or t >= 1 then return false end
		local x, z = a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
		local hits = Physics.cast({ origin = { x = x, y = floorY + toUnits(PATH_LIFTS_IN[1]), z = z },
			direction = { 0, 1, 0 }, type = 1, max_distance = top - floorY })
		for _, h in ipairs(hits or {}) do
			local ob = h.hit_object
			if h.point and ob ~= self and isPathTerrain(ob) and not openingKeys[guidKey(ob)]
				and not Rules.isAccessibleFloor(ob)
				and h.point.y < top - toUnits(CLIMB_IGNORE_IN) then return true end
		end
		return false
	end
	local events = {}
	for _, o in ipairs(obstacles) do events[#events + 1] = o end
	for _, g in ipairs(open and {} or Rules.gaps(a, b)) do
		g.gap, g.tIn = true, g.t0
		events[#events + 1] = g
	end
	table.sort(events, function(p, q) return p.tIn < q.tIn end)
	local budget = { free = Rules.freeDropLeft(), used = 0 }
	local function drop(fall) result.dropCost = result.dropCost + dropCost(fall, budget) end
	local function climb(rise)
		local c = climbCost(rise)
		if c > 0 then result.climbs = result.climbs + 1 end
		result.climbCost = result.climbCost + c
		return c
	end
	local ladderFree = Ladders.free()
	local function ladderClimb(rise, lc)
		if not (lc and ladderFree and not result.ladderUsed and lc < climbCost(rise)) then return climb(rise) end
		result.climbs, result.climbCost, result.ladderUsed = result.climbs + 1, result.climbCost + lc, true
		return lc
	end
	local besideT = toUnits(0.15) / len
	local landT = toUnits(Rules.JUMP_IGNORE_IN) / len
	local level = a.y
	local jumpLip, jumpEnd = nil, nil
	for i, ev in ipairs(events) do
		local nxt = events[i + 1]
		if ev.gap then
			if ev.jump then
				local d = toInches(ev.land - level)
				if d > Rules.JUMP_IGNORE_IN then climb(d) elseif -d > Rules.JUMP_IGNORE_IN then drop(-d) end
				result.jumps = result.jumps + 1
				jumpLip, jumpEnd = level, ev.t1
			else
				drop(toInches(level - ev.bottom))
				climb(toInches(ev.land - ev.bottom))
			end
			level = ev.land
		else
			local o = ev
			local after = b.y
			if nxt then after = nxt.gap and nxt.lip or floorAt((o.tOut + nxt.tIn) * 0.5) end
			if jumpLip and o.tIn <= jumpEnd + landT and toInches(o.top - jumpLip) <= Rules.JUMP_IGNORE_IN then
				local fall = toInches(jumpLip - after)
				if fall > Rules.JUMP_IGNORE_IN then drop(fall) end
			else
				local top = (nxt == nil and b.y > o.top) and b.y or o.top
				local c = ladderClimb(toInches(top - level), ladderFree and Ladders.cost(a, b, len, o, level, top))
				if c > 0 and not fullWall and (underRoof(o.tIn - besideT, level, o.top)
					or (o.tOut < 1 and underRoof(o.tOut + besideT, after, o.top))) then
					fullWall = true
				end
				drop(toInches(math.max(top, level) - after))
			end
			level = after
		end
	end
	if toInches(b.y - level) >= Rules.STEP_IGNORE_IN then
		local under = Rules.standingOn(b)
		if not (under and isInsignificant(under)) then
			ladderClimb(toInches(b.y - level), #events == 0 and ladderFree and Ladders.costAt(under, a, b.y))
		end
	end
	local lastEv = events[#events]
	if (lastEv == nil or lastEv.gap) and toInches(level - b.y) >= Rules.STEP_IGNORE_IN then
		local on = (lastEv == nil) and Rules.standingOn(a) or nil
		if not (on and isInsignificant(on)) then drop(toInches(level - b.y)) end
	end
	result.dropFreeUsed = budget.used
	local access, throughWall = crossOpenings(a, b, halfWide())
	result.accessCost = (access + doorCount) * ACCESS_COST
	if AUTO_PENALTY then result.penalty = result.climbCost + result.dropCost + result.accessCost + result.razorCost end
	local fdir, sdir = dirFromHeading(baseHeading), dirFromHeading(baseHeading + 90)
	local hl, hw2 = math.max(0, halfLong() - toUnits(0.02)), math.max(0, halfWide() - toUnits(0.02))
	local offs = { { 0, 0 } }
	for i = 0, 11 do
		local t = i / 12 * 2 * math.pi
		local fl, sl = hl * math.cos(t), hw2 * math.sin(t)
		offs[#offs + 1] = { fdir.x * fl + sdir.x * sl, fdir.z * fl + sdir.z * sl }
	end
	local accessFloors, accessFloorCount = {}, 0
	local function solidHit(h)
		if not (h.point and isPathTerrain(h.hit_object) and not openingKeys[guidKey(h.hit_object)]) then
			return false
		end
		if Rules.isAccessibleFloor(h.hit_object) then
			local k = guidKey(h.hit_object)
			if not accessFloors[k] then accessFloors[k], accessFloorCount = true, accessFloorCount + 1 end
			return false
		end
		return true
	end
	local roof = false
	if b.y - a.y > toUnits(CLIMB_IGNORE_IN) then
		local last = obstacles[#obstacles]
		local t = last and last.lastIn or 0
		local fromY = last and last.from or a.y
		t = math.max(0, t - (halfLong() + toUnits(0.05)) / len)
		result.climbAt = t
		local cx, cz = a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
		for _, off in ipairs(offs) do
			local hits = Physics.cast({ origin = { x = cx + off[1], y = fromY + toUnits(PATH_LIFTS_IN[1]), z = cz + off[2] },
				direction = { 0, 1, 0 }, type = 1, max_distance = math.max(0, b.y - fromY) })
			for _, h in ipairs(hits or {}) do
				if solidHit(h) and h.point.y < b.y - toUnits(CLIMB_IGNORE_IN) then roof = "ceiling" end
			end
		end
		if not roof then
			for _, off in ipairs(offs) do
				local hits = Physics.cast({ origin = { x = cx + off[1], y = b.y + toUnits(0.3), z = cz + off[2] },
					direction = { 0, -1, 0 }, type = 1, max_distance = (b.y - a.y) + toUnits(0.3) - toUnits(CLIMB_IGNORE_IN) })
				for _, h in ipairs(hits or {}) do
					if solidHit(h) and h.point.y > fromY + toUnits(CLIMB_IGNORE_IN) then roof = "ceiling" end
				end
			end
		end
	end
	if a.y - b.y > toUnits(CLIMB_IGNORE_IN) then
		for _, off in ipairs(offs) do
			local hits = Physics.cast({ origin = { x = b.x + off[1], y = a.y + toUnits(PATH_LIFTS_IN[1]), z = b.z + off[2] },
				direction = { 0, -1, 0 }, type = 1, max_distance = a.y - b.y })
			for _, h in ipairs(hits or {}) do
				if solidHit(h) and h.point.y > b.y + toUnits(CLIMB_IGNORE_IN) then roof = "roof" end
			end
		end
	end
	if accessFloorCount > 0 then
		result.accessCost = result.accessCost + accessFloorCount * ACCESS_COST
		if AUTO_PENALTY then result.penalty = result.penalty + accessFloorCount * ACCESS_COST end
	end
	if wall or throughWall or fullWall then
		result.blocked, result.blockReason = true, "wall"
		if throughWall or fullWall then result.left, result.centre, result.right = true, true, true end
	elseif roof then
		result.blocked, result.blockReason = true, roof
		result.left, result.centre, result.right = true, true, true
	elseif dashMode and result.climbs > 0 then
		result.blocked, result.blockReason = true, "dash"
	end
	result.enemyWarn = not chargeMode and not fallbackMode and legNearEnemy(a, b)
	result.chargeShort = chargeMode and #enemies > 0 and not inEnemyRange(b.x, b.y, b.z)
	result.fallbackInRange = fallbackMode and inEnemyRange(b.x, b.y, b.z)
	result.endsOnLadder = Ladders.endsOn(b)
	return result
end
local Levels = (function()
	local CELL_IN      = 0.5
	local EDGE_STEPS   = 4
	local LEVEL_TOL_IN = 0.4
	local MIN_RISE_IN  = 0.6
	local UNDER_IN     = 0.15
	local HEIGHT_WINDOW = 7
	local MIN_LINE_IN  = 1
	local COVER_MARGIN_IN = 0.05
	local COVER_STEP_IN   = 0.1
	local COVER_STEPS     = 6
	local WALL_IN      = 0.15
	local AREA_IN      = 32
	local SLICE_SEC    = 0.015
	local COL_UNDER    = { 0.92, 0.92, 0.92 }
	local L = { version = 0, lines = nil, busy = false, sig = nil }
	local job, sliceStart, insigCache = nil, 0, {}
	local running, pendingJob, pendingSig = false, nil, nil
	local function yield()
		if running and os.clock() - sliceStart > SLICE_SEC then coroutine.yield() end
	end
	local function surfaces(x, z, fromY)
		local hits = Physics.cast({ origin = { x = x, y = fromY, z = z }, direction = { 0, -1, 0 },
			type = 1, max_distance = toUnits(60) })
		local out = {}
		for _, h in ipairs(hits or {}) do
			local o = h.hit_object
			if h.point and o ~= nil and o ~= self and o ~= catcherHelper then
				if isPathTerrain(o) then
					local k = guidKey(o)
					if insigCache[k] == nil then insigCache[k] = isInsignificant(o) end
					out[#out + 1] = { y = h.point.y, insig = insigCache[k] }
				elseif not (o.hasTag and o.hasTag("KTUIMini")) and o.type ~= "Figurine" then
					out[#out + 1] = { y = h.point.y, insig = false }
				end
			end
		end
		yield()
		return out
	end
	local function hasLevel(list, y, tol)
		for _, s in ipairs(list or {}) do
			if math.abs(s.y - y) <= tol then return true end
		end
		return false
	end
	local function smoothChain(chain, snapTo, refine, dirs)
		local closed = #chain > 3 and chain[1] == chain[#chain]
		local n = closed and #chain - 1 or #chain
		local function snap(y)
			local best = nil
			for _, v in ipairs(snapTo or {}) do
				if best == nil or math.abs(v - y) < math.abs(best - y) then best = v end
			end
			return best or y
		end
		local raw = {}
		for i = 1, n do raw[i] = snap(chain[i][2]) end
		local function rawAt(i)
			if closed then return raw[(i - 1) % n + 1] end
			return raw[math.max(1, math.min(n, i))]
		end
		local half = math.floor(HEIGHT_WINDOW / 2)
		local ys = {}
		for i = 1, n do
			local w = {}
			for k = -half, half do w[#w + 1] = rawAt(i + k) end
			table.sort(w)
			ys[i] = w[half + 1]
		end
		local first = 1
		if closed then
			for i = 1, n do
				if ys[i] ~= ys[(i - 2) % n + 1] then first = i; break end
			end
		end
		local runs, run, broken = {}, nil, false
		for s = 0, n - 1 do
			local i = closed and ((first - 1 + s) % n + 1) or (s + 1)
			if run and ys[i] ~= run.y then
				runs[#runs + 1] = run
				run = nil
			end
			local x, z, d, wall = chain[i][1], chain[i][3], dirs and dirs[chain[i]], false
			if refine and d then x, z, wall = refine(x, z, d[1], d[2], ys[i] - LINE_HEIGHT) end
			if wall then
				if run then runs[#runs + 1] = run end
				run, broken = nil, true
			else
				run = run or { y = ys[i], pts = {} }
				run.pts[#run.pts + 1] = { x, ys[i], z }
			end
		end
		if run then runs[#runs + 1] = run end
		local whole = closed and #runs == 1 and not broken
		local out = {}
		for _, r in ipairs(runs) do
			local pts = r.pts
			if whole then pts[#pts + 1] = pts[1] end
			local len = 0
			for i = 2, #pts do
				len = len + math.sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][3] - pts[i - 1][3]) ^ 2)
			end
			if #pts > 1 and len >= toUnits(MIN_LINE_IN) then out[#out + 1] = pts end
		end
		return out
	end
	local function outlineLevel(out, g, lv, R, kept, color, yAt, refine)
		local o, cell, tol = g.o, g.cell, g.tol
		local function px(i) return o.x + i * cell end
		local function pz(j) return o.z + j * cell end
		local function dist(i, j) return math.sqrt((i * cell) ^ 2 + (j * cell) ^ 2) end
		local function inside(i, j) return kept[i .. ":" .. j] == true and dist(i, j) <= R end
		local y = lv.top + LINE_HEIGHT
		local pts, adj, cut, dirs = {}, {}, {}, {}
		local function cross(key, ia, ja, ib, jb)
			if pts[key] then return key end
			if not inside(ia, ja) then ia, ja, ib, jb = ib, jb, ia, ja end
			local nb = g.s[ib .. ":" .. jb]
			if nb == nil then cut[key] = true end
			for _, s in ipairs(nb or {}) do
				if s.y > lv.top + tol then cut[key] = true; break end
			end
			local t, dir = 1, nil
			local da, db = dist(ia, ja), dist(ib, jb)
			if db > R then t = math.min(t, (R - da) / (db - da)) end
			if not cut[key] and (not hasLevel(g.s[ib .. ":" .. jb], lv.top, tol) or not kept[ib .. ":" .. jb]) then
				local lo, hi = 0, 1
				for _ = 1, EDGE_STEPS do
					local m = (lo + hi) / 2
					local x = px(ia) + (px(ib) - px(ia)) * m
					local z = pz(ja) + (pz(jb) - pz(ja)) * m
					if hasLevel(surfaces(x, z, g.fromY), lv.top, tol) then lo = m else hi = m end
				end
				t = math.min(t, hi)
				if refine then
					local dx, dz = px(ib) - px(ia), pz(jb) - pz(ja)
					local len = math.sqrt(dx * dx + dz * dz)
					dir = { dx / len, dz / len }
				end
			end
			local x, z = px(ia) + (px(ib) - px(ia)) * t, pz(ja) + (pz(jb) - pz(ja)) * t
			pts[key] = { x, yAt and (yAt(x, z) + LINE_HEIGHT) or y, z }
			dirs[pts[key]] = dir
			adj[key] = {}
			return key
		end
		local function link(a, b)
			if cut[a] or cut[b] then return end
			table.insert(adj[a], b)
			table.insert(adj[b], a)
		end
		for i = g.i0, g.i1 - 1 do
			for j = g.j0, g.j1 - 1 do
				local c0, c1, c2, c3 = inside(i, j), inside(i + 1, j), inside(i + 1, j + 1), inside(i, j + 1)
				if c0 or c1 or c2 or c3 then
					local e = {}
					if c0 ~= c1 then e[#e + 1] = cross("h" .. i .. ":" .. j, i, j, i + 1, j) end
					if c1 ~= c2 then e[#e + 1] = cross("v" .. (i + 1) .. ":" .. j, i + 1, j, i + 1, j + 1) end
					if c3 ~= c2 then e[#e + 1] = cross("h" .. i .. ":" .. (j + 1), i, j + 1, i + 1, j + 1) end
					if c0 ~= c3 then e[#e + 1] = cross("v" .. i .. ":" .. j, i, j, i, j + 1) end
					if #e == 2 then link(e[1], e[2])
					elseif #e == 4 then link(e[1], e[2]); link(e[3], e[4]) end
				end
			end
			yield()
		end
		local used = {}
		for start in pairs(adj) do
			if not used[start] then
				local chain, prev, cur = { pts[start] }, nil, start
				used[start] = true
				while true do
					local nxt = nil
					for _, key in ipairs(adj[cur]) do
						if key ~= prev and not used[key] then nxt = key; break end
					end
					if not nxt then
						if #chain > 2 then
							for _, key in ipairs(adj[cur]) do
								if key == start then chain[#chain + 1] = pts[start]; break end
							end
						end
						break
					end
					used[nxt] = true
					chain[#chain + 1] = pts[nxt]
					prev, cur = cur, nxt
				end
				if #chain > 1 then
					for _, piece in ipairs(smoothChain(chain, g.snap, refine, dirs)) do
						out[#out + 1] = { points = piece, color = color, thickness = LINE_THICKNESS * 0.6 }
					end
				end
			end
		end
	end
	local function keptRegions(g, lv, R, Rc, mine)
		local cell, tol = g.cell, g.tol
		local function on(i, j)
			return g.s[i .. ":" .. j] ~= nil and math.sqrt((i * cell) ^ 2 + (j * cell) ^ 2) <= R + cell
				and hasLevel(g.s[i .. ":" .. j], lv.top, tol)
		end
		local kept, seen = {}, {}
		for i = g.i0, g.i1 do
			for j = g.j0, g.j1 do
				local key = i .. ":" .. j
				if not seen[key] and on(i, j) then
					local region, stack, standable = {}, { { i, j } }, mine
					seen[key] = true
					while #stack > 0 do
						local c = table.remove(stack)
						local ci, cj = c[1], c[2]
						region[#region + 1] = ci .. ":" .. cj
						if not standable and math.sqrt((ci * cell) ^ 2 + (cj * cell) ^ 2) <= Rc
							and on(ci + 1, cj) and on(ci - 1, cj) and on(ci, cj + 1) and on(ci, cj - 1) then
							standable = true
						end
						for di = -1, 1 do
							for dj = -1, 1 do
								local nk = (ci + di) .. ":" .. (cj + dj)
								if not seen[nk] and on(ci + di, cj + dj) then
									seen[nk] = true
									stack[#stack + 1] = { ci + di, cj + dj }
								end
							end
						end
					end
					if standable then
						for _, rk in ipairs(region) do kept[rk] = true end
					end
				end
			end
			yield()
		end
		return kept
	end
	local function compute(o, rect)
		local out = {}
		local g = { o = o, cell = toUnits(CELL_IN), tol = toUnits(LEVEL_TOL_IN), fromY = o.y + toUnits(30), s = {} }
		g.i0, g.i1 = math.floor((rect.x0 - o.x) / g.cell), math.ceil((rect.x1 - o.x) / g.cell)
		g.j0, g.j1 = math.floor((rect.z0 - o.z) / g.cell), math.ceil((rect.z1 - o.z) / g.cell)
		local heights = {}
		for i = g.i0, g.i1 do
			for j = g.j0, g.j1 do
				local list = surfaces(o.x + i * g.cell, o.z + j * g.cell, g.fromY)
				g.s[i .. ":" .. j] = list
				for _, s in ipairs(list) do heights[#heights + 1] = s end
			end
			yield()
		end
		table.sort(heights, function(a, b) return a.y < b.y end)
		local levels = {}
		for _, s in ipairs(heights) do
			local last = levels[#levels]
			if last and s.y - last.min <= g.tol then
				last.ys[#last.ys + 1] = s.y
				last.max, last.n = s.y, last.n + 1
			else
				levels[#levels + 1] = { min = s.y, max = s.y, ys = { s.y }, n = 1 }
			end
		end
		for _, lv in ipairs(levels) do
			lv.top = lv.ys[math.floor((#lv.ys + 1) / 2)]
			lv.ys = nil
		end
		local tops = {}
		for _, list in pairs(g.s) do
			local hi = nil
			for _, s in ipairs(list) do
				if hi == nil or s.y > hi then hi = s.y end
			end
			if hi then
				for li, lv in ipairs(levels) do
					if hi <= lv.max + 1e-9 then tops[li] = (tops[li] or 0) + 1; break end
				end
			end
		end
		local ground, best = o.y, 0
		for li, lv in ipairs(levels) do
			if (tops[li] or 0) > best then ground, best = lv.top, tops[li] end
		end
		local floors = {}
		g.snap = { ground + LINE_HEIGHT }
		for _, lv in ipairs(levels) do
			if lv.n >= 2 and toInches(lv.top - ground) >= MIN_RISE_IN then
				local kept = keptRegions(g, lv, math.huge, math.huge, false)
				if next(kept) then
					floors[#floors + 1] = { lv = lv, kept = kept }
					g.snap[#g.snap + 1] = lv.top + LINE_HEIGHT
				end
			end
		end
		local function isFloor(y, x, z)
			if math.abs(y - ground) <= g.tol then return true end
			local ci, cj = math.floor((x - o.x) / g.cell + 0.5), math.floor((z - o.z) / g.cell + 0.5)
			for _, f in ipairs(floors) do
				if math.abs(y - f.lv.top) <= g.tol then
					for di = -1, 1 do
						for dj = -1, 1 do
							if f.kept[(ci + di) .. ":" .. (cj + dj)] then return true end
						end
					end
				end
			end
			return false
		end
		local ignore = toUnits(CLIMB_IGNORE_IN)
		for _, f in ipairs(floors) do
			local lv = f.lv
			local from = lv.top - toUnits(UNDER_IN)
			local function below(x, z)
				local y = nil
				for _, s in ipairs(surfaces(x, z, from)) do
					if s.y < lv.top - g.tol and isFloor(s.y, x, z) and (y == nil or s.y > y) then y = s.y end
				end
				return y or ground
			end
			local function covered(x, z, baseY)
				local hits = Physics.cast({ origin = { x = x, y = baseY + toUnits(PATH_LIFTS_IN[1]), z = z },
					direction = { 0, 1, 0 }, type = 1, max_distance = lv.top - baseY })
				for _, h in ipairs(hits or {}) do
					local ob = h.hit_object
					if h.point and ob ~= self and isPathTerrain(ob) and not openingKeys[guidKey(ob)]
						and h.point.y < lv.top - ignore then return true end
				end
				return false
			end
			local function walled(x0, z0, ux, uz, baseY)
				local q = toUnits(COVER_STEP_IN)
				local hits = Physics.cast({ origin = { x = x0 + ux * q, y = baseY + toUnits(PATH_LIFTS_IN[1]), z = z0 + uz * q },
					direction = { x = -ux, y = 0, z = -uz }, type = 1, max_distance = q + toUnits(WALL_IN) })
				for _, h in ipairs(hits or {}) do
					local ob = h.hit_object
					if h.point and ob ~= self and isPathTerrain(ob) and not openingKeys[guidKey(ob)] then return true end
				end
				return false
			end
			local function refine(x0, z0, ux, uz, baseY)
				if walled(x0, z0, ux, uz, baseY) then return x0, z0, true end
				for s = 0, COVER_STEPS do
					local d = toUnits(COVER_MARGIN_IN + s * COVER_STEP_IN)
					if not covered(x0 + ux * d, z0 + uz * d, baseY) then return x0 + ux * d, z0 + uz * d end
				end
				local d = toUnits(COVER_MARGIN_IN + COVER_STEPS * COVER_STEP_IN)
				return x0 + ux * d, z0 + uz * d
			end
			outlineLevel(out, g, lv, math.huge, f.kept, COL_UNDER, below, refine)
		end
		return out
	end
	function L.reset()
		L.lines, L.busy, job, insigCache = nil, false, nil, {}
		L.version = L.version + 1
	end
	local cache = nil
	local function encode(lines)
		local parts = {}
		for _, l in ipairs(lines) do
			local pts = {}
			for _, q in ipairs(l.points) do pts[#pts + 1] = string.format("%.3f,%.3f,%.3f", q[1], q[2], q[3]) end
			parts[#parts + 1] = table.concat(pts, ";")
		end
		return table.concat(parts, "|")
	end
	local function decode(s)
		local lines = {}
		for seg in s:gmatch("[^|]+") do
			local pts = {}
			for x, y, z in seg:gmatch("(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)") do
				pts[#pts + 1] = { tonumber(x), tonumber(y), tonumber(z) }
			end
			if #pts > 1 then lines[#lines + 1] = { points = pts, color = COL_UNDER, thickness = LINE_THICKNESS * 0.6 } end
		end
		return lines
	end
	local function area(o)
		local lim = toUnits(AREA_IN)
		local rect = nil
		local hits = Physics.cast({ origin = { x = o.x, y = o.y + toUnits(30), z = o.z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(60) })
		for _, h in ipairs(hits or {}) do
			local ob = h.hit_object
			if ob ~= nil and ob ~= self and (ob.type == "Board" or ob.type == "Tile") and ob.getBounds then
				local b = ob.getBounds()
				if b and b.size and math.min(b.size.x, b.size.z) >= toUnits(PATH_BOARD_MIN_SIDE) then
					rect = { x0 = b.center.x - b.size.x / 2, x1 = b.center.x + b.size.x / 2,
					         z0 = b.center.z - b.size.z / 2, z1 = b.center.z + b.size.z / 2 }
					break
				end
			end
		end
		local n, sx, sy, sz, tx0, tx1, tz0, tz1 = 0, 0, 0, 0, math.huge, -math.huge, math.huge, -math.huge
		for _, ob in ipairs(getAllObjects() or {}) do
			if ob ~= self and isPathTerrain(ob) then
				local pp = ob.getPosition()
				if math.abs(pp.x - o.x) <= lim and math.abs(pp.z - o.z) <= lim
					and (rect == nil or (pp.x >= rect.x0 and pp.x <= rect.x1 and pp.z >= rect.z0 and pp.z <= rect.z1)) then
					n, sx, sy, sz = n + 1, sx + pp.x, sy + pp.y, sz + pp.z
					local b = ob.getBounds and ob.getBounds()
					if b and b.size then
						tx0, tx1 = math.min(tx0, b.center.x - b.size.x / 2), math.max(tx1, b.center.x + b.size.x / 2)
						tz0, tz1 = math.min(tz0, b.center.z - b.size.z / 2), math.max(tz1, b.center.z + b.size.z / 2)
					end
				end
			end
		end
		if n == 0 then return nil end
		rect = rect or { x0 = tx0, x1 = tx1, z0 = tz0, z1 = tz1 }
		local m = toUnits(1)
		rect = { x0 = math.max(rect.x0 - m, o.x - lim), x1 = math.min(rect.x1 + m, o.x + lim),
		         z0 = math.max(rect.z0 - m, o.z - lim), z1 = math.min(rect.z1 + m, o.z + lim) }
		local sig = string.format("%d:%.2f:%.2f:%.2f:%.1f:%.1f:%.1f:%.1f", n, sx, sy, sz, rect.x0, rect.x1, rect.z0, rect.z1)
		return rect, sig
	end
	function L.begin(o)
		L.version = L.version + 1
		local rect, sig = area(o)
		if not rect then L.lines, L.busy, job = nil, false, nil; return end
		if cache and cache.sig == sig then
			L.lines, L.busy, job = cache.lines, false, nil
			return
		end
		local shared = Global.getVar("KT_MOVE_EDGES")
		if type(shared) == "string" and Global.getVar("KT_MOVE_EDGES_SIG") == sig then
			cache = { sig = sig, lines = decode(shared) }
			L.lines, L.busy, job = cache.lines, false, nil
			return
		end
		L.lines, L.busy, L.sig = nil, true, sig
		if pendingJob and pendingSig == sig and coroutine.status(pendingJob) ~= "dead" then
			job = pendingJob
			return
		end
		local origin = { x = o.x, y = o.y, z = o.z }
		job = coroutine.create(function() return compute(origin, rect) end)
		pendingJob, pendingSig = job, sig
	end
	function L.step()
		if not job then return false end
		sliceStart, running = os.clock(), true
		local ok, lines = coroutine.resume(job)
		running = false
		if ok and coroutine.status(job) ~= "dead" then return false end
		if pendingJob == job then pendingJob, pendingSig = nil, nil end
		job, L.busy, L.lines = nil, false, ok and lines or nil
		if ok then
			cache = { sig = L.sig, lines = lines }
			Global.setVar("KT_MOVE_EDGES", encode(lines))
			Global.setVar("KT_MOVE_EDGES_SIG", L.sig)
		end
		L.version = L.version + 1
		return true
	end
	return L
end)()
local function line(a, b, color, thick)
	return {
		points    = { { a.x, a.y + LINE_HEIGHT, a.z }, { b.x, b.y + LINE_HEIGHT, b.z } },
		color     = color,
		thickness = thick or LINE_THICKNESS,
	}
end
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
	local sx, sz = -dz / len, dx / len
	local hw = halfWide()
	local aL = { x = a.x + sx * hw, y = a.y, z = a.z + sz * hw }
	local bL = { x = b.x + sx * hw, y = b.y, z = b.z + sz * hw }
	local aR = { x = a.x - sx * hw, y = a.y, z = a.z - sz * hw }
	local bR = { x = b.x - sx * hw, y = b.y, z = b.z - sz * hw }
	appendProfile(out, aL, bL, at, touch.left and hitCol or color, LINE_THICKNESS * 0.7)
	appendProfile(out, aR, bR, at, touch.right and hitCol or color, LINE_THICKNESS * 0.7)
end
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
local function areaLines()
	local lines = {}
	for _, leg in ipairs(committedLegs) do
		appendLegCorridor(lines, leg.a, leg.b, COL_LEG_DONE, leg.terrain)
	end
	appendCircle(lines, curPos, remainingInches() + toInches(halfLong()), COL_RANGE)
	if Levels.lines then
		for _, l in ipairs(Levels.lines) do lines[#lines + 1] = l end
	end
	if #committedLegs > 0 then
		appendGhost(lines, curPos.x, curPos.y, curPos.z, baseHeading, COL_LEG_DONE)
	end
	for _, e in ipairs(autoMode and enemies or {}) do
		local pts = {}
		for i = 0, 40 do
			local t = i / 40 * 2 * math.pi
			local fl, sl = e.a * math.cos(t), e.b * math.sin(t)
			pts[#pts + 1] = { e.x + e.fdir.x * fl + e.sdir.x * sl, e.y + LINE_HEIGHT, e.z + e.fdir.z * fl + e.sdir.z * sl }
		end
		table.insert(lines, { points = pts, color = COL_TOUCH, thickness = LINE_THICKNESS * 0.6 })
	end
	if autoMode then
		local near = toUnits(maxInches() + 2)
		for _, s in ipairs(Doors.segs) do
			local mx, mz = (s.ax + s.bx) / 2, (s.az + s.bz) / 2
			if (mx - startPos.x) ^ 2 + (mz - startPos.z) ^ 2 <= near * near then
				table.insert(lines, { points = { { s.ax, s.y + LINE_HEIGHT, s.az }, { s.bx, s.y + LINE_HEIGHT, s.bz } },
					color = COL_DOOR, thickness = LINE_THICKNESS })
			end
		end
	end
	return lines
end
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
local function redraw(active, endPos, includeArea)
	local lines = includeArea and areaLines() or {}
	for _, l in ipairs(active or {}) do table.insert(lines, l) end
	if endPos then
		appendGhost(lines, endPos.x, endPos.y, endPos.z, baseHeading)
	end
	Global.setVectorLines(lines)
end
local function clearPreview() Global.setVectorLines({}) end
local HUD_WARN_HEX = "FF9F1A"
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }
local function ensureHud()
	if not ktHudEnsureShared or not ktHudEnsureShared() then return end
	Wait.frames(function()
		if controlColor and hudText then ktHudWrite("ktmove_txt_" .. controlColor, hudText) end
	end, 5)
end
local function hudShow(color, text)
	if not color or not ktHudWrite then return end
	text = text or " "
	if text == hudText then return end
	hudText = text
	ktHudWrite("ktmove_txt_" .. color, text)
end
local function hudHide(color)
	hudText = nil
	if not color or not ktHudWrite then return end
	ktHudWrite("ktmove_txt_" .. color, nil)
end
local function tick()
	if phase ~= PHASE_MOVE or not controlColor then return end
	if adjustQueue ~= 0 then
		local applied = adjustQueue
		if maxInches() + applied < usedInches then
			applied = usedInches - maxInches()
		end
		modifier = modifier + applied
		adjustQueue = 0
	end
	if Levels.busy then Levels.step() end
	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	resizeCatcher()
	followCursor(pointer)
	local areaOnHelper = (catcherHelper ~= nil)
	if areaOnHelper then
		local areaKey = string.format("%.3f_%.3f_%.3f_%d_%d_%s_%d_%d",
			curPos.x, curPos.y, curPos.z, usedInches, modifier, tostring(autoMode), #committedLegs, Levels.version)
		if areaKey ~= lastAreaKey then
			lastAreaKey = areaKey
			drawAreaOnHelper(catcherHelper, areaLines())
		end
	end
	if areaOnHelper ~= lastAreaOnHelper then
		lastAreaOnHelper = areaOnHelper
		lastSig = nil
	end
	local px, py, pz = pointer.x, pointer.y, pointer.z
	if remainingInches() <= 1e-6 then px, py, pz = 0, 0, 0 end
	local g = toUnits(VECTOR_GRID_IN)
	local sig = string.format("%d_%d_%d_%d_%d_%s_%d_%d",
		math.floor(px / g + 0.5), math.floor(py / g + 0.5), math.floor(pz / g + 0.5),
		usedInches, modifier, tostring(autoMode), #committedLegs, Levels.version)
	ticksSinceDraw = ticksSinceDraw + 1
	if sig == lastSig then return end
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
	if e.y < curPos.y - toUnits(CLIMB_IGNORE_IN) then
		appendGhost(active, e.x, curPos.y, e.z, baseHeading, terrain.blocked and COL_BLOCKED or COL_GHOST)
	end
	local legShown = (raw < FINISH_EPS_IN) and 0 or ceilToShown(raw)
	local penalty  = (raw < FINISH_EPS_IN) and 0 or terrain.penalty
	local liveTotal = usedInches + legShown + penalty
	local costs = {}
	if penalty > 0 and terrain.climbCost > 0 then
		costs[#costs + 1] = string.format('+%d" climb', terrain.climbCost) .. (terrain.ladderUsed and " (ladder)" or "")
	end
	if penalty > 0 and terrain.dropCost > 0 then costs[#costs + 1] = string.format('+%d" drop', terrain.dropCost) end
	if penalty > 0 and terrain.accessCost > 0 then costs[#costs + 1] = string.format('+%d" access', terrain.accessCost) end
	if penalty > 0 and terrain.razorCost > 0 then costs[#costs + 1] = string.format('+%d" razor wire', terrain.razorCost) end
	if raw >= FINISH_EPS_IN and (terrain.jumps or 0) > 0 then costs[#costs + 1] = "jump" end
	local blockText = nil
	if raw >= FINISH_EPS_IN and terrain.blocked then
		blockText = (terrain.blockReason == "wall") and "  - blocked by a wall"
			or (terrain.blockReason == "roof") and "  - can't drop through terrain"
			or (terrain.blockReason == "ceiling") and "  - can't climb through terrain"
			or "  - no climbing on a Dash"
	end
	readoutText = (autoMode and "" or "[FREE] ") .. ((autoMode and fallbackMode) and "(Fall Back) " or "")
		.. string.format('%.1f" / %d"', liveTotal, maxInches())
	local warns = {}
	if blockText then
		warns[1] = blockText:gsub('^%s+', '')
	else
		readoutText = readoutText
			.. (#costs > 0 and ("  (" .. table.concat(costs, " ") .. ")") or "")
			.. (modifier ~= 0 and string.format(" (%+d)", modifier) or "")
			.. ((autoMode and injuredCut > 0) and string.format(' (injured -%d")', injuredCut) or "")
		if liveTotal > maxInches() + 1e-6 then warns[#warns + 1] = "- too far" end
		if raw >= FINISH_EPS_IN and terrain.chargeShort then warns[#warns + 1] = "- not in control range of an enemy" end
		if raw >= FINISH_EPS_IN and terrain.fallbackInRange then warns[#warns + 1] = "- must end outside enemy control range" end
		if raw >= FINISH_EPS_IN and terrain.enemyWarn then warns[#warns + 1] = "- blocked by control range" end
		if raw >= FINISH_EPS_IN and terrain.endsOnLadder then warns[#warns + 1] = "- can't finish on a ladder" end
	end
	for _, w in ipairs(warns) do
		readoutText = readoutText .. "\n<color=#" .. HUD_WARN_HEX .. ">" .. w .. "</color>"
	end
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
local function catcherReachIn()
	local r = remainingInches() + toInches(halfLong()) + CATCHER_MARGIN_IN
	return (r < CATCHER_MIN_REACH_IN) and CATCHER_MIN_REACH_IN or r
end
local function catcherKey()
	if not curPos then return "none" end
	return string.format("%.2f:%.2f:%.2f", curPos.x, curPos.z, catcherReachIn())
end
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
local function placeCatcherButton()
	clearCatcherButtons()
	local sc   = self.getScale()
	local span = 2 * catcherReachIn() * CATCHER_UNITS_PER_IN
	local col  = catcherDebug() and { 0.2, 1, 0.2, 0.25 } or { 0, 0, 0, 0 }
	local lp   = self.positionToLocal({ curPos.x, curPos.y + toUnits(CATCHER_LIFT_IN), curPos.z })
	self.createButton({
		click_function = "moveCatcherClick",
		function_owner = self,
		label          = "",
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
			if not catcherActive or not curPos then o.destruct(); return end
			o.setLock(true)
			local debug = catcherDebug()
			o.interactable = (Global.getVar("KT_MOVE_HELPER_INTERACTABLE") == true)
			o.setColorTint(debug and { 1, 0.1, 0.1, 0.8 } or { 0, 0, 0, 0 })
			o.setName("KT move catcher")
			o.setMemo(self.getGUID())
			o.addTag(CATCHER_HELPER_TAG)
			catcherHelper = o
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
resizeCatcher = function()
	if not catcherActive or not curPos then return end
	local key = catcherKey()
	if key == lastMoveKey then return end
	lastMoveKey = key
	placeCatcher()
	if catcherDebug() then
		msg(controlColor, string.format("[move debug] catch area should now be %.1f\" wide", 2 * catcherReachIn()), { 0.6, 1, 0.6 })
	end
end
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
	local key = catcherKey()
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
local function applyToModel()
	local PLACE_LIFT_IN, PLACE_SCAN_UP_IN = 0.1, 0.5
	local top    = curPos.y + toUnits(PLACE_SCAN_UP_IN)
	local yaw    = math.rad(self.getRotation().y)
	local cy, sy = math.cos(yaw), math.sin(yaw)
	local hl, hw = halfLong() * 0.9, halfWide() * 0.9
	local best   = curPos.y
	for i = 0, 8 do
		local lx, lz = 0, 0
		if i > 0 then
			local a = (i - 1) * math.pi / 4
			lx, lz = math.sin(a) * hw, math.cos(a) * hl
		end
		local hits = Physics.cast({
			origin       = { x = curPos.x + lx * cy + lz * sy, y = top, z = curPos.z - lx * sy + lz * cy },
			direction    = { 0, -1, 0 },
			type         = 1,
			max_distance = toUnits(PLACE_SCAN_UP_IN + 1),
		})
		for _, h in ipairs(hits or {}) do
			local o = h.hit_object
			if o ~= self and o ~= catcherHelper and h.point and h.point.y > best
				and not (o and o.hasTag and o.hasTag("KTUIMini")) and not Ladders.isLadder(o) then
				best = h.point.y
			end
		end
	end
	local r = self.getRotation()
	self.setPosition({ curPos.x, best + toUnits(PLACE_LIFT_IN), curPos.z })
	self.setRotation({ r.x, r.y, r.z })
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
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
	if pc then msg(pc, "Move cancelled.", COL_RANGE) end
end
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
	injuredCut   = forcedBase and 0 or injuredMoveCut(moveStat)
	scanOpenings()
	Doors.scan()
	Ladders.scan()
	scanEnemies(pc)
	Rules.scanNear(startPos)
	fallbackMode = (mode == nil) and (forcedBase == nil) and inEnemyRange(p.x, p.y, p.z)
	modifier     = 0
	adjustQueue  = 0
	usedInches   = 0
	autoMode     = true
	Levels.reset()
	Levels.begin(startPos)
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
			wall = "Walls can't be crossed: go through an open door, breach, hatchway or doorway (or over a wall with no floor behind it).",
			roof = "Can't move down through terrain: go around it (drop off an edge to a clear spot).",
			ceiling = "Can't climb up through terrain: go around it (climb at an edge with nothing above).",
			dash = "A Dash can't climb: pick a path that doesn't climb over terrain (dropping down is fine).",
		}
		msg(controlColor, why[terrain.blockReason] or why.dash, COL_BLOCKED)
		return false
	end
	local cost = math.ceil(ceilToShown(rawIn) - 1e-6) + terrain.penalty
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
	return true
end
local function advance(pc)
	local pointer = Player[pc] and Player[pc].getPointerPosition()
	if pointer then
		local raw, e = legPreview(pointer)
		prevRaw, prevEndPos = raw, e
		prevTerrain = nil
	end
	if not prevEndPos then return end
	if prevRaw < FINISH_EPS_IN then
		if #committedLegs > 0 or remainingInches() <= 0 then
			finishMove(pc)
		end
		return
	end
	commitLeg(prevRaw, prevEndPos, prevTerrain)
end
local function stepBack(pc)
	if #history == 0 then
		cancelMove(pc)
		return
	end
	local s = table.remove(history)
	restoreFrom(s)
	msg(pc, "Stepped back.", COL_LEG)
end
local function finishNow(pc)
	if prevEndPos and prevRaw >= FINISH_EPS_IN and not commitLeg(prevRaw, prevEndPos, prevTerrain) then
		return
	end
	finishMove(pc)
end
local function toggleAutoMode(pc)
	autoMode = not autoMode
	prevTerrain = nil
	if autoMode then
		msg(pc, "Auto move: terrain costs, walls and enemy control range are applied.", COL_LEG)
	else
		msg(pc, "Free move: no terrain or enemy rules, distance only. Use 1/2 for any cost by hand. Press 3 for auto.", COL_TOUCH)
	end
end
local function handleDigit(pc, number)
	if phase ~= PHASE_MOVE then return false end
	if controlColor and pc ~= controlColor then return false end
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
function moveCatcherClick(_, playerColor, altClick)
	if phase ~= PHASE_MOVE then return end
	if controlColor and playerColor ~= controlColor then return end
	if altClick then
		stepBack(playerColor)
	else
		local now = os.clock()
		if now - lastLeftClickAt < CLICK_DEBOUNCE_SEC then return end
		lastLeftClickAt = now
		advance(playerColor)
	end
end
function moveCatcherUIClick(player, mouseButton, _id)
	if mouseButton == "-3" then return end
	moveCatcherClick(nil, player and player.color, mouseButton == "-2")
end
function moveFollowerClick(obj, playerColor, altClick)
	moveCatcherClick(obj, playerColor, altClick)
end
function moveScriptingButton(index, playerColor)
	handleDigit(playerColor, index == 10 and 0 or index)
end
function moveHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color) end
end
function dashHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color, DASH_INCHES) end
end
function chargeHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color, nil, "charge") end
end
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
	if phase ~= PHASE_IDLE then abortMove() end
end
KT_MOVE_MODES = {
	{ name = "Reposition", label = "Reposition / Fall Back", icon = "Reposition_Icon" },
	{ name = "Dash", label = "Dash", icon = "Dash_Icon" },
	{ name = "Charge", label = "Charge", icon = "Charge_Icon" },
}
function KT_MOVE_START(color, name)
	if phase ~= PHASE_IDLE then
		if ktHudNotice then ktHudNotice(color, "Finish or cancel the current move first.") end
		return
	end
	if name == "Dash" then
		beginMove(color, DASH_INCHES)
	elseif name == "Charge" then
		beginMove(color, nil, "charge")
	else
		beginMove(color)
	end
end
local _move_prev_onLoad = onLoad
function onLoad(...)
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

SPRINT_TOOL_CODE = [[local MAX_INCHES     = 9
local MAX_PIVOT_DEG  = 45
local MAX_BACK_INCHES = 3
local UNITS_PER_INCH = 1
local CATCHER = { tag = "KTSprintCatcher", owner = nil, click = "sprintCatcherUIClick", id = "ktSprintCatcher_", pending = nil }
local CATCHER_MARGIN_IN    = 1
local CATCHER_MIN_REACH_IN = 4
local CATCHER_LIFT_IN      = 0.6
local CATCHER_STRIPS       = 12
local CATCHER_HELPER_SCALE = 0.4
local CATCHER_HELPER_SINK_IN = 6.0
local CATCHER_UI_UNITS_PER_IN = 100
local CATCHER_UNITS_PER_IN = 450
local CURSOR_CATCHER_IN   = 2.0
local CURSOR_RECENTER_IN  = 0.6
local CURSOR_MIN_INTERVAL = 0.1
local MAX_LEAP_INCHES   = 1
local LEAP_ROT_STEP     = 5
local LEAP_STEPS        = 32
local PIVOT_AIM_TOL = 22
local DEF_BASE_MM_LONG = 75
local DEF_BASE_MM_WIDE = 42
local BASE_MM_LONG   = DEF_BASE_MM_LONG
local BASE_MM_WIDE   = DEF_BASE_MM_WIDE
local MM_TO_INCH     = 0.0393701
local KTUI_FACING_OFFSET = 0
local PREVIEW_HZ     = 60
local LINE_HEIGHT    = 0.20
local LINE_THICKNESS = 0.12
local COL_LEG        = { 0.20, 0.85, 0.30 }
local COL_LEG_DONE   = { 0.12, 0.45, 0.18 }
local COL_PIVOT      = { 1.00, 0.75, 0.10 }
local COL_LIMIT      = { 0.55, 0.55, 0.55 }
local COL_GHOST      = { 0.30, 0.90, 1.00 }
local COL_ORIG       = { 0.55, 0.55, 0.55 }
local COL_BLOCKED    = { 0.95, 0.10, 0.10 }
local PHASE_IDLE  = "idle"
local PHASE_S1    = "s1"
local PHASE_PIVOT = "pivot"
local PHASE_S2    = "s2"
local PHASE_LEAP  = "leap"
local phase        = PHASE_IDLE
local controlColor = nil
local startY       = 0
local startPos     = nil
local startHeading = nil
local curPos       = nil
local curHeading   = 0
local spentInches  = 0
local backSpent    = 0
local rawStraight  = 0
local facingOffset = 0
local committedLegs = {}
local legDir       = 0
local s1Mode       = "straight"
local pivotOrigin  = "center"
local turnOnly     = false
local history      = {}
local leapOrig        = nil
local leapOrigHeading = 0
local leapOrigPts     = nil
local leapPendingRot  = 0
local readoutText    = nil
local readoutPos     = nil
local prevStraight = 0
local prevEndPos   = nil
local prevHeading  = 0
local loopHandle    = nil
local lastReport    = nil
local catcherActive = false
local catcherTooltip = nil
local lastCatcherKey = nil
local catcherHelper = nil
local catcherSpawning = false
local syncCatcher
local followCursor
local applyToModel
local function toUnits(inches) return inches * UNITS_PER_INCH end
local function toInches(units) return units / UNITS_PER_INCH end
local function ceilToShown(inches) return math.ceil((inches - 1e-6) * 10) / 10 end
local function headingOf(x, z) return math.deg(math.atan2(x, z)) end
local function dirFromHeading(h)
	local r = math.rad(h)
	return { x = math.sin(r), z = math.cos(r) }
end
local function wrap180(a) return (a + 180) % 360 - 180 end
local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end
local function msg(pc, text, col)
	if not (pc and Player[pc]) then return end
	local c = col or { 1, 1, 1 }
	local line = string.format("<color=#%02X%02X%02X>%s</color>",
		math.floor((c.r or c[1] or 1) * 255), math.floor((c.g or c[2] or 1) * 255),
		math.floor((c.b or c[3] or 1) * 255), text)
	if loopHandle and pc == controlColor then
		KT_SPRINT_NOTICE = { line = line, t = os.clock() + 6 }
	elseif ktHud then
		ktHud(pc, { type = turnOnly and "Turn" or (phase == PHASE_LEAP and "Leap" or "Sprint"), notes = { line }, seconds = 4 })
	else
		Player[pc].broadcast(text, c)
	end
end
local function setActiveSprint(pc, on)
	if not pc then return end
	local key = "KT_SPRINT_ACTIVE_" .. pc
	if on then
		Global.setVar(key, self.getGUID())
	elseif Global.getVar(key) == self.getGUID() then
		Global.setVar(key, "")
	end
end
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
				BASE_MM_WIDE, BASE_MM_LONG = math.min(bx, bz), math.max(bx, bz)
				local ktf = tonumber(data.kt_front) or 0
				facingOffset = KTUI_FACING_OFFSET + ktf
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
		BASE_MM_WIDE = b.size.x / MM_TO_INCH
		BASE_MM_LONG = b.size.z / MM_TO_INCH
	end
end
local function halfLong() return (BASE_MM_LONG * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function halfWide() return (BASE_MM_WIDE * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local Enemies = { list = {}, RANGE_IN = 1, COLOR = { 1.00, 0.55, 0.00 } }
function Enemies.scan(pc)
	Enemies.list = {}
	local function decode(obj)
		local ss = obj.script_state
		if type(ss) ~= "string" or ss == "" then return nil end
		local ok, data = pcall(function() return JSON.decode(ss) end)
		return ok and type(data) == "table" and data or nil
	end
	local function teamOf(data)
		local cats = data and type(data.info) == "table" and data.info.categories
		for _, k in ipairs(type(cats) == "table" and cats or {}) do
			local key = tostring(k):upper()
			if key ~= "OPERATIVE" then return key end
		end
		return nil
	end
	local myData = decode(self)
	local mine = myData and myData.owner ~= nil and myData.owner ~= "" and tostring(myData.owner) or nil
	if mine == nil and pc and Player[pc] and Player[pc].steam_id then mine = tostring(Player[pc].steam_id) end
	local myTeam = teamOf(myData)
	if mine == nil and myTeam == nil then return end
	for _, obj in ipairs(getAllObjects() or {}) do
		if obj ~= self and obj.hasTag and obj.hasTag("KTUIMini") then
			local data = decode(obj)
			local team = teamOf(data)
			local owner = data and data.owner ~= nil and data.owner ~= "" and tostring(data.owner) or nil
			local enemy
			if myTeam and team and team ~= myTeam then
				enemy = true
			else
				enemy = owner ~= nil and mine ~= nil and owner ~= mine
			end
			if enemy then
				local wide, long = DEF_BASE_MM_WIDE, DEF_BASE_MM_LONG
				if data and type(data.base) == "table" and tonumber(data.base.x) and tonumber(data.base.z) then
					wide, long = tonumber(data.base.x), tonumber(data.base.z)
				end
				local p, f = obj.getPosition(), obj.getTransformForward()
				local h = headingOf(f.x, f.z) + (data and tonumber(data.kt_front) or 0)
				Enemies.list[#Enemies.list + 1] = {
					x = p.x, y = p.y, z = p.z, fdir = dirFromHeading(h), sdir = dirFromHeading(h + 90),
					a = toUnits(long * 0.5 * MM_TO_INCH + Enemies.RANGE_IN),
					b = toUnits(wide * 0.5 * MM_TO_INCH + Enemies.RANGE_IN),
				}
			end
		end
	end
end
function Enemies.append(out)
	for _, e in ipairs(Enemies.list) do
		local pts = {}
		for i = 0, 40 do
			local t = i / 40 * 2 * math.pi
			local fl, sl = e.a * math.cos(t), e.b * math.sin(t)
			pts[#pts + 1] = { e.x + e.fdir.x * fl + e.sdir.x * sl, e.y + LINE_HEIGHT, e.z + e.fdir.z * fl + e.sdir.z * sl }
		end
		table.insert(out, { points = pts, color = Enemies.COLOR, thickness = LINE_THICKNESS * 0.6 })
	end
end
local function remainingInches() return math.max(0, MAX_INCHES - spentInches) end
local function fwdAvail()
	if legDir < 0 then return 0 end
	return remainingInches()
end
local function backAvail()
	if legDir > 0 then return 0 end
	return math.max(0, MAX_BACK_INCHES - backSpent)
end
local function straightPreview(pointer)
	local fdir  = dirFromHeading(curHeading)
	local px, pz = pointer.x - curPos.x, pointer.z - curPos.z
	local proj  = px * fdir.x + pz * fdir.z
	local remFwdU  = toUnits(fwdAvail())
	local remBackU = toUnits(backAvail())
	local d        = clamp(proj, -remBackU, remFwdU)
	local endPos = { x = curPos.x + fdir.x * d, y = curPos.y, z = curPos.z + fdir.z * d }
	return toInches(d), endPos, curHeading
end
local function pivotAnchor(origin, pos, heading)
	local fdir = dirFromHeading(heading)
	local hl   = halfLong()
	if origin == "front" then
		return { x = pos.x + fdir.x * hl, z = pos.z + fdir.z * hl }
	elseif origin == "back" then
		return { x = pos.x - fdir.x * hl, z = pos.z - fdir.z * hl }
	end
	return { x = pos.x, z = pos.z }
end
local function pivotPreview(pointer, origin, pos, heading)
	local anchor  = pivotAnchor(origin, pos, heading)
	local desired = headingOf(pointer.x - anchor.x, pointer.z - anchor.z)
	local raw     = wrap180(desired - heading)
	local rawBack = wrap180(raw - 180)
	local base, valid
	if math.abs(raw) <= MAX_PIVOT_DEG + PIVOT_AIM_TOL then
		base, valid = raw, true
	elseif math.abs(rawBack) <= MAX_PIVOT_DEG + PIVOT_AIM_TOL then
		base, valid = rawBack, true
	else
		base, valid = 0, false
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
local TERRAIN_HELPERS = nil
local Ter = { auto = true, T = nil, minis = {}, floor = 0, STEP_IN = 0.5, REACH_IN = 2.5, WARN = "FF9F1A" }
function Ter.on() return Ter.auto and Ter.T ~= nil and Ter.rules end
function Ter.begin()
	Ter.auto = true
	Ter.cache = {}
	local ok, rules = pcall(function() return self.getVar("KT_SPRINT_RULES") end)
	Ter.rules = ok and rules == true
	Ter.T = TERRAIN_HELPERS and TERRAIN_HELPERS(function(o)
		return o == self or o == catcherHelper or (CATCHER.owner ~= nil and o == CATCHER.owner)
	end) or nil
	Ter.minis = {}
	if not Ter.T then return end
	pcall(Ter.T.scanOpenings)
	pcall(Ter.T.Doors.scan)
	local p = self.getPosition()
	local _, floor = Ter.T.surface(p.x, p.z, p.y + toUnits(0.3))
	Ter.floor = floor or p.y
	for _, obj in ipairs(getAllObjects() or {}) do
		if obj ~= self and obj.hasTag and obj.hasTag("KTUIMini") then
			local wide, long = DEF_BASE_MM_WIDE, DEF_BASE_MM_LONG
			local data = nil
			local ss = obj.script_state
			if type(ss) == "string" and ss ~= "" then
				local dok, d = pcall(function() return JSON.decode(ss) end)
				if dok and type(d) == "table" then data = d end
			end
			if data and type(data.base) == "table" and tonumber(data.base.x) and tonumber(data.base.z) then
				wide, long = math.min(tonumber(data.base.x), tonumber(data.base.z)), math.max(tonumber(data.base.x), tonumber(data.base.z))
			end
			local q, f = obj.getPosition(), obj.getTransformForward()
			local h = headingOf(f.x, f.z) + (data and tonumber(data.kt_front) or 0)
			Ter.minis[#Ter.minis + 1] = { x = q.x, y = q.y, z = q.z, fdir = dirFromHeading(h), sdir = dirFromHeading(h + 90),
				a = toUnits(long * 0.5 * MM_TO_INCH), b = toUnits(wide * 0.5 * MM_TO_INCH) }
		end
	end
end
function Ter.ask(params)
	local ok, out = pcall(function() return self.call("ktSprintRules", params) end)
	if not ok or type(out) ~= "table" then return { extra = 0, notes = {} } end
	out.extra = tonumber(out.extra) or 0
	out.notes = type(out.notes) == "table" and out.notes or {}
	return out
end
function Ter.height(top) return toInches(top - Ter.floor) end
function Ter.name(obj)
	local n = obj and tostring(obj.getName() or "") or ""
	return n:find("%S") and n or "terrain"
end
function Ter.corridor(a, b, side, hw)
	local all, wall = {}, false
	for _, k in ipairs({ 0, 1, -1 }) do
		local ox, oz = side.x * hw * k, side.z * hw * k
		local pieces, hitWall = Ter.T.lineTerrain({ x = a.x + ox, y = startY, z = a.z + oz }, { x = b.x + ox, y = startY, z = b.z + oz })
		if hitWall then wall = true end
		for key, p in pairs(pieces) do
			local q = all[key]
			if not q then all[key] = { top = p.top, obj = p.obj, insig = p.insig, razor = p.razor }
			elseif p.top > q.top then q.top = p.top end
		end
	end
	local ca, cb = { x = a.x, y = startY, z = a.z }, { x = b.x, y = startY, z = b.z }
	local doors, through = Ter.T.Doors.cross(ca, cb)
	local openings, besideOpening = Ter.T.crossOpenings(ca, cb, hw)
	for key in pairs(through) do all[key] = nil end
	if besideOpening then wall = true end
	local list = {}
	for _, p in pairs(all) do
		list[#list + 1] = { height = Ter.height(p.top), wall = p.obj ~= nil and Ter.T.isWall(p.obj),
			insig = p.insig == true, razor = p.razor == true, name = Ter.name(p.obj) }
	end
	return list, wall, doors + openings
end
function Ter.leg(a, b, heading)
	if not Ter.on() then return { extra = 0, notes = {} } end
	local dx, dz = b.x - a.x, b.z - a.z
	if dx * dx + dz * dz < 1e-8 then return { extra = 0, notes = {} } end
	local key = string.format("L%.2f|%.2f|%.2f|%.2f", a.x, a.z, b.x, b.z)
	if Ter.cache[key] then return Ter.cache[key] end
	local pieces, wall, access = Ter.corridor(a, b, dirFromHeading(heading + 90), halfWide())
	local out = Ter.ask({ kind = "leg", pieces = pieces, wall = wall, access = access })
	Ter.cache[key] = out
	return out
end
function Ter.outline(x, z, heading, n)
	local pts = { { x = x, z = z } }
	local f, s = dirFromHeading(heading), dirFromHeading(heading + 90)
	local hl, hw = math.max(0, halfLong() - toUnits(0.05)), math.max(0, halfWide() - toUnits(0.05))
	for i = 0, n - 1 do
		local t = i / n * 2 * math.pi
		local fl, sl = hl * math.cos(t), hw * math.sin(t)
		pts[#pts + 1] = { x = x + f.x * fl + s.x * sl, z = z + f.z * fl + s.z * sl }
	end
	return pts
end
function Ter.onOperative(pos, heading)
	local function inside(px, pz, e, ea, eb)
		local dx, dz = px - e.x, pz - e.z
		local u, v = dx * e.fdir.x + dz * e.fdir.z, dx * e.sdir.x + dz * e.sdir.z
		return (u / ea) ^ 2 + (v / eb) ^ 2 < 1
	end
	local me = { x = pos.x, z = pos.z, fdir = dirFromHeading(heading), sdir = dirFromHeading(heading + 90) }
	for _, m in ipairs(Ter.minis) do
		if math.abs(m.y - startY) <= toUnits(1) then
			if inside(m.x, m.z, me, halfLong(), halfWide()) then return true end
			for _, p in ipairs(Ter.outline(pos.x, pos.z, heading, 16)) do
				if inside(p.x, p.z, m, m.a, m.b) then return true end
			end
		end
	end
	return false
end
function Ter.endCheck(pos, heading)
	if not Ter.on() then return nil, nil end
	local key = string.format("E%.2f|%.2f|%.1f", pos.x, pos.z, heading)
	local hit = Ter.cache[key]
	if hit then return hit.why, hit.y end
	local lo, hi = nil, nil
	for _, p in ipairs(Ter.outline(pos.x, pos.z, heading, 12)) do
		local top = Ter.T.surface(p.x, p.z, startY + toUnits(6)) or Ter.floor
		if Ter.height(top) > Ter.REACH_IN and Ter.overhead(nil, p.x, p.z, top) then
			top = Ter.T.surface(p.x, p.z, startY + toUnits(6), startY + toUnits(Ter.REACH_IN)) or Ter.floor
		end
		lo, hi = math.min(lo or top, top), math.max(hi or top, top)
	end
	local why = Ter.ask({ kind = "end", lo = Ter.height(lo), hi = Ter.height(hi),
		onOperative = Ter.onOperative(pos, heading) }).blocked
	local y = (not why and Ter.height(hi) >= Ter.STEP_IN and toInches(hi - lo) < Ter.STEP_IN) and hi or nil
	Ter.cache[key] = { why = why, y = y }
	return why, y
end
function Ter.overhead(obj, x, z, topY)
	local hits = Physics.cast({ origin = { x = x, y = startY + toUnits(0.1), z = z },
		direction = { 0, 1, 0 }, type = 1, max_distance = math.max(0, topY - startY) })
	local key = obj and Ter.T.guidKey(obj)
	for _, h in ipairs(hits or {}) do
		local o = h.hit_object
		if h.point and o and Ter.T.isPathTerrain(o) and (key == nil or Ter.T.guidKey(o) == key)
			and h.point.y > startY + toUnits(Ter.STEP_IN) then
			return true
		end
	end
	return false
end
function Ter.pivot(pos, heading, origin, delta)
	if not Ter.on() or math.abs(delta) < 1e-3 then return nil end
	local key = string.format("P%.2f|%.2f|%.1f|%s|%.0f", pos.x, pos.z, heading, origin, delta)
	if Ter.cache[key] then return Ter.cache[key].why end
	local anchor = pivotAnchor(origin, pos, heading)
	local hl, found = halfLong(), {}
	local steps = math.max(1, math.ceil(math.abs(delta) / 5))
	for i = 1, steps do
		local h = heading + delta * i / steps
		local f = dirFromHeading(h)
		local c = { x = pos.x, z = pos.z }
		if origin == "front" then c = { x = anchor.x - f.x * hl, z = anchor.z - f.z * hl }
		elseif origin == "back" then c = { x = anchor.x + f.x * hl, z = anchor.z + f.z * hl } end
		for _, p in ipairs(Ter.outline(c.x, c.z, h, 12)) do
			local hits = Physics.cast({ origin = { x = p.x, y = startY + toUnits(12), z = p.z },
				direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(12) })
			for _, r in ipairs(hits or {}) do
				local obj = r.hit_object
				if r.point and Ter.T.isPathTerrain(obj) and not Ter.T.openingKeys[Ter.T.guidKey(obj)]
					and not (Ter.height(r.point.y) > Ter.REACH_IN and Ter.overhead(obj, p.x, p.z, r.point.y)) then
					local k = Ter.T.guidKey(obj)
					local q = found[k]
					if not q then
						found[k] = { height = Ter.height(r.point.y), wall = Ter.T.isWall(obj), insig = Ter.T.isInsignificant(obj) }
					elseif Ter.height(r.point.y) > q.height then
						q.height = Ter.height(r.point.y)
					end
				end
			end
		end
	end
	local hits = {}
	for _, q in pairs(found) do hits[#hits + 1] = q end
	local why = Ter.ask({ kind = "pivot", hits = hits }).blocked
	Ter.cache[key] = { why = why }
	return why
end
function Ter.leap(from, pos)
	if not Ter.on() then return nil end
	local dx, dz = pos.x - from.x, pos.z - from.z
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1e-6 then return nil end
	local key = string.format("J%.2f|%.2f|%.2f|%.2f", from.x, from.z, pos.x, pos.z)
	if Ter.cache[key] then return Ter.cache[key].why end
	local pieces, wall = Ter.corridor(from, pos, { x = -dz / len, z = dx / len }, math.min(halfWide(), halfLong()))
	local why = Ter.ask({ kind = "leap", pieces = pieces, wall = wall }).blocked
	Ter.cache[key] = { why = why }
	return why
end
function Ter.note(text) return "\n<color=#" .. Ter.WARN .. ">- " .. text .. "</color>" end
local function line(a, b, color, thick)
	local ay = (a.y or curPos.y) + LINE_HEIGHT
	local by = (b.y or curPos.y) + LINE_HEIGHT
	return {
		points    = { { a.x, ay, a.z }, { b.x, by, b.z } },
		color     = color,
		thickness = thick or LINE_THICKNESS,
	}
end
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
local function appendRangeGuide(out, pos, heading, fwdInches, backInches, color)
	local fdir = dirFromHeading(heading)
	local side = dirFromHeading(heading + 90)
	local hw   = halfWide()
	local aL   = halfLong()
	local f    = toUnits(fwdInches)
	local b    = toUnits(backInches)
	local cf   = { x = pos.x + fdir.x * f, z = pos.z + fdir.z * f }
	local cb   = { x = pos.x - fdir.x * b, z = pos.z - fdir.z * b }
	local thin = LINE_THICKNESS * 0.6
	local y    = pos.y + LINE_HEIGHT
	table.insert(out, line({ x = cb.x + side.x * hw, y = pos.y, z = cb.z + side.z * hw },
	                       { x = cf.x + side.x * hw, y = pos.y, z = cf.z + side.z * hw }, color, thin))
	table.insert(out, line({ x = cb.x - side.x * hw, y = pos.y, z = cb.z - side.z * hw },
	                       { x = cf.x - side.x * hw, y = pos.y, z = cf.z - side.z * hw }, color, thin))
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
	if f > 1e-3 then cap(cf, -math.pi / 2) end
	if b > 1e-3 then cap(cb,  math.pi / 2) end
end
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
local function appendPivotGuides(out, anchor, heading, y)
	local m = 0.35
	table.insert(out, line({ x = anchor.x - m, y = y, z = anchor.z }, { x = anchor.x + m, y = y, z = anchor.z }, COL_PIVOT))
	table.insert(out, line({ x = anchor.x, y = y, z = anchor.z - m }, { x = anchor.x, y = y, z = anchor.z + m }, COL_PIVOT))
end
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
	local col = color or COL_GHOST
	local m   = math.max(0.18, math.min(aLong, bWide) * 0.55)
	local fex = cx + fdir.x * aLong
	local fez = cz + fdir.z * aLong
	local y   = cy + LINE_HEIGHT
	local apex  = { fex + fdir.x * m, y, fez + fdir.z * m }
	local barbL = { fex + sdir.x * m * 0.8, y, fez + sdir.z * m * 0.8 }
	local barbR = { fex - sdir.x * m * 0.8, y, fez - sdir.z * m * 0.8 }
	table.insert(out, { points = { barbL, apex, barbR }, color = col, thickness = LINE_THICKNESS })
end
local function redraw(active, endPos, endHeading)
	local lines = {}
	for _, leg in ipairs(committedLegs) do
		appendCorridor(lines, leg.a, leg.b, leg.heading, COL_LEG_DONE)
	end
	if (phase == PHASE_PIVOT or phase == PHASE_S2) and not turnOnly then
		appendGhost(lines, curPos.x, curPos.y, curPos.z, curHeading, COL_LEG_DONE)
	end
	for _, l in ipairs(active or {}) do table.insert(lines, l) end
	if endPos then
		appendGhost(lines, endPos.x, endPos.y or curPos.y, endPos.z, endHeading, Ter.ghostCol)
	end
	Enemies.append(lines)
	Global.setVectorLines(lines)
end
local function clearPreview() Global.setVectorLines({}) end
local function ensureHud()
	if ktHudEnsureShared then ktHudEnsureShared() end
end
local function hudShow(color, text)
	if not color or not ktHudWrite then return end
	ktHudWrite("ktmove_txt_" .. color, text or " ")
end
local function hudHide(color)
	if not color then return end
	if ktHudHide then return ktHudHide(color, true) end
	if ktHudWrite then ktHudWrite("ktmove_txt_" .. color, nil) end
end
local function ensureDistText()
	ensureHud()
end
local function updateDistText()
	local note = KT_SPRINT_NOTICE
	if note and os.clock() >= note.t then
		KT_SPRINT_NOTICE = nil
		note = nil
	end
	if ktHud and phase ~= PHASE_IDLE then
		ktHud(controlColor, { type = turnOnly and "Turn" or (phase == PHASE_LEAP and "Leap" or "Sprint"),
			text = readoutText, notes = note and { note.line }, shared = true })
	elseif readoutText or note then
		hudShow(controlColor, readoutText and (note and readoutText .. "\n" .. note.line or readoutText) or note.line)
	else
		hudHide(controlColor)
	end
end
local function destroyDistText()
	KT_SPRINT_NOTICE = nil
	hudHide(controlColor)
end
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
function Ter.straight(pointer, active)
	local d, e, h = straightPreview(pointer)
	local leg = Ter.leg(curPos, e, h)
	if leg.extra > 0 and math.abs(d) > 1e-6 then
		local avail = (d >= 0) and fwdAvail() or backAvail()
		local cost = ((d >= 0) and math.ceil(math.abs(d) - 1e-6) or math.abs(d)) + leg.extra
		if cost > avail + 1e-6 then
			local s = math.max(0, avail - leg.extra) / math.abs(d)
			e = { x = curPos.x + (e.x - curPos.x) * s, y = e.y, z = curPos.z + (e.z - curPos.z) * s }
			d = d * s
			leg = Ter.leg(curPos, e, h)
		end
	end
	prevStraight, prevEndPos, prevHeading = d, e, h
	local endWhy = Ter.endCheck(e, h)
	local why = leg.blocked
	Ter.cur = { leg = leg, why = why }
	appendCorridor(active, curPos, e, h, why and COL_BLOCKED or COL_LEG)
	local cost = type(leg.costText) == "string" and leg.costText or string.format('+%d"', leg.extra)
	local text = string.format('%.1f"', ((d >= 0) and ceilToShown(d) or math.abs(d)) + leg.extra)
		.. (d < 0 and " back" or "") .. (leg.extra > 0 and ("  (" .. cost .. ")") or "")
	if endWhy then text = text .. Ter.note(endWhy) end
	if why and why ~= endWhy then text = text .. Ter.note(why) end
	for _, note in ipairs(leg.notes) do text = text .. Ter.note(note) end
	readoutText = text
	readoutPos  = { x = (curPos.x + e.x) * 0.5, y = curPos.y, z = (curPos.z + e.z) * 0.5 }
	return e, h
end
function Ter.pivotStep(origin, delta, np, nh)
	local why = Ter.pivot(curPos, curHeading, origin, delta)
	if not why and turnOnly then why = Ter.endCheck(np, nh) end
	Ter.cur = { why = why }
	if why then
		Ter.ghostCol = COL_BLOCKED
		readoutText = "<color=#" .. Ter.WARN .. ">- " .. why .. "</color>"
	end
end
function Ter.refuse(pc, why)
	if not why then return false end
	msg(pc, "Can't do that: " .. why .. ".", { 1.0, 0.62, 0.10 })
	return true
end
local function tick()
	if phase == PHASE_IDLE or not controlColor then return end
	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	syncCatcher()
	followCursor(pointer)
	local active = {}
	local endPos, endHeading
	readoutText, readoutPos = nil, nil
	Ter.cur, Ter.ghostCol = nil, nil
	if phase == PHASE_S1 and s1Mode == "straight" then
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		endPos, endHeading = Ter.straight(pointer, active)
	elseif phase == PHASE_S1 then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, s1Origin(), curPos, curHeading)
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
			Ter.pivotStep(s1Origin(), delta, np, nh)
		else
			prevEndPos = nil
		end
	elseif phase == PHASE_PIVOT then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, pivotOrigin, curPos, curHeading)
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
			Ter.pivotStep(pivotOrigin, delta, np, nh)
		else
			prevEndPos = nil
		end
	elseif phase == PHASE_S2 then
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		endPos, endHeading = Ter.straight(pointer, active)
	elseif phase == PHASE_LEAP then
		if leapPendingRot ~= 0 then
			curHeading = curHeading + leapPendingRot * LEAP_ROT_STEP
			leapPendingRot = 0
		end
		local pos = clampLeapPos(pointer, curHeading)
		prevStraight, prevEndPos, prevHeading = 0, pos, curHeading
		appendGhost(active, leapOrig.x, startY, leapOrig.z, leapOrigHeading, COL_ORIG)
		endPos, endHeading = pos, curHeading
		local why = Ter.leap(leapOrig, pos) or Ter.endCheck(pos, curHeading)
		Ter.cur = { why = why }
		if why then
			Ter.ghostCol = COL_BLOCKED
			readoutText = "<color=#" .. Ter.WARN .. ">- " .. why .. "</color>"
		end
	end
	if Ter.T and not Ter.auto then readoutText = "[FREE] " .. (readoutText or "") end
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
local function clearCatcherButtons()
	local idx = {}
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "sprintCatcherClick" then idx[#idx + 1] = b.index end
	end
	table.sort(idx, function(a, b) return a > b end)
	for _, i in ipairs(idx) do self.removeButton(i) end
end
local function catcherReachIn()
	local r
	if phase == PHASE_LEAP then
		r = MAX_LEAP_INCHES + toInches(2 * halfLong())
	else
		r = math.max(fwdAvail(), backAvail()) + toInches(halfLong())
	end
	r = r + CATCHER_MARGIN_IN
	return (r < CATCHER_MIN_REACH_IN) and CATCHER_MIN_REACH_IN or r
end
local function catcherAnchor()
	if phase == PHASE_LEAP then return startPos.x, startPos.z end
	return curPos.x, curPos.z
end
local function catcherKey()
	local ax, az = catcherAnchor()
	return string.format("%.3f|%.3f|%.2f", ax, az, catcherReachIn())
end
local function helperMemo()
	return (CATCHER.owner and (CATCHER.owner.getGUID() .. ":") or "") .. self.getGUID()
end
local function catcherUiXml()
	local inv, u, r = 1 / CATCHER_HELPER_SCALE, CATCHER_UI_UNITS_PER_IN, catcherReachIn()
	local lift = -toUnits(CATCHER_HELPER_SINK_IN + CATCHER_LIFT_IN) * u * inv
	local n, h, parts = CATCHER_STRIPS, 2 * r / CATCHER_STRIPS, {}
	local tip = (tostring(catcherTooltip or ""):gsub('"', "&quot;"))
	for i = 0, n - 1 do
		local y0, y1 = -r + i * h, -r + (i + 1) * h
		local ym = (y0 <= 0 and y1 >= 0) and 0 or math.min(math.abs(y0), math.abs(y1))
		parts[#parts + 1] = string.format(
			'<Panel id="%s%d" visibility="%s" color="#00000001" raycastTarget="true" '
			.. 'width="%d" height="%d" position="0 %.1f %.1f" rotation="0 0 0" scale="%.4f %.4f %.4f" '
			.. 'onClick="%s/%s" tooltip="%s"></Panel>',
			CATCHER.id, i + 1, controlColor or "",
			math.floor(toUnits(2 * math.sqrt(math.max(0, r * r - ym * ym))) * u + 0.5),
			math.floor(toUnits(h * 1.04) * u + 0.5),
			toUnits((y0 + y1) / 2) * u * inv, lift, inv, inv, inv,
			(CATCHER.owner or self).getGUID(), CATCHER.click, tip)
	end
	return table.concat(parts)
end
local function destroyOwnHelpers()
	local ok, list = pcall(getObjectsWithTag, CATCHER.tag)
	if not ok or type(list) ~= "table" then return end
	local memo = helperMemo()
	for _, o in ipairs(list) do
		if o ~= nil and o ~= catcherHelper and o.getMemo() == memo then o.destruct() end
	end
end
local function helperSpot()
	local ax, az = catcherAnchor()
	return { ax, startY - toUnits(CATCHER_HELPER_SINK_IN), az }
end
local function placeCatcher()
	if catcherHelper ~= nil then
		catcherHelper.setPosition(helperSpot())
		catcherHelper.UI.setXml(catcherUiXml())
		return
	end
	if catcherSpawning then return end
	catcherSpawning = true
	if CATCHER.pending then CATCHER.pending(true) end
	local s, pos, memo = CATCHER_HELPER_SCALE, helperSpot(), helperMemo()
	spawnObjectData({
		data = {
			Name = "BlockSquare", Nickname = "KT sprint catcher", Memo = memo, Tags = { CATCHER.tag },
			Transform = { posX = pos[1], posY = pos[2], posZ = pos[3], rotX = 0, rotY = 0, rotZ = 0,
			              scaleX = s, scaleY = s, scaleZ = s },
			Locked = true, Tooltip = false, DragSelectable = false,
		},
		callback_function = function(o)
			catcherSpawning = false
			if CATCHER.pending then CATCHER.pending(false) end
			if not catcherActive or not curPos then o.destruct(); return end
			o.setLock(true)
			o.interactable = false
			o.setColorTint({ 0, 0, 0, 0 })
			o.setMemo(memo)
			catcherHelper = o
			o.setPosition(helperSpot())
			o.UI.setXml(catcherUiXml())
		end,
	})
end
local function createCatcher(tooltip)
	if catcherActive then return end
	catcherTooltip = tooltip or "Left: apply   Right: back   1/2/3/4: mode   5: auto / free   9: finish   0: cancel"
	catcherActive  = true
	clearCatcherButtons()
	destroyOwnHelpers()
	placeCatcher()
	lastCatcherKey = catcherKey()
end
syncCatcher = function()
	if not catcherActive then return end
	local key = catcherKey()
	if key == lastCatcherKey then return end
	lastCatcherKey = key
	placeCatcher()
end
local followerAt, followerTime = nil, -1
followCursor = function(pointer)
	if not catcherActive or not pointer then return end
	if followerAt then
		local dx, dz = pointer.x - followerAt.x, pointer.z - followerAt.z
		if dx * dx + dz * dz < toUnits(CURSOR_RECENTER_IN) ^ 2 then return end
		if os.clock() - followerTime < CURSOR_MIN_INTERVAL then return end
	end
	followerTime = os.clock()
	followerAt   = { x = pointer.x, z = pointer.z }
	local lp  = self.positionToLocal({ pointer.x, pointer.y + toUnits(CATCHER_LIFT_IN + 0.1), pointer.z })
	local pos = { -lp.x, lp.y, lp.z }
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "sprintCatcherClick" then
			self.editButton({ index = b.index, position = pos, tooltip = catcherTooltip })
			return
		end
	end
	local sc   = self.getScale()
	local span = CURSOR_CATCHER_IN * CATCHER_UNITS_PER_IN
	self.createButton({
		click_function = "sprintCatcherClick",
		function_owner = self,
		label          = "",
		position       = pos,
		rotation       = { 0, 0, 0 },
		width          = span / ((sc.x ~= 0) and sc.x or 1),
		height         = span / ((sc.z ~= 0) and sc.z or 1),
		font_size      = 100,
		color          = { 0, 0, 0, 0 },
		hover_color    = { 0, 0, 0, 0 },
		press_color    = { 0, 0, 0, 0 },
		tooltip        = catcherTooltip,
	})
end
local function removeCatcher()
	if not catcherActive then return end
	catcherActive = false
	followerAt = nil
	clearCatcherButtons()
	if catcherHelper ~= nil then catcherHelper.destruct() end
	catcherHelper = nil
end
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
applyToModel = function()
	local r = self.getRotation()
	local _, top = Ter.endCheck(curPos, curHeading)
	self.setPosition({ curPos.x, top and (startY + top - Ter.floor) or startY, curPos.z })
	self.setRotation({ r.x, curHeading - facingOffset, r.z })
end
local function finishSprint(pc, text)
	stopLoop()
	clearPreview()
	removeCatcher()
	destroyDistText()
	setActiveSprint(pc or controlColor, false)
	applyToModel()
	for _, leg in ipairs(committedLegs) do
		for _, note in ipairs(leg.notes or {}) do
			text = (text or "Sprint complete.") .. " " .. note:sub(1, 1):upper() .. note:sub(2) .. "."
		end
	end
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
	Enemies.scan(pc)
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
	Ter.begin()
	startLoop()
	createCatcher()
	ensureDistText()
	setActiveSprint(pc, true)
end
local function beginTurn(pc)
	refreshBaseDims()
	Enemies.scan(pc)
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
	Ter.begin()
	startLoop()
	createCatcher("Left: apply   Right: cancel   2/3/4: pivot point   5: auto / free   0: cancel")
	ensureDistText()
	setActiveSprint(pc, true)
end
local function beginLeap(pc)
	refreshBaseDims()
	Enemies.scan(pc)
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
	Ter.begin()
	startLoop()
	createCatcher("Left: apply   Right: cancel   1/2: rotate   5: auto / free   0: cancel")
	ensureDistText()
	setActiveSprint(pc, true)
end
local function commitStraight(d, endPos, leg)
	local extra = leg and leg.extra or 0
	table.insert(committedLegs, {
		a = { x = curPos.x, y = curPos.y, z = curPos.z },
		b = { x = endPos.x, y = curPos.y, z = endPos.z },
		heading = curHeading,
		notes = leg and leg.notes or nil,
	})
	curPos      = { x = endPos.x, y = curPos.y, z = endPos.z }
	rawStraight = rawStraight + math.abs(d)
	if d < 0 then
		backSpent = backSpent + math.abs(d) + extra
	else
		spentInches = spentInches + math.ceil(math.abs(d) - 1e-6) + extra
	end
	if legDir == 0 and math.abs(d) > 1e-3 then
		legDir = (d < 0) and -1 or 1
	end
end
local function commitPivot(newHeading, newPos)
	curPos     = { x = newPos.x, y = curPos.y, z = newPos.z }
	curHeading = newHeading
end
local function advance(pc)
	if phase == PHASE_S1 then
		if s1Mode == "straight" then
			if not prevEndPos then return end
			if Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
			pushHistory()
			local moved = math.abs(prevStraight)
			commitStraight(prevStraight, prevEndPos, Ter.cur and Ter.cur.leg)
			phase       = PHASE_PIVOT
			pivotOrigin = "center"
			lastReport  = nil
			msg(pc, string.format('Moved: %.1f"%s.', moved, prevStraight < 0 and " back" or ""), COL_LEG)
		else
			if not prevEndPos then return end
			if Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
			pushHistory()
			commitPivot(prevHeading, prevEndPos)
			phase      = PHASE_S2
			lastReport = nil
		end
	elseif phase == PHASE_PIVOT then
		if not prevEndPos then return end
		if Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
		if not turnOnly and fwdAvail() < 1 and backAvail() < 0.1
			and Ter.refuse(pc, (Ter.endCheck(prevEndPos, prevHeading))) then return end
		pushHistory()
		commitPivot(prevHeading, prevEndPos)
		lastReport = nil
		if turnOnly then
			finishSprint(pc, "Turn complete.")
		elseif fwdAvail() < 1 and backAvail() < 0.1 then
			finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))
		else
			phase = PHASE_S2
		end
	elseif phase == PHASE_S2 then
		if prevEndPos and Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
		if Ter.refuse(pc, (Ter.endCheck(prevEndPos or curPos, prevEndPos and prevHeading or curHeading))) then return end
		if prevEndPos then commitStraight(prevStraight, prevEndPos, Ter.cur and Ter.cur.leg) end
		finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))
	elseif phase == PHASE_LEAP then
		if prevEndPos and Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
		if prevEndPos then
			curPos     = { x = prevEndPos.x, y = curPos.y, z = prevEndPos.z }
			curHeading = prevHeading
		end
		finishSprint(pc, "Leap complete.")
	end
end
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
local function finishStraightNoPivot(pc)
	if phase == PHASE_PIVOT then
		if prevEndPos and Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
		if Ter.refuse(pc, (Ter.endCheck(prevEndPos or curPos, prevEndPos and prevHeading or curHeading))) then return end
		if prevEndPos then commitPivot(prevHeading, prevEndPos) end
		finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))
		return
	end
	if phase == PHASE_S1 or phase == PHASE_S2 then
		local straight = phase == PHASE_S2 or s1Mode == "straight"
		if straight and prevEndPos then
			if Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
			if Ter.refuse(pc, (Ter.endCheck(prevEndPos, prevHeading))) then return end
			commitStraight(prevStraight, prevEndPos, Ter.cur and Ter.cur.leg)
		elseif Ter.refuse(pc, (Ter.endCheck(curPos, curHeading))) then
			return
		end
		finishSprint(pc, string.format('Sprint complete: %.1f".', rawStraight))
	end
end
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
end
local function handleDigit(pc, digit)
	if phase == PHASE_IDLE then return false end
	if controlColor and pc ~= controlColor then return false end
	if digit == 5 then
		if not Ter.T then return false end
		Ter.auto = not Ter.auto
		Ter.cache = {}
		msg(pc, Ter.auto and "Terrain rules on (auto)." or "Free: distance only, no terrain rules.", COL_PIVOT)
		return true
	end
	if phase == PHASE_LEAP then
		if digit == 9 then advance(pc); return true
		elseif digit == 0 then cancelSprint(pc); return true end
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
function sprintCatcherClick(_, playerColor, altClick)
	if phase == PHASE_IDLE then return end
	if controlColor and playerColor ~= controlColor then return end
	if altClick then stepBack(playerColor) else advance(playerColor) end
end
function sprintCatcherUIClick(player, mouseButton, _id)
	if mouseButton ~= "-1" and mouseButton ~= "-2" then return end
	sprintCatcherClick(nil, player and player.color, mouseButton == "-2")
end
function sprintScriptingButton(index, playerColor)
	local digit = index == 10 and 0 or index
	handleDigit(playerColor, digit)
end
function sprintScriptingButtonUp(index, playerColor)
end
function sprintHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginSprint((params or {}).color) end
end
function turnHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginTurn((params or {}).color) end
end
function leapHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginLeap((params or {}).color) end
end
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
function sprintOnPickUp(playerColor)
	if phase ~= PHASE_IDLE then abortSprint() end
end
KT_MOVE_MODES = {
	{ name = "Sprint", label = "Sprint", icon = "Reposition_Icon" },
	{ name = "Turn", label = "Turn", icon = "Reposition_Icon" },
	{ name = "Leap", label = "Leap", icon = "Reposition_Icon" },
}
function KT_MOVE_START(color, name)
	if phase ~= PHASE_IDLE then
		if ktHudNotice then ktHudNotice(color, "Finish or cancel the current sprint first.") end
		return
	end
	if name == "Turn" then
		beginTurn(color)
	elseif name == "Leap" then
		beginLeap(color)
	else
		beginSprint(color)
	end
end
local _sprint_prev_onLoad = onLoad
function onLoad(...)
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
local _sprint_prev_onNumberTyped = onNumberTyped
function onNumberTyped(playerColor, number, alt)
	if phase ~= PHASE_IDLE and (not controlColor or playerColor == controlColor) then
		handleDigit(playerColor, number)
		return true
	end
	if _sprint_prev_onNumberTyped then return _sprint_prev_onNumberTyped(playerColor, number, alt) end
end
]]

KT_NODE_MODEL = [[KT_MODELSCRIPT_VERSION = "36739afc51a0"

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
]]

KT_NODE_MOVE = [[-- START KT_TOOLS --
;(function()
local previousLoad = onLoad
local previousNumberTyped = onNumberTyped
local function notice(color, kind, text)
    if ktHud then ktHud(color, {type = kind, text = text, seconds = 4}) end
end
local function callNode(tag, name, params, label, kind)
    local nodes = getObjectsWithTag(tag)
    if #nodes ~= 1 then
        if label then notice(params.color, kind, "Add exactly one " .. label .. " to the table.") end
        return nil
    end
    params.guid = self.getGUID()
    return nodes[1].call(name, params)
end
local function startMove(pc, action)
    local ok = callNode("KTMoveNode", "sharedStartMove",
        {color = pc, action = action}, "KT Move Node", "Move")
    if ok == false then
        notice(pc, "Move", "Could not start: finish or cancel the current move first.")
    end
end
ktToolsStartMove = startMove
local function startTargeting(pc)
    callNode("KTTargetingNode", "sharedStartTargeting", {color = pc}, "KT Targeting Node", "Shoot")
end
KT_MOVE_MODES = {
    {name = "Reposition", label = "Reposition / Fall Back", item = "Move", icon = "Reposition_Icon", action = "move"},
    {name = "Dash", label = "Dash", item = "Dash", icon = "Dash_Icon", action = "dash"},
    {name = "Charge", label = "Charge", item = "Charge", icon = "Charge_Icon", action = "charge"},
}
function KT_MOVE_START(color, name)
    for _, mode in ipairs(KT_MOVE_MODES) do
        if mode.name == name then return startMove(color, mode.action or "move") end
    end
    startMove(color, "move")
end
KT_ATTACK_START = startTargeting
local ASSETS = {}
if type(KT_UI_PARTS) == "table" then table.insert(KT_UI_PARTS, {assets = ASSETS}) end
local function addMoveItems()
    for _, mode in ipairs(KT_MOVE_MODES) do
        local action = mode.action or "move"
        self.addContextMenuItem(mode.item or mode.name, function(pc) startMove(pc, action) end)
    end
end
local function loadModes(tries)
    local nodes = getObjectsWithTag("KTMoveNode")
    local ok, modes = false, nil
    if #nodes == 1 then
        ok, modes = pcall(function() return nodes[1].call("sharedMoveModes", {guid = self.getGUID()}) end)
    end
    if not ok or type(modes) ~= "table" or #modes == 0 then
        if tries > 1 then
            Wait.time(function() loadModes(tries - 1) end, 2)
        else
            addMoveItems()
        end
        return
    end
    KT_MOVE_MODES = modes
    for i = #ASSETS, 1, -1 do ASSETS[i] = nil end
    for _, mode in ipairs(modes) do
        if type(mode.url) == "string" and mode.url ~= "" then table.insert(ASSETS, {name = mode.icon, url = mode.url}) end
    end
    addMoveItems()
    if createUI and refreshUI then
        if #ASSETS > 0 then pcall(createUI) end
        pcall(refreshUI)
        if #ASSETS > 0 then Wait.time(function() pcall(refreshUI) end, 2) end
    end
end
function onLoad(...)
    if previousLoad then previousLoad(...) end
    self.addContextMenuItem("Targeting lines", startTargeting)
    loadModes(5)
end
function onNumberTyped(pc, number, alt)
    if callNode("KTMoveNode", "sharedModelEvent",
        {color = pc, event = "number", number = number, alt = alt}) then
        return true
    end
    if previousNumberTyped then return previousNumberTyped(pc, number, alt) end
end
end)()
-- END KT_TOOLS --]]

KT_NODE_SPRINT = [[-- START KT_TOOLS --
;(function()
local previousLoad = onLoad
local previousNumberTyped = onNumberTyped
local function notice(color, kind, text)
    if ktHud then ktHud(color, {type = kind, text = text, seconds = 4}) end
end
local function callNode(tag, name, params, label, kind)
    local nodes = getObjectsWithTag(tag)
    if #nodes ~= 1 then
        if label then notice(params.color, kind, "Add exactly one " .. label .. " to the table.") end
        return nil
    end
    params.guid = self.getGUID()
    return nodes[1].call(name, params)
end
local function startMove(pc, action)
    local ok = callNode("KTMoveNode", "sharedStartMove",
        {color = pc, action = action}, "KT Move Node", "Move")
    if ok == false then
        notice(pc, "Move", "Could not start: finish or cancel the current move first.")
    end
end
ktToolsStartMove = startMove
local function startTargeting(pc)
    callNode("KTTargetingNode", "sharedStartTargeting", {color = pc}, "KT Targeting Node", "Shoot")
end
KT_MOVE_MODES = {
    {name = "Reposition", label = "Reposition / Fall Back", item = "Move", icon = "Reposition_Icon", action = "move"},
    {name = "Dash", label = "Dash", item = "Dash", icon = "Dash_Icon", action = "dash"},
    {name = "Charge", label = "Charge", item = "Charge", icon = "Charge_Icon", action = "charge"},
}
function KT_MOVE_START(color, name)
    for _, mode in ipairs(KT_MOVE_MODES) do
        if mode.name == name then return startMove(color, mode.action or "move") end
    end
    startMove(color, "move")
end
KT_ATTACK_START = startTargeting
local ASSETS = {}
if type(KT_UI_PARTS) == "table" then table.insert(KT_UI_PARTS, {assets = ASSETS}) end
local function addMoveItems()
    for _, mode in ipairs(KT_MOVE_MODES) do
        local action = mode.action or "move"
        self.addContextMenuItem(mode.item or mode.name, function(pc) startMove(pc, action) end)
    end
end
local function loadModes(tries)
    local nodes = getObjectsWithTag("KTMoveNode")
    local ok, modes = false, nil
    if #nodes == 1 then
        ok, modes = pcall(function() return nodes[1].call("sharedMoveModes", {guid = self.getGUID()}) end)
    end
    if not ok or type(modes) ~= "table" or #modes == 0 then
        if tries > 1 then
            Wait.time(function() loadModes(tries - 1) end, 2)
        else
            addMoveItems()
        end
        return
    end
    KT_MOVE_MODES = modes
    for i = #ASSETS, 1, -1 do ASSETS[i] = nil end
    for _, mode in ipairs(modes) do
        if type(mode.url) == "string" and mode.url ~= "" then table.insert(ASSETS, {name = mode.icon, url = mode.url}) end
    end
    addMoveItems()
    if createUI and refreshUI then
        if #ASSETS > 0 then pcall(createUI) end
        pcall(refreshUI)
        if #ASSETS > 0 then Wait.time(function() pcall(refreshUI) end, 2) end
    end
end
function onLoad(...)
    if previousLoad then previousLoad(...) end
    self.addContextMenuItem("Targeting lines", startTargeting)
    loadModes(5)
end
function onNumberTyped(pc, number, alt)
    if callNode("KTMoveNode", "sharedModelEvent",
        {color = pc, event = "number", number = number, alt = alt}) then
        return true
    end
    if previousNumberTyped then return previousNumberTyped(pc, number, alt) end
end
end)()
-- END KT_TOOLS --]]

local pendingData = nil
local pendingModel = nil
local pendingPlayerColor = nil
local selectionData = nil
local groupSelections = {}
local exclusiveSets = {}
local activeSet = 1
local upgradeOptions = nil
local upgradeChosen = {}
local upgradeSelect = 2
local upgradeModel = nil
local upgradeData = nil
local upgradePlayerColor = nil
local function cardToolText(key)
    if key == "model" then return KTUI_MODELSCRIPT end
    if key == "move" then return MOVE_TOOL_CODE end
    return SPRINT_TOOL_CODE
end
local function setCardTool(key, text)
    if key == "model" then
        KTUI_MODELSCRIPT = text
        KTUI_MODELSCRIPT_VERSION = text:match('^%s*KT_MODELSCRIPT_VERSION = "(%w+)"')
    elseif key == "move" then
        MOVE_TOOL_CODE = text
    else
        SPRINT_TOOL_CODE = text
    end
end
function hasCardTool(key)
    local text = cardToolText(key)
    return (type(text) == "string" and text ~= "") or type(KT_CARD_TOOLS_URL) == "string"
end
function withCardTools(playerColor, fn)
    if type(KT_CARD_TOOLS_URL) ~= "string" then return fn(playerColor) end
    local keys = { "model", hasKeyword("MOUNTED") and "sprint" or "move" }
    local function nextTool(i)
        local key = keys[i]
        if not key then return fn(playerColor) end
        local text = cardToolText(key)
        if type(text) == "string" and text ~= "" then return nextTool(i + 1) end
        local cached
        pcall(function() cached = Global.getVar("KT_CARD_TOOLS_" .. key) end)
        if type(cached) == "string" and cached ~= "" then
            setCardTool(key, cached)
            return nextTool(i + 1)
        end
        WebRequest.get(KT_CARD_TOOLS_URL .. key .. ".lua?t=" .. tostring(os.time()), function(req)
            local code = tonumber(req.response_code)
            if req.is_error or (code and (code < 200 or code >= 300))
                or type(req.text) ~= "string" or req.text == "" then
                broadcastToColor("Could not download the model scripts: check your connection and try again.",
                    playerColor, Color.Orange)
                return
            end
            setCardTool(key, req.text)
            pcall(function() Global.setVar("KT_CARD_TOOLS_" .. key, req.text) end)
            nextTool(i + 1)
        end)
    end
    nextTool(1)
end
local function withTools(fn)
    return function(playerColor) withCardTools(playerColor, fn) end
end
function onLoad()
    self.addContextMenuItem("Load everything", withTools(loadEverything))
    self.addContextMenuItem("Load stats", withTools(loadStatsToModel))
    if hasCardTool("sprint") and hasKeyword("MOUNTED") then
        self.addContextMenuItem("Add sprint action", withTools(addSprintAction))
    end
    if hasCardTool("move") and not hasKeyword("MOUNTED") then
        self.addContextMenuItem("Add Move Action", withTools(addMoveAction))
    end
    if hasUpgrades() then
        self.addContextMenuItem("Choose upgrades", withTools(chooseUpgrades))
    end
    if hasOvalBase() then
        self.addContextMenuItem("Special: Rotate base 90", withTools(rotateBase90))
    end
end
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
    local setStartGroups = {}
    if #exclusiveSets > 1 then
        for s = 2, #exclusiveSets do
            local firstGroup = exclusiveSets[s][1]
            setStartGroups[firstGroup] = true
        end
    end
    for g, group in ipairs(selection.groups) do
        local inActive = isGroupInActiveSet(g)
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
    if #exclusiveSets > 1 and value == "True" then
        local clickedSet = findSetForGroup(g)
        if clickedSet ~= activeSet then
            activeSet = clickedSet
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
        if selectionData and selectionData.groups and selectionData.groups[g] then
            for i = 1, #selectionData.groups[g] do
                if i ~= o then
                    self.UI.setAttribute("sel_" .. g .. "_" .. i, "isOn", "false")
                end
            end
        end
    else
        if groupSelections[g] == o then
            self.UI.setAttribute(id, "isOn", "true")
        end
    end
end
function onApplySelection(player, value, id)
    self.UI.setXml("")
    if not pendingData or not pendingModel or not selectionData then return end
    local weaponSet = {}
    if selectionData.fixed then
        for _, idx in ipairs(selectionData.fixed) do
            weaponSet[idx + 1] = true
        end
    end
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
    local selectedWeapons = {}
    for i, w in ipairs(pendingData.weapons) do
        if weaponSet[i] then
            table.insert(selectedWeapons, w)
        end
    end
    pendingData.weapons = selectedWeapons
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
    if type(ms.uiHeight) ~= "number" or ms.uiHeight <= 0 then ms.uiHeight = 2 end
    if type(ms.uiAngle)  ~= "number" then ms.uiAngle = 0 end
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
end
function diffAndApply(model, data, playerColor, replaceScript, modelScript)
    local changes = {}
    local msRaw = model.script_state
    local ms = {}
    if msRaw and msRaw ~= "" then
        local ok, parsed = pcall(function() return JSON.decode(msRaw) end)
        if ok and parsed then ms = parsed end
    end
    local isKtui    = model.hasTag("KTUIMini")
    local isManaged = model.hasTag("KTUIMiniDatacard")
    local ktuiOutdated = false
    if isManaged and type(KTUI_MODELSCRIPT_VERSION) == "string" then
        local modelVer
        pcall(function() modelVer = model.getVar("KT_MODELSCRIPT_VERSION") end)
        ktuiOutdated = modelVer ~= KTUI_MODELSCRIPT_VERSION
    end
    if isManaged and not ktuiOutdated then
        local movement = (hasKeyword("MOUNTED") and SPRINT_TOOL_CODE) or MOVE_TOOL_CODE
        if type(movement) == "string" and movement ~= "" then
            local okScript, current = pcall(function() return model.getLuaScript() end)
            ktuiOutdated = not (okScript and type(current) == "string" and current:find(movement, 1, true))
        end
    end
    ms.stats = ms.stats or {}
    ms.info  = ms.info or {}
    ensureKtuiState(ms, data)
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
    if data.stats and data.stats.Base ~= nil then
        local bx, bz = parseBaseSize(data.stats.Base)
        if bx then
            local function baseStr(x, z)
                if x == nil then return "-" end
                if valEq(x, z) then return tostring(x) end
                return string.format("%sx%s", tostring(x), tostring(z))
            end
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
    if data.stats.Wounds then
        ms.wounds = data.stats.Wounds
        ms.stats.W = data.stats.Wounds
    end
    if data.name and ms.info.name ~= data.name then
        table.insert(changes, string.format("Name: %s -> %s", trunc(ms.info.name, 30), data.name))
        ms.info.name = data.name
        ms.info.modelType = data.name
    end
    if data.keywords and not tableEq(ms.info.categories, data.keywords) then
        table.insert(changes, "Keywords updated")
        ms.info.categories = data.keywords
    end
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
    if data.abilities then
        local oldA = ms.info.abilities or {}
        if not tableEq(oldA, data.abilities) then
            for _, ab in ipairs(data.abilities) do
                table.insert(changes, string.format("Ability: %s", ab.name or "?"))
            end
            ms.info.abilities = data.abilities
        end
    end
    if data.actions then
        local oldAc = ms.info.actions or {}
        if not tableEq(oldAc, data.actions) then
            for _, ac in ipairs(data.actions) do
                table.insert(changes, string.format("Action: %s", ac.name or "?"))
            end
            ms.info.actions = data.actions
        end
    end
    if data.description then
        local oldDesc = model.getDescription()
        if oldDesc ~= data.description then
            model.setDescription(data.description)
            if #changes == 0 then
                table.insert(changes, "Description updated")
            end
        end
    end
    if data.stats and data.stats.Wounds then
        local w = data.stats.Wounds
        local cur = model.getName()
        local wStr = string.format("{%d/%d}", w, w)
        local prefix = cur:match("^(%[%x+%].-%[%-%]%s*)") or ""
        cur = prefix .. wStr .. " " .. (data.name or cur)
        model.setName(cur)
    end
    local installedScript = modelScript or withMovementBlock(KTUI_MODELSCRIPT)
    local isForeign = isKtui and not isManaged
    local needsScript = (replaceScript or (not isKtui) or isForeign or ktuiOutdated)
        and installedScript ~= nil and installedScript ~= ""
    if #changes > 0 or needsScript then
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
            local okOld, oldScript = pcall(function() return model.getLuaScript() end)
            model.setLuaScript(keepOtherBlocks(okOld and type(oldScript) == "string" and oldScript or "", installedScript))
            if not model.hasTag("KTUIMini") then model.addTag("KTUIMini") end
            model.addTag("KTUIMiniDatacard")
            table.insert(changes, replaceScript and "Installed command-node model script"
                or ((ktuiOutdated or isForeign) and "Upgraded KTUI script" or "Prepared model for KTUI extender"))
            model.reload()
        else
            local healed, didHeal = healExtenderScript(model.getLuaScript() or "")
            if didHeal then
                model.setLuaScript(healed)
                pcall(function() model.reload() end)
                table.insert(changes, "Patched extender UI script")
            else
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
function hasUpgrades()
    local ok, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
    if not ok or type(data) ~= "table" then return false end
    local up = data.upgrades
    return up ~= nil and type(up.options) == "table" and #up.options > 0
end
function hasKeyword(kw)
    local ok, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
    if not ok or type(data) ~= "table" or type(data.keywords) ~= "table" then return false end
    kw = tostring(kw):upper()
    for _, k in ipairs(data.keywords) do
        if tostring(k):upper() == kw then return true end
    end
    return false
end
function withMovementBlock(script)
    if type(script) ~= "string" or script == "" then return script end
    local movement = (hasKeyword("MOUNTED") and SPRINT_TOOL_CODE) or MOVE_TOOL_CODE
    if type(movement) ~= "string" or movement == "" then return script end
    return script .. "\n\n" .. movement
end
local REPLACED_BLOCKS = {
    KT_MOVE_TOOL = true, KT_SPRINT_TOOL = true, KT_TOOLS = true, KT_TARGETING_LINES = true,
    KT_MODELSCRIPT = true, KT_TARGETING = true, KT_EXTENSION = true, KT_NODE_OVAL = true,
}
local function findBlockMarker(s, marker, from)
    local i = from or 1
    while true do
        local a, b = s:find(marker, i, true)
        if not a then return nil end
        local c = s:sub(b + 1, b + 1)
        if c == "" or c == " " or c == "\n" or c == "\r" then return a, b end
        i = b + 1
    end
end
function keepOtherBlocks(old, new)
    local own = {}
    for name in new:gmatch("%-%- START ([%w_]+)") do own[(name:gsub("_V%d+$", ""))] = true end
    local keep, seen = {}, {}
    for name in old:gmatch("%-%- START ([%w_]+)") do
        local base = name:gsub("_V%d+$", "")
        if not own[base] and not REPLACED_BLOCKS[base] and not seen[name] then
            seen[name] = true
            local i = findBlockMarker(old, "-- START " .. name)
            local _, j = findBlockMarker(old, "-- END " .. name, i)
            if j then keep[#keep + 1] = old:sub(i, (old:find("\n", j, true) or #old + 1) - 1) end
        end
    end
    if #keep == 0 then return new end
    return new .. "\n\n" .. table.concat(keep, "\n\n")
end
function healExtenderScript(code)
    if type(code) ~= "string" or code == "" then return code, false end
    if not code:find("getWoundPanelWidth", 1, true) then return code, false end
    local healed, a, b = code, 0, 0
    healed, a = healed:gsub("(return%s+60%s+)if(%s+wounds%s*<=%s*10%s+then)", "%1elseif%2")
    healed, b = healed:gsub("(return%s+80%s+)if(%s+wounds%s*<=%s*14%s+then)", "%1elseif%2")
    return healed, (a + b) > 0
end
function blockVersion(script, name)
    if type(script) ~= "string" then return nil end
    local s = script:find("-- START " .. name, 1, true)
    local lineEnd = s and script:find("\n", s, true)
    if not lineEnd then return nil end
    return script:match("^%-%- VERSION (%S+) %-%-", lineEnd + 1)
end
function injectBlock(model, name, code, alsoRemove)
    local lua = model.getLuaScript() or ""
    local current = blockVersion(lua, name)
    if current ~= nil and current == blockVersion(code, name) then return true, true end
    local existed = false
    local function removeBlocks(blockName)
        local startMarker, endMarker = "-- START " .. blockName, "-- END " .. blockName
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
    end
    removeBlocks(name)
    for _, other in ipairs(alsoRemove or {}) do
        if other ~= name then removeBlocks(other) end
    end
    local ls = lua:find("-- " .. name .. "_V1", 1, true)
    if ls then
        existed = true
        lua = lua:sub(1, ls - 1)
    end
    lua = lua:gsub("%s+$", "")
    lua = healExtenderScript(lua)
    model.setLuaScript(lua .. "\n\n" .. code)
    Wait.frames(function() if model ~= nil then model.reload() end end, 10)
    return existed
end
MOVEMENT_BLOCKS = { "KT_MOVE_TOOL", "KT_SPRINT_TOOL", "KT_TOOLS" }
function movementBlockName(code, fallback)
    return (type(code) == "string" and code:match("^%s*%-%- START ([%w_]+)")) or fallback
end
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
    local updating, unchanged = injectBlock(model, movementBlockName(SPRINT_TOOL_CODE, "KT_SPRINT_TOOL"),
        SPRINT_TOOL_CODE, MOVEMENT_BLOCKS)
    if unchanged then
        broadcastToColor("Sprint action is already up to date.", playerColor, {0.2, 0.85, 0.3})
    elseif updating then
        broadcastToColor("Sprint action updated to the latest version.", playerColor, {0.2, 0.85, 0.3})
    else
        broadcastToColor("Sprint action added. Right-click the model -> Sprint / Turn / Leap.", playerColor, {0.2, 0.85, 0.3})
    end
end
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
    local updating, unchanged = injectBlock(model, movementBlockName(MOVE_TOOL_CODE, "KT_MOVE_TOOL"),
        MOVE_TOOL_CODE, MOVEMENT_BLOCKS)
    if unchanged then
        broadcastToColor("Move action is already up to date.", playerColor, {0.2, 0.85, 0.3})
    elseif updating then
        broadcastToColor("Move action updated to the latest version.", playerColor, {0.2, 0.85, 0.3})
    else
        broadcastToColor("Move action added. Right-click the model -> Move.", playerColor, {0.2, 0.85, 0.3})
    end
end
function hasOvalBase()
    local ok, data = pcall(function() return JSON.decode(self.getGMNotes() or "") end)
    if not ok or type(data) ~= "table" then return false end
    local bx, bz = parseBaseSize(data.stats and data.stats.Base)
    return bx ~= nil and bz ~= nil and not valEq(bx, bz)
end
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
    local modelVer
    pcall(function() modelVer = model.getVar("KT_MODELSCRIPT_VERSION") end)
    if type(KTUI_MODELSCRIPT_VERSION) == "string" and modelVer ~= KTUI_MODELSCRIPT_VERSION then
        broadcastToColor("This model runs an older script: use Load stats first, then rotate.", playerColor, Color.Orange)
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
    ms.kt_front = ((tonumber(ms.kt_front) or 0) + 90) % 360
    ms.uiAngle = (-ms.kt_front) % 360
    model.script_state = JSON.encode(ms)
    model.reload()
    broadcastToColor(string.format("Front turned 90 (now %d).", ms.kt_front), playerColor, Color.Green)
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
        if loadEverythingActive then afterStatsLoaded(playerColor) end
    end
end
loadEverythingActive = false
local LOAD_EVERYTHING_STEP_FRAMES = 45
function loadEverythingWait(nextFn, playerColor)
    if not loadEverythingActive then return end
    Wait.frames(function()
        if loadEverythingActive then nextFn(playerColor) end
    end, LOAD_EVERYTHING_STEP_FRAMES)
end
function loadEverything(playerColor)
    loadEverythingActive = true
    loadStatsToModel(playerColor)
end
function afterStatsLoaded(playerColor)
    if not loadEverythingActive then return end
    if hasUpgrades() then
        chooseUpgrades(playerColor)
    else
        loadEverythingWait(afterFactionRuleStep, playerColor)
    end
end
function afterUpgradesLoaded(playerColor)
    if not loadEverythingActive then return end
    loadEverythingWait(afterFactionRuleStep, playerColor)
end
function afterFactionRuleStep(playerColor)
    if not loadEverythingActive then return end
    if type(applyFactionRule) == "function" then
        applyFactionRule(playerColor)
    else
        afterFactionRuleLoaded(playerColor)
    end
end
function afterFactionRuleLoaded(playerColor)
    if not loadEverythingActive then return end
    loadEverythingWait(afterCountersStep, playerColor)
end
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
function afterCountersLoaded(playerColor)
    if not loadEverythingActive then return end
    loadEverythingActive = false
    if type(SPRINT_TOOL_CODE) == "string" and hasKeyword("MOUNTED") then
        addSprintAction(playerColor)
    elseif type(MOVE_TOOL_CODE) == "string" then
        addMoveAction(playerColor)
    end
end
function cancelLoadEverything()
    loadEverythingActive = false
end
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
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a model on this card first.", playerColor, Color.Orange)
        return
    end
    proceedLoad(playerColor, data, model, false)
end

KT_MODEL_FEATURES = {
    {weaponRule = "Burn", block = [=[-- START KT_BURN --
-- VERSION e353dda98abf --
KT_BURN_TOKEN_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/output/nobz-mob/tokens/nobz-mob-burn.png"
;(function()
local RANGE = 6
local RADIUS = 20 / 25.4
local TICK = 0.05
local HIGHLIGHT = {1, 0.35, 0}
local HIGHLIGHT_OBSCURED = {0.7, 0.3, 1}
local LINE_COLOR = {1, 0.45, 0}
local UNITS_PER_IN = 450
local HUD_SECONDS = 10
local FOLLOW_SIZE = 2
local FOLLOW_RECENTER = 0.6
local MM = 1 / 25.4
local DECAL = "KTBurn_"
local burns = {}
local obscuredFor
local function hud(color, text, seconds, shared, notes)
    if ktHud then ktHud(color, {type = "Burn", text = text, notes = notes, seconds = seconds, shared = shared}) end
end
local function hasBurnWeapon()
    local weapons = type(state) == "table" and type(state.info) == "table" and state.info.weapons
    for _, weapon in ipairs(type(weapons) == "table" and weapons or {}) do
        local rules = type(weapon) == "table" and type(weapon.stats) == "table" and weapon.stats.WR
        if type(rules) == "string" and rules:find("Burn", 1, true) then return true end
    end
    return false
end
local function baseOf(obj)
    local pos = obj.getPosition()
    local ok, st = pcall(function() return obj.getTable("state") end)
    local bx, bz
    if ok and type(st) == "table" and type(st.base) == "table" then
        bx = tonumber(st.base.x)
        bz = tonumber(st.base.z) or bx
    end
    if not bx or not bz or bx <= 0 or bz <= 0 then
        local size = obj.getBoundsNormalized().size
        local r = math.max(size.x, size.z) * 0.5
        return {x = pos.x, y = pos.y, z = pos.z, a = r, b = r, h = 0}
    end
    local front = (ok and type(st) == "table" and tonumber(st.kt_front)) or 0
    return {x = pos.x, y = pos.y, z = pos.z, a = bx * MM * 0.5, b = bz * MM * 0.5,
            h = math.rad(obj.getRotation().y + front)}
end
local function radius(base, dx, dz)
    if base.a == base.b then return base.a end
    local len = math.sqrt(dx * dx + dz * dz)
    if len < 1e-6 then return base.b end
    local angle = math.atan2(dx, dz) - base.h
    local c, s = math.cos(angle), math.sin(angle)
    return 1 / math.sqrt((c / base.b) ^ 2 + (s / base.a) ^ 2)
end
local function clamp(shooter, px, pz)
    local dx, dz = px - shooter.x, pz - shooter.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 1e-6 then return shooter.x, shooter.z end
    local maxD = radius(shooter, dx, dz) + RANGE - RADIUS
    if d <= maxD then return px, pz end
    return shooter.x + dx / d * maxD, shooter.z + dz / d * maxD
end
local function zoneGap(shooter, mx, mz, base)
    local sx, sz = shooter.x, shooter.z
    local vx, vz = mx - sx, mz - sz
    local len2 = vx * vx + vz * vz
    local t = 0
    if len2 > 1e-9 then
        t = math.max(0, math.min(1, ((base.x - sx) * vx + (base.z - sz) * vz) / len2))
    end
    local cx, cz = sx + vx * t, sz + vz * t
    local side = len2 > 1e-9 and radius(shooter, -vz, vx) or radius(shooter, 1, 0)
    local zoneR = side + (RADIUS - side) * t
    local dx, dz = base.x - cx, base.z - cz
    return math.sqrt(dx * dx + dz * dz) - zoneR - radius(base, -dx, -dz)
end
local function targetsIn(shooter, mx, mz)
    local found = {}
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        if obj ~= self and obj.getGUID() ~= self.getGUID() then
            local base = baseOf(obj)
            if zoneGap(shooter, mx, mz, base) <= 0 then
                local dx, dz = base.x - shooter.x, base.z - shooter.z
                local gap = math.sqrt(dx * dx + dz * dz) - radius(shooter, dx, dz) - radius(base, -dx, -dz)
                found[#found + 1] = {obj = obj, gap = math.max(0, gap)}
            end
        end
    end
    table.sort(found, function(p, q) return p.gap < q.gap end)
    return found
end
local function line(points)
    local loc = {}
    for i, p in ipairs(points) do
        local l = self.positionToLocal(p)
        loc[i] = {l.x, l.y, l.z}
    end
    return {points = loc, color = LINE_COLOR, thickness = 0.05 / math.max(0.01, self.getScale().x)}
end
local function zoneLines(b)
    local lines, s, m = {}, b.shooterBase, b.marker
    local y = m.y + 0.06
    local circle = {}
    for i = 0, 40 do
        local t = i / 40 * 2 * math.pi
        circle[#circle + 1] = Vector(m.x + math.sin(t) * RADIUS, y, m.z + math.cos(t) * RADIUS)
    end
    lines[#lines + 1] = line(circle)
    local vx, vz = m.x - s.x, m.z - s.z
    local len = math.sqrt(vx * vx + vz * vz)
    if len > 1e-3 then
        local nx, nz = -vz / len, vx / len
        local rs = radius(s, nx, nz)
        for _, sign in ipairs({1, -1}) do
            lines[#lines + 1] = line({
                Vector(s.x + nx * rs * sign, s.y + 0.06, s.z + nz * rs * sign),
                Vector(m.x + nx * RADIUS * sign, y, m.z + nz * RADIUS * sign)})
        end
    end
    return lines
end
local function drawAll()
    local all = {}
    for _, l in ipairs(type(burns.baseLines) == "table" and burns.baseLines or {}) do all[#all + 1] = l end
    local keep = {}
    local ok, current = pcall(function() return Global.getDecals() end)
    for _, d in ipairs(ok and type(current) == "table" and current or {}) do
        if tostring(d.name or ""):sub(1, #DECAL) ~= DECAL then keep[#keep + 1] = d end
    end
    local any = false
    for color, b in pairs(burns) do
        if type(b) == "table" and b.marker then
            any = true
            for _, l in ipairs(zoneLines(b)) do all[#all + 1] = l end
            if type(KT_BURN_TOKEN_URL) == "string" then
                keep[#keep + 1] = {name = DECAL .. self.getGUID() .. color, url = KT_BURN_TOKEN_URL,
                    position = {b.marker.x, b.marker.y + 0.03, b.marker.z}, rotation = {90, 0, 0},
                    scale = {RADIUS * 2, RADIUS * 2, 1}}
            end
        end
    end
    pcall(function() Global.setDecals(keep) end)
    if any then
        self.setVectorLines(all)
    elseif refreshVectors then
        pcall(refreshVectors)
    else
        self.setVectorLines(all)
    end
end
local function setTargets(b, targets)
    local keep = {}
    for _, t in ipairs(targets) do keep[t.obj.getGUID()] = true end
    for guid, obj in pairs(b.inZone) do
        if not keep[guid] and obj ~= nil then obj.highlightOff() end
    end
    b.inZone = {}
    for _, t in ipairs(targets) do
        t.obj.highlightOn(t.obscured and HIGHLIGHT_OBSCURED or HIGHLIGHT)
        b.inZone[t.obj.getGUID()] = t.obj
    end
end
local function buttonIndex(color)
    for _, b in ipairs(self.getButtons() or {}) do
        if b.click_function == "ktBurnClick" and b.label == color then return b.index end
    end
    return nil
end
local function follow(color, pointer)
    local b = burns[color]
    if b.followAt then
        local dx, dz = pointer.x - b.followAt.x, pointer.z - b.followAt.z
        if dx * dx + dz * dz < FOLLOW_RECENTER ^ 2 then return end
    end
    b.followAt = {x = pointer.x, z = pointer.z}
    local lp = self.positionToLocal(Vector(pointer.x, pointer.y + 0.7, pointer.z))
    local pos = {-lp.x, lp.y, lp.z}
    local idx = buttonIndex(color)
    if idx then return self.editButton({index = idx, position = pos}) end
    local sc = self.getScale()
    local span = FOLLOW_SIZE * UNITS_PER_IN
    local clear = {0, 0, 0, 0}
    self.createButton({
        click_function = "ktBurnClick", function_owner = self, label = color, font_color = clear,
        position = pos, rotation = {0, 0, 0},
        width = span / (sc.x ~= 0 and sc.x or 1), height = span / (sc.z ~= 0 and sc.z or 1),
        font_size = 100, color = clear, hover_color = clear, press_color = clear,
        tooltip = "Click: apply Burn\nRight-click: cancel",
    })
end
local function clear(color, text)
    local b = burns[color]
    if not b then return end
    if b.loop then Wait.stop(b.loop) end
    for _, obj in pairs(b.inZone) do
        if obj ~= nil then obj.highlightOff() end
    end
    burns[color] = nil
    local idx = buttonIndex(color)
    if idx then self.removeButton(idx) end
    local active = false
    for _, other in pairs(burns) do if type(other) == "table" and other.inZone then active = true end end
    drawAll()
    if not active then burns.baseLines = nil end
    if ktHudHide then ktHudHide(color, true); ktHudHide(color) end
    if text then hud(color, text, 3) end
end
local function tick(color)
    local b = burns[color]
    if not b then return end
    local pointer = Player[color] and Player[color].getPointerPosition()
    if not pointer then return end
    follow(color, pointer)
    local shooter = baseOf(self)
    local mx, mz = clamp(shooter, pointer.x, pointer.z)
    local key = string.format("%.2f|%.2f|%.2f|%.2f", mx, mz, shooter.x, shooter.z)
    if key == b.key then return end
    b.key = key
    b.shooterBase = shooter
    b.marker = {x = mx, y = pointer.y, z = mz}
    local targets = targetsIn(shooter, mx, mz)
    for _, t in ipairs(targets) do t.obscured = obscuredFor(shooter, t.obj) end
    setTargets(b, targets)
    drawAll()
    hud(color, #targets .. " operative" .. (#targets == 1 and "" or "s") .. " in the burn zone")
end
local function nameOf(obj)
    local name = tostring(obj.getName() or "operative"):gsub("%b[]", "")
    name = name:gsub("^.-{%d+/%d+}%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return name ~= "" and name or "operative"
end
local IGNORE_TYPES = {Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
    Dice = true, Tile = true}
local NO_COVER = {"teleport", "fire step", "razor wire", "ladder"}
local function ignored(obj)
    if obj == nil or obj == self or IGNORE_TYPES[obj.type] then return true end
    local name = tostring(obj.getName() or ""):lower():gsub("^%s+", "")
    for _, prefix in ipairs(NO_COVER) do
        if name:sub(1, #prefix) == prefix then return true end
    end
    if obj.type == "Board" then
        local size = obj.getBoundsNormalized().size
        if math.min(size.x, size.z) >= 12 then return true end
    end
    for _, tag in ipairs(obj.getTags() or {}) do
        tag = tostring(tag)
        if tag == "KTUIMini" or tag == "KTUI_ToolActive" or tag == "KT24Token" or tag == "KT_Objective"
            or tag:find("KTUIToken", 1, true) == 1 then return true end
    end
    return false
end
local function heavy(obj)
    local desc = tostring(obj.getDescription() or ""):lower()
    local first = desc:match("^%s*([^\n]*)") or ""
    for _, text in ipairs({tostring(obj.getName() or ""):lower(), first, desc}) do
        if text:find("heavy", 1, true) then return true end
        if text:find("light", 1, true) or text:find("portable", 1, true) then return false end
    end
    return true
end
local function bottom(obj)
    local b = obj.getBounds()
    return b.center.y - b.size.y * 0.5
end
local function supports(obj, skip)
    local pos = obj.getPosition()
    for _, hit in ipairs(Physics.cast({origin = {x = pos.x, y = bottom(obj) + 0.5, z = pos.z},
            direction = {x = 0, y = -1, z = 0}, type = 1, max_distance = 1.5}) or {}) do
        if hit.hit_object ~= nil then skip[hit.hit_object.getGUID()] = true end
    end
end
local function gapTo(base, px, pz)
    local dx, dz = px - base.x, pz - base.z
    return math.sqrt(dx * dx + dz * dz) - radius(base, dx, dz)
end
local function lineHitsHeavy(a, b, s, t, skip)
    local d = {x = b.x - a.x, y = b.y - a.y, z = b.z - a.z}
    local len = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
    if len < 1e-6 then return false end
    local pieces = {}
    local function record(hits)
        for _, hit in ipairs(hits or {}) do
            local obj = hit.hit_object
            if hit.point and not ignored(obj) and not skip[obj.getGUID()] then
                local p = hit.point
                local at = ((p.x - a.x) * d.x + (p.y - a.y) * d.y + (p.z - a.z) * d.z) / len
                local piece = pieces[obj.getGUID()] or {obj = obj, sIn = at, sOut = at}
                piece.sIn, piece.sOut = math.min(piece.sIn, at), math.max(piece.sOut, at)
                pieces[obj.getGUID()] = piece
            end
        end
    end
    record(Physics.cast({origin = a, direction = d, type = 1, max_distance = len}))
    record(Physics.cast({origin = b, direction = {x = -d.x, y = -d.y, z = -d.z}, type = 1, max_distance = len}))
    for _, piece in pairs(pieces) do
        if heavy(piece.obj) then
            for _, at in ipairs({piece.sIn, (piece.sIn + piece.sOut) / 2, piece.sOut}) do
                local px, pz = a.x + d.x * at / len, a.z + d.z * at / len
                if gapTo(s, px, pz) > 1 and gapTo(t, px, pz) > 1 then return true end
            end
        end
    end
    return false
end
local function obscured(s, targetObj, t)
    local skip = {}
    supports(self, skip)
    supports(targetObj, skip)
    local ay, ty = bottom(self) + 0.1, bottom(targetObj) + 0.1
    local dx, dz = t.x - s.x, t.z - s.z
    local flat = math.sqrt(dx * dx + dz * dz)
    if flat < 1e-6 then return false end
    local nx, nz = -dz / flat, dx / flat
    local side = radius(t, nx, nz) * 0.95
    local facing = {}
    for _, k in ipairs({0, -1, 1, -0.5, 0.5}) do
        facing[#facing + 1] = {x = t.x + nx * side * k, y = ty, z = t.z + nz * side * k}
    end
    local origins = {{x = s.x, y = ay, z = s.z}}
    for i = 0, 7 do
        local ang = i * math.pi / 4
        local ox, oz = math.sin(ang), math.cos(ang)
        local r = radius(s, ox, oz) * 0.95
        origins[#origins + 1] = {x = s.x + ox * r, y = ay, z = s.z + oz * r}
    end
    for _, a in ipairs(origins) do
        for _, b in ipairs(facing) do
            if lineHitsHeavy(a, b, s, t, skip) then return true end
        end
    end
    return false
end
local obscuredCache = {}
obscuredFor = function(shooter, targetObj)
    local t = baseOf(targetObj)
    local key = string.format("%s|%.2f|%.2f|%.2f|%.2f|%.2f", targetObj.getGUID(), shooter.x, shooter.z, t.x, t.y, t.z)
    if obscuredCache[key] == nil then
        local ok, result = pcall(obscured, shooter, targetObj, t)
        obscuredCache[key] = ok and result == true
    end
    return obscuredCache[key]
end
local function apply(color)
    local b = burns[color]
    if not b or not b.marker then return end
    local targets = targetsIn(b.shooterBase, b.marker.x, b.marker.z)
    local names = {}
    for _, t in ipairs(targets) do
        names[#names + 1] = nameOf(t.obj) .. (obscuredFor(b.shooterBase, t.obj) and " (obscured)" or "")
    end
    obscuredCache = {}
    clear(color)
    if #names == 0 then return hud(color, "No operatives in the burn zone", HUD_SECONDS, true) end
    hud(color, names[1], HUD_SECONDS, true, {(table.unpack or unpack)(names, 2)})
end
local function start(color)
    if burns[color] then return apply(color) end
    if not burns.baseLines then burns.baseLines = self.getVectorLines() or {} end
    burns[color] = {inZone = {}}
    burns[color].loop = Wait.time(function() tick(color) end, TICK, -1)
    hud(color, "Aim the Burn marker, click to apply")
end
ktBurnStart = start
function ktBurnClick(obj, color, alt)
    if not burns[color] then return end
    if alt then return clear(color, "Burn cancelled.") end
    apply(color)
end
local previousButton = onScriptingButtonDown
function onScriptingButtonDown(index, color, ...)
    if burns[color] then
        if index == 10 then return clear(color, "Burn cancelled.") end
        if index == 9 then return apply(color) end
    end
    if previousButton then return previousButton(index, color, ...) end
end
local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    if hasBurnWeapon() then self.addContextMenuItem("Burn", start) end
end
function ktBurnUiClick(player, value)
    local color = player and player.color
    if not color then return end
    if value == "-2" then
        if burns[color] then clear(color, "Burn cancelled.") end
        return
    end
    start(color)
end
if KT_UI_PARTS and type(KT_BURN_TOKEN_URL) == "string" then
    table.insert(KT_UI_PARTS, {
        assets = {{name = "kt_burn_icon", url = KT_BURN_TOKEN_URL}},
        xml = function(xml)
            if not hasBurnWeapon() then return xml end
            local panel = '<Panel color="#00000000" width="45" height="45" offsetXY="0 -10">'
                .. '<Image image="kt_burn_icon" preserveAspect="true" rectAlignment="MiddleCenter"'
                .. ' onClick="ktBurnUiClick" tooltip="Burn" /></Panel>'
            return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
                return panel .. "\n    " .. layout
            end, 1))
        end,
    })
end
end)()
-- END KT_BURN --]=]},
    {keyword = "KASRKIN", block = [=[-- START KT_SKILL_AT_ARMS --
-- VERSION 18f8811a98b5 --
KT_SAA_STRIKE_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/config/teams/kasrkin/ui-icons/kasrkin-strike-fast.png"
KT_SAA_LIGHT_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/config/teams/kasrkin/ui-icons/kasrkin-light-em-up.png"
KT_SAA_CADIA_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/config/teams/kasrkin/ui-icons/kasrkin-for-cadia.png"
KT_SAA_ICE_URL = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/config/teams/kasrkin/ui-icons/kasrkin-ice-in-your-veins.png"
;(function()
local SEVERE = "Severe"
local RANGED = "[1E87FF]R[-]"
local MELEE = "[F4641D]M[-]"
local WR_LINE = "[84E680]WR[-]: "
local ATK = "[84E680]ATK[-] "
local KEYS = {"strike", "light", "cadia", "ice"}
local LABELS = {strike = "Strike Fast", light = "Light 'Em Up", cadia = "For Cadia!",
    ice = "Ice In Your Veins"}
local function skill()
    if type(state) ~= "table" then return {} end
    if type(state.kt_skill_at_arms) ~= "table" then state.kt_skill_at_arms = {} end
    return state.kt_skill_at_arms
end
local ON_COLOR, OFF_COLOR = "#FFFFFF", "#5A5A5A99"
local TOKENS = {}
for _, key in ipairs(KEYS) do TOKENS[key] = {id = "kt_saa_" .. key, icon = "kt_saa_" .. key .. "_icon"} end
local function tokenLook(key)
    local on = type(state) == "table" and type(state.kt_skill_at_arms) == "table"
        and state.kt_skill_at_arms[key] == true
    return on and ON_COLOR or OFF_COLOR, LABELS[key] .. (on and ": on" or ": off") .. " (click to switch)"
end
local function showTokens()
    for key, t in pairs(TOKENS) do
        local color, tip = tokenLook(key)
        pcall(function()
            self.UI.setAttribute(t.id, "color", color)
            self.UI.setAttribute(t.id, "tooltip", tip)
        end)
    end
end
local function weapons()
    local w = type(state) == "table" and type(state.info) == "table" and state.info.weapons
    return type(w) == "table" and w or {}
end
local function descLines()
    local lines = {}
    for line in ((self.getDescription() or "") .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
    return lines
end
local function setDesc(lines) self.setDescription(table.concat(lines, "\n")) end
local function weaponLine(lines, name)
    for i, line in ipairs(lines) do
        if line == name then return i end
    end
end
local function setWr(weapon, from, to)
    weapon.stats.WR = to
    local lines = descLines()
    local i = weaponLine(lines, weapon.name)
    if not i or not lines[i + 1] then return end
    local wr = lines[i + 2]
    local hasWr = wr and wr:sub(1, #WR_LINE) == WR_LINE
    if to == "" then
        if hasWr then table.remove(lines, i + 2) end
    elseif hasWr then
        lines[i + 2] = WR_LINE .. to
    else
        table.insert(lines, i + 2, WR_LINE .. to)
    end
    setDesc(lines)
end
local function setAtk(weapon, from, to)
    weapon.stats.ATK = to
    local lines = descLines()
    local i = weaponLine(lines, weapon.name)
    local line = i and lines[i + 1]
    if not line then return end
    local p = line:find(ATK .. tostring(from), 1, true)
    if not p then return end
    local s = p + #ATK
    lines[i + 1] = line:sub(1, s - 1) .. tostring(to) .. line:sub(s + #tostring(from))
    setDesc(lines)
end
local OPTIONS = {
    light = {
        prefix = RANGED, field = "WR", set = setWr,
        change = function(wr)
            wr = tostring(wr or "")
            if wr:find(SEVERE, 1, true) then return nil end
            return wr == "" and SEVERE or (wr .. ", " .. SEVERE)
        end,
    },
    cadia = {
        prefix = MELEE, field = "ATK", set = setAtk,
        change = function(atk)
            local n = tonumber(atk)
            if not n or n >= 4 then return nil end
            return tostring(n + 1)
        end,
    },
}
local function stale(rec, opt)
    local list = weapons()
    for i, c in pairs(rec) do
        local w = list[tonumber(i)]
        if type(w) ~= "table" or type(w.stats) ~= "table" or tostring(w.stats[opt.field] or "") ~= c.applied then
            return true
        end
    end
    return false
end
local function applyOption(saa, key)
    local opt, rec = OPTIONS[key], {}
    for i, w in ipairs(weapons()) do
        local name = type(w) == "table" and tostring(w.name or "") or ""
        if type(w) == "table" and type(w.stats) == "table" and name:sub(1, #opt.prefix) == opt.prefix then
            local orig = tostring(w.stats[opt.field] or "")
            local new = opt.change(w.stats[opt.field])
            if new then
                rec[tostring(i)] = {orig = orig, applied = new}
                opt.set(w, orig, new)
            end
        end
    end
    saa[key .. "Weapons"] = rec
end
local function removeOption(saa, key)
    local opt, rec = OPTIONS[key], saa[key .. "Weapons"]
    if type(rec) == "table" and not stale(rec, opt) then
        local list = weapons()
        for i, c in pairs(rec) do opt.set(list[tonumber(i)], c.applied, c.orig) end
    end
    saa[key .. "Weapons"] = nil
end
local function dropOldRecords(saa)
    if saa.lightBackup then
        local rec = {}
        for i, c in pairs(type(saa.lightBackup.wr) == "table" and saa.lightBackup.wr or {}) do
            rec[i] = {orig = c.orig, applied = c.applied}
        end
        saa.lightWeapons, saa.lightBackup = rec, nil
    end
end
function ktSkillAtArmsApply(params)
    if type(state) ~= "table" or type(params) ~= "table" then return false end
    local saa = skill()
    dropOldRecords(saa)
    state.kt_reposition_bonus = params.strike and 1 or nil
    for _, key in ipairs(KEYS) do
        local on = params[key] and true or false
        if OPTIONS[key] then
            if on and not saa[key] then applyOption(saa, key)
            elseif not on and saa[key] then removeOption(saa, key) end
        end
        saa[key] = on or nil
    end
    if saveState then saveState() end
    showTokens()
    return true
end
function ktSkillAtArmsState()
    local saa = skill()
    local out = {}
    for _, key in ipairs(KEYS) do out[key] = saa[key] == true end
    return out
end
function ktSkillAtArmsSet(params)
    if type(params) ~= "table" or not LABELS[params.key] then return false end
    local current = ktSkillAtArmsState()
    current[params.key] = params.on and true or false
    return ktSkillAtArmsApply(current)
end
function ktSkillAtArmsHud(params)
    if ktHud and type(params) == "table" then
        ktHud(params.color, {type = "Skill at Arms", text = params.text, seconds = 5, shared = true})
    end
end
local function toggle(pc, key)
    local on = not ktSkillAtArmsState()[key]
    ktSkillAtArmsSet({key = key, on = on})
    if ktHud then
        local notes = {}
        for _, k in ipairs(KEYS) do
            if k ~= key and skill()[k] then notes[#notes + 1] = LABELS[k] .. ": on" end
        end
        local name = (self.getName() or ""):gsub("%b[]", ""):gsub("{[^}]*}", ""):gsub("^%s*%a%s+", ""):gsub("^%s+", "")
        ktHud(pc, {type = "Skill at Arms", text = LABELS[key] .. (on and " on" or " off")
            .. (name ~= "" and (": " .. name) or ""), notes = notes, seconds = 5, shared = true})
    end
end
local previousLoad = onLoad
function onLoad(...)
    if previousLoad then previousLoad(...) end
    for _, key in ipairs(KEYS) do
        self.addContextMenuItem("Skill: " .. LABELS[key], function(pc) toggle(pc, key) end)
    end
    local saa = skill()
    dropOldRecords(saa)
    local changed = false
    for key, opt in pairs(OPTIONS) do
        local rec = saa[key .. "Weapons"]
        if saa[key] and (type(rec) ~= "table" or stale(rec, opt)) then
            applyOption(saa, key)
            changed = true
        end
    end
    if changed and saveState then saveState() end
end
function ktSaaUiClick(player, value, id)
    local color = player and player.color
    if not color then return end
    for _, key in ipairs(KEYS) do
        if id == TOKENS[key].id then return toggle(color, key) end
    end
end
local URLS = {strike = KT_SAA_STRIKE_URL, light = KT_SAA_LIGHT_URL, cadia = KT_SAA_CADIA_URL,
    ice = KT_SAA_ICE_URL}
local assets = {}
for _, key in ipairs(KEYS) do
    if type(URLS[key]) == "string" then assets[#assets + 1] = {name = TOKENS[key].icon, url = URLS[key]} end
end
if KT_UI_PARTS and #assets == #KEYS then
    table.insert(KT_UI_PARTS, {
        assets = assets,
        xml = function(xml)
            local images = {}
            for _, key in ipairs(KEYS) do
                local color, tip = tokenLook(key)
                images[#images + 1] = '<Image id="' .. TOKENS[key].id .. '" image="' .. TOKENS[key].icon
                    .. '" color="' .. color .. '" preserveAspect="true" onClick="ktSaaUiClick"'
                    .. ' tooltip="' .. tip .. '" />'
            end
            local panel = '<HorizontalLayout spacing="3" width="153" height="36" offsetXY="0 -10"'
                .. ' childForceExpandWidth="false" childAlignment="MiddleCenter">'
                .. table.concat(images) .. '</HorizontalLayout>'
            return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
                return panel .. "\n    " .. layout
            end, 1))
        end,
    })
end
end)()
-- END KT_SKILL_AT_ARMS --]=]},
    {keyword = "LEGION OF THE DAMNED", block = [=[-- START KT_PYROMORTIS --
-- VERSION 33764ff0e8d9 --
;(function()
local DMG = "[84E680]DMG[-] "
local APL = "[84E680]APL[-] [ffffff]"
local function level()
    local counter = type(state) == "table" and (state.operative_counter_pyromortis
        or (type(state.operative_counter) == "table" and tostring(state.operative_counter.name):upper()
            == "PYROMORTIS" and state.operative_counter))
    return type(counter) == "table" and tonumber(counter.current) or 0
end
local function record()
    if type(state.kt_pyromortis) ~= "table" then state.kt_pyromortis = {} end
    return state.kt_pyromortis
end
local function replaceIn(desc, prefix, old, new, after)
    local from = 1
    if after then
        local a = desc:find(after .. "\n", 1, true)
        if not a then return desc end
        from = a + #after + 1
    end
    local lineEnd = desc:find("\n", from, true) or (#desc + 1)
    local p = desc:find(prefix .. old, from, true)
    if not p or p > lineEnd then return desc end
    local s = p + #prefix
    return desc:sub(1, s - 1) .. new .. desc:sub(s + #old)
end
local function setApl(value)
    local old = tostring(state.stats.APL)
    state.stats.APL = value
    self.setDescription(replaceIn(self.getDescription() or "", APL, old, tostring(value)))
end
local function weapons()
    local w = type(state.info) == "table" and state.info.weapons
    return type(w) == "table" and w or {}
end
local function setDmg(weapon, old, new)
    weapon.stats.DMG = new
    self.setDescription(replaceIn(self.getDescription() or "", DMG, old, new, tostring(weapon.name or "")))
end
local function plusOne(dmg)
    local n, c = tostring(dmg or ""):match("^(%d+)/(%d+)$")
    if not n then return nil end
    return (tonumber(n) + 1) .. "/" .. (tonumber(c) + 1)
end
function ktPyromortisApply()
    if type(state) ~= "table" or type(state.stats) ~= "table" then return false end
    local lvl, rec, changed = level(), record(), false
    if rec.apl and state.stats.APL ~= rec.apl.applied then rec.apl = nil end
    if lvl >= 2 and not rec.apl and tonumber(state.stats.APL) and tonumber(state.stats.APL) ~= 3 then
        rec.apl = {orig = state.stats.APL, applied = 3}
        setApl(3)
        changed = true
    elseif lvl < 2 and rec.apl then
        setApl(rec.apl.orig)
        rec.apl = nil
        changed = true
    end
    local list = weapons()
    if rec.dmg then
        for i, d in pairs(rec.dmg) do
            local w = list[tonumber(i)]
            if type(w) ~= "table" or type(w.stats) ~= "table" or w.stats.DMG ~= d.applied then
                rec.dmg = nil
                break
            end
        end
    end
    if lvl >= 4 and not rec.dmg then
        rec.dmg = {}
        for i, w in ipairs(list) do
            local new = type(w) == "table" and type(w.stats) == "table" and plusOne(w.stats.DMG)
            if new then
                rec.dmg[tostring(i)] = {orig = w.stats.DMG, applied = new}
                setDmg(w, w.stats.DMG, new)
            end
        end
        changed = true
    elseif lvl < 4 and rec.dmg then
        for i, d in pairs(rec.dmg) do setDmg(list[tonumber(i)], d.applied, d.orig) end
        rec.dmg = nil
        changed = true
    end
    if changed and saveState then saveState() end
    return changed
end
local previousRefresh = refreshUI
function refreshUI(...)
    local result = previousRefresh and previousRefresh(...)
    ktPyromortisApply()
    return result
end
end)()
-- END KT_PYROMORTIS --]=]},
    {keyword = "MOUNTED", block = [=[-- START KT_EXODITE_MOUNTED --
-- VERSION 4377ed1d1c4a --
do
local TALL_IN, TOL_IN, STEP_IN = 2, 0.05, 0.5
local EQUIPMENT = { "portable barricade", "razor wire", "razorwire", "ladder", "mines" }
local function hasKeywords(...)
	local cats = type(state) == "table" and type(state.info) == "table" and state.info.categories
	local have = {}
	for _, k in ipairs(type(cats) == "table" and cats or {}) do have[tostring(k):upper()] = true end
	for _, k in ipairs({ ... }) do
		if not have[k] then return false end
	end
	return true
end
local function isEquipment(name)
	local n = tostring(name or ""):lower()
	n = n:sub((n:find("%S") or 1))
	for _, prefix in ipairs(EQUIPMENT) do
		if n:sub(1, #prefix) == prefix then return true end
	end
	return false
end
KT_SPRINT_RULES = true
KT_TARGET_COVER_RULE = true
function ktSprintRules(p)
	p = type(p) == "table" and p or {}
	local out = { extra = 0, notes = {} }
	local accessible, razor = 0, 0
	if p.kind == "leg" or p.kind == "leap" then
		if p.wall then out.blocked = p.kind == "leap" and "can't Leap through a wall" or "blocked by a wall" end
		for _, piece in ipairs(p.pieces or {}) do
			local h = tonumber(piece.height) or 0
			if piece.wall then
				out.blocked = p.kind == "leap" and "can't Leap through a wall" or "blocked by a wall"
			elseif p.kind == "leg" and piece.razor and not piece.insig and h < TALL_IN - TOL_IN then
				accessible, razor = accessible + 1, razor + 1
				if isEquipment(piece.name) then
					out.notes[#out.notes + 1] = "remove " .. tostring(piece.name) .. " from the battle (Sprint)"
				end
			elseif not piece.insig and h >= STEP_IN then
				if p.kind == "leap" then
					if h > TALL_IN + TOL_IN then out.blocked = out.blocked or "can't Leap through terrain taller than 2\"" end
				elseif h >= TALL_IN - TOL_IN then
					out.blocked = out.blocked or "can't cross terrain 2\" or taller"
				else
					accessible = accessible + 1
					if isEquipment(piece.name) then
						out.notes[#out.notes + 1] = "remove " .. tostring(piece.name) .. " from the battle (Sprint)"
					end
				end
			end
		end
		if p.kind == "leg" then accessible = accessible + (tonumber(p.access) or 0) end
		out.extra = accessible + razor
		local parts = {}
		if accessible > 0 then parts[#parts + 1] = string.format('+%d" Accessible', accessible) end
		if razor > 0 then parts[#parts + 1] = string.format('+%d" razor wire', razor) end
		out.costText = table.concat(parts, " ")
	elseif p.kind == "pivot" then
		for _, hit in ipairs(p.hits or {}) do
			if hit.wall then
				out.blocked = "can't pivot through a wall"
			elseif not hit.insig and (tonumber(hit.height) or 0) > TALL_IN + TOL_IN then
				out.blocked = out.blocked or "can't pivot through terrain taller than 2\""
			end
		end
	elseif p.kind == "end" then
		local lo, hi = tonumber(p.lo) or 0, tonumber(p.hi) or 0
		if hi > TALL_IN + TOL_IN and hi - lo < STEP_IN then
			out.blocked = "can't end on Vantage higher than 2\""
		elseif hi - lo >= STEP_IN then
			out.blocked = "can't be placed there: the base isn't level (terrain)"
		elseif p.onOperative then
			out.blocked = "can't end on another operative"
		end
	end
	return out
end
function ktTargetCover(p)
	if not hasKeywords("EXODITE DRAGON MASTER", "MOUNTED") then return { apply = false } end
	p = type(p) == "table" and p or {}
	local n = tonumber(p.rays) or 0
	local out = { apply = true, note = 'MOUNTED: only wholly intervening Heavy 2"+ terrain', ignore = {} }
	for _, piece in ipairs(p.pieces or {}) do
		if piece.cover or piece.obscures then
			local every, any, tallest = n > 0, false, 0
			for i = 1, n do
				local r = type(piece.rays) == "table" and piece.rays[i] or nil
				local h = r and tonumber(r.height) or 0
				if r and r.heavy and h > tallest then tallest = h end
				if r and r.heavy and h >= TALL_IN - TOL_IN then any = true else every = false end
			end
			local why = nil
			if piece.cover ~= "heavy" and not piece.obscures then
				why = "Light"
			elseif not any then
				why = string.format("under 2\" tall: %.1f\"", tallest)
			elseif not every then
				why = "not wholly intervening"
			end
			if why then out.ignore[#out.ignore + 1] = { key = piece.key, why = why } end
		end
	end
	return out
end
end
-- END KT_EXODITE_MOUNTED --]=]},
}

local ktFeatureBaseApply = diffAndApply
local function ktFeatureBlocks(data)
    local out = {}
    local weapons = type(data) == "table" and type(data.weapons) == "table" and data.weapons or {}
    local keywords = type(data) == "table" and type(data.keywords) == "table" and data.keywords or {}
    for _, feature in ipairs(KT_MODEL_FEATURES) do
        local needed = false
        if feature.weaponRule then
            for _, weapon in ipairs(weapons) do
                local rules = type(weapon) == "table" and type(weapon.stats) == "table" and weapon.stats.WR
                if type(rules) == "string" and rules:find(feature.weaponRule, 1, true) then needed = true end
            end
        end
        if feature.keyword then
            for _, keyword in ipairs(keywords) do
                if tostring(keyword):upper() == feature.keyword then needed = true end
            end
        end
        if needed then out[#out + 1] = feature.block end
    end
    return out
end
-- Installs (or updates) the blocks an operative needs; re-stamps keep them.
function diffAndApply(model, data, playerColor, replaceScript, modelScript)
    local blocks = ktFeatureBlocks(data)
    local script = modelScript
    if not script and type(KTUI_MODELSCRIPT) == "string" and withMovementBlock then
        script = withMovementBlock(KTUI_MODELSCRIPT)
    end
    local current = ""
    pcall(function() current = model.getLuaScript() or "" end)
    local missing = false
    for _, block in ipairs(blocks) do
        if not current:find(block, 1, true) then missing = true end
    end
    if #blocks == 0 or not script or (not missing and not replaceScript) then
        return ktFeatureBaseApply(model, data, playerColor, replaceScript, modelScript)
    end
    for _, block in ipairs(blocks) do script = script .. "\n\n" .. block end
    return ktFeatureBaseApply(model, data, playerColor, true, script)
end

NODE_COUNTER_SETUP = [====[{"goremongers": {"name": "Gore Tank", "kind": "counter"}, "exodite-dragon-masters": {"name": "Exodite Counters", "kind": "counter"}, "legion-of-the-damned": {"name": "Pyromortis Level", "kind": "counter"}, "angels-of-death": {"name": "Chapter Tactics", "select": 2, "options": [{"name": "Aggressive"}, {"name": "Dueller"}, {"name": "Resolute"}, {"name": "Stealthy"}, {"name": "Mobile"}, {"name": "Hardy"}, {"name": "Sharpshooter"}, {"name": "Siege Specialist"}], "kind": "choice"}, "chaos-cult": {"name": "Accursed Gifts", "select": 1, "applies_to": ["MUTANT", "TORMENT"], "operative_select_count": {"MUTANT": 1, "TORMENT": 2}, "options": [{"name": "Deformed Wings"}, {"name": "Fleet"}, {"name": "Chitinous"}, {"name": "Horned"}, {"name": "Sinewed"}, {"name": "Barbed"}], "kind": "choice"}, "legionaries": {"name": "Marks of Chaos", "select": 1, "per_operative": true, "options": [{"name": "Khorne", "rule": "Wrathful Onslaught"}, {"name": "Nurgle", "rule": "Disgusting Vigour"}, {"name": "Slaanesh", "rule": "Unnatural Agility"}, {"name": "Tzeentch", "rule": "Empyreal Guidance"}, {"name": "Undivided", "rule": "Vicious Reavers"}], "kind": "choice"}}]====]

function ktCommandNodeAddCounters(params)
    local findModelOnCard = function() return params.model end
    if params.team == "goremongers" then


-- ===== OPERATIVE COUNTER: GORE TANK =====

OC_NAME = "Gore Tank"
OC_INIT_VALUE = 0
OC_MIN_VAL = 0
OC_MAX_VAL = 2
OC_BLOCK_NAME = "KT_COUNTER_GORE_TANK"
OC_BLOCK = [==[
-- START KT_COUNTER_GORE_TANK --
-- Gore Tank counter: its image cycles through its states (right-click up,
-- left-click down). Adds its panel and images through the extender's KT_UI_PARTS.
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
  -- The HUD, never the chat: a counter is clicked often.
  if ktHud then ktHud(player.color, {type = "Gore Tank", text = labels[current] or "?", seconds = 3}) end
end

if KT_UI_PARTS then
  table.insert(KT_UI_PARTS, {
    assets = {
      {name="oc_asset_0", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/goremongers/tokens/goremongers-gore-tank-empty.png]=]},
      {name="oc_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/goremongers/tokens/goremongers-gore-tank-half.png]=]},
      {name="oc_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/goremongers/tokens/goremongers-gore-tank-full.png]=]},
    },
    xml = function(xml)
      local panel = '<Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="0 -10">'
        .. '<Image id="ktcnid-status-operative-counter" image="' .. getOperativeCounterImage() .. '" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter" /></Panel>'
      return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
        return panel .. "\n    " .. layout
      end, 1))
    end,
  })
end
-- END KT_COUNTER_GORE_TANK --]==]

-- A tagged block runs from its "-- START NAME" line to its "-- END NAME" line.
function ocFindMarker(s, marker, from)
    local i = from or 1
    while true do
        local a, b = s:find(marker, i, true)
        if not a then return nil end
        local c = s:sub(b + 1, b + 1)
        if c == "" or c == " " or c == "\n" or c == "\r" then return a, b end
        i = b + 1
    end
end

function ocRemoveBlock(s, name)
    while true do
        local a = ocFindMarker(s, "-- START " .. name)
        if not a then return s end
        local _, e = ocFindMarker(s, "-- END " .. name, a)
        if not e then return s:sub(1, a - 1) end
        local nl = s:find("\n", e, true)
        s = s:sub(1, a - 1) .. (nl and s:sub(nl + 1) or "")
    end
end

-- Older builds wrote counters into the extender script: a <Panel> around the
-- counter image, asset lines and helper functions between markers.
function ocStrip(s, a, b)
    while true do
        local i = s:find(a, 1, true)
        if not i then break end
        local j = s:find(b, i, true)
        if not j then return s:sub(1, i - 1) end
        s = s:sub(1, i - 1) .. s:sub(j + #b)
    end
    return s
end

function ocStripPanelById(s, id)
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

function ocStripLines(s, sub)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not line:find(sub, 1, true) then out[#out + 1] = line end
    end
    return table.concat(out, "\n")
end

function ocAppendBlock(s, block)
    return (s:gsub("%s+$", "")) .. "\n\n" .. block .. "\n"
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
    if not modelLua:find("KT_UI_PARTS", 1, true) then
        broadcastToColor("Use Load stats first: this model's script is too old for counters.", playerColor, Color.Orange)
        return
    end

    local existed = ocFindMarker(modelLua, "-- START " .. OC_BLOCK_NAME) ~= nil
        or modelLua:find('id="ktcnid-status-operative-counter"', 1, true) ~= nil

    -- Replace this counter's block, after removing a copy an older build wrote
    -- into the extender script.
    modelLua = ocRemoveBlock(modelLua, OC_BLOCK_NAME)
    modelLua = ocStripPanelById(modelLua, 'id="ktcnid-status-operative-counter"')
    modelLua = ocStripLines(modelLua, 'name="oc_asset_')
    modelLua = ocStrip(modelLua, "--OC1_HELP:START", "--OC1_HELP:END")
    modelLua = ocAppendBlock(modelLua, OC_BLOCK)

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

-- A tagged block runs from its "-- START NAME" line to its "-- END NAME" line.
function ocFindMarker(s, marker, from)
    local i = from or 1
    while true do
        local a, b = s:find(marker, i, true)
        if not a then return nil end
        local c = s:sub(b + 1, b + 1)
        if c == "" or c == " " or c == "\n" or c == "\r" then return a, b end
        i = b + 1
    end
end

function ocRemoveBlock(s, name)
    while true do
        local a = ocFindMarker(s, "-- START " .. name)
        if not a then return s end
        local _, e = ocFindMarker(s, "-- END " .. name, a)
        if not e then return s:sub(1, a - 1) end
        local nl = s:find("\n", e, true)
        s = s:sub(1, a - 1) .. (nl and s:sub(nl + 1) or "")
    end
end

-- Older builds wrote counters into the extender script: a <Panel> around the
-- counter image, asset lines and helper functions between markers.
function ocStrip(s, a, b)
    while true do
        local i = s:find(a, 1, true)
        if not i then break end
        local j = s:find(b, i, true)
        if not j then return s:sub(1, i - 1) end
        s = s:sub(1, i - 1) .. s:sub(j + #b)
    end
    return s
end

function ocStripPanelById(s, id)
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

function ocStripLines(s, sub)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not line:find(sub, 1, true) then out[#out + 1] = line end
    end
    return table.concat(out, "\n")
end

function ocAppendBlock(s, block)
    return (s:gsub("%s+$", "")) .. "\n\n" .. block .. "\n"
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
    if not modelLua:find("KT_UI_PARTS", 1, true) then
        broadcastToColor("Use Load stats first: this model's script is too old for counters.", playerColor, Color.Orange)
        return
    end
    local modelState = model.script_state or "{}"
    local okS, mState = pcall(function() return JSON.decode(modelState) end)
    if not okS or not mState then mState = {} end
    local added = {}
    local updated = false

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

    local block_movement_remaining = [==[
-- START KT_COUNTER_MOVEMENT_REMAINING --
-- Movement Remaining counter: its image cycles through its states (right-click up,
-- left-click down). Adds its panel and images through the extender's KT_UI_PARTS.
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
  -- The HUD, never the chat: a counter is clicked often.
  if ktHud then ktHud(player.color, {type = "Movement Remaining", text = labels[current] or "?", seconds = 3}) end
end

if KT_UI_PARTS then
  table.insert(KT_UI_PARTS, {
    assets = {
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
    },
    xml = function(xml)
      local panel = '<Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="-50 -10">'
        .. '<Image id="ktcnid-status-oc-movement_remaining" image="' .. getOperativeCounterImage_movement_remaining() .. '" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_movement_remaining" /></Panel>'
      return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
        return panel .. "\n    " .. layout
      end, 1))
    end,
  })
end
-- END KT_COUNTER_MOVEMENT_REMAINING --]==]

    local block_speed = [==[
-- START KT_COUNTER_SPEED --
-- Speed counter: its image cycles through its states (right-click up,
-- left-click down). Adds its panel and images through the extender's KT_UI_PARTS.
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
  -- The HUD, never the chat: a counter is clicked often.
  if ktHud then ktHud(player.color, {type = "Speed", text = labels[current] or "?", seconds = 3}) end
end

if KT_UI_PARTS then
  table.insert(KT_UI_PARTS, {
    assets = {
      {name="oc_speed_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-speed-3.png]=]},
      {name="oc_speed_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-speed-4.png]=]},
      {name="oc_speed_asset_3", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-speed-7.png]=]},
    },
    xml = function(xml)
      local panel = '<Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="0 -10">'
        .. '<Image id="ktcnid-status-oc-speed" image="' .. getOperativeCounterImage_speed() .. '" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_speed" /></Panel>'
      return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
        return panel .. "\n    " .. layout
      end, 1))
    end,
  })
end
-- END KT_COUNTER_SPEED --]==]

    local block_remaining_actions = [==[
-- START KT_COUNTER_REMAINING_ACTIONS --
-- Remaining Actions counter: its image cycles through its states (right-click up,
-- left-click down). Adds its panel and images through the extender's KT_UI_PARTS.
function getOperativeCounterImage_remaining_actions()
  if not state or not state.operative_counter_remaining_actions then return "oc_remaining_actions_asset_4" end
  local v = state.operative_counter_remaining_actions.current or 4
  local assets = {[0]="oc_remaining_actions_asset_0", [1]="oc_remaining_actions_asset_1", [2]="oc_remaining_actions_asset_2", [3]="oc_remaining_actions_asset_3", [4]="oc_remaining_actions_asset_4"}
  return assets[v] or "oc_remaining_actions_asset_4"
end

function change_operative_counter_remaining_actions(player, value, id)
  if not state.operative_counter_remaining_actions then return end
  local current = state.operative_counter_remaining_actions.current or 4
  local maxv = state.operative_counter_remaining_actions.max or 4
  local minv = state.operative_counter_remaining_actions.min or 0
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.operative_counter_remaining_actions.current = current
  if refreshUI then refreshUI() end
  local labels = {[0]="0 Actions", [1]="1 Action", [2]="2 Actions", [3]="3 Actions", [4]="4 Actions"}
  -- The HUD, never the chat: a counter is clicked often.
  if ktHud then ktHud(player.color, {type = "Remaining Actions", text = labels[current] or "?", seconds = 3}) end
end

if KT_UI_PARTS then
  table.insert(KT_UI_PARTS, {
    assets = {
      {name="oc_remaining_actions_asset_0", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-0.png]=]},
      {name="oc_remaining_actions_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-1.png]=]},
      {name="oc_remaining_actions_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-2.png]=]},
      {name="oc_remaining_actions_asset_3", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-3.png]=]},
      {name="oc_remaining_actions_asset_4", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/exodite-dragon-masters/tokens/exodite-dragon-masters-remaining-actions-4.png]=]},
    },
    xml = function(xml)
      local panel = '<Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="50 -10">'
        .. '<Image id="ktcnid-status-oc-remaining_actions" image="' .. getOperativeCounterImage_remaining_actions() .. '" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_remaining_actions" /></Panel>'
      return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
        return panel .. "\n    " .. layout
      end, 1))
    end,
  })
end
-- END KT_COUNTER_REMAINING_ACTIONS --]==]

    if counterEnabled_movement_remaining then
        block_movement_remaining = block_movement_remaining:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Movement Remaining: replace its block (and a copy an older build wrote into the script).
    if mState.operative_counter_movement_remaining ~= nil or ocFindMarker(modelLua, "-- START KT_COUNTER_MOVEMENT_REMAINING")
        or modelLua:find('id="ktcnid-status-oc-movement_remaining"', 1, true) then updated = true end
    modelLua = ocRemoveBlock(modelLua, "KT_COUNTER_MOVEMENT_REMAINING")
    modelLua = ocStripPanelById(modelLua, 'id="ktcnid-status-oc-movement_remaining"')
    modelLua = ocStripLines(modelLua, 'name="oc_movement_remaining_asset_')
    modelLua = ocStrip(modelLua, "--OC_HELP:movement_remaining:START", "--OC_HELP:movement_remaining:END")
    modelLua = ocAppendBlock(modelLua, block_movement_remaining)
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
        block_speed = block_speed:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Speed: replace its block (and a copy an older build wrote into the script).
    if mState.operative_counter_speed ~= nil or ocFindMarker(modelLua, "-- START KT_COUNTER_SPEED")
        or modelLua:find('id="ktcnid-status-oc-speed"', 1, true) then updated = true end
    modelLua = ocRemoveBlock(modelLua, "KT_COUNTER_SPEED")
    modelLua = ocStripPanelById(modelLua, 'id="ktcnid-status-oc-speed"')
    modelLua = ocStripLines(modelLua, 'name="oc_speed_asset_')
    modelLua = ocStrip(modelLua, "--OC_HELP:speed:START", "--OC_HELP:speed:END")
    modelLua = ocAppendBlock(modelLua, block_speed)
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
        block_remaining_actions = block_remaining_actions:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Remaining Actions: replace its block (and a copy an older build wrote into the script).
    if mState.operative_counter_remaining_actions ~= nil or ocFindMarker(modelLua, "-- START KT_COUNTER_REMAINING_ACTIONS")
        or modelLua:find('id="ktcnid-status-oc-remaining_actions"', 1, true) then updated = true end
    modelLua = ocRemoveBlock(modelLua, "KT_COUNTER_REMAINING_ACTIONS")
    modelLua = ocStripPanelById(modelLua, 'id="ktcnid-status-oc-remaining_actions"')
    modelLua = ocStripLines(modelLua, 'name="oc_remaining_actions_asset_')
    modelLua = ocStrip(modelLua, "--OC_HELP:remaining_actions:START", "--OC_HELP:remaining_actions:END")
    modelLua = ocAppendBlock(modelLua, block_remaining_actions)
    do
        local prev = mState.operative_counter_remaining_actions
        local cur = (prev and prev.current) or 4
        if cur < 0 then cur = 0 end
        if cur > 4 then cur = 4 end
        mState.operative_counter_remaining_actions = {name="Remaining Actions", current=cur, min=0, max=4}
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
    if params.team == "legion-of-the-damned" then


-- ===== OPERATIVE COUNTERS =====

MOC_MENU_LABEL = "Add Pyromortis Level"

-- A tagged block runs from its "-- START NAME" line to its "-- END NAME" line.
function ocFindMarker(s, marker, from)
    local i = from or 1
    while true do
        local a, b = s:find(marker, i, true)
        if not a then return nil end
        local c = s:sub(b + 1, b + 1)
        if c == "" or c == " " or c == "\n" or c == "\r" then return a, b end
        i = b + 1
    end
end

function ocRemoveBlock(s, name)
    while true do
        local a = ocFindMarker(s, "-- START " .. name)
        if not a then return s end
        local _, e = ocFindMarker(s, "-- END " .. name, a)
        if not e then return s:sub(1, a - 1) end
        local nl = s:find("\n", e, true)
        s = s:sub(1, a - 1) .. (nl and s:sub(nl + 1) or "")
    end
end

-- Older builds wrote counters into the extender script: a <Panel> around the
-- counter image, asset lines and helper functions between markers.
function ocStrip(s, a, b)
    while true do
        local i = s:find(a, 1, true)
        if not i then break end
        local j = s:find(b, i, true)
        if not j then return s:sub(1, i - 1) end
        s = s:sub(1, i - 1) .. s:sub(j + #b)
    end
    return s
end

function ocStripPanelById(s, id)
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

function ocStripLines(s, sub)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not line:find(sub, 1, true) then out[#out + 1] = line end
    end
    return table.concat(out, "\n")
end

function ocAppendBlock(s, block)
    return (s:gsub("%s+$", "")) .. "\n\n" .. block .. "\n"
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
    if not modelLua:find("KT_UI_PARTS", 1, true) then
        broadcastToColor("Use Load stats first: this model's script is too old for counters.", playerColor, Color.Orange)
        return
    end
    local modelState = model.script_state or "{}"
    local okS, mState = pcall(function() return JSON.decode(modelState) end)
    if not okS or not mState then mState = {} end
    local added = {}
    local updated = false

    local counterCount, counterPosition = 0, 0

    local counterEnabled_pyromortis = true
    for _, keyword in ipairs((mState.info or {}).categories or {}) do
        if true then counterEnabled_pyromortis = true end
    end
    if counterEnabled_pyromortis then counterCount = counterCount + 1 end

    local block_pyromortis = [==[
-- START KT_COUNTER_PYROMORTIS --
-- Pyromortis counter: its image cycles through its states (right-click up,
-- left-click down). Adds its panel and images through the extender's KT_UI_PARTS.
function getOperativeCounterImage_pyromortis()
  if not state or not state.operative_counter_pyromortis then return "oc_pyromortis_asset_1" end
  local v = state.operative_counter_pyromortis.current or 1
  local assets = {[1]="oc_pyromortis_asset_1", [2]="oc_pyromortis_asset_2", [3]="oc_pyromortis_asset_3", [4]="oc_pyromortis_asset_4"}
  return assets[v] or "oc_pyromortis_asset_1"
end

function change_operative_counter_pyromortis(player, value, id)
  if not state.operative_counter_pyromortis then return end
  local current = state.operative_counter_pyromortis.current or 1
  local maxv = state.operative_counter_pyromortis.max or 4
  local minv = state.operative_counter_pyromortis.min or 1
  local tpCap = ktCounterFollowTp_pyromortis_cap()
  if tpCap and tpCap < maxv then maxv = tpCap end
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.operative_counter_pyromortis.current = current
  if refreshUI then refreshUI() end
  local labels = {[1]="1", [2]="2", [3]="3", [4]="4"}
  -- The HUD, never the chat: a counter is clicked often.
  if ktHud then ktHud(player.color, {type = "Pyromortis", text = labels[current] or "?", seconds = 3}) end
end

function ktCounterFollowTp_pyromortis_tp()
  local board = getObjectFromGUID("339b7f")
  if board == nil then return nil end
  local ok, round = pcall(function() return board.call("getCurrentRound") end)
  if not ok or type(round) ~= "number" then return nil end
  return math.max(1, round)
end

function ktCounterFollowTp_pyromortis_cap()
  local tp = ktCounterFollowTp_pyromortis_tp()
  return tp and tp + 1
end

function ktCounterFollowTp_pyromortis()
  local counter = state and state.operative_counter_pyromortis
  if not counter then return false end
  local tp = ktCounterFollowTp_pyromortis_tp()
  if not tp or counter.tp == tp then return false end
  local bonus = 0
  for _, keyword in ipairs((state.info or {}).categories or {}) do
    if ({["SERGEANT"]=true})[tostring(keyword):upper()] then bonus = 1 end
  end
  counter.tp = tp
  counter.current = math.min(counter.max or 4, tp + bonus)
  return true
end

local ktCounterFollowTp_pyromortis_ready = KTUI_ReadyOperative
function KTUI_ReadyOperative(...)
  local changed = ktCounterFollowTp_pyromortis()
  local result = ktCounterFollowTp_pyromortis_ready and ktCounterFollowTp_pyromortis_ready(...)
  if changed and refreshUI then refreshUI() end
  return result
end

local ktCounterFollowTp_pyromortis_refresh = refreshUI
function refreshUI(...)
  ktCounterFollowTp_pyromortis()
  if ktCounterFollowTp_pyromortis_refresh then return ktCounterFollowTp_pyromortis_refresh(...) end
end

-- The turning point changes on the scoreboard, which tells no model: check it
-- every few seconds (one call to the scoreboard; the UI only on a change).
Wait.time(function()
  if ktCounterFollowTp_pyromortis() and refreshUI then refreshUI() end
end, 3, -1)

if KT_UI_PARTS then
  table.insert(KT_UI_PARTS, {
    assets = {
      {name="oc_pyromortis_asset_1", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/legion-of-the-damned/tokens/counters/pyromortis-1.png]=]},
      {name="oc_pyromortis_asset_2", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/legion-of-the-damned/tokens/counters/pyromortis-2.png]=]},
      {name="oc_pyromortis_asset_3", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/legion-of-the-damned/tokens/counters/pyromortis-3.png]=]},
      {name="oc_pyromortis_asset_4", url=[=[https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/legion-of-the-damned/tokens/counters/pyromortis-4.png]=]},
    },
    xml = function(xml)
      local panel = '<Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="0 -10">'
        .. '<Image id="ktcnid-status-oc-pyromortis" image="' .. getOperativeCounterImage_pyromortis() .. '" preserveAspect="true" rectAlignment="MiddleCenter" onClick="change_operative_counter_pyromortis" /></Panel>'
      return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
        return panel .. "\n    " .. layout
      end, 1))
    end,
  })
end
-- END KT_COUNTER_PYROMORTIS --]==]

    if counterEnabled_pyromortis then
        block_pyromortis = block_pyromortis:gsub('offsetXY="[^"]+"', 'offsetXY="' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10"', 1)
        counterPosition = counterPosition + 1
    -- Pyromortis: replace its block (and a copy an older build wrote into the script).
    if mState.operative_counter_pyromortis ~= nil or ocFindMarker(modelLua, "-- START KT_COUNTER_PYROMORTIS")
        or modelLua:find('id="ktcnid-status-oc-pyromortis"', 1, true) then updated = true end
    modelLua = ocRemoveBlock(modelLua, "KT_COUNTER_PYROMORTIS")
    modelLua = ocStripPanelById(modelLua, 'id="ktcnid-status-oc-pyromortis"')
    modelLua = ocStripLines(modelLua, 'name="oc_pyromortis_asset_')
    modelLua = ocStrip(modelLua, "--OC_HELP:pyromortis:START", "--OC_HELP:pyromortis:END")
    modelLua = ocAppendBlock(modelLua, block_pyromortis)
    do
        local prev = mState.operative_counter_pyromortis
        local cur = (prev and prev.current) or 1
        if cur < 1 then cur = 1 end
        if cur > 4 then cur = 4 end
        mState.operative_counter_pyromortis = {name="Pyromortis", current=cur, min=1, max=4}
    end
    table.insert(added, "Pyromortis")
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
