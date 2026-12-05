KT_MODELSCRIPT_VERSION = "a807cc05f42d"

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
local function ktHudSet(color, text)
	pcall(function()
		Global.UI.setAttribute("ktmove_txt_" .. color, "active", "true")
		Global.UI.setValue("ktmove_txt_" .. color, text)
	end)
end
function ktHudNotice(color, text, seconds)
	if type(color) ~= "string" or not Player[color] or type(text) ~= "string" then return end
	local created = ktHudEnsure()
	ktHudSet(color, text)
	if created then
		Wait.frames(function() ktHudSet(color, text) end, 5)
	end
	Wait.time(function()
		local ok, shown = pcall(function() return Global.UI.getValue("ktmove_txt_" .. color) end)
		if ok and shown == text then
			pcall(function()
				Global.UI.setAttribute("ktmove_txt_" .. color, "active", "false")
				Global.UI.setValue("ktmove_txt_" .. color, " ")
			end)
		end
	end, seconds or 4)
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
		ktHudNotice(color, "This operative has no movement actions.")
		return
	end
	local mode = currentMode()
	if value == "-2" then
		local nextMode = list[1]
		for i, m in ipairs(list) do
			if m == mode then nextMode = list[i % #list + 1] end
		end
		setMode(nextMode)
		ktHudNotice(color, (nextMode.label or nextMode.name) .. "  (left-click to start)", 3)
		return
	end
	if type(KT_MOVE_START) ~= "function" then
		ktHudNotice(color, "This operative has no movement actions.")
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
			ktHudNotice(color, "No datacard manager on this table.")
			return false
		end
		manager.call("onOperativeRandomize", { self, color })
		ktHudNotice(color, "Select a weapon from the datacard to prepare attack dice", 6)
		return false
	end
	if type(KT_ATTACK_START) == "function" then
		KT_ATTACK_START(color)
	elseif type(agregaCono) == "function" then
		agregaCono()
		ktHudNotice(color, "Hover the cone and press 1, then pick up the target", 6)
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
