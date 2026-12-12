-- KT_SHARED_ROLE targeting --
SHARED_TARGET_CONE_CODE = [[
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
	for _, tag in ipairs(KT_RICH_TAGS) do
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
		hudSet(activeColor, stateText(), restrictedBy and { { text = "- Not a valid target", color = "FF9F1A" } })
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

]]
KT_TARGET_CONE_ASSETS = {
  mesh = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/acc/output/_generic-tts-objects/meshes/target-cone.obj?v=da702b71",
  collider = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/acc/output/_generic-tts-objects/meshes/target-cone-collider.obj?v=07c722ba",
  diffuse = "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/acc/output/_generic-tts-objects/meshes/target-cone.png?v=e6f0f3bf",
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
	for _, tag in ipairs(KT_RICH_TAGS) do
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

local pending = {}
local pendingUntil = {}
local PENDING_SECONDS = 30
local cones = {}
local SELECT_TEXT = "Select a target: click the operative to shoot. Press again to cancel."
local function shoot(text, seconds, shared) return {type = "Shoot", text = text, seconds = seconds or 4, shared = shared} end
local function spawnCone(model, target, color)
    local old = cones[color]
    cones[color] = nil
    if old ~= nil then old.destruct() end
    local p = target.getPosition()
    local cone = spawnObject({
        type = "Custom_Model",
        scale = {1, 1, 1},
        rotation = {0, 0, 0},
        position = {p.x, p.y + 2, p.z},
    })
    cone.setCustomObject({
        mesh = KT_TARGET_CONE_ASSETS.mesh,
        diffuse = KT_TARGET_CONE_ASSETS.diffuse,
        collider = KT_TARGET_CONE_ASSETS.collider,
        type = 0, material = 0, specular_intensity = 0, specular_sharpness = 7,
        freshnel_strength = 0.4,
    })
    cone.angular_drag = 120
    cone.bounciness = 0
    cone.dynamic_friction = 1
    cone.drag = 120
    cone.mass = 10
    cone.static_friction = 1
    cone.use_gravity = false
    cone.setLuaScript(string.format("GUIDModel = %q\nKT_TARGET_GUID = %q\nKT_TARGET_COLOR = %q\n",
        model.getGUID(), target.getGUID(), color) .. SHARED_TARGET_CONE_CODE)
    cones[color] = cone
end
local function pickTarget(color, obj)
    local shooter = pending[color]
    if shooter and os.time() > (pendingUntil[color] or 0) then
        pending[color], shooter = nil, nil
    end
    if not shooter or not obj then return false end
    if obj.getGUID() == shooter then
        pendingUntil[color] = os.time() + PENDING_SECONDS
        ktHud(color, shoot("Can't target yourself: select another operative.", PENDING_SECONDS))
        return true
    end
    if not obj.hasTag("KTUIMini") then return false end
    pending[color] = nil
    local model = getObjectFromGUID(shooter)
    if not model then
        ktHud(color, shoot("The shooting operative is gone."))
        return true
    end
    ktHudHide(color)
    ktHud(color, shoot("Target: " .. tostring(obj.getName() or "operative"), 2, true))
    return true, function() spawnCone(model, obj, color) end
end
function sharedStartTargeting(params)
    if type(sharedCheckOnFirstUse) == "function" then pcall(sharedCheckOnFirstUse) end
    local color = params and params.color
    local model = params and getObjectFromGUID(params.guid or "")
    if not model then
        ktHud(color, shoot("Operative not found."))
        return
    end
    if pending[color] == model.getGUID() then
        pending[color] = nil
        ktHud(color, shoot("Cancelled.", 3))
        return
    end
    pending[color] = model.getGUID()
    pendingUntil[color] = os.time() + PENDING_SECONDS
    ktHud(color, shoot(SELECT_TEXT, PENDING_SECONDS))
end
local function putBack(obj, after)
    local p, r = obj.pick_up_position, obj.pick_up_rotation
    if not p then p, r = obj.getPosition(), obj.getRotation() end
    pcall(function() obj.drop() end)
    Wait.frames(function()
        if obj ~= nil then
            obj.setPosition(p)
            obj.setRotation(r)
            obj.setVelocity({0, 0, 0})
            obj.setAngularVelocity({0, 0, 0})
        end
        if after then Wait.frames(after, 2) end
    end, 1)
end
function onObjectPickUp(color, obj)
    local picked, after = pickTarget(color, obj)
    if picked then putBack(obj, after) end
end
local BURN_RANGE = 6
local BURN_RADIUS = 20 / 25.4
local BURN_TICK = 0.05
local BURN_HIGHLIGHT = {1, 0.35, 0}
local BURN_BUTTON_UNITS_PER_IN = 450
local BURN_HUD_SECONDS = 10
local BURN_FOLLOW_SIZE = 2
local BURN_FOLLOW_RECENTER = 0.6
local MM = 1 / 25.4
local burns = {}
local function burnHud(text, seconds, shared, notes)
    return {type = "Burn", text = text, notes = notes, seconds = seconds, shared = shared}
end
function burnBase(obj)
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
function burnRadius(base, dx, dz)
    if base.a == base.b then return base.a end
    local len = math.sqrt(dx * dx + dz * dz)
    if len < 1e-6 then return base.b end
    local angle = math.atan2(dx, dz) - base.h
    local c, s = math.cos(angle), math.sin(angle)
    return 1 / math.sqrt((c / base.b) ^ 2 + (s / base.a) ^ 2)
end
function burnClamp(shooter, px, pz)
    local dx, dz = px - shooter.x, pz - shooter.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 1e-6 then return shooter.x, shooter.z end
    local maxD = burnRadius(shooter, dx, dz) + BURN_RANGE - BURN_RADIUS
    if d <= maxD then return px, pz end
    return shooter.x + dx / d * maxD, shooter.z + dz / d * maxD
end
function burnZoneGap(shooter, mx, mz, base)
    local sx, sz = shooter.x, shooter.z
    local vx, vz = mx - sx, mz - sz
    local len2 = vx * vx + vz * vz
    local t = 0
    if len2 > 1e-9 then
        t = math.max(0, math.min(1, ((base.x - sx) * vx + (base.z - sz) * vz) / len2))
    end
    local cx, cz = sx + vx * t, sz + vz * t
    local side = len2 > 1e-9 and burnRadius(shooter, -vz, vx) or burnRadius(shooter, 1, 0)
    local zoneR = side + (BURN_RADIUS - side) * t
    local dx, dz = base.x - cx, base.z - cz
    local d = math.sqrt(dx * dx + dz * dz)
    return d - zoneR - burnRadius(base, -dx, -dz)
end
function burnTargets(shooterObj, shooter, mx, mz)
    local found = {}
    for _, obj in ipairs(getObjectsWithTag("KTUIMini")) do
        if obj ~= shooterObj and obj.getGUID() ~= shooterObj.getGUID() then
            local base = burnBase(obj)
            if burnZoneGap(shooter, mx, mz, base) <= 0 then
                local dx, dz = base.x - shooter.x, base.z - shooter.z
                local d = math.sqrt(dx * dx + dz * dz)
                local gap = d - burnRadius(shooter, dx, dz) - burnRadius(base, -dx, -dz)
                found[#found + 1] = {obj = obj, gap = math.max(0, gap)}
            end
        end
    end
    table.sort(found, function(p, q) return p.gap < q.gap end)
    return found
end
local function burnLine(points, color)
    local loc = {}
    for i, p in ipairs(points) do
        local l = self.positionToLocal(p)
        loc[i] = {l.x, l.y, l.z}
    end
    return {points = loc, color = color, thickness = 0.05 / math.max(0.01, self.getScale().x)}
end
local function burnLines(b)
    local lines, s, m = {}, b.shooterBase, b.marker
    local y = m.y + 0.06
    local circle = {}
    for i = 0, 40 do
        local t = i / 40 * 2 * math.pi
        circle[#circle + 1] = Vector(m.x + math.sin(t) * BURN_RADIUS, y, m.z + math.cos(t) * BURN_RADIUS)
    end
    lines[#lines + 1] = burnLine(circle, {1, 0.45, 0})
    local vx, vz = m.x - s.x, m.z - s.z
    local len = math.sqrt(vx * vx + vz * vz)
    if len > 1e-3 then
        local nx, nz = -vz / len, vx / len
        local rs = burnRadius(s, nx, nz)
        local sy = s.y + 0.06
        for _, sign in ipairs({1, -1}) do
            lines[#lines + 1] = burnLine({
                Vector(s.x + nx * rs * sign, sy, s.z + nz * rs * sign),
                Vector(m.x + nx * BURN_RADIUS * sign, y, m.z + nz * BURN_RADIUS * sign)}, {1, 0.45, 0})
        end
    end
    return lines
end
local BURN_DECAL_PREFIX = "KTBurn_"
local BURN_TOKEN_PATH = "/output/nobz-mob/tokens/nobz-mob-burn.png"
local function burnTokenUrl()
    local base = type(KT_SHARED_MANIFEST_URL) == "string" and KT_SHARED_MANIFEST_URL:match("^(.-)/output/")
    return (base or "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/refs/heads/acc") .. BURN_TOKEN_PATH
end
local function burnDecals()
    local keep = {}
    local ok, current = pcall(function() return Global.getDecals() end)
    for _, d in ipairs(ok and type(current) == "table" and current or {}) do
        if tostring(d.name or ""):sub(1, #BURN_DECAL_PREFIX) ~= BURN_DECAL_PREFIX then keep[#keep + 1] = d end
    end
    local size = BURN_RADIUS * 2
    for color, b in pairs(burns) do
        if b.marker then
            keep[#keep + 1] = {name = BURN_DECAL_PREFIX .. color, url = burnTokenUrl(),
                position = {b.marker.x, b.marker.y + 0.03, b.marker.z}, rotation = {90, 0, 0},
                scale = {size, size, 1}}
        end
    end
    pcall(function() Global.setDecals(keep) end)
end
local function burnDrawAll()
    local all = {}
    for _, b in pairs(burns) do
        if b.marker then
            for _, l in ipairs(burnLines(b)) do all[#all + 1] = l end
        end
    end
    self.setVectorLines(all)
    burnDecals()
end
local function burnSetTargets(b, targets)
    local keep = {}
    for _, t in ipairs(targets) do keep[t.obj.getGUID()] = true end
    for guid, obj in pairs(b.inZone) do
        if not keep[guid] and obj ~= nil then obj.highlightOff() end
    end
    b.inZone = {}
    for _, t in ipairs(targets) do
        t.obj.highlightOn(BURN_HIGHLIGHT)
        b.inZone[t.obj.getGUID()] = t.obj
    end
end
local function burnButtonIndex(color)
    for _, b in ipairs(self.getButtons() or {}) do
        if b.click_function == "ktBurnClick" and b.label == color then return b.index end
    end
    return nil
end
local function burnFollow(color, pointer)
    local b = burns[color]
    if not b or not pointer then return end
    if b.followAt then
        local dx, dz = pointer.x - b.followAt.x, pointer.z - b.followAt.z
        if dx * dx + dz * dz < BURN_FOLLOW_RECENTER ^ 2 then return end
    end
    b.followAt = {x = pointer.x, z = pointer.z}
    local lp = self.positionToLocal(Vector(pointer.x, pointer.y + 0.7, pointer.z))
    local pos = {-lp.x, lp.y, lp.z}
    local idx = burnButtonIndex(color)
    if idx then return self.editButton({index = idx, position = pos}) end
    local sc = self.getScale()
    local span = BURN_FOLLOW_SIZE * BURN_BUTTON_UNITS_PER_IN
    local clear = {0, 0, 0, 0}
    self.createButton({
        click_function = "ktBurnClick", function_owner = self, label = color, font_color = clear,
        position = pos, rotation = {0, 0, 0},
        width = span / (sc.x ~= 0 and sc.x or 1), height = span / (sc.z ~= 0 and sc.z or 1),
        font_size = 100, color = clear, hover_color = clear, press_color = clear,
        tooltip = "Click: apply Burn\nRight-click: cancel",
    })
end
local function burnRemoveButton(color)
    local idx = burnButtonIndex(color)
    if idx then self.removeButton(idx) end
end
local function burnClear(color, text)
    local b = burns[color]
    if not b then return end
    if b.loop then Wait.stop(b.loop) end
    for _, obj in pairs(b.inZone) do
        if obj ~= nil then obj.highlightOff() end
    end
    burns[color] = nil
    burnDrawAll()
    burnRemoveButton(color)
    ktHudHide(color, true)
    ktHudHide(color)
    if text then ktHud(color, burnHud(text, 3)) end
end
local function burnTick(color)
    local b = burns[color]
    if not b then return end
    local shooterObj = getObjectFromGUID(b.shooter)
    local pointer = Player[color] and Player[color].getPointerPosition()
    if shooterObj == nil then return burnClear(color, "The operative is gone.") end
    if not pointer then return end
    burnFollow(color, pointer)
    local shooter = burnBase(shooterObj)
    local mx, mz = burnClamp(shooter, pointer.x, pointer.z)
    local key = string.format("%.2f|%.2f|%.2f|%.2f", mx, mz, shooter.x, shooter.z)
    if key == b.key then return end
    b.key = key
    b.shooterBase = shooter
    b.marker = {x = mx, y = pointer.y, z = mz}
    local targets = burnTargets(shooterObj, shooter, mx, mz)
    burnSetTargets(b, targets)
    burnDrawAll()
    ktHud(color, burnHud(#targets .. " operative" .. (#targets == 1 and "" or "s") .. " in the burn zone"))
end
local function burnName(obj)
    local name = tostring(obj.getName() or "operative"):gsub("%b[]", "")
    name = name:gsub("^.-{%d+/%d+}%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return name ~= "" and name or "operative"
end
local BURN_IGNORE_TYPES = {Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
    Dice = true, Tile = true}
local BURN_NO_COVER = {"teleport", "fire step", "razor wire", "ladder"}
local function burnIgnored(obj)
    if obj == nil or obj == self or BURN_IGNORE_TYPES[obj.type] then return true end
    local name = tostring(obj.getName() or ""):lower():gsub("^%s+", "")
    for _, prefix in ipairs(BURN_NO_COVER) do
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
local function burnHeavy(obj)
    local desc = tostring(obj.getDescription() or ""):lower()
    local first = desc:match("^%s*([^\n]*)") or ""
    for _, text in ipairs({tostring(obj.getName() or ""):lower(), first, desc}) do
        if text:find("heavy", 1, true) then return true end
        if text:find("light", 1, true) or text:find("portable", 1, true) then return false end
    end
    return true
end
local function burnBottom(obj)
    local b = obj.getBounds()
    return b.center.y - b.size.y * 0.5
end
local function burnSupports(obj, skip)
    local pos = obj.getPosition()
    for _, hit in ipairs(Physics.cast({origin = {x = pos.x, y = burnBottom(obj) + 0.5, z = pos.z},
            direction = {x = 0, y = -1, z = 0}, type = 1, max_distance = 1.5}) or {}) do
        if hit.hit_object ~= nil then skip[hit.hit_object.getGUID()] = true end
    end
end
function burnObscured(shooterObj, s, targetObj, t)
    local skip = {}
    burnSupports(shooterObj, skip)
    burnSupports(targetObj, skip)
    local a = {x = s.x, y = burnBottom(shooterObj) + 0.1, z = s.z}
    local ty = burnBottom(targetObj) + 0.1
    local dx, dz = t.x - s.x, t.z - s.z
    local flat = math.sqrt(dx * dx + dz * dz)
    if flat < 1e-6 then return false end
    local nx, nz = -dz / flat, dx / flat
    local side = burnRadius(t, nx, nz) * 0.9
    local near = burnRadius(s, dx, dz) + 1
    for _, k in ipairs({0, -1, 1}) do
        local b = {x = t.x + nx * side * k, y = ty, z = t.z + nz * side * k}
        local d = {x = b.x - a.x, y = b.y - a.y, z = b.z - a.z}
        local len = math.sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
        local far = len - burnRadius(t, -dx, -dz) - 1
        local pieces = {}
        local function record(hits)
            for _, hit in ipairs(hits or {}) do
                local obj = hit.hit_object
                if hit.point and not burnIgnored(obj) and not skip[obj.getGUID()] then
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
            if piece.sOut > near and piece.sIn < far and burnHeavy(piece.obj) then return true end
        end
    end
    return false
end
local function burnPlace(color)
    local b = burns[color]
    if not b or not b.marker then return end
    local shooterObj = getObjectFromGUID(b.shooter)
    local targets = shooterObj and burnTargets(shooterObj, b.shooterBase, b.marker.x, b.marker.z) or {}
    local names = {}
    for _, t in ipairs(targets) do
        local okObscured, obscured = pcall(burnObscured, shooterObj, b.shooterBase, t.obj, burnBase(t.obj))
        names[#names + 1] = burnName(t.obj) .. ((okObscured and obscured) and " (obscured)" or "")
    end
    burnClear(color)
    if #names == 0 then
        return ktHud(color, burnHud("No operatives in the burn zone", BURN_HUD_SECONDS, true))
    end
    ktHud(color, burnHud(names[1], BURN_HUD_SECONDS, true, {(table.unpack or unpack)(names, 2)}))
end
function ktBurnClick(obj, color, alt)
    if not burns[color] then return end
    if alt then return burnClear(color, "Burn cancelled.") end
    burnPlace(color)
end
function sharedStartBurn(params)
    if type(sharedCheckOnFirstUse) == "function" then pcall(sharedCheckOnFirstUse) end
    local color = params and params.color
    local model = params and getObjectFromGUID(params.guid or "")
    if not model then
        ktHud(color, burnHud("Operative not found.", 4))
        return
    end
    local b = burns[color]
    if b and b.shooter == model.getGUID() then return burnPlace(color) end
    if b then burnClear(color) end
    pending[color] = nil
    burns[color] = {shooter = model.getGUID(), inZone = {}}
    burns[color].loop = Wait.time(function() burnTick(color) end, BURN_TICK, -1)
    ktHud(color, burnHud("Aim the Burn marker, click to apply"))
end
function onScriptingButtonDown(index, color)
    local b = burns[color]
    if not b then return end
    if index == 10 then
        burnClear(color, "Burn cancelled.")
    elseif index == 9 then
        burnPlace(color)
    end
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
    self.addContextMenuItem("Refresh", function(player) sharedCheckUpdates(player) end)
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
