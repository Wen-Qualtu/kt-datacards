-- KT HUD: all feedback for players at the top centre, instead of the chat.
-- One entry point, ktHud(color, callout), decides what is shown and to whom:
--   callout = {
--     type    = what the action is (Reposition, Dash, Shoot, ...): player colour
--     text    = the value or instruction (2.0" / 6", Heavy cover, ...): white
--     notes   = extra lines: strings (white) or {text =, color = "RRGGBB"}
--     shared  = true: everyone sees it (the shared row, same panel and version as
--               the move tools' readout, ktmove_hud_v3), for what a tool does on
--               the table. Default: only that player (own panel kttip_hud, one row
--               per colour with visibility = that colour), e.g. menu / button hints.
--     seconds = clear it after this long; nil = it stays until ktHudHide (readouts).
--   }
-- ktHudHide(color, shared) clears that player's row. ktHudFormat only builds the
-- text; ktHudNotice / ktHudClear are the older names (still called by the cards'
-- per-model tools).
-- Composed into the model's action buttons block, the KT nodes and the cone.
-- Wrapped in do/end: its locals don't add to the model chunk's 200-local limit.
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

-- The private tips look and sit exactly like the shared readout (same place,
-- size and font), in their own panel whose rows only their player sees.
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

-- Adds the tip panel, replacing an older one (its rows are Text only, so it ends
-- at the first closing Panel tag).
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

-- Per script: the panels this script made sure of, and the text it last sent to
-- each row. Global UI changes go to every client, so an unchanged text (readouts
-- run every tick) isn't sent again; reading the whole Global XML each time is
-- avoided too.
local ktHudReady = {}
local ktHudSent = {}

-- The {TYPE} / {TEXT} / {NOTES} text of a callout.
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
	-- Readouts (no seconds) run every tick: only send a changed text. Timed
	-- callouts are always sent (another script may have used the row since).
	if callout.seconds or ktHudSent[id] ~= text then
		ktHudSent[id] = text
		ktHudSet(id, text)
		-- A new panel's XML loads a few frames later: send the text again then.
		if created then
			Wait.frames(function() if ktHudSent[id] == text then ktHudSet(id, text) end end, 5)
		end
	end
	if callout.seconds then
		-- Only cleared while the row still shows it: a readout or a newer
		-- callout that replaced it is left alone.
		Wait.time(function()
			local ok, shown = pcall(function() return Global.UI.getValue(id) end)
			if ok and shown == text then ktHudHide(color, shared) end
		end, callout.seconds)
	end
end

-- Older names, kept for the cards' per-model tools.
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
