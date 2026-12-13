--[[ ============================================================================
  SPRINT MOVEMENT TOOL  (Proof of Concept, v2)
  For the Exodite Dragon Masters (Draconic Steeds) team.

  What a sprint is
  ----------------
  A sprint is up to two STRAIGHT legs with a SINGLE pivot between (or before)
  them. The straight distance travelled is capped at 9" total; pivots are free
  and limited to +/-45 degrees. Unlike the standard KT move tool, direction is
  locked to the model's facing and turns only happen at the one allowed pivot.

  Legal shapes
  ------------
    * move                      (one straight leg, < 9", no pivot)
    * move -> pivot -> move      (classic: turn once mid-sprint)
    * move -> pivot              (first leg used 8-9", no budget left to move on)
    * pivot -> move              (pivot BEFORE moving, then up to 9" straight)
  Only ONE pivot is ever allowed. Straight legs count toward the 9" budget
  (each rounded UP to the whole inch when spent); pivots cost nothing.

  Controls
  --------
  Number input works two ways, with NO key binding needed either way:
    * NUMPAD - TTS "scripting buttons" (which default to the numpad); these
      fire anywhere, even while aiming at the table.
    * Number ROW - via onNumberTyped, which fires while your pointer is over
      the model. During a sprint an invisible button follows your cursor on
      the model, so the row registers wherever you aim.
  While a sprint is active, for the driving player:
    1 = straight move            (first step only)
    2 = pivot from FRONT of base
    3 = pivot from CENTRE of base
    4 = pivot from BACK of base
    9 = confirm / finish straight, no (further) pivot
    0 = cancel the whole sprint  (any step)
    5 = AUTO / FREE: terrain rules on / off for this action (each starts AUTO)
  (9 and 0 are used for finish/cancel - kept apart from the 1-4 mode keys so
   they aren't hit by accident, matching the standard move tool.)
  Mouse (via an invisible click catcher over the reach, like the Move tool):
    LEFT-click  = apply / commit the current step (and advance)
    RIGHT-click = step back one (undo), or cancel from the first step
  You aim with your pointer the whole time; the click is captured at your
  current aim point so the distance/angle you see is what you get.

  Straight steps support BACKWARD movement: drag the line behind the model to
  reverse. Backward is capped at 3" total for the whole sprint (forward still
  uses the separate 9" budget). Per the errata a sprint can't move BOTH forward
  and backward: the first straight leg that moves locks the direction, so if it
  went backward the second leg can only go backward (and vice versa).

  The model itself does NOT move mid-sprint: committed legs/pivots are shown as
  corridors + a ghost and the model lands in one go when the sprint finishes.
  So it can pivot "through" other models/terrain between the legs (Exodite FAQ)
  without having to be physically placed at the pivot point.

  Terrain (only on the KT Move node, which measures it with its shared terrain
  helpers -- see Ter below): what the operative's rules make of it comes from
  the MODEL (ktSprintRules, e.g. the Exodite MOUNTED block: Drakesteed Agility,
  the Leap ploy, the pivot FAQ -- Accessible +1" per part under 2", no crossing
  2"+ parts or walls, no ending on Vantage over 2", ...). Operatives are passed
  through; the action can't end where the rules say it can't be placed.

  Step flow
  ---------
    idle --Begin--> S1 --(straight)--> PIVOT --(pivot)--> S2 --(straight)--> done
                       \--(pivot first)------------------> S2 --------------> done
  * S1  : default straight; press 2/3/4 to make it a pivot, 1 to go back to
          straight. Left-click commits. If committed straight -> PIVOT step.
          If committed as a pivot (pivot-first) -> jumps straight to S2.
  * PIVOT: press 2/3/4 to choose the pivot anchor, drag to turn (+/-45deg).
          Left-click commits -> S2 (or finishes if <1" budget remains).
          Press 9 here to finish with NO pivot (just the first leg) - e.g. a
          short 2" straight shuffle and done.
  * S2  : straight only. Left-click (or 9) finishes. Right-click backs up.

  Preview
  -------
  Each straight leg is drawn as a corridor: a centre line plus two parallel
  edge lines offset by half the base width, showing the swept path of the base.
  A cyan ghost of the base (oval) is drawn at the destination, oriented to the
  final heading, so you can see exactly where the model lands.

  Injection-safe loading
  -----------------------
  This file can be APPENDED to a model that already has its own script (e.g. a
  KTUI mini) without breaking it:
    * onLoad / onPickUp / onScriptingButtonDown / onNumberTyped are CHAINED
      (host runs first).
    * It never WRITES self.script_state, so saved state (wounds, roles, base,
      etc.) is untouched. It only READS script_state to size the base ghost.
    * The click catcher is a round per-player catch area on a tiny hidden
      helper object plus a transparent cursor-following button on the model,
      removed by its own click_function so it never calls clearButtons().
    * Globals it adds are uniquely named (setupSprintTool, sprintOnPickUp,
      sprintCatcherClick, sprintCatcherUIClick, sprintScriptingButton + chained handlers).

  Assumes 1 TTS unit = 1 inch (KT-UI table convention). Change UNITS_PER_INCH
  if your table scale differs. POC: uses Global vector lines, so run one sprint
  at a time.
============================================================================ ]]

-- ------------------------------------------------------------------ tuning ---
local MAX_INCHES     = 9        -- total straight distance cap
local MAX_PIVOT_DEG  = 45       -- max single turn, left or right
local MAX_BACK_INCHES = 3       -- total BACKWARD straight distance cap
local UNITS_PER_INCH = 1        -- world units per inch (KT-UI table = 1)

-- Click-catcher, the same as the Move tool's: a round catch area over the step's
-- reach, object XML UI on a tiny hidden helper (only the driving player sees and
-- clicks it; opponents click through), plus a small transparent button on the
-- model that follows the cursor (hovering it = hovering the model, so the number
-- ROW works and the key help pops up). Both are placed in world space, so they
-- can't come out rotated/mirrored against the reach.
-- CATCHER: helper tag, UI owner (nil = this model), UI click handler, panel id
-- prefix, pending hook. The Move node's Sprint session swaps this line.
local CATCHER = { tag = "KTSprintCatcher", owner = nil, click = "sprintCatcherUIClick", id = "ktSprintCatcher_", pending = nil }
local CATCHER_MARGIN_IN    = 1           -- inches of catch area past the reach
local CATCHER_MIN_REACH_IN = 4           -- smallest catch radius
local CATCHER_LIFT_IN      = 0.6         -- catch area height above the committed point
local CATCHER_STRIPS       = 12          -- round area = this many horizontal panels
local CATCHER_HELPER_SCALE = 0.4
local CATCHER_HELPER_SINK_IN = 6.0       -- helper sits this far below the surface
local CATCHER_UI_UNITS_PER_IN = 100
-- button-units per inch (follower button size).
local CATCHER_UNITS_PER_IN = 450
-- Cursor follower: a CURSOR_CATCHER_IN square, re-placed when the cursor drifts
-- CURSOR_RECENTER_IN from its centre, at most every CURSOR_MIN_INTERVAL s.
local CURSOR_CATCHER_IN   = 2.0
local CURSOR_RECENTER_IN  = 0.6
local CURSOR_MIN_INTERVAL = 0.1

-- Leap (Exodite special move): reposition the base freely by aiming, with FREE
-- 360 rotation, clamped so ANY part of the base stays within MAX_LEAP_INCHES of
-- ANY part of the original footprint (edge-to-edge gap). Rotation is STEPPED:
-- each tap of 1/2 (numpad OR number row) turns the base LEAP_ROT_STEP degrees.
-- Taps are BATCHED: every tap adds/subtracts one step to a pending counter that
-- is flushed to curHeading on the next preview tick, so rapid taps within a
-- frame all count (n taps = n steps) instead of being swallowed. This keeps the
-- turn smooth regardless of how fast you tap.
local MAX_LEAP_INCHES   = 1     -- max edge-to-edge gap from the original base
local LEAP_ROT_STEP     = 5     -- degrees turned per 1/2 tap (numpad or number row)
local LEAP_STEPS        = 32    -- oval perimeter samples for the gap clamp

-- Pivot/Turn aiming: how far past +/-45deg the pointer may stray before the
-- ghost hides (so aiming behind the model doesn't snap to a weird 45deg turn).
local PIVOT_AIM_TOL = 22        -- degrees of tolerance outside the turn cone

-- Live distance/angle readout drawn as a 3DText object near the ghost.

-- Default base footprint (mm), used only when a model exposes NO base metadata.
-- Long axis (z) runs along the model's facing. The tool prefers each model's
-- ACTUAL base: KTUI script_state.base, then datacard GMNotes "Base", then the
-- physical footprint (so models with different base sizes all work).
local DEF_BASE_MM_LONG = 75     -- oval length (front-to-back), mm
local DEF_BASE_MM_WIDE = 42     -- oval width (side-to-side), mm
local BASE_MM_LONG   = DEF_BASE_MM_LONG
local BASE_MM_WIDE   = DEF_BASE_MM_WIDE
local MM_TO_INCH     = 0.0393701

-- Baseline facing offset (degrees) added to a KTUI mini's transform-forward.
-- The common/correct Exodite sculpts run head-first at 0, so the default is 0.
-- Mirrored/alternate models come out reversed -- the player flips them with the
-- "Rotate base 90" menu item, which stores a per-model kt_front (e.g. 180) that
-- is ADDED to this. Plain objects (no KTUI base) always use 0.
local KTUI_FACING_OFFSET = 0

-- Drawing
local PREVIEW_HZ     = 60       -- preview / rotation refresh rate (Hz)
local LINE_HEIGHT    = 0.20     -- how high above the base to draw the preview
local LINE_THICKNESS = 0.12
local COL_LEG        = { 0.20, 0.85, 0.30 }  -- active leg / corridor (green)
local COL_LEG_DONE   = { 0.12, 0.45, 0.18 }  -- already-committed legs (dim)
local COL_PIVOT      = { 1.00, 0.75, 0.10 }  -- amber pivot marker / prompts
local COL_LIMIT      = { 0.55, 0.55, 0.55 }  -- grey +/-45 guide lines
local COL_GHOST      = { 0.30, 0.90, 1.00 }  -- cyan destination footprint
local COL_ORIG       = { 0.55, 0.55, 0.55 }  -- grey original footprint (Leap)
local COL_BLOCKED    = { 0.95, 0.10, 0.10 }  -- a step the terrain rules refuse (red)

-- --------------------------------------------------------------- constants ---
local PHASE_IDLE  = "idle"
local PHASE_S1    = "s1"        -- first step: straight OR pivot (mode-selectable)
local PHASE_PIVOT = "pivot"     -- middle step: pivot only
local PHASE_S2    = "s2"        -- last step: straight only
local PHASE_LEAP  = "leap"      -- Exodite Leap: free reposition + free rotate

-- ------------------------------------------------------------------- state ---
local phase        = PHASE_IDLE
local controlColor = nil        -- player driving the current sprint

-- committed cumulative transform (updated as each step is applied)
local startY       = 0          -- model Y (kept constant)
local startPos     = nil        -- where the sprint began (for cancel restore)
local startHeading = nil        -- visual heading at the start (for cancel restore)
local curPos       = nil        -- Vector, committed planar position
local curHeading   = 0          -- committed heading (degrees)
local spentInches  = 0          -- straight budget already used (rounded up)
local backSpent    = 0          -- BACKWARD straight distance used (raw inches)
local rawStraight  = 0          -- exact straight distance travelled (for readout)
local facingOffset = 0          -- deg added to transform-forward -> visual facing
local committedLegs = {}         -- { {a=,b=,heading=}, ... } straight corridors
local legDir       = 0          -- direction lock: 0 = none yet, 1 = forward only, -1 = backward only

-- current step's selected mode
--   S1:    "straight" | "pivotFront" | "pivotCenter" | "pivotBack"
--   PIVOT: pivotOrigin is used instead ("front" | "center" | "back")
local s1Mode       = "straight"
local pivotOrigin  = "center"
local turnOnly     = false      -- "Turn" action: a single pivot, no movement
local history      = {}

-- Leap state (Exodite special move)
local leapOrig        = nil     -- original planar centre {x,z} (fixed anchor)
local leapOrigHeading = 0       -- original heading (the footprint doesn't turn)
local leapOrigPts     = nil     -- cached original oval perimeter points
local leapPendingRot  = 0       -- net rotation steps tapped since the last tick
                                -- (+ = clockwise, - = anticlockwise); flushed in tick()

-- Live readout (distance/angle) shown as a screen-space HUD (Global.UI), shared
-- with the Move tool via the same ktmove_hud container, so it never occludes
-- terrain and always renders top-centre in the driving player's colour.
local readoutText    = nil      -- text to show this tick (nil = hide)
local readoutPos     = nil      -- world {x,z} of the measurement (unused by the HUD)

-- live preview cache (refreshed every tick; used by commit/confirm)
local prevStraight = 0          -- signed inches of the active straight leg
local prevEndPos   = nil        -- Vector end of the active preview
local prevHeading  = 0          -- heading at the end of the active preview

local loopHandle    = nil
local lastReport    = nil
local catcherActive = false
local catcherTooltip = nil       -- tooltip for the current catcher (varies by Sprint/Turn/Leap)
local lastCatcherKey = nil       -- guard: only rebuild the catcher when its shape/placement changes
local catcherHelper = nil        -- the spawned helper carrying the catch area
local catcherSpawning = false    -- helper spawn in flight (spawnObjectData is async)
local syncCatcher                -- fwd decl; defined with the catcher, called from tick()
local followCursor               -- fwd decl; cursor-following button, called from tick()
local applyToModel               -- fwd decl; places the model at the final sprint result

-- --------------------------------------------------------------- utilities ---
local function toUnits(inches) return inches * UNITS_PER_INCH end
local function toInches(units) return units / UNITS_PER_INCH end

-- Ceil inches to the 1-decimal precision the HUD shows. The readout and the
-- whole-inch charge (spentInches ceil) are both CEILINGS -- just at different
-- accuracy (1 vs 0 decimals) -- so they always agree and never grant free
-- movement. The tiny epsilon only absorbs float noise on a clean whole value.
-- (Backward travel is raw-tracked/capped, so it keeps its raw readout.)
local function ceilToShown(inches) return math.ceil((inches - 1e-6) * 10) / 10 end

-- Heading (degrees) of a planar vector, matching TTS yaw: forward = (sin,0,cos)
local function headingOf(x, z) return math.deg(math.atan2(x, z)) end

-- Unit planar direction for a given heading (degrees)
local function dirFromHeading(h)
	local r = math.rad(h)
	return { x = math.sin(r), z = math.cos(r) }
end

-- Normalise an angle difference into [-180, 180]
local function wrap180(a) return (a + 180) % 360 - 180 end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

-- Feedback goes to the top-centre HUD, never the chat: while the sprint runs it
-- is shown under the readout for a few seconds (KT_SPRINT_NOTICE, a global so it
-- adds no local to the model script); otherwise as a short HUD notice.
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

-- Active-sprint registry: one Global var per player colour holding the GUID of
-- the model that player is currently sprinting (or "" for none), so the mode /
-- rotate / finish / cancel game-keys can reach that model even when the cursor
-- is aimed at the table, past the click catcher. PRIMITIVE strings only (a table
-- stored via Global.setVar is owned by the creating script and crashes another
-- model's script on re-store); strings copy safely across scripts.
local function setActiveSprint(pc, on)
	if not pc then return end
	local key = "KT_SPRINT_ACTIVE_" .. pc
	if on then
		Global.setVar(key, self.getGUID())
	elseif Global.getVar(key) == self.getGUID() then
		Global.setVar(key, "")
	end
end

-- ---------------------------------------------------------------- base dims --
-- Figure out the model's ACTUAL base so the ghost + corridor match it (and so
-- future models with different bases just work). Tries, in order:
--   1) KTUI live state:  script_state.base = { x = width, z = length } (mm)
--   2) datacard GMNotes: "Base" = "LxW" (oval) or a number (round), in mm
--   3) physical footprint: getBoundsNormalized() (world inches -> mm)
--   4) the DEF_BASE_MM_* fallback.
-- Only KTUI state (1) also applies the mesh-facing offset (see above).
local function parseBaseString(s)
	-- "75x42" / "75 x 42" -> length 75, width 42 ; a lone number -> round base.
	local a, b = tostring(s):match("(%d+%.?%d*)%s*[xX]%s*(%d+%.?%d*)")
	if a and b then return tonumber(a), tonumber(b) end
	local n = tonumber(s)
	if n then return n, n end
	return nil, nil
end

local function refreshBaseDims()
	BASE_MM_LONG, BASE_MM_WIDE = DEF_BASE_MM_LONG, DEF_BASE_MM_WIDE
	facingOffset = 0

	-- 1) KTUI live state.
	local ss = self.script_state
	if ss and ss ~= "" then
		local ok, data = pcall(function() return JSON.decode(ss) end)
		if ok and type(data) == "table" and type(data.base) == "table" then
			local bx = tonumber(data.base.x)   -- width  (side-to-side)
			local bz = tonumber(data.base.z)   -- length (front-to-back)
			if bx and bx > 0 and bz and bz > 0 then
				BASE_MM_WIDE, BASE_MM_LONG = math.min(bx, bz), math.max(bx, bz)
				-- Facing = transform-forward + KTUI_FACING_OFFSET (default 0, i.e.
				-- correct sculpts run head-first) + a per-model kt_front offset
				-- (0/90/180/270, cycled by the "Rotate base 90" menu item) that
				-- corrects mirrored/alternate sculpts so Sprint/Turn/Leap don't run
				-- tail-first. Absent kt_front = 0 = no change.
				local ktf = tonumber(data.kt_front) or 0
				facingOffset = KTUI_FACING_OFFSET + ktf
				-- The ghost + corridor always run long-along-heading (an oval's
				-- front is on its long axis), so LONG/WIDE come from max/min
				-- (models from before KT_MODEL_FACING may still hold swapped x/z).
				return
			end
		end
	end

	-- 2) datacard GMNotes "Base".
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

	-- 3) physical footprint (adapts to any model's real size).
	local bOk, b = pcall(function() return self.getBoundsNormalized() end)
	if bOk and b and b.size and b.size.x > 0 and b.size.z > 0 then
		BASE_MM_WIDE = b.size.x / MM_TO_INCH
		BASE_MM_LONG = b.size.z / MM_TO_INCH
	end
end

local function halfLong() return (BASE_MM_LONG * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function halfWide() return (BASE_MM_WIDE * 0.5) * MM_TO_INCH * UNITS_PER_INCH end

-- Enemy control ranges (1"), drawn as orange rings like the Move tool's: a
-- Sprint may enter them, so they are only shown, never enforced. Enemies are
-- KTUI minis of another team (first keyword after "Operative") or of the same
-- team owned by another player (mirror matches). Scanned once per action.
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

-- --------------------------------------------------------------- geometry ----
local function remainingInches() return math.max(0, MAX_INCHES - spentInches) end

-- Remaining budget usable in each direction, honouring the errata lock: a
-- sprint can't mix forward and backward legs, so once a straight leg has moved
-- one way the other direction's budget is 0.
local function fwdAvail()
	if legDir < 0 then return 0 end
	return remainingInches()
end
local function backAvail()
	if legDir > 0 then return 0 end
	return math.max(0, MAX_BACK_INCHES - backSpent)
end

-- Straight leg preview from curPos along curHeading toward the pointer. Allows
-- BACKWARD movement (negative projection); magnitude clamped to the remaining
-- budget in the allowed direction(s). Returns signed inches, the end Vector,
-- and the (unchanged) heading.
local function straightPreview(pointer)
	local fdir  = dirFromHeading(curHeading)
	local px, pz = pointer.x - curPos.x, pointer.z - curPos.z
	local proj  = px * fdir.x + pz * fdir.z          -- signed world units
	local remFwdU  = toUnits(fwdAvail())
	local remBackU = toUnits(backAvail())
	local d        = clamp(proj, -remBackU, remFwdU)
	local endPos = { x = curPos.x + fdir.x * d, y = curPos.y, z = curPos.z + fdir.z * d }
	return toInches(d), endPos, curHeading
end

-- The fixed anchor point of a pivot for a given origin, at (pos, heading).
local function pivotAnchor(origin, pos, heading)
	local fdir = dirFromHeading(heading)
	local hl   = halfLong()
	if origin == "front" then
		return { x = pos.x + fdir.x * hl, z = pos.z + fdir.z * hl }
	elseif origin == "back" then
		return { x = pos.x - fdir.x * hl, z = pos.z - fdir.z * hl }
	end
	return { x = pos.x, z = pos.z }                  -- centre
end

-- Pivot preview: turn the facing toward the pointer, clamped to +/-45deg,
-- rotating about the chosen anchor. Aiming works in TWO cones: the FRONT cone
-- aims the front of the base at the pointer (normal turn); the BACK cone aims
-- the REAR of the base at the pointer (inverse turn), so pointing behind the
-- model turns it toward you instead of snapping to max. Between the cones (the
-- sides) there is no valid aim. Returns new heading, new centre Vector, the
-- anchor point, the signed turn delta, and whether the aim is valid.
local function pivotPreview(pointer, origin, pos, heading)
	local anchor  = pivotAnchor(origin, pos, heading)
	local desired = headingOf(pointer.x - anchor.x, pointer.z - anchor.z)
	local raw     = wrap180(desired - heading)          -- front-aim angle
	local rawBack = wrap180(raw - 180)                  -- rear-aim angle
	local base, valid
	if math.abs(raw) <= MAX_PIVOT_DEG + PIVOT_AIM_TOL then
		base, valid = raw, true                         -- front cone: aim the front
	elseif math.abs(rawBack) <= MAX_PIVOT_DEG + PIVOT_AIM_TOL then
		base, valid = rawBack, true                     -- back cone: aim the rear (inverse)
	else
		base, valid = 0, false                          -- side dead zone: no aim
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

-- --------------------------------------------------------------------- leap ---
-- Sample the model's oval base perimeter (planar {x,z}) at a centre/heading.
-- Used to measure the edge-to-edge gap for the Leap clamp.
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

-- Smallest distance between two sampled perimeters (world units). Once the two
-- ovals separate this equals the edge-to-edge gap; while overlapping it stays
-- near zero, which is fine for the clamp (overlap is always a legal Leap).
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

-- Clamp a desired Leap centre so the base's edge stays within MAX_LEAP_INCHES of
-- the original footprint. The ghost slides along the original->pointer line: if
-- the far end is legal it's used as-is, otherwise a binary search finds the
-- furthest legal point on that line for the current (ghost) heading.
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

-- ---------------------------------------------------------------- terrain ----
-- Terrain for Sprint / Turn / Leap. This part is generic: it MEASURES (with the
-- KT Move node's shared terrain helpers, bridge.terrain -- the same lineTerrain
-- the Move action uses) and asks the MODEL what its rules make of it:
-- self.call("ktSprintRules", ...) on operatives that carry KT_SPRINT_RULES (the
-- Exodite MOUNTED block, exodite-mounted-rules.lua: Drakesteed Agility, Leap,
-- the pivot FAQ). Measured heights are inches above the killzone floor:
--   leg / leap: the parts the corridor (centre + both base edges) runs into
--   end:        the lowest / highest surface under the base, on an operative?
--   pivot:      what the base outline sweeps over (every 5 degrees)
-- Without the helpers (this file on a model on its own) or without rules on the
-- model, only distance counts, as before. Key 5: FREE (distance only) for the
-- current action; each action starts AUTO.
-- One local table: the Move node's session function is near the 200-local limit.
local TERRAIN_HELPERS = nil
-- REACH_IN: surfaces higher than this above the base are overhead (an upper
-- floor the base can stand under), not something it stands on or sweeps through.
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

-- The model's verdict on measured terrain ({extra, blocked, notes}).
function Ter.ask(params)
	local ok, out = pcall(function() return self.call("ktSprintRules", params) end)
	if not ok or type(out) ~= "table" then return { extra = 0, notes = {} } end
	out.extra = tonumber(out.extra) or 0
	out.notes = type(out.notes) == "table" and out.notes or {}
	return out
end

-- Height of a measured top above the killzone floor (inches).
function Ter.height(top) return toInches(top - Ter.floor) end

function Ter.name(obj)
	local n = obj and tostring(obj.getName() or "") or ""
	return n:find("%S") and n or "terrain"
end

-- The three corridor lines a -> b (centre and both base edges, `side` = unit
-- vector to one side, `hw` = half the base's width) at foot level: the parts
-- they run into ({height, wall, insig, razor, name}), whether a line hit Wall
-- terrain, and the access points the centre goes through (open doors /
-- breaches / hatchways, doors in a building's mesh -- the Move tool's; a
-- building it goes through a door of is no obstacle).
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

-- A straight Sprint leg: { extra (Accessible inches), blocked (reason), notes }.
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

-- Our base outline at (x, z, heading): the centre + n points around the oval,
-- shrunk a hair so a base touching something doesn't count as on it.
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

-- Whether our base at (pos, heading) overlaps another operative's base.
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

-- Why the base can't be placed at (pos, heading), or nil; and the height to place it at.
function Ter.endCheck(pos, heading)
	if not Ter.on() then return nil, nil end
	local key = string.format("E%.2f|%.2f|%.1f", pos.x, pos.z, heading)
	local hit = Ter.cache[key]
	if hit then return hit.why, hit.y end
	local lo, hi = nil, nil
	for _, p in ipairs(Ter.outline(pos.x, pos.z, heading, 12)) do
		local top = Ter.T.surface(p.x, p.z, startY + toUnits(6)) or Ter.floor
		-- An upper floor overhead (open space under it) isn't what the base stands on.
		if Ter.height(top) > Ter.REACH_IN and Ter.overhead(nil, p.x, p.z, top) then
			top = Ter.T.surface(p.x, p.z, startY + toUnits(6), startY + toUnits(Ter.REACH_IN)) or Ter.floor
		end
		lo, hi = math.min(lo or top, top), math.max(hi or top, top)
	end
	local why = Ter.ask({ kind = "end", lo = Ter.height(lo), hi = Ter.height(hi),
		onOperative = Ter.onOperative(pos, heading) }).blocked
	-- Placed on what is under it when that is a level, raised surface.
	local y = (not why and Ter.height(hi) >= Ter.STEP_IN and toInches(hi - lo) < Ter.STEP_IN) and hi or nil
	Ter.cache[key] = { why = why, y = y }
	return why, y
end

-- Whether obj's top (any terrain's, obj nil) at (x, z) is overhead: open space
-- under it at foot level (an upward ray from just above the base's level meets
-- an underside). A ray starting inside a solid piece (a wall) reports nothing.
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

-- A pivot from (pos, heading) about `origin` by `delta` degrees: what the base
-- outline sweeps over, sampled every 5 degrees; nil, or why it can't.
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

-- Leap from the original footprint to (pos): the 1" is measured on the line
-- between them (the corridor from the old centre to the new one).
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

-- Orange note lines for the readout.
function Ter.note(text) return "\n<color=#" .. Ter.WARN .. ">- " .. text .. "</color>" end

-- ----------------------------------------------------------------- drawing ---
local function line(a, b, color, thick)
	local ay = (a.y or curPos.y) + LINE_HEIGHT
	local by = (b.y or curPos.y) + LINE_HEIGHT
	return {
		points    = { { a.x, ay, a.z }, { b.x, by, b.z } },
		color     = color,
		thickness = thick or LINE_THICKNESS,
	}
end

-- Corridor for a straight leg: centre line + two parallel edges offset by half
-- the base width, showing the swept path of the base.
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

-- Grey full-range straight guide: the swept corridor of the base over the whole
-- reachable straight distance - the two base SIDES (no centre line) plus a
-- half-oval cap of the base at EACH end (forward tip and backward tip), so you
-- can see exactly how far the base reaches either way.
local function appendRangeGuide(out, pos, heading, fwdInches, backInches, color)
	local fdir = dirFromHeading(heading)
	local side = dirFromHeading(heading + 90)
	local hw   = halfWide()
	local aL   = halfLong()
	local f    = toUnits(fwdInches)
	local b    = toUnits(backInches)
	local cf   = { x = pos.x + fdir.x * f, z = pos.z + fdir.z * f }   -- centre at max forward
	local cb   = { x = pos.x - fdir.x * b, z = pos.z - fdir.z * b }   -- centre at max backward
	local thin = LINE_THICKNESS * 0.6
	local y    = pos.y + LINE_HEIGHT
	-- Left / right swept edges (base sides).
	table.insert(out, line({ x = cb.x + side.x * hw, y = pos.y, z = cb.z + side.z * hw },
	                       { x = cf.x + side.x * hw, y = pos.y, z = cf.z + side.z * hw }, color, thin))
	table.insert(out, line({ x = cb.x - side.x * hw, y = pos.y, z = cb.z - side.z * hw },
	                       { x = cf.x - side.x * hw, y = pos.y, z = cf.z - side.z * hw }, color, thin))
	-- Half-oval cap of the base at each end (t sweeps 180deg through the tip).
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
	if f > 1e-3 then cap(cf, -math.pi / 2) end   -- forward half (front tip)
	if b > 1e-3 then cap(cb,  math.pi / 2) end   -- rear half (back tip)
end

-- Grey reachable cone (a "range map"): the sector the base's front tip can reach
-- by pivoting up to +/-spanDeg and then spending the remaining straight budget.
-- Drawn as an outer arc plus the two side edges from the model centre.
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

-- Pivot helper: a small cross drawn at the pivot anchor point. (The allowed
-- turn range is shown separately by the grey reach cone.)
local function appendPivotGuides(out, anchor, heading, y)
	local m = 0.35
	table.insert(out, line({ x = anchor.x - m, y = y, z = anchor.z }, { x = anchor.x + m, y = y, z = anchor.z }, COL_PIVOT))
	table.insert(out, line({ x = anchor.x, y = y, z = anchor.z - m }, { x = anchor.x, y = y, z = anchor.z + m }, COL_PIVOT))
end

-- Closed oval outline (the base) centred at (cx,cy,cz), long axis along heading.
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

	-- Front marker: a small chevron ">" at the front edge, pointing along the
	-- heading, so the model's facing (and any rotation) is easy to read.
	local col = color or COL_GHOST
	local m   = math.max(0.18, math.min(aLong, bWide) * 0.55)
	local fex = cx + fdir.x * aLong           -- centre of the front edge
	local fez = cz + fdir.z * aLong
	local y   = cy + LINE_HEIGHT
	local apex  = { fex + fdir.x * m, y, fez + fdir.z * m }
	local barbL = { fex + sdir.x * m * 0.8, y, fez + sdir.z * m * 0.8 }
	local barbR = { fex - sdir.x * m * 0.8, y, fez - sdir.z * m * 0.8 }
	table.insert(out, { points = { barbL, apex, barbR }, color = col, thickness = LINE_THICKNESS })
end

-- Draw everything: committed legs (dim) + the active preview + the end ghost.
local function redraw(active, endPos, endHeading)
	local lines = {}
	for _, leg in ipairs(committedLegs) do
		appendCorridor(lines, leg.a, leg.b, leg.heading, COL_LEG_DONE)
	end
	-- The model stays at its start until the sprint ends, so mark the committed
	-- mid-sprint footprint (where the pivot / second leg starts from).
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

-- --------------------------------------------------------- distance readout --
-- The live distance/angle is shown in the shared top-centre HUD in the Global
-- UI (kt-hud.lua: ktHudEnsureShared / ktHudWrite), the same rows the Move tool
-- uses, instead of a world-space 3DText, so terrain never hides it. Rows are
-- plain Text lines, never rich text, so getXml round trips keep working.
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

-- Injection-safe wrappers so the begin/finish/cancel call sites read the same as
-- before but now drive the shared screen-space HUD.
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
		-- The readout everyone sees (kt-hud.lua ktHud): the action in the player
		-- colour, the distance in white, messages as notes; only changes are sent.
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

-- ------------------------------------------------------------- update loop ---
-- Grey reach cones from a pivot anchor: pivot +/-45, then spend the remaining
-- straight budget forward and/or backward. A direction the lock has ruled out
-- (or with no budget left) gets no cone.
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

-- A straight step's preview on the terrain: the leg is shortened to what the
-- budget still pays for once its Accessible inches are added, drawn red when a
-- rule refuses it, and the readout shows the cost and why.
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
	-- The cost breakdown is the rules' (leg.costText), e.g. +1" Accessible +1" razor wire.
	local cost = type(leg.costText) == "string" and leg.costText or string.format('+%d"', leg.extra)
	local text = string.format('%.1f"', ((d >= 0) and ceilToShown(d) or math.abs(d)) + leg.extra)
		.. (d < 0 and " back" or "") .. (leg.extra > 0 and ("  (" .. cost .. ")") or "")
	-- Where it would end, then what is in the way (a later pivot / leg may still
	-- move it off a place it can't end on; finishing there is refused).
	if endWhy then text = text .. Ter.note(endWhy) end
	if why and why ~= endWhy then text = text .. Ter.note(why) end
	for _, note in ipairs(leg.notes) do text = text .. Ter.note(note) end
	readoutText = text
	readoutPos  = { x = (curPos.x + e.x) * 0.5, y = curPos.y, z = (curPos.z + e.z) * 0.5 }
	return e, h
end

-- A pivot's preview: refused when the base sweeps through a wall / tall part;
-- a Turn (it ends the action) also needs a place the base can be put.
function Ter.pivotStep(origin, delta, np, nh)
	local why = Ter.pivot(curPos, curHeading, origin, delta)
	if not why and turnOnly then why = Ter.endCheck(np, nh) end
	Ter.cur = { why = why }
	if why then
		Ter.ghostCol = COL_BLOCKED
		readoutText = "<color=#" .. Ter.WARN .. ">- " .. why .. "</color>"
	end
end

-- Why the action can't end at (pos, heading) now (shown, nothing done), or nil.
function Ter.refuse(pc, why)
	if not why then return false end
	msg(pc, "Can't do that: " .. why .. ".", { 1.0, 0.62, 0.10 })
	return true
end

local function tick()
	if phase == PHASE_IDLE or not controlColor then return end
	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	syncCatcher()   -- match the catch area to the current step's reach (no-op unless it changed)
	followCursor(pointer)

	local active = {}
	local endPos, endHeading
	readoutText, readoutPos = nil, nil
	Ter.cur, Ter.ghostCol = nil, nil

	if phase == PHASE_S1 and s1Mode == "straight" then
		-- Grey full-range guide: the whole straight budget you could still spend.
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		endPos, endHeading = Ter.straight(pointer, active)

	elseif phase == PHASE_S1 then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, s1Origin(), curPos, curHeading)
		-- Grey reachable cones from the pivot anchor (moves with the mode): pivot
		-- +/-45, then spend the straight budget FORWARD or BACKWARD.
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
			Ter.pivotStep(s1Origin(), delta, np, nh)
		else
			prevEndPos = nil   -- side dead zone: hide ghost, block commit
		end

	elseif phase == PHASE_PIVOT then
		local nh, np, anchor, delta, valid = pivotPreview(pointer, pivotOrigin, curPos, curHeading)
		-- Reach cones from the pivot anchor (moves with the chosen mode): forward
		-- and/or backward, only in the direction(s) the lock still allows.
		appendPivotReach(active, anchor)
		appendPivotGuides(active, anchor, curHeading, curPos.y)
		if valid then
			prevStraight, prevEndPos, prevHeading = 0, np, nh
			endPos, endHeading = np, nh
			Ter.pivotStep(pivotOrigin, delta, np, nh)
		else
			prevEndPos = nil   -- side dead zone: hide ghost, block commit
		end

	elseif phase == PHASE_S2 then
		appendRangeGuide(active, curPos, curHeading, fwdAvail(), backAvail(), COL_LIMIT)
		endPos, endHeading = Ter.straight(pointer, active)

	elseif phase == PHASE_LEAP then
		-- Rotation is STEPPED and BATCHED: handleDigit only accumulates taps into
		-- leapPendingRot; we flush the whole batch to curHeading ONCE here so any
		-- number of taps landing between two ticks all register (n taps = n steps).
		if leapPendingRot ~= 0 then
			curHeading = curHeading + leapPendingRot * LEAP_ROT_STEP
			leapPendingRot = 0
		end
		-- Here we just clamp the aimed position to the current heading and preview.
		local pos = clampLeapPos(pointer, curHeading)
		prevStraight, prevEndPos, prevHeading = 0, pos, curHeading
		-- Grey ghost = original footprint (the 1" anchor); cyan = destination.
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

-- --------------------------------------------------------- click catcher ----
-- LEFT-click = apply, RIGHT-click = back, anywhere in the catch area or on the
-- cursor follower. The model stays put until the sprint finishes, so the area is
-- centred on the committed sprint point (Leap: the original footprint) and
-- rebuilt only when that point or the reach changes, never per frame.

-- Remove the cursor follower (high->low: removeButton reshuffles indices).
local function clearCatcherButtons()
	local idx = {}
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "sprintCatcherClick" then idx[#idx + 1] = b.index end
	end
	table.sort(idx, function(a, b) return a > b end)
	for _, i in ipairs(idx) do self.removeButton(i) end
end

-- Radius (inches) of the round catch area: the larger remaining budget plus a
-- base half-length (Leap: the 1" gap plus a whole base length) plus a margin.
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

-- The round area as CATCHER_STRIPS horizontal panels, each as wide as the
-- circle at its widest point in the strip (they overlap a little: no gaps).
-- visibility = the driving player: inactive (no raycast) for everyone else.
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

-- Destroy this model's leftover helpers (save/reload mid-sprint).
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
			-- The sprint ended while the spawn was in flight: don't leave it behind.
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

-- Re-place / resize the catch area when the committed point or reach changes
-- (a leg commits, a step-back, a mode change).
syncCatcher = function()
	if not catcherActive then return end
	local key = catcherKey()
	if key == lastCatcherKey then return end
	lastCatcherKey = key
	placeCatcher()
end

-- Cursor follower: created once per sprint, then only MOVED with editButton
-- (remove + recreate left stale buttons for the other players).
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
	-- Button positions use a MIRRORED x axis vs positionToLocal.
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

-- ------------------------------------------------------------ history/undo ---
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

-- ------------------------------------------------------------ state changes --
-- Only called when the action FINISHES: mid-sprint the model never moves (the
-- ghost/corridors show the committed path), so it can pivot "through" other
-- models or terrain and continue, and lands in one go at the end.
applyToModel = function()
	local r = self.getRotation()
	local _, top = Ter.endCheck(curPos, curHeading)
	self.setPosition({ curPos.x, top and (startY + top - Ter.floor) or startY, curPos.z })
	-- curHeading is the VISUAL facing; convert back to the model's transform
	-- rotation (undo the KTUI mesh offset) so the mini doesn't spin 180.
	self.setRotation({ r.x, curHeading - facingOffset, r.z })
end

local function finishSprint(pc, text)
	stopLoop()
	clearPreview()
	removeCatcher()
	destroyDistText()
	setActiveSprint(pc or controlColor, false)
	applyToModel()
	-- The rules' reminders for the committed legs (e.g. equipment to remove).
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
	-- the model never moved mid-sprint, but restore defensively (e.g. physics nudge)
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

-- "Turn": a single pivot only (no movement). Starts straight in the pivot step;
-- 2/3/4 pick the anchor, drag to turn (+/-45deg), left-click applies & finishes.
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

-- "Leap" (Exodite special move): reposition the base freely by aiming, clamped
-- so any part of the base stays within 1" of any part of the original footprint,
-- with 360 rotation via STEPPED taps of 1/2 (numpad or number row), each turning
-- LEAP_ROT_STEP degrees. Left-click applies; right-click / 0 cancels.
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
	-- Errata: a sprint can't move both forward and backward. The first leg that
	-- actually moves locks the direction for the rest of the sprint.
	if legDir == 0 and math.abs(d) > 1e-3 then
		legDir = (d < 0) and -1 or 1
	end
end

local function commitPivot(newHeading, newPos)
	curPos     = { x = newPos.x, y = curPos.y, z = newPos.z }
	curHeading = newHeading
end

-- LEFT-click: apply the current step and advance.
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
			-- Callout: distance moved only (the next step is the pivot).
			msg(pc, string.format('Moved: %.1f"%s.', moved, prevStraight < 0 and " back" or ""), COL_LEG)
		else
			-- pivot-first: this pivot IS the single pivot; jump to the final
			-- leg. No callout - the pivot angle isn't useful info.
			if not prevEndPos then return end
			if Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
			pushHistory()
			commitPivot(prevHeading, prevEndPos)
			phase      = PHASE_S2
			lastReport = nil
		end

	elseif phase == PHASE_PIVOT then
		-- Applying the pivot: no callout (angle isn't useful info).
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
			-- nothing left to move in the allowed direction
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

-- RIGHT-click: undo one step (or cancel from the first step).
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

-- Key 9: lock in the current step and finish. In a straight step it commits the
-- current straight move (so a short "2" and stop" needs no exact end aim). In
-- the pivot step it APPLIES the current pivot and finishes (skips the final
-- straight leg) - i.e. "apply this rotation and stop here".
local function finishStraightNoPivot(pc)
	if phase == PHASE_PIVOT then
		if prevEndPos and Ter.refuse(pc, Ter.cur and Ter.cur.why) then return end
		if Ter.refuse(pc, (Ter.endCheck(prevEndPos or curPos, prevEndPos and prevHeading or curHeading))) then return end
		if prevEndPos then commitPivot(prevHeading, prevEndPos) end
		finishSprint(pc, string.format('Sprint complete: %.1f" total.', rawStraight))
		return
	end
	if phase == PHASE_S1 or phase == PHASE_S2 then
		-- The step as the last preview showed it (shortened by Accessible terrain).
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

-- Number-key mode selection for the current step.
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
	-- PHASE_S2 is straight-only: number keys 1-4 do nothing.
end

-- Unified digit handler (0-9), shared by the numpad scripting buttons and the
-- number ROW (onNumberTyped). Returns true if it consumed the digit.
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
		-- Deliberate single-press commands first: 9 = apply, 0 = cancel.
		if digit == 9 then advance(pc); return true
		elseif digit == 0 then cancelSprint(pc); return true end
		-- Stepped + BATCHED rotation. CRITICAL: TTS merges rapid same-key presses
		-- on the number ROW into ONE multi-digit number (three quick 1s arrive as
		-- 111, not three 1s), so an exact `digit == 1` test DROPS fast taps -- which
		-- is why they "didn't register". We DECOMPOSE the number into its digits and
		-- queue each one: every 1 = -1 step, every 2 = +1 step (11 -> two -1;
		-- 12 -> -1 then +1). The tick loop applies the summed total, so no tap is
		-- lost no matter how fast you tap.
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

-- ----------------------------------------------------------------- wiring ----

-- Invisible catcher handler. altClick == true means a right-click.
function sprintCatcherClick(_, playerColor, altClick)
	if phase == PHASE_IDLE then return end
	if controlColor and playerColor ~= controlColor then return end
	if altClick then stepBack(playerColor) else advance(playerColor) end
end

-- Catch-area (helper XML UI) handler: "-1" = left, "-2" = right click.
function sprintCatcherUIClick(player, mouseButton, _id)
	if mouseButton ~= "-1" and mouseButton ~= "-2" then return end
	sprintCatcherClick(nil, player and player.color, mouseButton == "-2")
end

-- TTS scripting buttons = the NUMPAD by default (index 10 == the "0" key). No
-- hover needed, so this works while aiming at the table. Every digit (incl. the
-- Leap 1/2 rotate) is a discrete TAP routed straight to handleDigit -- there is
-- no held-key state, so a press always registers.
function sprintScriptingButton(index, playerColor)
	local digit = index == 10 and 0 or index
	handleDigit(playerColor, digit)
end

-- Release handler kept as a harmless no-op: the numpad rotate keys are now
-- stepped taps (see sprintScriptingButton), so nothing needs to happen on key-up.
function sprintScriptingButtonUp(index, playerColor)
end

-- Hotkey entry points, called on the HOVERED model by the global hotkeys in
-- setupSprintTool. Each begins its action only when idle. Mirrors the Move/Dash
-- hotkeys in move-tool.lua.
function sprintHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginSprint((params or {}).color) end
end
function turnHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginTurn((params or {}).color) end
end
function leapHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginLeap((params or {}).color) end
end

-- Named-hotkey entry points on the model for the in-action controls (mode /
-- rotate / finish / cancel). They mirror the number-row / numpad inputs but as
-- rebindable game keys, and are phase-guarded so each only fires when its step
-- is live: mode keys during a Sprint/Turn step, rotate keys during a Leap.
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

-- Resolve the model a player is currently sprinting: prefer the active-sprint
-- registry (works even when the cursor is aimed away, past the catcher), fall
-- back to the hovered object. Then call fn on it with { color = ..., ...extra }.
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

-- Registers the context-menu items plus optional keyboard shortcuts. Advancing/
-- cancelling happen via clicks and number keys, so only the entry points live in
-- the menu.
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
	-- Optional keyboard shortcuts. Registered ONCE globally (guarded via Global
	-- vars) so they aren't re-registered by every model; each callback starts the
	-- action on whatever model the player is HOVERING. Bind keys under
	-- Options -> Controls -> Game Keys ("KT: Sprint/Turn/Leap (hovered model)").
	-- Sprint/Turn/Leap only exist on MOUNTED operatives, so these keys only act on
	-- models that carry this tool.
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
	-- In-action controls as rebindable game keys (mode / rotate / finish / cancel),
	-- routed to the ACTIVE sprint model via the registry so they work while the
	-- cursor is aimed at the table. Bind under Options -> Controls -> Game Keys.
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

-- A quiet teardown for when the player physically PICKS UP the model mid-sprint:
-- stop the preview, drop the HUD/catcher, but DON'T snap the model back and
-- DON'T broadcast a "cancelled" message -- the pickup is a deliberate manual
-- reposition, not a cancel, so it shouldn't give false "Sprint cancelled" feedback.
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

-- A manual pickup is NOT a cancel: tear down the preview/HUD/catcher quietly and
-- leave the model where the player drops it (no snap-back, no callout).
function sprintOnPickUp(playerColor)
	if phase ~= PHASE_IDLE then abortSprint() end
end

-- The actions the operative UI's Move button cycles (ktui-action-buttons.lua).
-- Set after the KT_TOOLS connector's, so MOUNTED operatives get these.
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

-- onLoad / onPickUp / onScriptingButtonDown are CHAINED: any pre-existing
-- handler runs first, then ours. Standalone the previous handler is nil, so
-- only ours runs. Appended onto a host model (e.g. a KTUI mini) the host's
-- handlers still run, so nothing is lost. This is why the tool is injection-safe.
local _sprint_prev_onLoad = onLoad
function onLoad(...)
	-- pcall-guard the host's onLoad: a broken host extender (e.g. a third-party
	-- KTUI / Command Node extender that errors inside its own refreshUI) must not
	-- abort loading and drop the Sprint tool. Our setup always runs; the host keeps
	-- whatever it managed to complete before the error.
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

-- Number ROW typed while hovering the model (no binding needed). The cursor
-- follower is a transparent button on the model under the cursor, so the number
-- ROW works wherever the player aims. We consume the row here and return true so the host's default
-- (e.g. setting wounds) is suppressed; when idle we defer to the host.
local _sprint_prev_onNumberTyped = onNumberTyped
function onNumberTyped(playerColor, number, alt)
	if phase ~= PHASE_IDLE and (not controlColor or playerColor == controlColor) then
		handleDigit(playerColor, number)
		return true
	end
	if _sprint_prev_onNumberTyped then return _sprint_prev_onNumberTyped(playerColor, number, alt) end
end
