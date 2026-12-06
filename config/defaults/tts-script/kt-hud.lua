-- KT HUD: short feedback for a player at the top centre instead of the chat.
-- ktHudNotice(color, text, seconds, shared):
--   default: a tip only that player sees (its own panel, kttip_hud: one row per
--            colour with visibility = that colour), e.g. menu / button hints;
--   shared:  the shared row everyone sees, the same panel and version as the move
--            tools' readout (ktmove_hud_v3), for what a tool does on the table.
-- Every callout has the same layout (ktHudFormat):
--   {TYPE}   what the action is (Reposition, Dash, Shoot, ...), in the player colour
--   {TEXT}   the value or the instruction (2.0" / 6", Heavy cover, ...), in white
--   {NOTES}  extra lines (- Not a valid target, ...), white unless a note brings a colour
-- ktHudNotice also takes {type =, text =, notes =} for that layout.
-- Composed into the model's action buttons block and the KT nodes.
-- Wrapped in do/end: its locals don't add to the model chunk's 200-local limit.
do
local KT_HUD_VERSION = "ktmove_hud_v3"
local KT_TIP_VERSION = "kttip_hud_v1"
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

-- The private tips sit just under the first readout row, so a player's own tip
-- and readout don't overlap. Only that player sees their row.
local function ktTipXml()
	local rows = ""
	for _, c in ipairs(KT_HUD_COLORS) do
		local col = Color.fromString(c)
		local hex = col and ("#" .. col:lerp(Color.White, 0.25):toHex(false)) or "#FFFFFF"
		rows = rows .. string.format(
			'<Text id="kttip_txt_%s" visibility="%s" active="false" color="%s" fontSize="22" '
			.. 'horizontalOverflow="Wrap" verticalOverflow="Overflow" alignment="UpperCenter" '
			.. 'outline="#000000" outlineSize="2 -2" raycastTarget="false"> </Text>', c, c, hex)
	end
	return '<Panel id="kttip_hud" class="' .. KT_TIP_VERSION .. '" active="true" rectAlignment="UpperCenter" '
		.. 'width="1000" height="80" offsetXY="0 -215" color="#00000000" raycastTarget="false">'
		.. rows .. '</Panel>'
end

local function ktTipEnsure()
	local cur = ""
	pcall(function() cur = Global.UI.getXml() or "" end)
	if type(cur) ~= "string" then cur = "" end
	if cur:find(KT_TIP_VERSION, 1, true) then return false end
	pcall(function() Global.UI.setXml(cur .. ktTipXml()) end)
	return true
end

local function ktHudSet(id, text)
	pcall(function()
		Global.UI.setAttribute(id, "active", "true")
		Global.UI.setValue(id, text)
	end)
end

-- Show `text` to `color` for `seconds` (default 4): privately, or to everyone
-- when `shared`. It is only cleared when the row still shows it, so a tool's
-- readout or a newer notice that replaced it is left alone.
-- notes: strings (white) or {text =, color = "RRGGBB"}.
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

function ktHudNotice(color, text, seconds, shared)
	if type(color) ~= "string" or not Player[color] then return end
	if type(text) == "table" then
		text = ktHudFormat(color, text.type, text.text, text.notes)
	elseif type(text) == "string" then
		text = ktHudFormat(color, nil, text)
	else
		return
	end
	local id = (shared and "ktmove_txt_" or "kttip_txt_") .. color
	local created
	if shared then created = ktHudEnsure() else created = ktTipEnsure() end
	ktHudSet(id, text)
	if created then
		Wait.frames(function() ktHudSet(id, text) end, 5)
	end
	Wait.time(function()
		local ok, shown = pcall(function() return Global.UI.getValue(id) end)
		if ok and shown == text then
			pcall(function()
				Global.UI.setAttribute(id, "active", "false")
				Global.UI.setValue(id, " ")
			end)
		end
	end, seconds or 4)
end

-- Clear `color`'s private tip now (e.g. the step it described is done).
function ktHudClear(color)
	if type(color) ~= "string" then return end
	pcall(function()
		Global.UI.setAttribute("kttip_txt_" .. color, "active", "false")
		Global.UI.setValue("kttip_txt_" .. color, " ")
	end)
end
end
