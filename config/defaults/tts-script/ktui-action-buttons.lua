-- KT action buttons: the Move and Attack buttons on the operative's UI, designed
-- by xSpaghettyx (KT24 table owner) and added through the KT_UI_PARTS hook, so the
-- extender base stays as published. Text goes to the top-centre HUD (kt-hud.lua),
-- never to the chat.
--
-- Move: left-click starts the shown movement action, right-click cycles them.
-- The actions come from whichever movement block the model carries:
--   KT_MOVE_MODES = { {name=, label=, icon=}, ... }
--   KT_MOVE_START = function(color, name) ... end
-- (move tool / Move node connector: Reposition, Dash, Charge; MOUNTED operatives'
-- Sprint tool: Sprint, Turn, Leap). The last block to set them wins.
-- Attack: left-click starts targeting through KT_ATTACK_START (the KT_TOOLS
-- connector: the Targeting node; the own targeting lines block: the model's own
-- cone), right-click opens the datacard to pick a weapon (table manager efa3fe,
-- onOperativeRandomize).

-- START KT_ACTION_BUTTONS --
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

-- Replaces the injured marker with the two buttons (Spaghetty's layout). A hidden,
-- zero-size element keeps its id, so the base's UI.show/hide calls still find it.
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
		ktHud(color, {type = nextMode.label or nextMode.name, text = "Left-click to start", seconds = 3})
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

-- The icons are new custom assets: TTS shows them as white squares until they
-- have downloaded, and only draws them on the next UI rebuild. Redraw once right
-- after loading and again once they are in (this also fixes counter images).
local actionButtonsLoad = onLoad
function onLoad(...)
	if actionButtonsLoad then actionButtonsLoad(...) end
	if state then state.move_action = nil end
	Wait.frames(function() if refreshUI then refreshUI() end end, 3)
	Wait.time(function() if refreshUI then refreshUI() end end, 2)
end
end)()
-- END KT_ACTION_BUTTONS --
