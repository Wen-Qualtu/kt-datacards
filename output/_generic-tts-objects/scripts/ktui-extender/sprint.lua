-- START KT_TOOLS --
;(function()
local previousLoad = onLoad
local previousNumberTyped = onNumberTyped
local function notice(color, text)
    if ktHudNotice then ktHudNotice(color, text) end
end
local function callNode(tag, name, params, label)
    local nodes = getObjectsWithTag(tag)
    if #nodes ~= 1 then
        if label then notice(params.color, "Add exactly one " .. label .. " to the table.") end
        return nil
    end
    params.guid = self.getGUID()
    return nodes[1].call(name, params)
end
local function startMove(pc, action)
    local ok = callNode("KTMoveNode", "sharedStartMove",
        {color = pc, action = action}, "KT Move Node")
    if ok == false then
        notice(pc, "Movement could not start: finish or cancel the current move first.")
    end
end
local function startTargeting(pc)
    callNode("KTTargetingNode", "sharedStartTargeting", {color = pc}, "KT Targeting Node")
end
local ACTIONS = {Reposition = "move", Dash = "dash", Charge = "charge"}
KT_MOVE_MODES = {
    {name = "Reposition", label = "Reposition / Fall Back", icon = "Reposition_Icon"},
    {name = "Dash", label = "Dash", icon = "Dash_Icon"},
    {name = "Charge", label = "Charge", icon = "Charge_Icon"},
}
function KT_MOVE_START(color, name)
    startMove(color, ACTIONS[name] or "move")
end
KT_ATTACK_START = startTargeting
function onLoad(...)
    if previousLoad then previousLoad(...) end
    local mounted = false
    for _, keyword in ipairs(state and state.info and state.info.categories or {}) do
        if tostring(keyword):upper() == "MOUNTED" then mounted = true end
    end
    if not mounted then
        self.addContextMenuItem("Move", function(pc) startMove(pc, "move") end)
        self.addContextMenuItem("Dash", function(pc) startMove(pc, "dash") end)
        self.addContextMenuItem("Charge", function(pc) startMove(pc, "charge") end)
    end
    self.addContextMenuItem("Targeting lines", startTargeting)
end
function onNumberTyped(pc, number, alt)
    if callNode("KTMoveNode", "sharedModelEvent",
        {color = pc, event = "number", number = number, alt = alt}) then
        return true
    end
    if previousNumberTyped then return previousNumberTyped(pc, number, alt) end
end
end)()
-- END KT_TOOLS --

-- START KT_SPRINT_TOOL --
local MAX_INCHES     = 9
local MAX_PIVOT_DEG  = 45
local MAX_BACK_INCHES = 3
local UNITS_PER_INCH = 1
local CATCHER_MARGIN_IN    = 2
local CATCHER_SIDE_MARGIN_IN = 2.5
local CATCHER_UNITS_PER_IN = 450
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
local syncCatcher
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
	elseif ktHudNotice then
		ktHudNotice(pc, line)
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
		appendGhost(lines, endPos.x, endPos.y or curPos.y, endPos.z, endHeading)
	end
	Global.setVectorLines(lines)
end
local function clearPreview() Global.setVectorLines({}) end
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }
local function hudColorHex(c)
	local col = Color.fromString(c)
	if not col then return "#FFFFFF" end
	col = col:lerp(Color.White, 0.25)
	return "#" .. col:toHex(false)
end
local function buildHudXml()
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
local function ensureDistText()
	ensureHud()
end
local function updateDistText()
	local note = KT_SPRINT_NOTICE
	if note and os.clock() >= note.t then
		KT_SPRINT_NOTICE = nil
		note = nil
	end
	if readoutText or note then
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
local function tick()
	if phase == PHASE_IDLE or not controlColor then return end
	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	syncCatcher()
	local active = {}
	local endPos, endHeading
	readoutText, readoutPos = nil, nil
	if phase == PHASE_S1 and s1Mode == "straight" then
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		local d, e, h = straightPreview(pointer)
		prevStraight, prevEndPos, prevHeading = d, e, h
		appendCorridor(active, curPos, e, h, COL_LEG)
		endPos, endHeading = e, h
		readoutText = string.format('%.1f"', (d >= 0) and ceilToShown(d) or math.abs(d)) .. (d < 0 and " back" or "")
		readoutPos  = { x = (curPos.x + e.x) * 0.5, y = curPos.y, z = (curPos.z + e.z) * 0.5 }
	elseif phase == PHASE_S1 then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, s1Origin(), curPos, curHeading)
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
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
		else
			prevEndPos = nil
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
		if leapPendingRot ~= 0 then
			curHeading = curHeading + leapPendingRot * LEAP_ROT_STEP
			leapPendingRot = 0
		end
		local pos = clampLeapPos(pointer, curHeading)
		prevStraight, prevEndPos, prevHeading = 0, pos, curHeading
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
local function clearCatcherButtons()
	local idx = {}
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "sprintCatcherClick" then idx[#idx + 1] = b.index end
	end
	table.sort(idx, function(a, b) return a > b end)
	for _, i in ipairs(idx) do self.removeButton(i) end
end
local function catcherReach()
	local fwd  = fwdAvail() + CATCHER_MARGIN_IN
	local back = backAvail() + CATCHER_MARGIN_IN
	if fwd  < 3 then fwd  = 3 end
	if back < 2 then back = 2 end
	return fwd, back
end
local function catcherIsPivot()
	if phase == PHASE_PIVOT then return true end
	if phase == PHASE_S1 and s1Mode ~= "straight" then return true end
	return false
end
local function catcherPivotReach()
	local r = math.max(fwdAvail(), backAvail()) + CATCHER_MARGIN_IN + toInches(halfLong())
	return (r < 4) and 4 or r
end
local function catcherAnchor()
	if phase == PHASE_LEAP then return startPos.x, startPos.z, startHeading end
	return curPos.x, curPos.z, curHeading
end
local function toButtonFrame(wx, wz, heading)
	local sc = self.getScale()
	local d  = dirFromHeading(heading)
	local lp = self.positionToLocal(Vector(wx, startY, wz))
	local lq = self.positionToLocal(Vector(wx + d.x, startY, wz + d.z))
	local dx = (lq.x - lp.x) * sc.x
	local dz = (lq.z - lp.z) * sc.z
	return lp, headingOf(dx, dz)
end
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
		widthIn = 2 * halfWide() + 2 * CATCHER_SIDE_MARGIN_IN
		depthIn = fwd + back
		offIn   = (fwd - back) * 0.5
	end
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
	self.setPosition({ curPos.x, startY, curPos.z })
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
			pushHistory()
			local moved = math.abs(prevStraight)
			commitStraight(prevStraight, prevEndPos)
			phase       = PHASE_PIVOT
			pivotOrigin = "center"
			lastReport  = nil
			msg(pc, string.format('Moved: %.1f"%s.', moved, prevStraight < 0 and " back" or ""), COL_LEG)
		else
			if not prevEndPos then return end
			pushHistory()
			commitPivot(prevHeading, prevEndPos)
			phase      = PHASE_S2
			lastReport = nil
		end
	elseif phase == PHASE_PIVOT then
		if not prevEndPos then return end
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
-- END KT_SPRINT_TOOL --