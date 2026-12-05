-- KT HUD: short feedback for a player in the shared top-centre HUD (one text
-- row per player colour, in that colour) instead of the chat. Same layout and
-- version as the move tools' HUD (ktmove_hud_v3), so all tools share one panel.
-- Composed into the model's action buttons block and the KT Targeting node.
-- Wrapped in do/end: its locals don't add to the model chunk's 200-local limit.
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

-- Returns true when it had to add the HUD (its XML loads a few frames later).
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

-- Show `text` to `color` for `seconds` (default 4). It is only cleared when the
-- row still shows it, so a tool's readout that replaced it is left alone.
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
