-- KT_SHARED_ROLE move --
KT_MODE_ICONS = {
  Sprint = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/output/_generic-tts-objects/icons/sprint.png?v=94ee7a29",
  Turn = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/output/_generic-tts-objects/icons/turn.png?v=30382907",
  Leap = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/main/output/_generic-tts-objects/icons/leap.png?v=6e364cb4",
}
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

function ktNewSprintSession(self, bridge)
local MAX_INCHES     = 9
local MAX_PIVOT_DEG  = 45
local MAX_BACK_INCHES = 3
local UNITS_PER_INCH = 1
local CATCHER = { tag = "KTSharedMoveCatcher", owner = bridge.host, click = "KTSharedMoveUIClick", id = "ktShared_" .. bridge.token .. "_", pending = bridge.pending }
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
		bridge.notice = { line = line, t = os.clock() + 6 }
	elseif ktHud then
		ktHud(pc, { type = turnOnly and "Turn" or (phase == PHASE_LEAP and "Leap" or "Sprint"), notes = { line }, seconds = 4 })
	else
		Player[pc].broadcast(text, c)
	end
end
local function setActiveSprint(pc, on)
	if not on then bridge.release() end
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
local TERRAIN_HELPERS = bridge.terrain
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
	bridge.lines(lines)
end
local function clearPreview() bridge.lines({}) end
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
	local note = bridge.notice
	if note and os.clock() >= note.t then
		bridge.notice = nil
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
	bridge.notice = nil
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
		if b.click_function == "KTSharedMoveCatcherClick" then idx[#idx + 1] = b.index end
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
		if b.click_function == "KTSharedMoveCatcherClick" then
			self.editButton({ index = b.index, position = pos, tooltip = catcherTooltip })
			return
		end
	end
	local sc   = self.getScale()
	local span = CURSOR_CATCHER_IN * CATCHER_UNITS_PER_IN
	self.createButton({
		click_function = "KTSharedMoveCatcherClick",
		function_owner = bridge.host,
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

local function abortSession()
	if phase ~= PHASE_IDLE then
		stopLoop()
		clearPreview()
		removeCatcher()
		destroyDistText()
		phase = PHASE_IDLE
		setActiveSprint(controlColor, false)
		controlColor = nil
		history = {}
	end
	bridge.release()
end

local function driving(pc)
	return phase ~= PHASE_IDLE and (not controlColor or pc == controlColor)
end

return {
	start = function(color, action)
		if action == "turn" then beginTurn(color)
		elseif action == "leap" then beginLeap(color)
		else beginSprint(color) end
	end,
	click = function(pc, alt)
		if not driving(pc) then return end
		if alt then stepBack(pc) else advance(pc) end
	end,
	digit = function(pc, number)
		if not driving(pc) then return false end
		return handleDigit(pc, number) ~= false
	end,
	abort = abortSession,
	cancel = function(pc) if driving(pc) then cancelSprint(pc) end end,
	finish = function(pc) if driving(pc) then handleDigit(pc, 9) end end,
}
end

;(function()
local host = self
local byColor, byGuid, lineSets, pendingHelpers = {}, {}, {}, {}
local serial = 0
local edgeShared = {sliceStart = 0, running = false}
local function publishLines()
 local all = {}
 for _, lines in pairs(lineSets) do
  for _, line in ipairs(lines) do all[#all + 1] = line end
 end
 Global.setVectorLines(all)
end
local PATH_LIFTS_IN   = { 0.1, 0.5 }
local TOP_PROBE_IN    = 12
local OPENING_NAMES   = { "open door", "breached wall", "open hatchway" }
local WALL_NAMES      = { "closed door", "breachable wall", "closed hatchway", "hatchway closed" }
local PATH_IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
                            Dice = true, Tile = true }
local PATH_IGNORE_TAGS  = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective", "KTMoveCatcher", "KTSprintCatcher", "KTSharedMoveCatcher" }
local PATH_BOARD_MIN_SIDE = 12
local CLIMB_IGNORE_IN = 0.25
local function newTerrain(ignore)
local T = { PATH_LIFTS_IN = PATH_LIFTS_IN }
local function toUnits(inches) return inches end
local function isPathTerrain(obj)
	if obj == nil or ignore(obj) then return false end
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
T.openings, T.openingKeys = openings, openingKeys
local function guidKey(obj)
	local ok, g = pcall(function() return obj.getGUID() end)
	return (ok and g) or tostring(obj)
end
local function scanOpenings()
	for k in pairs(openings) do openings[k] = nil end
	for k in pairs(openingKeys) do openingKeys[k] = nil end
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
					p = { top = top, insig = isInsignificant(obj), razor = isRazorWire(obj), obj = obj }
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
local FLOOR_TYPES = { Surface = true, Board = true, Tile = true }
local function isFloor(obj)
	if obj == nil then return true end
	if not FLOOR_TYPES[obj.type] then return false end
	if obj.type == "Surface" then return true end
	local ok, b = pcall(obj.getBoundsNormalized)
	return ok and b and math.min(b.size.x, b.size.z) >= PATH_BOARD_MIN_SIDE
end
local function surface(x, z, fromY, maxY)
	local hits = Physics.cast({ origin = { x = x, y = fromY, z = z },
		direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(40) })
	local top, floor = nil, nil
	for _, h in ipairs(hits or {}) do
		local obj = h.hit_object
		if h.point and not ignore(obj) and (maxY == nil or h.point.y <= maxY) then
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
T.isPathTerrain, T.samePiece, T.topOf, T.nameStarts, T.firstLine = isPathTerrain, samePiece, topOf, nameStarts, firstLine
T.toLocalFrame, T.guidKey, T.scanOpenings, T.isInsignificant = toLocalFrame, guidKey, scanOpenings, isInsignificant
T.isRazorWire, T.isWall, T.lineTerrain, T.isFloor, T.surface = isRazorWire, isWall, lineTerrain, isFloor, surface
T.crossOpenings, T.Doors = crossOpenings, Doors
return T
end
local function newSession(self, bridge)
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
local CATCHER_HELPER_TAG   = "KTSharedMoveCatcher"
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
local CLIMB_MIN_COST  = 2
local DROP_FREE_IN    = 2
local ACCESS_COST     = 1
local RAZOR_WIRE_COST = 1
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
	if not (pc and Player[pc]) then return end
	local c = col or { 1, 1, 1 }
	local line = string.format("<color=#%02X%02X%02X>%s</color>",
		math.floor((c.r or c[1] or 1) * 255), math.floor((c.g or c[2] or 1) * 255),
		math.floor((c.b or c[3] or 1) * 255), text)
	if phase ~= PHASE_IDLE and pc == controlColor and bridge.hudBase and bridge.hudShow then
		bridge.notice = { line = line, t = os.clock() + 4 }
		bridge.hudShow(pc, bridge.hudBase)
		Wait.time(function()
			if phase ~= PHASE_IDLE and controlColor and bridge.hudBase then
				bridge.hudShow(controlColor, bridge.hudBase)
			end
		end, 4.1)
		return
	end
	ktHud(pc, { type = bridge.kind and bridge.kind() or "Move", notes = { line }, shared = true, seconds = 4 })
end
local function setActiveMove(pc, on)
	if not pc then return end
	local key = "KT_SHARED_MOVE_ACTIVE_" .. pc
	local owner = bridge.host.getGUID() .. ":" .. self.getGUID()
	if on then
		Global.setVar(key, owner)
	elseif Global.getVar(key) == owner then
		Global.setVar(key, "")
	end
end
local function fromModelState(obj, read)
	local ok, live = pcall(function() return obj.getTable("state") end)
	if ok and type(live) == "table" then
		local a, b = read(live)
		if a ~= nil then return a, b end
	end
	local ss = obj.script_state
	if type(ss) ~= "string" or ss == "" then return nil end
	local dok, saved = pcall(function() return JSON.decode(ss) end)
	if dok and type(saved) == "table" then return read(saved) end
	return nil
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
	local data = fromModelState(self, function(d)
		if type(d.base) == "table" then
			local bx, bz = tonumber(d.base.x), tonumber(d.base.z)
			if bx and bx > 0 and bz and bz > 0 then return d end
		end
	end)
	if data then
		BASE_MM_WIDE, BASE_MM_LONG = tonumber(data.base.x), tonumber(data.base.z)
		facingOffset = KTUI_FACING_OFFSET + (tonumber(data.kt_front) or 0)
		return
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
	local stateMove = fromModelState(self, function(d)
		if type(d.stats) ~= "table" then return nil end
		local v = d.stats.Move or d.stats.MOVE or d.stats.M
		local n = v and tonumber(tostring(v):match("%d+%.?%d*"))
		if n and n > 0 then return n end
	end)
	if stateMove then return stateMove end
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
	local s = fromModelState(self, function(d)
		if type(d.stats) == "table" and tonumber(d.wounds) ~= nil
			and tonumber(d.stats.Wounds or d.stats.W) ~= nil then return d end
	end)
	if type(s) ~= "table" then return 0 end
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
		if h.hit_object ~= self and h.hit_object ~= bridge.host and h.hit_object ~= catcherHelper and h.point then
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
local T = bridge.terrain(function(o) return o == self or o == bridge.host or o == catcherHelper or Ladders.isLadder(o) end)
local isPathTerrain, topOf, nameStarts, firstLine, toLocalFrame = T.isPathTerrain, T.topOf, T.nameStarts, T.firstLine, T.toLocalFrame
local openings, openingKeys, guidKey, scanOpenings = T.openings, T.openingKeys, T.guidKey, T.scanOpenings
local isInsignificant, isRazorWire, isWall, lineTerrain = T.isInsignificant, T.isRazorWire, T.isWall, T.lineTerrain
local crossOpenings, Doors = T.crossOpenings, T.Doors
local Rules = (function()
	local R = {}
	R.STEP_IGNORE_IN     = 0.5
	local JUMP_MIN_HEIGHT_IN = 2.1
	local JUMP_MAX_GAP_IN    = 4.05
	R.JUMP_IGNORE_IN     = 1
	local GAP_SAMPLE_IN      = 0.2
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
			if h.point and h.hit_object ~= self and h.hit_object ~= bridge.host and h.hit_object ~= catcherHelper
				and (best == nil or h.point.y > best) then
				best, under = h.point.y, h.hit_object
			end
		end
		return under
	end
	local isFloor, surface = T.isFloor, T.surface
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
	local owned = fromModelState(obj, function(d)
		if d.owner ~= nil and d.owner ~= "" then return d end
	end)
	if owned then return tostring(owned.owner), owned end
	return nil, fromModelState(obj, function(d) return d end)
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
	local myNpo = self.hasTag and self.hasTag("NPO") or false
	local mine, myData = ownerOf(self)
	if mine == nil and not myNpo and pc and Player[pc] and Player[pc].steam_id then mine = tostring(Player[pc].steam_id) end
	local myTeam = teamOf(myData)
	for _, obj in ipairs(getAllObjects() or {}) do
		if obj ~= self and obj ~= bridge.host and obj.hasTag and obj.hasTag("KTUIMini") then
			local owner, data = ownerOf(obj)
			local team = teamOf(data)
			local enemy
			local npo = obj.hasTag("NPO")
			if myNpo or npo then
				enemy = myNpo ~= npo
			elseif myTeam and team and team ~= myTeam then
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
	local job, insigCache = nil, {}
	local shared = bridge.edges
	local function yield()
		if shared.running and os.clock() - shared.sliceStart > SLICE_SEC then coroutine.yield() end
	end
	local function surfaces(x, z, fromY)
		local hits = Physics.cast({ origin = { x = x, y = fromY, z = z }, direction = { 0, -1, 0 },
			type = 1, max_distance = toUnits(60) })
		local out = {}
		for _, h in ipairs(hits or {}) do
			local o = h.hit_object
			if h.point and o ~= nil and o ~= self and o ~= bridge.host and o ~= catcherHelper then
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
			if ob ~= nil and ob ~= self and ob ~= bridge.host and (ob.type == "Board" or ob.type == "Tile") and ob.getBounds then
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
		if shared.cache and shared.cache.sig == sig then
			L.lines, L.busy, job = shared.cache.lines, false, nil
			return
		end
		local text = Global.getVar("KT_MOVE_EDGES")
		if type(text) == "string" and Global.getVar("KT_MOVE_EDGES_SIG") == sig then
			shared.cache = { sig = sig, lines = decode(text) }
			L.lines, L.busy, job = shared.cache.lines, false, nil
			return
		end
		L.lines, L.busy, L.sig = nil, true, sig
		if shared.job and shared.jobSig == sig and coroutine.status(shared.job) ~= "dead" then
			job = shared.job
			return
		end
		local origin = { x = o.x, y = o.y, z = o.z }
		job = coroutine.create(function() return compute(origin, rect) end)
		shared.job, shared.jobSig = job, sig
	end
	function L.step()
		if not job then return false end
		shared.sliceStart, shared.running = os.clock(), true
		local ok, lines = coroutine.resume(job)
		shared.running = false
		if ok and coroutine.status(job) ~= "dead" then return false end
		if shared.job == job then shared.job, shared.jobSig = nil, nil end
		job, L.busy, L.lines = nil, false, ok and lines or nil
		if ok then
			shared.cache = { sig = L.sig, lines = lines }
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
	bridge.lines(lines)
end
local function clearPreview() bridge.lines({}) end
local HUD_WARN_HEX = "FF9F1A"
local function ensureHud()
	if ktHudEnsureShared then ktHudEnsureShared() end
end
bridge.kind = function()
	if chargeMode then return "Charge" end
	if dashMode then return "Dash" end
	if autoMode and fallbackMode then return "Fall Back" end
	return "Reposition"
end
local function hudShow(color, text)
	if not color then return end
	text = text or " "
	bridge.hudBase = text
	local note = bridge.notice
	if note and os.clock() >= note.t then
		bridge.notice = nil
		note = nil
	end
	ktHud(color, { type = bridge.kind(), text = text, notes = note and { note.line }, shared = true })
end
bridge.hudShow = hudShow
local function hudHide(color)
	hudText = nil
	bridge.hudBase, bridge.notice = nil, nil
	if color then ktHudHide(color, true) end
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
	readoutText = (autoMode and "" or "[FREE] ") .. string.format('%.1f" / %d"', liveTotal, maxInches())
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
	loopHandle = Wait.time(function()
		local ok, err = pcall(tick)
		if not ok then bridge.fail(err) end
	end, 1 / PREVIEW_HZ, -1)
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
		if b.click_function == "KTSharedMoveCatcherClick" or b.click_function == "KTSharedMoveFollowerClick" then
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
		click_function = "KTSharedMoveCatcherClick",
		function_owner = bridge.host,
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
			'<Panel id="ktShared_%s_%d" visibility="%s" color="%s" raycastTarget="true" '
			.. 'width="%d" height="%d" position="0 %.1f %.1f" rotation="0 0 0" scale="%.4f %.4f %.4f" '
			.. 'onClick="%s/KTSharedMoveUIClick" tooltip="%s"></Panel>',
			bridge.token, i, controlColor or "", col,
			math.floor(toUnits(s.width) * u + 0.5), math.floor(toUnits(s.depth) * u + 0.5),
			toUnits(s.z) * u * inv, lift, inv, inv, inv, bridge.host.getGUID(),
			(CATCHER_TOOLTIP:gsub('"', "&quot;"):gsub("\n", "&#10;")))
	end
	return table.concat(parts)
end
local function destroyOwnHelpers()
 local ok, list = pcall(getObjectsWithTag, CATCHER_HELPER_TAG)
 if not ok or type(list) ~= "table" then return end
 local memo = bridge.host.getGUID() .. ":" .. self.getGUID()
 for _, o in ipairs(list) do
  if o and o ~= catcherHelper and o.getMemo() == memo then o.destruct() end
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
	bridge.pending(true)
	local okSpawn, spawnError = pcall(spawnObjectData, {
		data = {
			Name      = "BlockSquare",
			Transform = { posX = pos[1], posY = pos[2], posZ = pos[3], rotX = 0, rotY = 0, rotZ = 0,
			              scaleX = s, scaleY = s, scaleZ = s },
			Nickname  = "KT move catcher",
			Memo      = bridge.host.getGUID() .. ":" .. self.getGUID(),
			Tags      = { CATCHER_HELPER_TAG },
			Locked    = true,
			Tooltip   = false,
			DragSelectable = false,
		},
		callback_function = function(o)
			bridge.pending(false)
			catcherSpawning = false
			if not catcherActive or not curPos then o.destruct(); return end
			local ok, err = pcall(function()
			o.setLock(true)
			local debug = catcherDebug()
			o.interactable = (Global.getVar("KT_MOVE_HELPER_INTERACTABLE") == true)
			o.setColorTint(debug and { 1, 0.1, 0.1, 0.8 } or { 0, 0, 0, 0 })
			o.setName("KT move catcher")
			o.setMemo(bridge.host.getGUID() .. ":" .. self.getGUID())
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
			end)
			if not ok then
				pcall(function() o.destruct() end)
				bridge.fail(err)
			end
		end,
	})
	if not okSpawn then
		bridge.pending(false)
		catcherSpawning = false
		error(spawnError)
	end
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
		if b.click_function == "KTSharedMoveFollowerClick" then return b.index end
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
		click_function = "KTSharedMoveFollowerClick",
		function_owner = bridge.host,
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
	pcall(clearFollower)
	if catcherHelper ~= nil then pcall(function() catcherHelper.destruct() end) end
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
			if o ~= self and o ~= bridge.host and o ~= catcherHelper and h.point and h.point.y > best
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
	bridge.release()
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
	bridge.release()
end
local function abortMove()
	pcall(stopLoop)
	pcall(clearPreview)
	pcall(removeCatcher)
	pcall(hudHide, controlColor)
	pcall(setActiveMove, controlColor, false)
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
	bridge.release()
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
	if mode == nil and forcedBase == nil and not fallbackMode then
		local bonus = fromModelState(self, function(d) return tonumber(d.kt_reposition_bonus) end)
		if bonus and bonus > 0 then baseMove = baseMove + bonus end
	end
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
return {
 start = function(color, action)
  if action == "dash" then beginMove(color, DASH_INCHES)
  elseif action == "charge" then beginMove(color, nil, "charge")
  else beginMove(color) end
 end,
 click = function(pc, alt)
  if phase ~= PHASE_MOVE or pc ~= controlColor then return end
  if alt then stepBack(pc); return end
  local now = os.clock()
  if now - lastLeftClickAt < CLICK_DEBOUNCE_SEC then return end
  lastLeftClickAt = now
  advance(pc)
 end,
 digit = function(pc, number) return handleDigit(pc, number) end,
 abort = function() if phase ~= PHASE_IDLE then abortMove() else bridge.release() end end,
 cancel = function(pc) if phase ~= PHASE_IDLE and pc == controlColor then cancelMove(pc) end end,
 finish = function(pc) if phase ~= PHASE_IDLE and pc == controlColor then finishNow(pc) end end,
 plus = function(pc) if phase ~= PHASE_IDLE and pc == controlColor then adjustQueue = adjustQueue + 1 end end,
 minus = function(pc) if phase ~= PHASE_IDLE and pc == controlColor then adjustQueue = adjustQueue - 1 end end,
 toggle = function(pc) if phase ~= PHASE_IDLE and pc == controlColor then toggleAutoMode(pc) end end,
}
end
function sharedModeIcons()
 return KT_MODE_ICONS or {}
end
local MOVE_MODES = {
 {name = "Reposition", label = "Reposition / Fall Back", item = "Move", icon = "Reposition_Icon", action = "move"},
 {name = "Dash", icon = "Dash_Icon", action = "dash"},
 {name = "Charge", icon = "Charge_Icon", action = "charge"},
}
local MOUNTED_MODES = {
 {name = "Sprint", icon = "KT_Sprint_Icon", base = "Reposition_Icon", action = "sprint"},
 {name = "Turn", icon = "KT_Turn_Icon", base = "Dash_Icon", action = "turn"},
 {name = "Leap", icon = "KT_Leap_Icon", base = "Charge_Icon", action = "leap"},
}
local function modelIsMounted(model)
 local data
 pcall(function() data = model.getTable("state") end)
 if type(data) ~= "table" then
  pcall(function() data = JSON.decode(model.script_state or "") end)
 end
 local cats = type(data) == "table" and type(data.info) == "table" and data.info.categories
 for _, keyword in ipairs(type(cats) == "table" and cats or {}) do
  if tostring(keyword):upper() == "MOUNTED" then return true end
 end
 return false
end
function sharedMoveModes(params)
 local model = params and getObjectFromGUID(params.guid or "")
 if not model then return {} end
 local out = {}
 for _, mode in ipairs(modelIsMounted(model) and MOUNTED_MODES or MOVE_MODES) do
  local url = KT_MODE_ICONS and KT_MODE_ICONS[mode.name] or nil
  out[#out + 1] = {name = mode.name, label = mode.label or mode.name, item = mode.item or mode.name,
   icon = (url or not mode.base) and mode.icon or mode.base, action = mode.action, url = url}
 end
 return out
end
function sharedStartMove(params)
 params = params or {}
 if type(sharedCheckOnFirstUse) == "function" then pcall(sharedCheckOnFirstUse) end
 local guid, color, action = params.guid, params.color, params.action or "move"
 if type(guid) ~= "string" or guid == "" or type(color) ~= "string" or not Player[color] then
  return false, "guid and player color required"
 end
 if action ~= "move" and action ~= "dash" and action ~= "charge"
   and action ~= "sprint" and action ~= "turn" and action ~= "leap" then
  return false, "unknown action"
 end
 local existing = Global.getVar("KT_MOVE_ACTIVE_" .. color)
 local shared = Global.getVar("KT_SHARED_MOVE_ACTIVE_" .. color)
 if byColor[color] or byGuid[guid] or (type(existing) == "string" and existing ~= "")
   or (type(shared) == "string" and shared ~= "") then
  return false, "player or model already moving"
 end
 for _, other in ipairs({"White","Brown","Red","Orange","Yellow","Green","Teal","Blue","Purple","Pink"}) do
  local production = Global.getVar("KT_MOVE_ACTIVE_" .. other)
  local experimental = Global.getVar("KT_SHARED_MOVE_ACTIVE_" .. other)
  if production == guid or (type(experimental) == "string" and experimental:match(":([^:]+)$") == guid) then
   return false, "model already moving"
  end
 end
 local model = getObjectFromGUID(guid)
 if not model then return false, "model not found" end
 serial = serial + 1
 local rec = {guid=guid, color=color, token=tostring(serial)}
 local bridge = {host=host, token=rec.token, terrain=newTerrain}
 bridge.edges = edgeShared
 bridge.pending = function(waiting) pendingHelpers[rec] = waiting or nil end
 bridge.lines = function(lines)
  lineSets[rec] = lines
  publishLines()
 end
 bridge.release = function()
  local key = "KT_SHARED_MOVE_ACTIVE_" .. color
  if Global.getVar(key) == host.getGUID() .. ":" .. guid then Global.setVar(key, "") end
  if byColor[color] == rec then byColor[color] = nil end
  if byGuid[guid] == rec then byGuid[guid] = nil end
  lineSets[rec] = nil
  pcall(publishLines)
 end
 rec.release = bridge.release
 bridge.fail = function(err)
  print("KT shared move error: " .. tostring(err))
  local ok = pcall(function() rec.session.abort() end)
  if not ok then bridge.release() end
 end
 rec.run = function(fn, ...)
  local ok, result = pcall(fn, ...)
  if not ok then bridge.fail(result); return false, nil end
  return true, result
 end
 local sprinting = action == "sprint" or action == "turn" or action == "leap"
 rec.session = (sprinting and ktNewSprintSession or newSession)(model, bridge)
 byColor[color], byGuid[guid] = rec, rec
 local ok, err = pcall(rec.session.start, color, action)
 if not ok then bridge.fail(err); return false, tostring(err) end
 return true
end
function sharedModelEvent(params)
 params = params or {}
 local rec = byGuid[params.guid]
 if not rec then return false end
 local event, color = params.event, params.color
 if event == "pickup" or event == "destroy" then
  return rec.run(rec.session.abort)
 end
 if color ~= rec.color then return false end
 local fn = rec.session[event]
 if event == "number" or event == "scripting" then
  if type(params.number) ~= "number" then return false end
  local ok, handled = rec.run(rec.session.digit, color, event == "scripting" and params.number == 10 and 0 or params.number)
  return ok and handled or false
 end
 if event == "click" then return rec.run(rec.session.click, color, params.alt == true) end
 if (event == "cancel" or event == "finish" or event == "plus" or event == "minus" or event == "toggle") and fn then
  return rec.run(fn, color)
 end
 return false
end
function KTSharedMoveCatcherClick(obj, color, alt)
 local rec = byColor[color]
 if rec and obj and obj.getGUID() == rec.guid then rec.run(rec.session.click, color, alt) end
end
function KTSharedMoveFollowerClick(obj, color, alt) KTSharedMoveCatcherClick(obj, color, alt) end
function KTSharedMoveUIClick(player, mouseButton, id)
 local color = player and player.color
 local rec = color and byColor[color]
 if not rec or type(id) ~= "string" or id:sub(1, #( "ktShared_" .. rec.token .. "_")) ~= "ktShared_" .. rec.token .. "_" then return end
 if mouseButton == "-1" or mouseButton == "-2" then rec.run(rec.session.click, color, mouseButton == "-2") end
end
function sharedObjectPickup(color, obj)
 if obj then return sharedModelEvent({guid=obj.getGUID(), color=color, event="pickup"}) end
end
function sharedObjectDestroy(obj)
 if obj then return sharedModelEvent({guid=obj.getGUID(), event="destroy"}) end
end
function sharedScriptingButtonDown(index, color)
 local rec = byColor[color]
 if rec then return sharedModelEvent({guid=rec.guid, color=color, event="scripting", number=index}) end
end
function sharedMoveInit()
 if next(byColor) then return false end
 host.setVectorLines({})
 local prefix = host.getGUID() .. ":"
 for _, color in ipairs({"White","Brown","Red","Orange","Yellow","Green","Teal","Blue","Purple","Pink"}) do
  local key = "KT_SHARED_MOVE_ACTIVE_" .. color
  local owner = Global.getVar(key)
  if type(owner) == "string" and owner:sub(1, #prefix) == prefix then
   local model = getObjectFromGUID(owner:sub(#prefix + 1))
   if model then
    local indices = {}
    for _, button in ipairs(model.getButtons() or {}) do
     if button.click_function == "KTSharedMoveCatcherClick" or button.click_function == "KTSharedMoveFollowerClick" then
      indices[#indices + 1] = button.index
     end
    end
    table.sort(indices, function(a, b) return a > b end)
    for _, index in ipairs(indices) do model.removeButton(index) end
   end
   Global.setVar(key, "")
   ktHudHide(color, true)
  end
 end
 local ok, helpers = pcall(getObjectsWithTag, "KTSharedMoveCatcher")
 if ok and type(helpers) == "table" then
  for _, helper in ipairs(helpers) do
   local memo = helper.getMemo()
   if type(memo) == "string" and memo:sub(1, #prefix) == prefix then helper.destruct() end
  end
  return true
 end
end
function sharedMoveBusy()
 return next(byColor) ~= nil or next(pendingHelpers) ~= nil
end
if sharedToolsBusy == nil then
 function sharedToolsBusy() return sharedMoveBusy() end
end
function sharedShutdown()
 local records = {}
 for _, rec in pairs(byColor) do records[#records+1] = rec end
 for _, rec in ipairs(records) do
  local ok = pcall(rec.session.abort)
  if not ok then rec.release() end
 end
end
end)()
function onLoad()
    sharedMoveInit()
end
function onObjectPickUp(color, obj)
    sharedObjectPickup(color, obj)
end
function onObjectDestroy(obj)
    sharedObjectDestroy(obj)
end
function onScriptingButtonDown(index, color)
    sharedScriptingButtonDown(index, color)
end
function onDestroy()
    sharedShutdown()
end
KT_NODE_RELEASE = "2026-12-12"


-- KT_SHARED_UPDATER --
-- Self-update for the KT Move and KT Targeting nodes, appended after the node
-- logic. The saved node keeps three lines in front of it:
--   KT_SHARED_MANIFEST_URL = output/_generic-tts-objects/scripts/<role>-node/manifest.json
--   KT_SHARED_ROLE         = "move" or "targeting" (the manifest key)
--   KT_SHARED_VERSION      = the version of the logic below
-- A downloaded file must contain "-- KT_SHARED_ROLE <role> --" and this marker
-- and compile; it is not installed while a move is running (sharedToolsBusy).
-- The contract is described in docs/ktui-extender.md.
;(function()
local sharedUpdaterPreviousLoad = onLoad
local sharedUpdaterPreviousDestroy = onDestroy
local sharedUpdaterChecking = false
local sharedUpdaterDestroyed = false
local sharedUpdaterTimer = nil
local sharedUpdaterQuiet = false      -- the automatic first-use check says nothing
local sharedUpdaterFirstUseDone = false

local function sharedUpdaterMessage(message, player)
    if sharedUpdaterQuiet then return end
    local text = "[KT " .. tostring(KT_SHARED_ROLE) .. " node] " .. message
    if player and player ~= "" then
        printToColor(text, player, {1, 0.75, 0.3})
    else
        printToAll(text, {1, 0.75, 0.3})
    end
end

local function sharedUpdaterResponse(response)
    local status = response and tonumber(response.response_code)
    return response and not response.is_error and status and status >= 200
        and status < 300 and type(response.text) == "string"
end

local function sharedUpdaterBusy()
    if type(sharedToolsBusy) ~= "function" then return false end
    local ok, busy = pcall(sharedToolsBusy)
    -- If the tool cannot say whether it is busy, do not interrupt a session.
    return not ok or busy ~= false
end

local function sharedUpdaterValidBody(body, role)
    if type(body) ~= "string" or body == "" or body:find("%z") then return false end
    local beginning = body:match("^%s*(.)")
    if beginning == "<" or beginning == "{" or beginning == "[" then return false end
    local marker = "-- KT_SHARED_ROLE " .. role .. " --"
    local found = false
    for line in (body .. "\n"):gmatch("(.-)\r?\n") do
        if line == marker then found = true; break end
    end
    if not found or not body:find("-- KT_SHARED_UPDATER --", 1, true) then return false end
    local compiler = type(loadstring) == "function" and loadstring
        or (type(load) == "function" and load)
    if compiler then
        local ok, compiled = pcall(compiler, body)
        if not ok or not compiled then return false end
    end
    return true
end

local function sharedUpdaterInstall(body, version, player, deferred)
    if sharedUpdaterDestroyed then return end
    if sharedUpdaterBusy() then
        if not deferred then
            sharedUpdaterMessage("Update ready; waiting for active tools to finish.", player)
        end
        sharedUpdaterTimer = Wait.time(function()
            sharedUpdaterTimer = nil
            sharedUpdaterInstall(body, version, player, true)
        end, 5)
        return
    end
    local ok, oldScript = pcall(function() return self.getLuaScript() end)
    if not ok or type(oldScript) ~= "string" or oldScript == "" then
        sharedUpdaterChecking = false
        sharedUpdaterMessage("Cannot preserve installed script; update cancelled.", player)
        return
    end
    local header = "KT_SHARED_MANIFEST_URL = " .. string.format("%q", KT_SHARED_MANIFEST_URL)
        .. "\nKT_SHARED_ROLE = " .. string.format("%q", KT_SHARED_ROLE)
        .. "\nKT_SHARED_VERSION = " .. string.format("%q", version) .. "\n"
    local installed, err = pcall(function()
        self.setLuaScript(header .. body)
        self.reload()
    end)
    if not installed then
        pcall(function() self.setLuaScript(oldScript) end)
        sharedUpdaterChecking = false
        sharedUpdaterMessage("Update failed; kept installed script: " .. tostring(err), player)
        return
    end
    sharedUpdaterChecking = false
    sharedUpdaterMessage("Updated to " .. version .. ".", player)
end

function sharedCheckUpdates(player, quiet)
    if sharedUpdaterDestroyed then return end
    if sharedUpdaterChecking then
        if not quiet then sharedUpdaterQuiet = false end
        sharedUpdaterMessage("An update check is already in progress.", player)
        return
    end
    if type(KT_SHARED_MANIFEST_URL) ~= "string"
        or not KT_SHARED_MANIFEST_URL:match("^https?://[^?#]+/[^/?#]+")
        or (KT_SHARED_ROLE ~= "move" and KT_SHARED_ROLE ~= "targeting")
        or type(KT_SHARED_VERSION) ~= "string" or KT_SHARED_VERSION == "" then
        sharedUpdaterMessage("Invalid updater header; keeping installed script.", player)
        return
    end
    sharedUpdaterChecking = true
    sharedUpdaterQuiet = quiet == true
    local function fail(reason)
        sharedUpdaterChecking = false
        sharedUpdaterMessage(reason .. "; keeping installed script.", player)
    end
    local ok, err = pcall(function()
        local separator = KT_SHARED_MANIFEST_URL:find("?", 1, true) and "&" or "?"
        WebRequest.get(KT_SHARED_MANIFEST_URL .. separator .. "t=" .. tostring(os.time()), function(response)
            if sharedUpdaterDestroyed then return end
            if not sharedUpdaterResponse(response) or #response.text > 65536 then
                fail("Manifest request failed")
                return
            end
            local decoded, manifest = pcall(JSON.decode, response.text)
            local entry = decoded and type(manifest) == "table" and manifest[KT_SHARED_ROLE]
            if not decoded or type(manifest) ~= "table" or manifest.schema ~= 1
                or type(entry) ~= "table" or type(entry.version) ~= "string"
                or entry.version == "" or #entry.version > 256
                or type(entry.file) ~= "string" or #entry.file > 255
                or not entry.file:match("^[%w_.%-]+$") or entry.file:find("..", 1, true) then
                fail("Invalid manifest")
                return
            end
            if entry.version == KT_SHARED_VERSION then
                sharedUpdaterChecking = false
                sharedUpdaterMessage("Already up to date (version " .. KT_SHARED_VERSION .. ").", player)
                return
            end
            local base = KT_SHARED_MANIFEST_URL:match("^(https?://[^?#]*/)[^/?#]+")
            local cacheVersion = entry.version:gsub("[^%w%-_%.~]", function(c)
                return string.format("%%%02X", string.byte(c))
            end)
            local requested, requestError = pcall(function()
                WebRequest.get(base .. entry.file .. "?v=" .. cacheVersion, function(scriptResponse)
                    if sharedUpdaterDestroyed then return end
                    if not sharedUpdaterResponse(scriptResponse)
                        or not sharedUpdaterValidBody(scriptResponse.text, KT_SHARED_ROLE) then
                        fail("Invalid or unavailable role script")
                        return
                    end
                    sharedUpdaterInstall(scriptResponse.text, entry.version, player)
                end)
            end)
            if not requested then fail("Role request failed: " .. tostring(requestError)) end
        end)
    end)
    if not ok then fail("Manifest request failed: " .. tostring(err)) end
end

function onLoad(...)
    sharedUpdaterDestroyed = false
    if sharedUpdaterPreviousLoad then
        local ok, err = pcall(sharedUpdaterPreviousLoad, ...)
        if not ok then sharedUpdaterMessage("Original onLoad failed: " .. tostring(err)) end
    end
    self.addContextMenuItem("Check for update", function(player) sharedCheckUpdates(player) end)
    -- Check quietly a while after the table has loaded (a small manifest request;
    -- nothing heavy during the load). Installs once no move is running.
    Wait.time(function()
        if not sharedUpdaterDestroyed then sharedCheckOnFirstUse() end
    end, 15)
end

-- Called after load (above) and by the node on its first use (a move /
-- targeting), whichever comes first; checks once per load, quietly. A newer
-- version is installed once no move is running (sharedToolsBusy).
function sharedCheckOnFirstUse()
    if sharedUpdaterFirstUseDone then return end
    sharedUpdaterFirstUseDone = true
    sharedCheckUpdates(nil, true)
end

function onDestroy(...)
    sharedUpdaterDestroyed = true
    if sharedUpdaterTimer then
        Wait.stop(sharedUpdaterTimer)
        sharedUpdaterTimer = nil
    end
    if sharedUpdaterPreviousDestroy then return sharedUpdaterPreviousDestroy(...) end
end
end)()
