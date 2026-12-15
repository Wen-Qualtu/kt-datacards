-- KTUI targeting cone ("Targeting lines" context item on KTUI minis).
-- Derived from "KTMT Target Cone" (KT24 Table / KTMT by xSpaghettyx & Ixidior),
-- which treated every base as a circle of diameter base.x. This version models
-- each base as the oval KTUI draws: base.x wide, base.z long along the model's
-- facing (transform forward + state.kt_front, see KT_MODEL_FACING). The lines
-- run to the two outermost points of the target base as seen from the origin
-- (the tangents), the cone stays on the origin's base edge, and the range is
-- measured base edge to base edge. Line colour shows the target's cover (orange
-- light, red heavy), a purple arc marks it obscured, and the state is shown in
-- the top-centre HUD. A target with its own cover rule (KT_TARGET_COVER_RULE on
-- the target model, e.g. the Exodite MOUNTED block's Draconic Cavalry Tactics)
-- is asked which crossed pieces it ignores (ktTargetCover, given per sight line
-- whether a piece's part is Heavy and how tall); key 4 lists them with why.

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

-- Base footprint of a model as an oval: centre, half-width a (side-to-side),
-- half-length b (front-to-back) and heading h (radians, TTS yaw convention:
-- forward = (sin h, cos h)). Non-KTUI objects fall back to a circle from bounds.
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

-- Point on the oval's edge along the ray from its centre towards (wx, wz).
local function edgeToward(e, wx, wz)
	local u, v = toLocal(e, wx, wz)
	local k = math.sqrt((u / e.a) ^ 2 + (v / e.b) ^ 2)
	if k < 1e-9 then return toWorld(e, e.a, 0) end
	return toWorld(e, u / k, v / k)
end

-- The two points of the oval that bound it as seen from (px, pz): the tangent
-- points. Scaling the oval to a unit circle keeps tangency, so solve it there.
local function tangentPoints(e, px, pz)
	local u, v = toLocal(e, px, pz)
	local U, V = u / e.a, v / e.b
	local d = math.sqrt(U * U + V * V)
	if d <= 1 + 1e-6 then
		-- Viewer inside the base: use the extremes across the line of sight.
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

-- Parameter of the point on the oval closest to (px, pz): start at the point's
-- own angle in the oval's scaled frame (on the near side, so in the right
-- basin), then a shrinking pattern search so the ceil()'d range is exact.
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

-- Edge-to-edge gap between two ovals (0 when they touch or overlap).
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

-- Cover / obscured. Rays fan from the cone tip to points across the facing part
-- of the target base, just above both bases; each is cast both ways so every
-- piece of terrain it crosses yields the stretch of the line inside it (a ray
-- only reports where it enters a collider). Operatives,
-- tokens, tools and mats/boards/tiles are ignored, and so is the terrain the
-- shooter stands on (and the target's, unless the target is shot at from below).
-- Per stretch (so one piece can do both):
--   light/heavy within 1" of the target  -> light/heavy cover (heavy wins),
--                                            none if the bases are within 2"
--   heavy more than 1" from BOTH bases    -> obscured
-- Terrain type comes from the name, else the description's first line, else
-- the whole description ("Light Rubble", "Capillary Tower (Heavy)",
-- "Portable barricade" = light); untyped is heavy.
-- Name lists below are matched against the START of the lower-cased name (so
-- "Heavy, Vantage ... / Ladder: Heavy" is not a ladder). They bridge tables
-- whose terrain isn't tagged yet.
--
-- Vantage (a base more than VANTAGE_HEIGHT above the killzone floor):
--   * Wall above a Vantage floor is a rampart: Light, unless the piece's
--     description says its other parts are Heavy without calling the rampart
--     Light (Volkus stronghold Heavy; large ruin, Octarius "On Top" Light).
--   * Heavy terrain connected to the Vantage either operative is on (the
--     piece under its base) never obscures.
--   * Both on the same piece but the target higher (level 1 -> top of one
--     stronghold): the piece is still the target's Vantage (light cover).
--   * Target on Vantage shot at from below: its Vantage is Light cover where
--     the lines cross it within 1"; walls below its floor aren't visible to it,
--     so don't give cover. Instead lines at the target's floor level find what
--     is above the targeting lines within 1" (its rampart: errata "Fourthly").
local FAN_RAYS = 9
local RAY_LIFT = 0.1             -- sight rays run this far above each base
local SHOOTING_UP = 0.5          -- target this much higher: its own terrain intervenes
local VANTAGE_HEIGHT = 1
local RAMPART_PROBE = 0.3        -- look for a floor this far either side of a wall
local RAMPART_MAX = 2.5          -- a rampart rises at most this far above its floor
-- A rampart (part of the target's Vantage piece the lines cross within 1") lower
-- than this above the target's floor is Insignificant: no cover (e.g. the low lip
-- around the small, one-level Volkus stronghold).
local INSIGNIFICANT_RAMPART = 1
-- Equipment barricades whose feet are Insignificant and Exposed: they only
-- count where the line crosses the panel (top-down, its long centre line).
local BARRICADE_NAMES = { "light barricade", "portable barricade" }
local CONTROL_RANGE = 1
local COVER_DENIED_WITHIN = 2
local ANALYSE_EVERY = 6          -- frames between terrain checks while dragging
local COL_LIGHT = { 1, 0.55, 0 }
local COL_HEAVY = { 0.95, 0.1, 0.1 }
local COL_OBSCURED = { 0.7, 0.3, 1 }
local IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true, Dice = true,
                       Tile = true }
local IGNORE_TAGS = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective" }
-- Board-type objects are terrain unless this wide on their shorter side
-- (game boards/mats; the base table's are >= 14.8", its terrain <= 8.8").
local BOARD_MIN_SIDE = 12
-- Exposed / insignificant pieces: never cover, never obscure.
local NO_COVER_NAMES = { "teleport", "fire step", "razor wire", "ladder" }
-- Real terrain that carries an ignored tag (KT_Objective).
local TERRAIN_NAMES = { "g4: objective marker" }
-- A marker's bounds can be just its flat base disc, so its cylinder is at
-- least this tall.
local MARKER_MIN_HEIGHT = 1
local MARKER_MAX_RADIUS = 20 * 0.0393701
-- Open states whose access point is the outline their terrain script draws
-- under the opening (Tomb World doors/breaches, Gallowdark hatchways). Closed
-- states draw the same outline, hence the names. Without an outline the piece
-- is a plain wall.
local OPENING_NAMES = { "open door", "breached wall", "open hatchway" }
coverState = nil      -- nil | "light" | "heavy"
coverRuleNote = nil   -- the target's own cover rule applied: its HUD note
obscuredState = false
tooCloseState = false -- bases within 2": cover is ignored
activeColor = nil     -- player using the cone (gets the HUD readout)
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

-- Terrain names and descriptions as plain lower-case text: BBCode ([b], [-],
-- [31B32B] ...) removed -- some tables colour their terrain text. Plain finds
-- only (whole-text patterns can throw "pattern too complex" in TTS).
function ktPlainText(s)
	s = tostring(s or "")
	local out, i = {}, 1
	while true do
		local a = s:find("[", i, true)
		local b = a and s:find("]", a, true)
		if not b then
			out[#out + 1] = s:sub(i)
			break
		end
		out[#out + 1] = s:sub(i, a - 1)
		i = b + 1
	end
	return table.concat(out):lower()
end

-- A terrain name without leading blanks or a map label in front ("(A4) Long
-- Wall ...", "(T) Teleport Pad").
function ktTerrainName(obj)
	local name = ktPlainText(obj.getName())
	local first = name:find("%S") or 1
	if name:sub(first, first) == "(" then
		local close = name:find(")", first, true)
		if close and close - first <= 6 then first = name:find("%S", close + 1) or close + 1 end
	end
	return name:sub(first)
end

-- An open access point (open door / breach / hatchway): its name says so or,
-- where both states share one name, its description ("Its access point is
-- Accessible ...").
function ktOpenAccessPoint(obj, names)
	local name = ktTerrainName(obj)
	for _, prefix in ipairs(names) do
		if name:sub(1, #prefix) == prefix then return true end
	end
	return ktPlainText(obj.getDescription()):find("access point is accessible", 1, true) ~= nil
end

local function nameStarts(obj, list)
	local name = ktTerrainName(obj)
	for _, prefix in ipairs(list) do
		if name:sub(1, #prefix) == prefix then return true end
	end
	return false
end

-- First non-blank line of a description, lower-cased. Plain finds only: Lua
-- patterns over long table text can throw "pattern too complex" in TTS.
local function firstLine(obj)
	local text = ktPlainText(obj.getDescription())
	local start = text:find("%S") or 1
	local stop = text:find("\n", start, true)
	return text:sub(start, stop and stop - 1 or #text)
end

-- Objective markers that are terrain (TERRAIN_NAMES), despite KT_Objective.
local function isTerrainMarker(obj)
	return nameStarts(obj, TERRAIN_NAMES)
end

-- Why an object never counts as terrain (nil = it can).
local function ignoreReason(obj)
	if obj == nil or obj == self or obj == objModel or obj == ObjMiniTarget then return "model/cone" end
	if IGNORE_TYPES[obj.type] then return "type " .. tostring(obj.type) end
	if isTerrainMarker(obj) then return nil end
	if nameStarts(obj, NO_COVER_NAMES) then return "no-cover name" end
	-- Exposed terrain never gives cover (fire steps, teleport pads, also when a
	-- table renames them). Open doors / breaches say Exposed too, but their
	-- walls still count: those are Accessible.
	local line = firstLine(obj)
	if line:find("exposed", 1, true) and not line:find("accessible", 1, true) then return "no-cover name" end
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

-- Type from the name, else the description's first line (its keyword list,
-- e.g. "Light, Insignificant, Vantage"; later rules text can mention other
-- types), else the whole description. Untyped is heavy.
local function terrainKind(obj)
	local desc = ktPlainText(obj.getDescription())
	for _, text in ipairs({ ktPlainText(obj.getName()), firstLine(obj), desc }) do
		if text:find("heavy", 1, true) then return "heavy" end
		if text:find("light", 1, true) or text:find("portable", 1, true) then return "light" end
	end
	return "heavy"
end

-- An open piece's access point: the span along its long side covered by the
-- outline its script draws (first vector line, in local coordinates that
-- compensate for scale; drawn on demand if not shown yet). nil = no opening.
local function openingGeometry(obj)
	if not ktOpenAccessPoint(obj, OPENING_NAMES) then return nil end
	local okScript, script = pcall(function() return obj.getLuaScript() end)
	script = okScript and type(script) == "string" and script or ""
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

-- Whether the target carries its own cover rule (KT_TARGET_COVER_RULE, with
-- ktTargetCover: see analyseTerrain). Read once per target pick.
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

-- What a model stands on (a platform, a floor tile). Never a terrain marker:
-- its collider includes the flat control-range disc models stand in, which
-- isn't standing on the marker itself.
local function supportsOf(model, skip)
	local pos, bottom = model.getPosition(), baseBottom(model)
	local hits = Physics.cast({ origin = { x = pos.x, y = bottom + 0.5, z = pos.z },
		direction = { x = 0, y = -1, z = 0 }, type = 1, max_distance = 1.5 }) or {}
	for _, hit in ipairs(hits) do
		local obj = hit.hit_object
		if not isIgnored(obj) and not isTerrainMarker(obj) then skip[guidOf(obj)] = true end
	end
end

-- How high a model's base is above the floor under it: the highest table,
-- tile or mat/board (>= BOARD_MIN_SIDE on its short side) the downward ray
-- hits. With no floor found, `fallbackFloor` (the lower of the two bases).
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

-- Rampart type (see the Vantage notes at the top): Light unless the piece says
-- its other parts are Heavy and doesn't call the rampart Light.
local function rampartKind(obj)
	local desc = ktPlainText(obj.getDescription())
	if desc:find("rampart is light", 1, true) or desc:find("ramparts are light", 1, true) then return "light" end
	if desc:find("other parts of it are heavy", 1, true) then return "heavy" end
	return "light"
end

-- Highest point of `obj` where the ray from `o` (unit u) crosses it (sIn..sOut),
-- probed straight down just inside the entry (a probe ON a side face grazes the
-- edge and can miss), mid-way and near the exit. math.huge if not found, so an
-- unmeasured piece is never mistaken for a low (Insignificant) rampart.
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

-- Whether something can be a floor under a wall: terrain, a tile or board,
-- but not an operative, token or tool.
local function canBeFloor(obj)
	local why = ignoreReason(obj)
	return why == nil or why:sub(1, 5) == "type " or why == "board/mat" or why == "no-cover name"
end

-- Whether the stretch sIn..sOut of the ray from `a` (unit u) runs through obj's
-- rampart: obj's own floor more than VANTAGE_HEIGHT above the killzone floor
-- (floorY) lies just before or after it, at most RAMPART_MAX below the line.
local function throughRampart(a, u, sIn, sOut, floorY, obj)
	for _, s in ipairs({ sIn - RAMPART_PROBE, sOut + RAMPART_PROBE }) do
		local p = { x = a.x + u.x * s, y = a.y + u.y * s, z = a.z + u.z * s }
		if p.y > floorY + VANTAGE_HEIGHT then
			local hits = Physics.cast({ origin = p, direction = { x = 0, y = -1, z = 0 }, type = 1,
				max_distance = RAMPART_MAX }) or {}
			for _, hit in ipairs(hits) do
				-- Only the Vantage piece's own wall is its rampart; separate terrain
				-- standing on it (crates on a gantry) keeps its own type.
				if hit.point and hit.point.y > floorY + VANTAGE_HEIGHT and hit.hit_object == obj
					and canBeFloor(hit.hit_object) then
					return true
				end
			end
		end
	end
	return false
end

-- Whether the top-down segment (ax, az)-(bx, bz) crosses obj's long centre
-- line (through its bounds centre, as long as its long side).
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

-- TERRAIN_NAMES pieces are round markers whose colliders the sight rays don't
-- reliably hit (the base table's G4 marker collides with its antenna only), so
-- they are tested as an upright cylinder from their bounds instead.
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

-- Bheta-Decima restricted targeting: with one operative on Vantage and the
-- other on the killzone floor, the target isn't valid if a targeting line
-- crosses a gantry's footprint (the gantry plus the area under it: its
-- top-down bounds), ignoring gantries either operative is on or in. Gantries
-- are found by name / first description line ("gantry"); unnamed ones can't be.
-- (The 4" hazardous-area rule isn't modelled: the sea is printed on the mat.)
local Gantry = { cache = nil }
function Gantry.list()
	if Gantry.cache == nil then
		Gantry.cache = {}
		for _, obj in ipairs(getAllObjects() or {}) do
			if not IGNORE_TYPES[obj.type]
				and (ktPlainText(obj.getName()):find("gantry", 1, true) or firstLine(obj):find("gantry", 1, true)) then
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
-- Whether the top-down segment (ax, az)-(bx, bz) crosses footprint f.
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
-- The gantry (if any) blocking the lines from sp to the target's facing points.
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

-- Adds the stretch where the segment from `a` (unit direction u, length len)
-- crosses obj's bounds cylinder; true if it does.
local function markerStretch(pieces, obj, a, u, len)
	local b = obj.getBounds()
	-- The bounds can include the 1" control-range decal: cap at a 40mm marker.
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

-- Stretches of one ray inside each terrain piece: { [guid] = {obj=, sIn=, sOut=} }
-- with s measured along the ray from `a` (0..len). Exposed pieces it crosses
-- (NO_COVER_NAMES) are added to `exposed` when given, for the key 4 report.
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

-- Where a ray from (ax, az) with planar step (dx, dz) per unit s enters and
-- leaves the oval grown by `grow` (the 1" zone around a base; exact for round
-- bases, within a few hundredths of an inch for ovals). nil if it misses.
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

-- What each crossed piece did in the last analysis, for key 4:
-- { order = {guid...}, pieces = {[guid] = {obj, kind, cover, why, coverDenied, obscures,
--   solid, opening, connected, hidden, rampart}}, exposed = {[guid] = obj} }
local lastReport = { order = {}, pieces = {}, exposed = {} }

-- Sets coverState / obscuredState for the current shooter (objModel, sight
-- lines from the cone at `sp`) and target.
function analyseTerrain(target, sp)
	coverState, obscuredState, tooCloseState = nil, false, false
	lastReport = { order = {}, pieces = {}, exposed = {} }
	-- A target with its own cover rule: record, per sight line, whether each
	-- piece's part there is Heavy and how tall (above the killzone floor).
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
	-- Within 2" is measured in 3D: a target on Vantage right above the shooter
	-- is as far away as the height between the bases.
	local flatGap = math.max(0, ovalGap(shooter, fullTarget))
	local rise = shooterBottom - targetBottom
	local coverAllowed = math.sqrt(flatGap * flatGap + rise * rise) > COVER_DENIED_WITHIN
	tooCloseState = not coverAllowed
	local a = { x = sp.x, y = shooterBottom + RAY_LIFT, z = sp.z }
	local ty = targetBottom + RAY_LIFT
	-- The shooter's own terrain never intervenes. The target's Vantage is
	-- judged on its own (targetSupport); off Vantage the target's terrain
	-- intervenes only when the target is higher than the shooter.
	local skip, targetSupport = {}, {}
	supportsOf(objModel, skip)
	if targetOnVantage then
		supportsOf(ObjMiniTarget, targetSupport)
		for key in pairs(skip) do
			-- Both on the SAME piece (e.g. level 1 and the top of one stronghold):
			-- shot at from below, it is still the target's Vantage (light cover);
			-- otherwise it is the shooter's own terrain and never intervenes.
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
	-- For the target's cover rule: this stretch's type and height on line ctx.ray
	-- (an unmeasurable top -- above the probe -- counts as very tall).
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
	-- One solid stretch of a ray (from `o`, unit u). ctx: nearTarget (within 1"
	-- of the target from here on), leaveShooter (more than 1" from the shooter
	-- from here on), level (a line at the target's floor level, all of it
	-- within 1" of the target), ray (which line of the fan).
	local function judge(entry, o, u, sIn, sOut, ctx)
		local obj = entry.obj
		if targetSupport[guidOf(obj)] then
			entry.connected = true
			if sOut >= ctx.nearTarget then
				if fromBelow and not ctx.level then
					giveCover(entry, "light", "vantage")
				elseif rampartTop(obj, o, u, sIn, sOut) - targetBottom < INSIGNIFICANT_RAMPART then
					-- A low lip (e.g. the small Volkus stronghold's) is Insignificant.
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
			-- From below, what is under the target's floor isn't visible to it.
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
				-- Only the feet are crossed: Insignificant and Exposed.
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
		-- Ask the target which pieces its rule ignores; the rest stands.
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

-- Cover/obscured readout in the shared top-centre HUD (kt-hud.lua, composed in
-- front of the cone), shown to everyone: Shoot (player colour) / the text / notes.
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

-- Key 4: the result plus what each terrain piece on the sight lines does.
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
	analyseTerrain(shrink(baseEllipse(ObjMiniTarget), 0.02), lineOrigin())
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

-- TTS 2.0 cancels the player's drag when a script moves a HELD object, so the
-- held cone can't be kept on the base edge. While it is dragged (locked to the
-- base) it is hidden and a stand-in -- a locked, non-interactable copy -- sits on
-- the base edge toward the hand and carries the lines and the range label. On
-- drop the stand-in goes and the cone itself is snapped there.
local standIn = nil

local function allColors()
	local ok, colors = pcall(function() return Player.getColors() end)
	return ok and type(colors) == "table" and colors or {}
end

local function startStandIn()
	if standIn ~= nil or not spawnObject or not self.getCustomObject then return end
	local okC, custom = pcall(function() return self.getCustomObject() end)
	if not okC or type(custom) ~= "table" then return end
	local copy = spawnObject({
		type = "Custom_Model",
		position = lineOrigin(),
		rotation = { 0, 0, 0 },
		scale = self.getScale(),
		sound = false,
	})
	if copy == nil then return end
	copy.setCustomObject(custom)
	copy.setLock(true)
	copy.interactable = false
	copy.use_gravity = false
	copy.setName("Targeting cone")
	copy.setTags({ "KTUI_ToolActive" })
	copy.createButton({ click_function = "gg", function_owner = self, label = "", position = { 0, 0.5, 0 },
		rotation = { 0, 0, 0 }, width = 5, height = 5, font_size = 150, font_color = { 1, 1, 1 } })
	standIn = copy
	pcall(function() self.setInvisibleTo(allColors()) end)
end

local function endStandIn()
	if standIn ~= nil then
		local copy = standIn
		standIn = nil
		pcall(function() copy.destruct() end)
	end
	pcall(function() self.setInvisibleTo({}) end)
end

-- The object the lines and the range label are on: the stand-in while dragging.
function drawOn()
	if pickedUp and standIn ~= nil then return standIn end
	return self
end

function onPickUp(cp)
	activeColor = cp
	pickedUp = true
	if lockEnabled then startStandIn() end
	startLuaCoroutine(self, "movModel")
end

function movModel()
	while (pickedUp == true) do
		posicionLock()
		coroutine.yield(0)
	end
	return 1
end

-- Where the lines start: the base edge toward the cone when locked, else the
-- cone itself.
function lineOrigin()
	local sp = self.getPosition()
	if lockEnabled and objModel ~= nil then return { x = newX, y = posY, z = newZ } end
	return { x = sp.x, y = sp.y, z = sp.z }
end

function posicionLock(forceAnalysis)
	objModel = getObjectFromGUID(GUIDModel)
	posY = objModel.getPosition().y + 0.5
	local mouse = self.getPosition()
	newX, newZ = mouse.x, mouse.z
	if lockEnabled then
		newX, newZ = edgeToward(baseEllipse(objModel), mouse.x, mouse.z)
	end

	if not pickedUp then
		self.setPosition(lineOrigin())
		self.setVelocity({0,0,0})
		self.setAngularVelocity({0,0,0})
		self.setRotation({0,0,0})
	elseif not lockEnabled then
		endStandIn()
	elseif standIn ~= nil then
		standIn.setPosition(lineOrigin())
		standIn.setRotation({0,0,0})
	end
	refrescaVectores(forceAnalysis)
end

function onDropped(cp)
	if pickedUp == true then
		pickedUp = false
		-- The hand lets go this frame: snap once it no longer holds the cone.
		Wait.frames(function()
			posicionLock(true)
			endStandIn()
		end, 1)
	end
end

function refrescaVectores(forceAnalysis)
	if estado_cono ~= 2 then return end
	local lambda = 1
	local ancho_linea = 0.04
	local holder = drawOn()
	local sp = lineOrigin()
	-- The stand-in was just put on the line origin; the held cone isn't there.
	local here = holder == self and self.getPosition() or sp
	-- Offset from the cone to where the lines start (non-zero only while held).
	local dx, dy, dz = sp.x - here.x, sp.y - here.y, sp.z - here.z
	local target = shrink(baseEllipse(ObjMiniTarget), ancho_linea * 0.5)
	local pY = ObjMiniTarget.getPosition().y - sp.y + 0.05
	local x1, z1, x2, z2 = tangentPoints(target, sp.x, sp.z)

	-- Line points are local to the cone (unrotated, unit scale); each line runs
	-- from the tip (0, -0.45, 0) at the line origin past its tangent point by `lambda`.
	local function extended(wx, wz)
		local sX, sZ = wx - sp.x, wz - sp.z
		local Cy = pY + 0.45
		local mag = math.sqrt(sX * sX + Cy * Cy + sZ * sZ)
		return { x = dx + sX + lambda * sX / mag, y = dy + pY + lambda * Cy / mag, z = dz + sZ + lambda * sZ / mag }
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
		points = { extended(x1, z1), { x = dx, y = dy - 0.45, z = dz }, extended(x2, z2) },
		color = lineColor,
		thickness = ancho_linea,
		rotation = {0, 0, 0},
	}}
	if obscuredState then
		local arc = {}
		for _, p in ipairs(facingPoints(target, sp.x, sp.z)) do
			arc[#arc + 1] = { x = dx + p[1] - sp.x, y = dy + pY + 0.05, z = dz + p[2] - sp.z }
		end
		vectorLines[2] = { points = arc, color = COL_OBSCURED, thickness = 0.12, rotation = {0, 0, 0} }
	end
	holder.setVectorLines(vectorLines)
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
	if standIn ~= nil then pcall(function() standIn.destruct() end) end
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
	-- Spawned by the KT Targeting node after the player picked the target: start
	-- with it selected, so the lines are drawn right away.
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
	if drawOn() ~= self then pcall(function() drawOn().editButton({index=0, label=hip.."''"}) end) end
end

function onObjectPickUp(selfpc, targetObj)
	if estado_cono == 1 then
		-- Dragging the cone itself isn't a pick; the shooter can't be its own target.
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
