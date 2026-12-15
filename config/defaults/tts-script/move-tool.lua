--[[ ============================================================================
  MOVE TOOL  (Proof of Concept, v1)
  A general Kill Team "Normal Move" helper for any operative.

  What a move is
  --------------
  Unlike the Exodite sprint (locked facing + a single pivot), a normal move is a
  FREE PATH: you travel up to your Move stat in as many straight legs as you
  like, changing direction at each leg. Each leg's distance rounds UP to the
  whole inch when spent (so a 1.5" leg costs 2"). Movement is measured in full
  3D, so climbing or dropping onto terrain automatically costs distance.

  Controls
  --------
  While a move is active, for the driving player:
    1 = -1" to the max move   (injured, difficult terrain, etc.)
    2 = +1" to the max move   (charge, terrain bonus, etc.)
    3 = toggle AUTO / FREE    (see "Auto and Free" below)
    9 = finish (commits the current leg, applies the move)
    0 = cancel the whole move
  Mouse (via an invisible click catcher over the reach area, shown ONLY to the
  driving player -- the opponent clicks straight through it):
    LEFT-click  = commit the current leg and start the next one
    RIGHT-click = undo the last leg (or cancel from the first leg)
  The number ROW reaches the model only while it is HOVERED. Over the catch area
  (object UI) no object counts as hovered, so a small invisible button on the
  model follows the driver's cursor (see CURSOR_CATCHER_IN): hovering it counts
  as hovering the model, so 1/2/3/9/0 work wherever you aim. The numpad
  (scripting keys) and the bindable "KT: Move ..." game keys work from anywhere.
  You aim with your pointer the whole time; the ghost follows the cursor,
  clamped to the remaining budget. Hovering the ghost over a building places it
  on top (the pointer already returns the surface under the cursor).

  Terrain on the path
  -------------------
  The corridor's three lines (both base edges + centre) turn ORANGE where they
  run into terrain at foot level (cast level at both the start and end height).
  What the lines cross is grouped into obstacles in path order; EACH obstacle is
  its own climb and drop, charged automatically (AUTO_PENALTY): climb =
  ceil(vertical), min 2"; drop = first 2" free per action, the rest rounded up. The
  readout shows them separately, e.g. 6.0" / 6" (+2" climb +2" drop). Moving
  over razor wire (name or first description line "razor wire") costs +1" more
  per piece (+1" razor wire). Ladders (name / first description line starts with
  "ladder") are moved through for free; finishing on one is warned. Once per
  action, a climb onto the feature a ladder is against (terrain 2"+ tall within
  1" of it, never equipment) costs 1" (+1" climb (ladder)) when the ladder is
  within 1" of the base where it climbs and the climb ends at most 1" above
  the ladder's top; the rest of that climb (onto another
  feature) and later climbs are normal. A Dash
  can't climb: those lines turn RED and the step is refused (dropping is fine).
  A building's full wall can't be climbed over where it has a floor / roof right
  behind it (or in front): that would go through the Vantage -- blocked like a
  wall; go through a door, or over a stretch with nothing above.
  Close Quarters (Gallowdark, Tomb World): walls ("Wall..." descriptions, Wall
  terrain such as closed doors/breachable walls, closed hatchways) can't be
  crossed (RED, refused). An open door / breached wall / open hatchway can be
  moved through when the base's CENTRE crosses its halfway line within the open
  span (the outline the targeting lines use): Accessible, +1" (+1" access).
  Rays also run 0.5" up, so walls floating slightly above the board still block.
  Climbs/drops are drawn horizontal + vertical, never diagonal through terrain: a
  drop walks level, then goes straight down above the destination (that column
  must be clear: no dropping through a roof -- RED, refused); a climb walks level
  to the piece it climbs, straight up, then level.
  Enemy control range: passing or ending within 1" of an ENEMY operative on a
  Move/Dash is WARNED about ("blocked by control range", orange), not refused --
  it also needs the enemy to be visible, which can't be automated. An ENEMY is
  an operative (a KTUI mini whose script_state.owner differs from this model's
  owner -- works in mirror matchups; unowned minis are ignored). Their 1" rings
  are drawn orange (not red: red / blue are the player colours). Charge (Move +
  2") may go in, and the readout
  warns when it doesn't end in control range of an enemy. A Move that STARTS in
  control range is a Fall Back: it may move through control range, the readout
  and the finish message say "Fall Back", and it warns
  when it would end in control range. (A Dash starting there stays blocked.)
  A step the budget can't cover (distance + penalty) is refused. Use 1/2 to
  hand-apply any other rule-based cost (and to correct the automatic one).

  Auto and Free
  -------------
  Every move starts in AUTO: everything in "Terrain on the path" above is
  applied, and an INJURED operative (fewer than half its starting wounds, read
  from KTUI) gets -2" on a Move/Charge, but not below a 4" Move (a Dash stays
  3"); the readout shows (injured -2"). Key 3 switches to FREE for situations the automation gets wrong
  (odd terrain, house rules): no terrain costs, walls, roofs, Dash climb limit,
  enemy control range or Injured -- just the distance, with 1/2 for any cost by hand.
  The readout shows [FREE]; 3 again returns to AUTO. Legs already committed
  keep the cost they were committed with.

  Preview
  -------
  A grey circle shows the remaining reach from the current point. A thin white
  line on the surface below each raised area (Vantage, upper floor, fire step)
  traces its edge straight down: where the base must clear an overhang to climb
  up (see Levels). Committed legs
  are drawn dim; the active leg is green; a cyan ghost of the base (with a front
  marker) shows where the model lands. The model itself stays put until the move
  FINISHES (like the sprint tool): a dim ghost marks the last committed point,
  undo just moves that back, and cancel leaves the model where it started. The
  circle + committed legs + that ghost are drawn on the catcher helper and only
  re-sent when a step changes them; only the active leg + ghost follow the cursor.

  Injection-safe loading
  -----------------------
  Can be APPENDED to a model that already has its own script:
    * onLoad / onPickUp / onDestroy / onScriptingButtonDown / onNumberTyped are CHAINED.
    * It never WRITES self.script_state (only reads it to size the base ghost).
    * The click catcher lives on its OWN tiny, hidden, non-interactable helper
      object (per-player XML UI), so it never touches the model's self.UI (owned
      by KTUI) or its buttons. The legacy "button" mode only removes its own
      button, so it never calls clearButtons().
    * Globals it adds are uniquely named (setupMoveTool, moveOnPickUp,
      moveCatcherClick, moveScriptingButton + chained handlers).

  Assumes 1 TTS unit = 1 inch. Change UNITS_PER_INCH if your table scale differs.
============================================================================ ]]

-- The whole tool runs in its own function: Lua allows only 200 locals per
-- function, and this block is appended to the (local-heavy) model script.
-- Its entry points are plain globals, so they still reach TTS and other blocks.
-- (The leading ";" keeps it from being read as a call on the previous block's last expression.)
;(function()

-- ------------------------------------------------------------------ tuning ---
local MOVE_DEFAULT   = 6        -- fallback Move stat when none can be read (inches)
local DASH_INCHES    = 3        -- Dash action always starts from this budget (inches)
local CHARGE_BONUS   = 2        -- Charge = Move stat + this (inches)
local UNITS_PER_INCH = 1        -- world units per inch (KT-UI table = 1)

-- Click-catcher: covers the CURRENT leg's REMAINING reach + a margin (centred on
-- curPos). As budget is spent (or the 1/2 keys change it) it re-centres and
-- shrinks (resizeCatcher) to what's left.
--   "player_ui" -- a transparent XML UI square on a tiny hidden helper object,
--                  with visibility = the driving player. It is INACTIVE for
--                  everyone else, so opponents click straight through it.
--   "button"    -- legacy: a transparent button on the model. Hovering it counts
--                  as hovering the model (number row works), but buttons are
--                  shared, so it blocks that area of the table for EVERY player.
local CATCHER_MODE         = "player_ui"
local CATCHER_MARGIN_IN    = 0.25        -- inches of catch area past the grey reach circle
local CATCHER_MIN_REACH_IN = 1.5         -- smallest catch radius (to click "finish" when spent)
-- "player_ui" mode shape: "round" = a stack of horizontal strips following the
-- reach circle; "square" = one square covering it (known-good fallback).
local CATCHER_SHAPE        = "round"
local CATCHER_STRIPS       = 12
local CATCHER_LIFT_IN      = 0.6         -- catcher height above the current point
-- "button" mode: button-units per inch. TUNING KNOB: raise = bigger, lower = smaller.
-- (14000/9 rendered ~2-3x too wide -- 40" for an 8" move; ~450 targets it.)
local CATCHER_UNITS_PER_IN = 450
-- "player_ui" mode: the helper is a locked, non-interactable BlockSquare this
-- small (invisible under the base); its UI is scaled back up by 1/scale.
local CATCHER_HELPER_SCALE = 0.4
-- In-game the object UI was CLIPPED to a fixed square (~5.5" on a 0.05-scale
-- helper), whatever the element size; the clip appears to grow with the helper's
-- scale (~110" per unit of scale), so 0.4 leaves ~44" of room. A BlockSquare is
-- big: at 0.4 it is ~5" across (seen in-game as black boxes poking through the
-- table and blocking models when sunk only 1"). So the helper is sunk this far
-- BELOW the current point (it is locked, so it stays put) to sit entirely under
-- the table; the UI is lifted back above the table.
local CATCHER_HELPER_SINK_IN = 6.0
-- "player_ui" mode: the catch area is ONE square Panel (the KTUI model script's
-- proven pattern: a top-level Panel with width/height + scale = 1/object scale).
-- UI units per inch of Panel size. TUNING KNOB: raise = bigger area.
local CATCHER_UI_UNITS_PER_IN = 100
local CATCHER_HELPER_TAG   = "KTMoveCatcher"
-- "player_ui" mode: number-row keys only reach the HOVERED object, and the UI
-- area is no object. So a small invisible button on the MODEL follows the
-- driver's cursor: hovering a model's button counts as hovering the model, so
-- 1/2/3/9/0 work wherever you aim. It only blocks the opponent on that small
-- spot. It is re-placed only when the cursor drifts CURSOR_RECENTER_IN from its
-- centre, at most once per CURSOR_MIN_INTERVAL s (buttons sync to every client).
local CURSOR_CATCHER_IN   = 2.0
local CURSOR_RECENTER_IN  = 0.6
local CURSOR_MIN_INTERVAL = 0.1
local CATCHER_TOOLTIP      = "Left click: step (click again = finish)\nRight click: undo\n1: -1\"   2: +1\"\n3: auto / free move\n9: finish   0: cancel"

-- Debug overrides, read from Global vars at move start (the dev test node toggles
-- them), so catcher variants can be compared in-game without rebuilding:
--   KT_MOVE_CATCHER_MODE         "button" | "player_ui"  (overrides CATCHER_MODE)
--   KT_MOVE_CATCHER_DEBUG        true -> catcher lightly visible + helper tinted red
--   KT_MOVE_HELPER_INTERACTABLE  true -> helper object stays interactable
local function catcherModeNow()
	local m = Global.getVar("KT_MOVE_CATCHER_MODE")
	if m == "button" or m == "player_ui" then return m end
	return CATCHER_MODE
end
local function catcherDebug() return Global.getVar("KT_MOVE_CATCHER_DEBUG") == true end

-- Network smoothing. Global vector lines are re-sent to EVERY client on each
-- change and rebuilt there, so a stream of tiny updates flickers for the other
-- players. Redraw only when the pointer moved at least VECTOR_GRID_IN, and at
-- most once every DRAW_EVERY_N_TICKS ticks (30 Hz / 2 = ~15 updates/s).
local VECTOR_GRID_IN     = 0.05
local DRAW_EVERY_N_TICKS = 2

-- Default base footprint (mm); used only when a model exposes no base metadata.
local DEF_BASE_MM_LONG = 32
local DEF_BASE_MM_WIDE = 32
local BASE_MM_LONG   = DEF_BASE_MM_LONG
local BASE_MM_WIDE   = DEF_BASE_MM_WIDE
local MM_TO_INCH     = 0.0393701

-- KTUI minis face the OPPOSITE way to their transform "forward"; offset the
-- ghost facing by this when a KTUI base is detected (see refreshBaseDims).
local KTUI_FACING_OFFSET = 180

-- Drawing
local PREVIEW_HZ     = 30
local LINE_HEIGHT    = 0.20
local LINE_THICKNESS = 0.12
local COL_LEG        = { 0.20, 0.85, 0.30 }  -- active leg (green)
local COL_LEG_DONE   = { 0.12, 0.45, 0.18 }  -- committed legs (dim green)
local COL_RANGE      = { 0.55, 0.55, 0.55 }  -- grey remaining-reach circle
local COL_GHOST      = { 0.30, 0.90, 1.00 }  -- cyan destination footprint
local COL_TOUCH      = { 1.00, 0.55, 0.00 }  -- a path line that runs into terrain (orange)
local COL_BLOCKED    = { 0.95, 0.10, 0.10 }  -- ... that would climb on a Dash (red: not allowed)
local COL_DOOR       = { 0.25, 0.55, 1.00 }  -- a door in a building's mesh (blue)

-- Terrain along the path. Each corridor line (both base edges + centre) is ray-
-- cast at foot level (PATH_LIFT_IN above its ends); a line that runs into
-- terrain is drawn COL_TOUCH. The tops of what it runs into give the climb:
--   climb = highest top - start height: costs ceil(climb), minimum CLIMB_MIN_COST
--   drop  = highest point - end height: DROP_FREE_IN of drop is free per ACTION
--           (shared by all drops of the move), the rest rounded DOWN
-- Rises / falls under Rules.STEP_IGNORE_IN are no climb or drop; gaps, jumps and
-- Accessible floors: see Rules. Rays run at
-- foot level, so walking UNDER an overhang is not a climb. AUTO_PENALTY = false
-- keeps the colouring but leaves the cost to the 1/2 keys.
local AUTO_PENALTY    = true
local PATH_LIFTS_IN   = { 0.1, 0.5 }   -- foot-level ray heights (0.5: some Tomb World walls float above the board)
local CLIMB_IGNORE_IN = 0.25
local CLIMB_MIN_COST  = 2
local DROP_FREE_IN    = 2
local TOP_PROBE_IN    = 12      -- look for a hit terrain's top from this far above
-- Close Quarters (Gallowdark, Tomb World): walls block movement outright. An
-- open access point (open door, breached wall, open hatchway -- the outline its
-- script draws, as used by the targeting lines) can be moved through when part
-- of the base crosses its halfway line within the open span; it is Accessible:
-- +ACCESS_COST. Crossing the halfway line outside the span is through the wall.
local ACCESS_COST     = 1
local RAZOR_WIRE_COST = 1       -- extra inches for each razor wire obstacle moved over
local OPENING_NAMES   = { "open door", "breached wall", "open hatchway" }
local WALL_NAMES      = { "closed door", "breachable wall", "closed hatchway", "hatchway closed" }
local PATH_IGNORE_TYPES = { Scripting = true, Surface = true, Hand = true, Card = true, Deck = true,
                            Dice = true, Tile = true }
local PATH_IGNORE_TAGS  = { "KTUIMini", "KTUI_ToolActive", "KT24Token", "KT_Objective", "KTMoveCatcher", "KTSprintCatcher" }
local PATH_BOARD_MIN_SIDE = 12  -- Board-type objects this wide are mats/boards, not terrain


-- Ignore a 2nd left-click within this many seconds of the previous accepted one:
-- a jittery mouse can fire a stray double-click that commits an extra step (+1").
-- Real clicks -- stepping, and the same-spot finish click -- are always well over
-- this apart, so only accidental double-clicks are swallowed.
local CLICK_DEBOUNCE_SEC = 0.2

-- A leg shorter than this (inches) counts as "no move" -> finish, not a step, and
-- the readout shows 0 additional. This is the "cancel" window: bring the ghost back
-- within this of the model to zero the next leg. Kept small (0.05") so the 0.05-0.1"
-- band is still available as a 0.1" step; also absorbs the same-spot finish residual
-- (sub-pixel / parallax off the catcher plane, ~0.000x").
local FINISH_EPS_IN = 0.05

-- --------------------------------------------------------------- constants ---
local PHASE_IDLE = "idle"
local PHASE_MOVE = "move"

-- ------------------------------------------------------------------- state ---
local phase        = PHASE_IDLE
local controlColor = nil

local baseMove     = MOVE_DEFAULT   -- the model's Move stat (inches)
local injuredCut   = 0              -- inches the Injured rule takes off (AUTO only; see injuredMoveCut)
local modifier     = 0              -- +/- inches from the 1/2 keys
local adjustQueue  = 0              -- queued 1/2 presses, applied in the tick loop
local usedInches   = 0              -- budget already spent (rounded up per leg)
local baseHeading  = 0              -- ghost facing (degrees; movement doesn't turn)
local facingOffset = 0
local startPos     = nil            -- Vector, where the move began
local curPos       = nil            -- Vector, current committed point (3D)
local committedLegs = {}            -- { {a=,b=}, ... }
local history      = {}
local autoMode     = true           -- AUTO: terrain/enemy rules applied; FREE (key 3): distance only
local lastLeftClickAt = -1          -- os.clock() of the last accepted left-click (debounce)

-- live preview cache
local prevRaw      = 0              -- inches of the active leg
local prevEndPos   = nil            -- Vector end of the active leg
local prevTerrain  = nil            -- legTerrain() of the active leg
local dashMode     = false          -- this is a Dash (no climbing allowed)
local chargeMode   = false          -- this is a Charge (Move + 2", may enter enemy control range)
local fallbackMode = false          -- a Move that STARTS in enemy control range: a Fall Back

local loopHandle    = nil
local catcherActive = false
local catcherHelper = nil       -- "player_ui" mode: the spawned helper object
local catcherSpawning = false   -- helper spawn in flight (spawnObject is async)
local activeCatcherMode = nil   -- catcher mode fixed for the current move
local lastMoveKey   = nil       -- guard: only edit the catcher when the reach/centre changes
local resizeCatcher  -- fwd decl; defined with the catcher, called from tick()
local followCursor   -- fwd decl; cursor-following number-key button, called from tick()

-- readout
local readoutText = nil
local lastSig     = nil             -- last draw signature (skip identical frames)
local ticksSinceDraw = 0            -- draw throttle (see DRAW_EVERY_N_TICKS)
local hudText     = nil             -- last HUD text sent (skip identical updates)
local lastAreaKey = nil             -- last area drawn on the helper (see areaLines)
local lastAreaOnHelper = false      -- whether the area is drawn on the helper

-- --------------------------------------------------------------- utilities ---
local function toUnits(inches) return inches * UNITS_PER_INCH end
local function toInches(units) return units / UNITS_PER_INCH end

-- Ceil inches to the 1-decimal precision the HUD shows. Both the readout and the
-- whole-inch charge are CEILINGS -- just at different accuracy (1 vs 0 decimals) --
-- so they always agree and never grant free movement (round-to-nearest would
-- shave up to ~0.05"). The tiny epsilon only absorbs float noise on a clean whole.
local function ceilToShown(inches) return math.ceil((inches - 1e-6) * 10) / 10 end

local function headingOf(x, z) return math.deg(math.atan2(x, z)) end
local function dirFromHeading(h)
	local r = math.rad(h)
	return { x = math.sin(r), z = math.cos(r) }
end

local function msg(pc, text, col)
	if pc and Player[pc] then Player[pc].broadcast(text, col or { 1, 1, 1 }) end
end

-- Active-move registry: one Global var per player color holding the GUID of the
-- model that player is currently moving (or "" for none), so the global
-- +1"/-1"/finish/cancel game-keys can reach that model even when the cursor is
-- aimed away from it (past the click-catcher).
--
-- IMPORTANT: use PRIMITIVE string vars, never a shared table. A table stored via
-- Global.setVar is OWNED by the script that created it; another model's script
-- (or the same model after a reload()) crashes with "Attempt to perform
-- operations with resources owned by different scripts" when it re-stores it.
-- Strings are copied across scripts, so they are safe to share.
local function setActiveMove(pc, on)
	if not pc then return end
	local key = "KT_MOVE_ACTIVE_" .. pc
	if on then
		Global.setVar(key, self.getGUID())
	elseif Global.getVar(key) == self.getGUID() then
		Global.setVar(key, "")
	end
end

-- ---------------------------------------------------------------- base dims --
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
				BASE_MM_WIDE, BASE_MM_LONG = bx, bz
				facingOffset = KTUI_FACING_OFFSET + (tonumber(data.kt_front) or 0)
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
		local wmm = b.size.x / MM_TO_INCH
		local lmm = b.size.z / MM_TO_INCH
		-- Reject a polluted read: getBoundsNormalized can balloon to the whole
		-- reach area if a leftover click-catcher BUTTON is counted in the bounds
		-- (seen on blank models). A real base -- even a winged/oval model -- is
		-- well under 120mm, so anything bigger keeps the sane default instead of
		-- an area-sized ghost.
		if wmm <= 120 and lmm <= 120 then
			BASE_MM_WIDE, BASE_MM_LONG = wmm, lmm
		end
	end
end

local function halfLong() return (BASE_MM_LONG * 0.5) * MM_TO_INCH * UNITS_PER_INCH end
local function halfWide() return (BASE_MM_WIDE * 0.5) * MM_TO_INCH * UNITS_PER_INCH end

-- Read the operative's Move stat: KTUI live state first (script_state.stats.Move),
-- then datacard GMNotes (stats.Move), else the default. This is why teams don't
-- need to set a move per operative - it comes from the datacard stat.
local function readMoveStat()
	-- 1) KTUI live state.
	local ss = self.script_state
	if ss and ss ~= "" then
		local ok, data = pcall(function() return JSON.decode(ss) end)
		if ok and type(data) == "table" and type(data.stats) == "table" then
			local v = data.stats.Move or data.stats.MOVE or data.stats.M
			local n = v and tonumber(tostring(v):match("%d+%.?%d*"))
			if n and n > 0 then return n end
		end
	end
	-- 2) datacard GMNotes.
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

-- Injured (fewer than half its starting wounds, as KTUI shows it): -2" Move,
-- but not below 4". Read from KTUI's live `state` (same script), else the saved
-- script_state. Returns the inches to take off a Move/Charge budget.
local INJURED_MOVE_CUT = 2
local INJURED_MOVE_MIN = 4
local function injuredMoveCut(moveStat)
	local s = state
	if type(s) ~= "table" then
		local ss = self.script_state
		if not ss or ss == "" then return 0 end
		local ok, data = pcall(function() return JSON.decode(ss) end)
		s = ok and data or nil
	end
	if type(s) ~= "table" or type(s.stats) ~= "table" then return 0 end
	local maxW = tonumber(s.stats.Wounds or s.stats.W)
	local w = tonumber(s.wounds)
	if not (maxW and w and maxW > 0 and w < maxW / 2) then return 0 end
	return math.min(INJURED_MOVE_CUT, math.max(0, moveStat - INJURED_MOVE_MIN))
end

-- --------------------------------------------------------------- geometry ----
local function maxInches() return math.max(0, baseMove + modifier - (autoMode and injuredCut or 0)) end
local function remainingInches() return math.max(0, maxInches() - usedInches) end

-- True surface height at world (x, z): a downward physics ray that ignores the
-- moving model itself, so it sees the real table/terrain/building surface even
-- when the cursor is over the (non-collider) click-catcher. When an `aimY` is
-- given (the cursor's reported height, lifted ~0.6 by the catcher) the ray picks
-- the surface NEAREST that level, so a landing point UNDER an overhang stays on
-- the lower floor instead of snapping to the overhang's top; only when aimY is
-- omitted does it keep the legacy "highest surface" pick. Only called when the
-- cursor moves (tick's signature gate), so the cast rate stays low.
local function surfaceY(x, z, fallbackY, aimY)
	local base = (curPos and curPos.y) or self.getPosition().y
	local hits = Physics.cast({
		origin       = { x = x, y = base + 25, z = z },
		direction    = { 0, -1, 0 },
		type         = 1,   -- ray
		max_distance = 60,
	})
	local best = nil
	for _, h in ipairs(hits or {}) do
		if h.hit_object ~= self and h.hit_object ~= catcherHelper and h.point then
			if aimY == nil then
				if best == nil or h.point.y > best then best = h.point.y end
			elseif best == nil or math.abs(h.point.y - aimY) < math.abs(best - aimY) then
				best = h.point.y
			end
		end
	end
	return best or fallbackY
end

-- Active leg preview: HORIZONTAL (2D) distance from curPos toward the pointer,
-- clamped to the remaining budget. Kill Team measures the move in 2D; a vertical
-- climb/drop is a separate penalty the player applies with the 1/2 keys. The
-- ghost sits on the ACTUAL surface under its landing point (via surfaceY), so it
-- tracks terrain/buildings instead of floating on the click-catcher's plane.
local function legPreview(pointer)
	-- No budget left: freeze the ghost exactly at the current point so it doesn't
	-- bob up/down with the cursor's surface height (there is nowhere left to go).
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

-- ------------------------------------------------------ terrain on the path --
-- Universal Equipment ladders (filled in below, after the Rules): moved
-- THROUGH as if they aren't there, so they are no path terrain.
local Ladders = { cache = {} }
function Ladders.isLadder(o)
	if not (o and o.getName) then return false end
	local hit = Ladders.cache[o]
	if hit == nil then
		local name = ktTerrainName(o)
		local desc = o.getDescription and ktPlainText(o.getDescription()):gsub("^%s+", "") or ""
		hit = name:sub(1, 6) == "ladder" or desc:sub(1, 6) == "ladder"
		Ladders.cache[o] = hit
	end
	return hit
end

-- Whether a ray hit is terrain the base runs into (not an operative, token,
-- objective, mat/board, table, our own model or catcher helper, a ladder).
local function isPathTerrain(obj)
	if obj == nil or obj == self or obj == catcherHelper or Ladders.isLadder(obj) then return false end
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

-- Whether two hit objects are the same piece (by reference or GUID: separate
-- Physics.cast calls may hand back different references to one object).
local function samePiece(a, b)
	if a == b then return true end
	local ok1, g1 = pcall(function() return a.getGUID() end)
	local ok2, g2 = pcall(function() return b.getGUID() end)
	return ok1 and ok2 and g1 ~= nil and g1 == g2
end

-- Top of `obj` at (x, z): the first hit on it of a ray straight down from well
-- above `fromY`. nil if the ray doesn't find it.
local function topOf(obj, x, z, fromY)
	local hits = Physics.cast({ origin = { x = x, y = fromY + toUnits(TOP_PROBE_IN), z = z },
		direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(TOP_PROBE_IN) * 2 })
	local best = nil
	for _, h in ipairs(hits or {}) do
		if h.point and samePiece(h.hit_object, obj) and (best == nil or h.point.y > best) then best = h.point.y end
	end
	return best
end

-- How far past a path ray's entry point the top is probed. The entry point is
-- ON the piece's side face, where a straight-down ray grazes the edge and hits
-- or misses at random (seen in-game: the climb came and went while the path
-- stayed orange); a little further in, the probe lands on the piece's top.
local TOP_PROBE_STEPS_IN = { 0.02, 0.06, 0.15, 0.3, 0.6 }

-- ------------------------------------------------- walls and access points ---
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

-- First non-blank description line, lower-cased (plain finds only: Lua patterns
-- over long table text can throw "pattern too complex" in TTS).
local function firstLine(obj)
	local text = ktPlainText(obj.getDescription())
	local start = text:find("%S") or 1
	local stop = text:find("\n", start, true)
	return text:sub(start, stop and stop - 1 or #text)
end

-- Frame helpers (same convention as the targeting cone).
local function toLocalFrame(f, wx, wz)
	local dx, dz = wx - f.x, wz - f.z
	local c, s = math.cos(f.h), math.sin(f.h)
	return dx * c - dz * s, dx * s + dz * c
end

-- An open access point's geometry (same as the targeting cone's): the span
-- along its long side covered by the outline its script draws. nil = not an
-- open access point (or no outline: then it's a plain wall).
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

-- Open access points on the table, found once per move (beginMove):
-- { [guid] = geometry }; openingKeys[guid] marks ray hits to leave to them.
local openings, openingKeys = {}, {}
local function guidKey(obj)
	local ok, g = pcall(function() return obj.getGUID() end)
	return (ok and g) or tostring(obj)
end

local function scanOpenings()
	openings, openingKeys = {}, {}
	for _, obj in ipairs(getAllObjects() or {}) do
		if ktOpenAccessPoint(obj, OPENING_NAMES) then
			local g = openingGeometry(obj)
			if g then
				openings[guidKey(obj)] = g
				openingKeys[guidKey(obj)] = true
			end
		end
	end
end

-- Insignificant terrain (fire steps, teleport pads, ...) is climbed onto and
-- over for free. Its name or first description line says so, or its
-- description does without "all other parts" (that is a whole feature, e.g. a
-- Stronghold whose description lists its Insignificant fire steps).
local function isInsignificant(obj)
	if obj == nil then return false end
	if ktPlainText(obj.getName()):find("insignificant", 1, true) then return true end
	if firstLine(obj):find("insignificant", 1, true) then return true end
	local desc = ktPlainText(obj.getDescription())
	return desc:find("insignificant", 1, true) ~= nil and not desc:find("all other parts", 1, true)
end

-- Razor wire: moving over it costs +RAZOR_WIRE_COST on top of the climb. Its
-- name or first description line says "razor wire" / "razorwire".
local function isRazorWire(obj)
	if obj == nil then return false end
	for _, text in ipairs({ ktPlainText(obj.getName()), firstLine(obj) }) do
		if text:find("razor wire", 1, true) or text:find("razorwire", 1, true) then return true end
	end
	return false
end

-- Wall terrain (blocks movement): "Wall..." descriptions (wall, wall column, wall
-- end, pillar), anything described as Wall terrain (closed doors, breachable
-- walls), closed hatchways, and an "open" piece with no outline to go through.
local function isWall(obj)
	if openingKeys[guidKey(obj)] then return false end
	local line = firstLine(obj)
	if line:sub(1, 4) == "wall" then return true end
	if ktPlainText(obj.getDescription()):find("wall terrain", 1, true) then return true end
	return nameStarts(obj, WALL_NAMES) or nameStarts(obj, OPENING_NAMES)
end

-- The leg a -> b (centre line) against every open access point: the base's
-- CENTRE crossing its halfway line within the open span is a way through
-- (+ACCESS_COST each); crossing it elsewhere along the piece is through its
-- wall. Returns accessCount, blocked.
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

-- Doors that are only part of a building's mesh (Volkus ruins / strongholds,
-- Octarius buildings): no separate object to find, so they are listed per
-- building MESH (the file id at the end of its mesh URL) as door lines in the
-- mesh's own coordinates (found from the models: the door panel's span on the
-- wall). A leg whose base CENTRE crosses a door line goes through the door:
-- Accessible, +ACCESS_COST, and that building is no climb for that leg -- but
-- only at the door's own LEVEL (5th value: its floor in mesh y): walking through
-- a ground-floor door on the floor, or dropping off a Vantage through an opening
-- in its rampart (Stronghold 2: no rampart to climb, +1" Accessible, the drop
-- still costs). A drop from a Vantage over a ground-floor door is no door
-- crossing, and nothing counts as a door on a climb.
-- TTS mirrors OBJ meshes on x; Global KT_MOVE_DOOR_MIRROR = false undoes that
-- (debug, from the test node) in case a door shows up on the wrong side.
-- One local table: the enclosing function is close to Lua's 200-local limit.
local Doors = (function()
	local D = { segs = {} }
	local DOOR_LEVEL_IN = 0.6   -- the base must be this close to a door's floor to go through it
	local MESH_DOORS = {
		-- Volkus
		["AD671DAAEC50D82C1A73515931A59AADFE3AB5A2"] = { { 0.35, -3.40, 1.48, -3.40, 0 } },   -- Stronghold
		["8751201E85CFFF5A52FC0377CBEB9D46D0A30182"] = {                                       -- Stronghold 2:
			{ 3.74, -0.37, 3.74, 0.51, 0 },       -- the door
			{ 3.74, -0.30, 3.74, 0.45, 2.90 },    -- the opening in the rampart above it
		},
		["4D04F0ACACDB65108880718A329CEBBDF7CA55AE"] = { { -0.38, -2.20, 0.65, -2.20, 0 } },  -- Large Ruin
		["DE502F598CA96040DFE03B564D2F38A31D165FA8"] = { { -0.96, 1.88, 0.45, 1.88, 0 } },    -- Large Ruin 2
		-- Octarius
		["AB485627B5B6A87F6CBFDF62C3FAE711DF8D8EB3"] = { { -1.20, 0.90, 0.04, 0.90, 0 } },    -- Heavy, Door, Vantage (round door: its widest span)
		["C2D85719F06A5F3F0E5FC0276D54AB8DDE12A753"] = { { 0.19, 1.30, 0.90, 1.30, 0 } },     -- Heavy, Door, Vantage, Hatch
	}

	local function meshKey(obj)
		local ok, c = pcall(function() return obj.getCustomObject() end)
		local url = ok and type(c) == "table" and c.mesh or nil
		if type(url) ~= "string" then return nil end
		return (url:match("(%x+)/?$") or ""):upper()
	end

	-- Door lines in world space for every listed building on the table (taken
	-- once per move: buildings don't move during it).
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

	-- Doors the centre line a -> b passes through: count and { [building key] = true }.
	-- The base crosses at the start height on a level leg or a drop (it walks
	-- level, then drops at the end); a climb never goes through a door.
	function D.cross(a, b)
		local count, through = 0, {}
		if b.y > a.y + toUnits(CLIMB_IGNORE_IN) then return count, through end
		local rx, rz = b.x - a.x, b.z - a.z
		for _, s in ipairs(D.segs) do
			local sx, sz = s.bx - s.ax, s.bz - s.az
			local den = rx * sz - rz * sx
			if math.abs(den) > 1e-9 and math.abs(a.y - s.y) <= toUnits(DOOR_LEVEL_IN) then
				local qx, qz = s.ax - a.x, s.az - a.z
				local t = (qx * sz - qz * sx) / den     -- along the leg
				local u = (qx * rz - qz * rx) / den     -- along the door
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

-- One corridor line a -> b at foot level. A base walks LEVEL and then climbs or
-- drops, so the line is cast horizontally at the start height (a rampart on a
-- Vantage edge) and at the end height (terrain at the destination) -- a straight
-- a->b line dives under a rampart when dropping off a platform. Each is cast
-- BOTH ways (a ray reports where it ENTERS a collider; starting inside one
-- reports nothing). Returns the pieces it runs into:
-- { [key] = { tIn, tOut, top } } with t the fraction along the leg (a forward
-- hit is where the line enters a piece, a backward hit where it leaves; a side
-- never hit means the line starts/ends inside it).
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
					p = { top = top, insig = isInsignificant(obj), razor = isRazorWire(obj) }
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

-- --------------------------------- jumps, gaps, Accessible floors, budget ---
-- One local for all of it (the 200-local limit).
--  * Small steps: a rise / fall under STEP_IGNORE_IN is no climb or drop (the
--    slight height differences the rules ignore, e.g. a Thermometric
--    Condenser's inner roof ledge). Fire steps are taller: those are found by
--    their Insignificant name / description instead.
--  * Dropping: only DROP_FREE_IN of drop is free per ACTION (all drops of all
--    legs of the move together), not per drop.
--  * Accessible floors (Bheta-Decima gantry floors, the Thermometric
--    Condenser's roof, anything whose name / first description line says
--    Accessible): an operative may climb up / drop down THROUGH them, +1" each.
--  * Gaps: where the surface under the path falls away and comes back (between
--    two platforms) and the base would fit in it, the operative drops in and
--    climbs out -- unless it JUMPS: from Vantage higher than JUMP_MIN_HEIGHT_IN
--    above the killzone floor, across a gap up to JUMP_MAX_GAP_IN wide, in one
--    straight increment (a leg is one). A jump ignores a landing height
--    difference of JUMP_IGNORE_IN or less, including a rampart there; a rampart
--    at the take-off edge is still climbed (the jump is from its top).
local Rules = (function()
	local R = {}
	R.STEP_IGNORE_IN     = 0.5
	local JUMP_MIN_HEIGHT_IN = 2.1    -- "higher than 2"" (models measure a hair off nominal)
	local JUMP_MAX_GAP_IN    = 4.05
	R.JUMP_IGNORE_IN     = 1
	local GAP_SAMPLE_IN      = 0.2    -- surface sampling step along the path
	local FLOOR_TYPES = { Surface = true, Board = true, Tile = true }

	local function hasText(obj, words)
		local name, line = ktPlainText(obj.getName()), firstLine(obj)
		for _, w in ipairs(words) do
			if name:find(w, 1, true) or line:find(w, 1, true) then return true end
		end
		return false
	end
	function R.isAccessibleFloor(obj)
		if obj == nil or openingKeys[guidKey(obj)] then return false end
		return hasText(obj, { "gantry", "condenser", "thermometric", "accessible" })
	end

	-- Free drop left for this action: DROP_FREE_IN minus what the committed legs used.
	function R.freeDropLeft()
		local used = 0
		for _, leg in ipairs(committedLegs) do
			used = used + ((leg.terrain and leg.terrain.dropFreeUsed) or 0)
		end
		return math.max(0, DROP_FREE_IN - used)
	end

	-- The object the point stands on (nil if nothing right under it).
	function R.standingOn(p)
		local hits = Physics.cast({ origin = { x = p.x, y = p.y + toUnits(0.3), z = p.z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(0.6) })
		local best, under = nil, nil
		for _, h in ipairs(hits or {}) do
			if h.point and h.hit_object ~= self and h.hit_object ~= catcherHelper
				and (best == nil or h.point.y > best) then
				best, under = h.point.y, h.hit_object
			end
		end
		return under
	end

	-- The killzone floor (table / mat / board) a hit is on, or nil.
	local function isFloor(obj)
		if obj == nil then return true end
		if not FLOOR_TYPES[obj.type] then return false end
		if obj.type == "Surface" then return true end
		local ok, b = pcall(obj.getBoundsNormalized)
		return ok and b and math.min(b.size.x, b.size.z) >= PATH_BOARD_MIN_SIDE
	end

	-- What the base would stand on at (x, z) below fromY, and the killzone
	-- floor there: highest terrain / floor hit; nil when the ray finds neither.
	local function surface(x, z, fromY)
		local hits = Physics.cast({ origin = { x = x, y = fromY, z = z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(40) })
		local top, floor = nil, nil
		for _, h in ipairs(hits or {}) do
			local obj = h.hit_object
			if h.point and obj ~= self and obj ~= catcherHelper then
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

	-- How far the base reaches along the unit direction (ux, uz), centre to edge.
	local function reach(ux, uz)
		local f = dirFromHeading(baseHeading)
		local c = ux * f.x + uz * f.z
		local s = math.sqrt(math.max(0, 1 - c * c))
		return math.sqrt((halfLong() * c) ^ 2 + (halfWide() * s) ^ 2)
	end
	R.reach = reach

	-- Terrain bounds near the move, taken once at move start (terrain doesn't
	-- move during a move). A leg whose corridor (the base's reach either side)
	-- touches none of them is open ground: the ray checks (path scan, gaps) are
	-- skipped, which is most legs and most of the per-frame cost.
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
					R.near[#R.near + 1] = { anywhere = true }   -- extent unknown: no shortcut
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

	-- The gaps the leg a -> b crosses, in path order:
	-- { t0, t1 (fractions along the leg), lip, land, bottom (heights), jump }.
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
		-- The boundary between samples k-1 and k where `ok` turns from want to not want.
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
					-- Off an edge for good: a drop (the leg's end), not a gap.
					cur = y
					i = i + 1
				else
					local t0 = edge(i, function(v) return v ~= nil and v >= lip - step end, true)
					local t1 = edge(j, landing, false)
					-- A higher landing within a base length + 1": carried on from the lip (see legTerrain).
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

-- Climb cost of one rise (inches) and drop cost of one fall.
local function climbCost(rise)
	if rise < Rules.STEP_IGNORE_IN then return 0 end
	return math.max(CLIMB_MIN_COST, math.ceil(rise - 1e-6))
end
-- `budget.free`: the free drop left this action (taken from; `used` adds up).
-- What is left after the free 2" is rounded UP, like a climb. A hair over a
-- whole inch (0.05", mesh noise) doesn't round up to the next inch.
local function dropCost(fall, budget)
	if fall < Rules.STEP_IGNORE_IN then return 0 end
	local free = math.min(budget.free, fall)
	budget.free, budget.used = budget.free - free, budget.used + free
	return math.max(0, math.ceil(fall - free - 0.05))
end

-- ------------------------------------------------------------- ladders ---
-- Universal Equipment ladders (errata, Key Downloads 02-12): "Once per action,
-- whenever an operative is climbing the terrain feature a ladder is placed
-- against, treat the vertical distance as 1" if the ladder is within that
-- operative's control range during that entire climb." The climb is vertical
-- at the one place the base meets the feature, so the ladder must be within 1"
-- of the base there (one straight leg passing through its 1" zone counts). The
-- feature it is against: terrain at least 2" tall within 1" of the ladder (it
-- may stand just off the wall), never equipment (a barricade beside it). A
-- later climb in the same action, or onto another feature, is charged as normal.
do
	local L = Ladders
	L.CLIMB_IN = 1
	L.list, L.byFeature = {}, {}
	local RANGE_IN, FEATURE_MIN_IN = 1, 1.9    -- control range; "at least 2" tall" (models a hair under)
	local EQUIPMENT = { "barricade", "razor wire", "razorwire", "ladder", "mines" }
	local function rect(o)
		local ok, bb = pcall(function() return o.getBounds() end)
		if not (ok and bb and bb.size and bb.center) then return nil end
		local c, s = bb.center, bb.size
		return { x0 = c.x - s.x * 0.5, x1 = c.x + s.x * 0.5, z0 = c.z - s.z * 0.5, z1 = c.z + s.z * 0.5,
			y0 = c.y - s.y * 0.5, y1 = c.y + s.y * 0.5 }
	end
	local function isEquipment(o)
		local name, line = ktPlainText(o.getName()), firstLine(o)
		for _, w in ipairs(EQUIPMENT) do
			if name:find(w, 1, true) or line:find(w, 1, true) then return true end
		end
		return false
	end
	-- Horizontal distance from (x, z) to a rect.
	local function gap(r, x, z)
		local dx, dz = math.max(r.x0 - x, 0, x - r.x1), math.max(r.z0 - z, 0, z - r.z1)
		return math.sqrt(dx * dx + dz * dz)
	end
	-- Whether test(x, z) holds for the base centred at (cx, cz): centre or a rim point.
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

	-- Ladders on the table and the features they are against: once per move.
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

	-- Whether one of `ladders` is within control range of the base centred at (cx, cz)
	-- during a climb up to `topY`: horizontally where it climbs, and vertically at
	-- the end -- a climb ending more than 1" above the ladder's top leaves its
	-- control range, so it ignores the ladder (e.g. a 6" top Vantage by a 4" ladder).
	function L.inRange(ladders, cx, cz, topY)
		for _, lad in ipairs(ladders or {}) do
			if topY <= lad.y1 + toUnits(RANGE_IN + 0.05) and anyOnBase(cx, cz, function(x, z) return gap(lad, x, z) <= toUnits(RANGE_IN + 0.02) end) then return true end
		end
		return false
	end

	-- Once per action: no committed leg of this action climbed by a ladder.
	function L.free()
		for _, leg in ipairs(committedLegs) do
			if leg.terrain and leg.terrain.ladderUsed then return false end
		end
		return true
	end

	-- The cost of climbing obstacle `o` (its chained parts, path order) from
	-- `level` to `top` with a ladder, or nil when no ladder applies: the part
	-- onto the ladder's feature is 1"; the parts before / after it (another
	-- feature in the same climb) are normal climbs.
	function L.cost(a, b, len, o, level, top)
		if #L.list == 0 then return nil end
		local ux, uz = (b.x - a.x) / len, (b.z - a.z) / len
		local back = (Rules.reach(ux, uz) + toUnits(0.05)) / len
		local highest = -math.huge
		for _, p in ipairs(o.parts) do highest = math.max(highest, p.top) end
		for _, p in ipairs(o.parts) do
			local lads = L.byFeature[p.key]
			-- Where the base's front meets the part: the climb goes up there.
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

	-- A climb the rays didn't run into (onto `under` from the start point a).
	function L.costAt(under, a, topY)
		local lads = under and L.byFeature[guidKey(under)]
		if lads and L.inRange(lads, a.x, a.z, topY) then return L.CLIMB_IN end
		return nil
	end

	-- Whether the base at b would finish on a ladder (overlapping it below its
	-- top: ending on the feature's top beside it is fine).
	function L.endsOn(b)
		for _, lad in ipairs(L.list) do
			if b.y < lad.y1 - toUnits(0.5) and anyOnBase(b.x, b.z, function(x, z) return gap(lad, x, z) <= 0 end) then
				return true
			end
		end
		return false
	end
end

-- ------------------------------------------------- enemy control range -------
-- A Move/Dash may not go within control range (1") of an ENEMY operative; a
-- Charge may (and should end there). Enemies are KTUI minis of ANOTHER TEAM
-- (first keyword after "Operative"), or of the same team owned by another player
-- (script_state.owner, the Steam id -- mirror matches). Taken once at move start
-- (they don't move then).
local CONTROL_RANGE_IN = 1
local ENEMY_SAMPLE_IN  = 0.25    -- path sampling step for the control-range check
local ENEMY_VERTICAL_IN = 1      -- enemies further apart vertically than this don't count
local enemies = {}

local function ownerOf(obj)
	local ss = obj.script_state
	if type(ss) ~= "string" or ss == "" then return nil end
	local ok, data = pcall(function() return JSON.decode(ss) end)
	if ok and type(data) == "table" and data.owner ~= nil and data.owner ~= "" then
		return tostring(data.owner), data
	end
	return nil, (ok and type(data) == "table") and data or nil
end

local function scanEnemies(pc)
	enemies = {}
	-- Team = the first keyword after "Operative" (state.info.categories, from the
	-- datacard: unique per team). Another team is always an enemy; the same (or
	-- an unknown) team is an enemy when another player owns it (mirror matches).
	local function teamOf(data)
		local cats = type(data) == "table" and type(data.info) == "table" and data.info.categories
		for _, k in ipairs(type(cats) == "table" and cats or {}) do
			local key = tostring(k):upper()
			if key ~= "OPERATIVE" then return key end
		end
		return nil
	end
	local mine, myData = ownerOf(self)
	if mine == nil and pc and Player[pc] and Player[pc].steam_id then mine = tostring(Player[pc].steam_id) end
	local myTeam = teamOf(myData)
	if mine == nil and myTeam == nil then return end
	for _, obj in ipairs(getAllObjects() or {}) do
		if obj ~= self and obj.hasTag and obj.hasTag("KTUIMini") then
			local owner, data = ownerOf(obj)
			local team = teamOf(data)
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
				enemies[#enemies + 1] = {
					x = p.x, y = p.y, z = p.z,
					fdir = dirFromHeading(h), sdir = dirFromHeading(h + 90),
					-- semi-axes grown by the control range
					a = toUnits(long * 0.5 * MM_TO_INCH + CONTROL_RANGE_IN),
					b = toUnits(wide * 0.5 * MM_TO_INCH + CONTROL_RANGE_IN),
				}
			end
		end
	end
end

-- Whether our base, centred at (x, y, z), is within control range of an enemy:
-- any point of its outline (centre + 12 around the oval) inside an enemy base
-- grown by 1" (exact for round bases, close for ovals).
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

-- Whether the leg a -> b passes within control range of an enemy anywhere
-- (sampled every ENEMY_SAMPLE_IN, start point excluded unless it is the only one).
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

-- Terrain for a whole leg: which of its lines touch terrain, and the vertical
-- penalty. The pieces the three lines cross are merged into OBSTACLES in path
-- order: pieces within 1" of each other are ONE climb (the operative keeps
-- climbing from one onto the next without being set down between them; the
-- whole height is rounded up once). A HIGHER piece within a base length + 1"
-- of the one the operative is on is also the same climb: it carries on from
-- that top (its base overhanging the edge) instead of dropping only to climb
-- again (barricade, then a ruin just behind it). Otherwise each obstacle is its
-- own climb (from where the base stands before it) and drop (to the floor
-- after it), so a barricade then a lower rubble pile 3" further is two climbs.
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

	-- Through a door in a building's mesh: that building is no climb this leg.
	local doorCount, doorThrough = Doors.cross(a, b)
	for k in pairs(doorThrough) do all[k] = nil end

	local list = {}
	-- The piece the leg ends on is at least as high as the end: its measured top
	-- (probed where a foot-level line enters it) can be a ground-floor plate.
	local endOn = Rules.standingOn(b)
	local endKey = endOn and guidKey(endOn)
	-- Insignificant pieces are crossed for free: they are no obstacle.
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
			-- lastIn / from: where the last piece of the chain starts and the height
			-- the climb onto it starts from (the top of the pieces before it).
			last.lastIn, last.from = p.tIn, math.max(last.from, last.top)
			last.tOut, last.top = math.max(last.tOut, p.tOut), math.max(last.top, p.top)
			last.parts[#last.parts + 1] = p
		else
			obstacles[#obstacles + 1] = { tIn = p.tIn, tOut = p.tOut, top = p.top, lastIn = p.tIn, from = a.y, parts = { p } }
		end
	end

	-- Walk the path: start level, each obstacle's top, the floor after it (the
	-- end point after the last; between obstacles, the line's own height there).
	local function floorAt(t) return a.y + (b.y - a.y) * t end
	-- A building's full wall can't be climbed over where it has a floor / roof
	-- on the other side (or this side): that would go through the Vantage. Just
	-- before / after the wall, an upward ray from the floor that hits terrain
	-- below the wall's top means a floor is in the way.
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
	-- Obstacles and gaps (Rules.gaps) in path order.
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
	-- A ladder climb (once per action, only when cheaper): `lc` its cost.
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
				-- Across in one jump: only a landing more than 1" higher / lower counts.
				local d = toInches(ev.land - level)
				if d > Rules.JUMP_IGNORE_IN then climb(d) elseif -d > Rules.JUMP_IGNORE_IN then drop(-d) end
				result.jumps = result.jumps + 1
				jumpLip, jumpEnd = level, ev.t1
			else
				-- Down into the gap and climb out of it.
				drop(toInches(level - ev.bottom))
				climb(toInches(ev.land - ev.bottom))
			end
			level = ev.land
		else
			local o = ev
			local after = b.y
			if nxt then after = nxt.gap and nxt.lip or floorAt((o.tOut + nxt.tIn) * 0.5) end
			if jumpLip and o.tIn <= jumpEnd + landT and toInches(o.top - jumpLip) <= Rules.JUMP_IGNORE_IN then
				-- The landing's rampart: ignored by the jump.
				local fall = toInches(jumpLip - after)
				if fall > Rules.JUMP_IGNORE_IN then drop(fall) end
			else
				-- Ending higher than the obstacle's measured top (the lines only
				-- clipped the piece the operative ends on): the climb goes up to the end.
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
	-- Climbing onto / dropping off something the rays didn't run into. Climbing
	-- onto or dropping off Insignificant terrain (a fire step) is free.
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

	-- Close Quarters access points: through the open span = Accessible (+1"
	-- each); across the halfway line beside it = through the wall.
	local access, throughWall = crossOpenings(a, b, halfWide())
	result.accessCost = (access + doorCount) * ACCESS_COST

	if AUTO_PENALTY then result.penalty = result.climbCost + result.dropCost + result.accessCost + result.razorCost end

	-- The base's outline (centre + 12 points around the oval, shrunk a hair so a
	-- base touching an edge or wall doesn't count as over/inside it).
	local fdir, sdir = dirFromHeading(baseHeading), dirFromHeading(baseHeading + 90)
	local hl, hw2 = math.max(0, halfLong() - toUnits(0.02)), math.max(0, halfWide() - toUnits(0.02))
	local offs = { { 0, 0 } }
	for i = 0, 11 do
		local t = i / 12 * 2 * math.pi
		local fl, sl = hl * math.cos(t), hw2 * math.sin(t)
		offs[#offs + 1] = { fdir.x * fl + sdir.x * sl, fdir.z * fl + sdir.z * sl }
	end
	-- An Accessible floor (gantry, condenser roof) is moved THROUGH: +1" each
	-- (counted once per piece), not a block.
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

	-- A climb goes straight up where the base meets the piece it ends on (the
	-- last piece of the last obstacle; the start point when the rays found none,
	-- e.g. standing under a Vantage), its front touching that piece. That column
	-- must be clear for the WHOLE base: no climbing up THROUGH a roof / floor.
	-- A chained climb (barricade, then a ruin) starts from the top of the pieces
	-- before the last one, so those don't count as a roof.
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
		-- Also look DOWN the climb column from just above the landing height: a
		-- legal climb goes up beside the piece (nothing there); from under a
		-- Vantage it finds the platform's top. This catches floors whose mesh has
		-- no underside for the upward rays to hit. The base may overhang where it
		-- lands (its centre is on the surface by construction).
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

	-- A drop goes straight down above the destination: that column must be
	-- clear for the WHOLE base (no moving down THROUGH a roof / floor, and the
	-- base must fully clear the edge it drops off).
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

	-- Walls can't be crossed; a Dash can't climb (dropping is fine).
	if wall or throughWall or fullWall then
		result.blocked, result.blockReason = true, "wall"
		if throughWall or fullWall then result.left, result.centre, result.right = true, true, true end
	elseif roof then
		result.blocked, result.blockReason = true, roof
		result.left, result.centre, result.right = true, true, true
	elseif dashMode and result.climbs > 0 then
		result.blocked, result.blockReason = true, "dash"
	end
	-- Enemy control range also needs the enemy to be VISIBLE (walls, doors,
	-- terrain, head positions...), which can't be automated reliably: passing or
	-- ending within 1" of an enemy is only WARNED about (orange), not blocked.
	result.enemyWarn = not chargeMode and not fallbackMode and legNearEnemy(a, b)
	-- A Charge must end within control range of an enemy (shown, not enforced).
	result.chargeShort = chargeMode and #enemies > 0 and not inEnemyRange(b.x, b.y, b.z)
	-- A Fall Back may pass through control range but not finish in it (shown, not enforced).
	result.fallbackInRange = fallbackMode and inEnemyRange(b.x, b.y, b.z)
	-- Ladders can be moved through but not finished on (shown, not enforced).
	result.endsOnLadder = Ladders.endsOn(b)
	return result
end

-- ------------------------------------------------- raised areas' edges ----
-- Every raised area around the model (Vantage, upper floor, fire step) has its
-- edge traced straight down onto the surface below it (thin white line): where
-- the base must clear an overhang to climb up, so it doesn't take nudging back
-- and forth. Only where the edge overhangs: a wall face going down to the floor
-- gets no line. ALL terrain on the killzone is traced (AREA_IN around the model),
-- once: the result is shared between models as a Global string and only traced
-- again when terrain moved / was added / removed. Traced from
-- downward rays on a CELL_IN grid, a few rays per edge to place
-- it exactly, and one ray per edge point for the surface below (a ray returns one
-- hit per object, so a stronghold's lower floor under its top floor is only seen
-- by a ray starting below the top). Each edge point is then pushed outward past
-- any overhang (trims, lips) with the same upward test the climb check uses, so
-- a base placed against the line can climb. Spread over ticks -- never per
-- cursor move.
-- Raised areas narrower than the base can stand on (barricade tops) are skipped.
-- One local table: the enclosing function is close to Lua's 200-local limit.
local Levels = (function()
	local CELL_IN      = 0.5      -- sample spacing
	local EDGE_STEPS   = 4        -- bisection rays per level edge crossing (0.5" / 16 = 0.03")
	local LEVEL_TOL_IN = 0.4      -- surfaces this close are one level
	local MIN_RISE_IN  = 0.6      -- closer to the ground than this = the ground
	local UNDER_IN     = 0.15     -- the surface below is looked for from this far under a level
	local HEIGHT_WINDOW = 7       -- running-median window for a traced line's heights (points)
	local MIN_LINE_IN  = 1        -- traced lines shorter than this are dropped
	local COVER_MARGIN_IN = 0.05  -- a traced edge sits this far past the last overhead terrain
	local COVER_STEP_IN   = 0.1   -- outward step when looking past an overhang
	local COVER_STEPS     = 6     -- ... up to this many steps (0.65" in all)
	local WALL_IN      = 0.15     -- a wall face this close inside an edge (flush with it) gets no line
	local AREA_IN      = 32       -- trace all terrain within this of the model (the whole killzone)
	local SLICE_SEC    = 0.015    -- work per tick (30 Hz) before yielding
	local COL_UNDER    = { 0.92, 0.92, 0.92 }   -- a raised level's edge, projected onto the surface below

	local L = { version = 0, lines = nil, busy = false, sig = nil }
	local job, sliceStart, insigCache = nil, 0, {}
	-- An unfinished trace (the move ended first) carries on in the next move.
	local running, pendingJob, pendingSig = false, nil, nil

	local function yield()
		if running and os.clock() - sliceStart > SLICE_SEC then coroutine.yield() end
	end

	-- Surfaces under (x, z): { y, insig } for terrain tops and the table /
	-- boards -- not models (KTUI minis, figurines) or this tool.
	local function surfaces(x, z, fromY)
		local hits = Physics.cast({ origin = { x = x, y = fromY, z = z }, direction = { 0, -1, 0 },
			type = 1, max_distance = toUnits(60) })
		local out = {}
		for _, h in ipairs(hits or {}) do
			local o = h.hit_object
			if h.point and o ~= nil and o ~= self and o ~= catcherHelper then
				if isPathTerrain(o) then
					local k = guidKey(o)
					if insigCache[k] == nil then insigCache[k] = isInsignificant(o) end
					out[#out + 1] = { y = h.point.y, insig = insigCache[k] }
				elseif not (o.hasTag and o.hasTag("KTUIMini")) and o.type ~= "Figurine" then
					out[#out + 1] = { y = h.point.y, insig = false }
				end
			end
		end
		yield()   -- the budget is checked after every ray, not every column
		return out
	end

	local function hasLevel(list, y, tol)
		for _, s in ipairs(list or {}) do
			if math.abs(s.y - y) <= tol then return true end
		end
		return false
	end

	-- Outline of one level's reachable part: inside = on the level, within
	-- reach R of o, in a kept region. Marching squares over the grid; a crossing
	-- is placed exactly: on the reach ring from the distances, on a level edge by
	-- bisecting with rays.
	-- Clean up a traced line. Heights are LOCKED to the known levels: each point
	-- snaps to the nearest one, then a running median over HEIGHT_WINDOW points
	-- removes stray drops (a ray that slipped through a small gap in the mesh),
	-- and the line is split where the level below really changes, so every piece
	-- is flat -- no jumping up and down. Positions are left exact (smoothing them
	-- would move the line off the real edge); pieces shorter than MIN_LINE_IN are
	-- dropped (flickering bits). Returns a list of point lists.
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
		-- Split into flat runs (a closed line starts at a level change, if any).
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
			-- Real edge points are pushed out past any overhang, from the LOCKED
			-- height (a point whose ray slipped through a gap would otherwise look
			-- for overhangs from the floor below); where the edge is a wall face
			-- going down to the floor (no overhang) it is left out.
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
			-- Crossing into cells that were never sampled is just the edge of the
			-- sampled area, not of the level: no line there. Nor where the next
			-- cell is covered by something HIGHER (an upper floor hides this level
			-- from the rays; a wall rises there): that is no edge to climb past.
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
				t = math.min(t, hi)   -- the first point found OFF the level: never inside the edge
				if refine then
					local dx, dz = px(ib) - px(ia), pz(jb) - pz(ja)
					local len = math.sqrt(dx * dx + dz * dz)
					dir = { dx / len, dz / len }
				end
			end
			local x, z = px(ia) + (px(ib) - px(ia)) * t, pz(ja) + (pz(jb) - pz(ja)) * t
			pts[key] = { x, yAt and (yAt(x, z) + LINE_HEIGHT) or y, z }
			dirs[pts[key]] = dir   -- outward direction of a real edge point (for refine)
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

	-- The level's regions (8-connected cells on it, within reach R) that the base
	-- could stand on somewhere within its centre reach Rc: a cell whose four
	-- neighbours are on the level too (about 1" across). The own level keeps all.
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
		-- 1. Sample the surfaces over the whole area.
		local heights = {}
		for i = g.i0, g.i1 do
			for j = g.j0, g.j1 do
				local list = surfaces(o.x + i * g.cell, o.z + j * g.cell, g.fromY)
				g.s[i .. ":" .. j] = list
				for _, s in ipairs(list) do heights[#heights + 1] = s end
			end
			yield()
		end
		-- 2. Group the heights into levels: a level spans at most LEVEL_TOL_IN from
		--    its lowest surface (no chaining up through rubble / slopes) and its
		--    height is the median -- the typical surface, not the highest bump.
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
		-- 3. The ground: the level that is most often the TOP surface of a cell (the
		--    killzone board -- the TTS table under it is hit by every ray too).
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
		-- 4. The raised levels a base can stand on (a region about 1" across):
		--    narrow ledges / trims are no floor -- not traced, not "the surface
		--    below" -- and traced heights lock to the ground or one of these.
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
		-- A floor below a point: the ground, or a standable region of a raised
		-- level AT that spot (not just any surface at the same height -- a trim
		-- can sit at the height of a crate elsewhere).
		local function isFloor(y, x, z)
			if math.abs(y - ground) <= g.tol then return true end
			local ci, cj = math.floor((x - o.x) / g.cell + 0.5), math.floor((z - o.z) / g.cell + 0.5)
			for _, f in ipairs(floors) do
				if math.abs(y - f.lv.top) <= g.tol then
					-- the spot or a neighbouring cell (right at an upper floor's edge
					-- the nearest cell can still be under it, hidden from the rays)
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
		-- 5. Each raised level's edge, projected onto the floor right below it.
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
			-- Push an edge point outward past any overhang: the climb check refuses
			-- a climb while ANY part of the base has terrain above it lower than the
			-- level (the floor's underside, trims, lips), so step out from the top
			-- edge with upward rays from the floor -- the same test -- until nothing
			-- is overhead, and draw the line just there.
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
			-- A wall face going down to the floor under the edge (a crate, a ruin
			-- wall): a short foot-level ray from just outside, back toward the edge,
			-- runs into it; under an overhang it finds open space. Nothing to
			-- clear there, so no line.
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

	-- Traced edges are fixed terrain, so ONE trace serves every model and move:
	-- it is shared as a Global STRING (tables can't be shared between object
	-- scripts) with a signature of the terrain it was traced over, and only
	-- traced again when that terrain changed (moved, added, removed).
	local cache = nil   -- { sig, lines } decoded in this script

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

	-- The area to trace: the killzone board under the model (a Board / Tile at
	-- least 12" across), else the terrain itself, within AREA_IN of the model.
	-- Returns the rectangle and a signature of the terrain in it.
	local function area(o)
		local lim = toUnits(AREA_IN)
		local rect = nil
		local hits = Physics.cast({ origin = { x = o.x, y = o.y + toUnits(30), z = o.z },
			direction = { 0, -1, 0 }, type = 1, max_distance = toUnits(60) })
		for _, h in ipairs(hits or {}) do
			local ob = h.hit_object
			if ob ~= nil and ob ~= self and (ob.type == "Board" or ob.type == "Tile") and ob.getBounds then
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

	-- At move start: use the shared trace if the terrain is unchanged, else trace.
	function L.begin(o)
		L.version = L.version + 1
		local rect, sig = area(o)
		if not rect then L.lines, L.busy, job = nil, false, nil; return end
		if cache and cache.sig == sig then
			L.lines, L.busy, job = cache.lines, false, nil
			return
		end
		local shared = Global.getVar("KT_MOVE_EDGES")
		if type(shared) == "string" and Global.getVar("KT_MOVE_EDGES_SIG") == sig then
			cache = { sig = sig, lines = decode(shared) }
			L.lines, L.busy, job = cache.lines, false, nil
			return
		end
		L.lines, L.busy, L.sig = nil, true, sig
		if pendingJob and pendingSig == sig and coroutine.status(pendingJob) ~= "dead" then
			job = pendingJob
			return
		end
		local origin = { x = o.x, y = o.y, z = o.z }
		job = coroutine.create(function() return compute(origin, rect) end)
		pendingJob, pendingSig = job, sig
	end

	-- Advance by one time slice. True when it finished (L.lines set; nil on error:
	-- then only the circle is drawn).
	function L.step()
		if not job then return false end
		sliceStart, running = os.clock(), true
		local ok, lines = coroutine.resume(job)
		running = false
		if ok and coroutine.status(job) ~= "dead" then return false end
		if pendingJob == job then pendingJob, pendingSig = nil, nil end
		job, L.busy, L.lines = nil, false, ok and lines or nil
		if ok then
			cache = { sig = L.sig, lines = lines }
			Global.setVar("KT_MOVE_EDGES", encode(lines))
			Global.setVar("KT_MOVE_EDGES_SIG", L.sig)
		end
		L.version = L.version + 1
		return true
	end

	return L
end)()

-- ----------------------------------------------------------------- drawing ---
local function line(a, b, color, thick)
	return {
		points    = { { a.x, a.y + LINE_HEIGHT, a.z }, { b.x, b.y + LINE_HEIGHT, b.z } },
		color     = color,
		thickness = thick or LINE_THICKNESS,
	}
end

-- Grey remaining-reach circle on the plane of the current point.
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

-- Corridor for one leg: centre line + two parallel edges offset by half the base
-- width, so the path shows the swept SIDES of the base (not just the centre).
-- `touch` (legTerrain) turns the lines that run into terrain COL_TOUCH.
-- Movement is horizontal + vertical, never diagonal through terrain: a drop
-- walks LEVEL at the start height to above the destination, then goes straight
-- down; a climb walks level to where it climbs (touch.climbAt, the fraction
-- along the leg), goes straight up, then walks level at the end height.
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
	local sx, sz = -dz / len, dx / len          -- unit perpendicular
	local hw = halfWide()
	local aL = { x = a.x + sx * hw, y = a.y, z = a.z + sz * hw }
	local bL = { x = b.x + sx * hw, y = b.y, z = b.z + sz * hw }
	local aR = { x = a.x - sx * hw, y = a.y, z = a.z - sz * hw }
	local bR = { x = b.x - sx * hw, y = b.y, z = b.z - sz * hw }
	appendProfile(out, aL, bL, at, touch.left and hitCol or color, LINE_THICKNESS * 0.7)
	appendProfile(out, aR, bR, at, touch.right and hitCol or color, LINE_THICKNESS * 0.7)
end

-- Closed oval base outline centred at (cx,cy,cz). No facing marker - a normal
-- move doesn't care about rotation.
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

-- The static "area": the remaining-reach circle plus the committed legs. It only
-- changes when a step commits / is undone, the 1/2 keys change the budget or 3
-- toggles AUTO/FREE -- not when the cursor moves.
-- Range shows where the base EDGE can reach: the centre's travel budget plus the
-- base half-length, so the ring lands at the operative's max footprint.
local function areaLines()
	local lines = {}
	for _, leg in ipairs(committedLegs) do
		appendLegCorridor(lines, leg.a, leg.b, COL_LEG_DONE, leg.terrain)
	end
	-- The full circle always; the computed reach (straight line + raised areas)
	-- on top once it is ready.
	appendCircle(lines, curPos, remainingInches() + toInches(halfLong()), COL_RANGE)
	if Levels.lines then
		for _, l in ipairs(Levels.lines) do lines[#lines + 1] = l end
	end
	-- The model only moves when the move finishes: mark the committed point
	-- (where the model will be) with a dim ghost base.
	if #committedLegs > 0 then
		appendGhost(lines, curPos.x, curPos.y, curPos.z, baseHeading, COL_LEG_DONE)
	end
	-- Enemy control ranges: no-go for a Move/Dash, the target for a Charge.
	for _, e in ipairs(autoMode and enemies or {}) do
		local pts = {}
		for i = 0, 40 do
			local t = i / 40 * 2 * math.pi
			local fl, sl = e.a * math.cos(t), e.b * math.sin(t)
			pts[#pts + 1] = { e.x + e.fdir.x * fl + e.sdir.x * sl, e.y + LINE_HEIGHT, e.z + e.fdir.z * fl + e.sdir.z * sl }
		end
		table.insert(lines, { points = pts, color = COL_TOUCH, thickness = LINE_THICKNESS * 0.6 })
	end
	-- Doors in building meshes (see Doors) near the reach: a blue line on the
	-- doorway, so a player can see where the centre must go through.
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

-- Draw world-space lines as the helper object's OWN vector lines. Object lines
-- are in the object's local (scaled) space, so points and thickness are divided
-- by the helper scale (it is never rotated). Only re-sent when the area changes,
-- so other players don't receive the whole range circle / 3D column every time
-- the driver's cursor moves.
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

-- Global lines carry only what follows the cursor (active leg + ghost), plus the
-- area when it can't live on the helper (button mode / helper still spawning).
local function redraw(active, endPos, includeArea)
	local lines = includeArea and areaLines() or {}
	for _, l in ipairs(active or {}) do table.insert(lines, l) end
	if endPos then
		appendGhost(lines, endPos.x, endPos.y, endPos.z, baseHeading)
	end
	Global.setVectorLines(lines)
end

local function clearPreview() Global.setVectorLines({}) end

-- --------------------------------------------------- distance readout (HUD) --
-- A screen-space, top-centre readout via Global.UI. Unlike a world 3DText it is
-- NEVER hidden by terrain and is NOT written to chat. One row per player colour,
-- coloured to that player, so simultaneous moves stack (blue + red, ...) and
-- every player can read them.
--
-- Global.UI is shared, and setXml REPLACES it wholesale; another feature
-- (Chapter Tactics' fr_info_panel) also uses it. So we APPEND our container to
-- whatever UI already exists (never clobber it) and re-append if it goes
-- missing. Per-row updates use setAttribute/setValue, which don't replace the UI.
local HUD_WARN_HEX = "FF9F1A"   -- orange warnings in the readout (Unity rich text)
local HUD_COLORS = { "White", "Brown", "Red", "Orange", "Yellow",
                     "Green", "Teal", "Blue", "Purple", "Pink" }

-- The panel and its rows are kt-hud.lua's (ktHudEnsureShared / ktHudWrite): rows
-- are plain Text lines, never rich text, so getXml round trips keep working.
local function ensureHud()
	if not ktHudEnsureShared or not ktHudEnsureShared() then return end
	-- The new XML loads a few frames later; updates sent before then are lost,
	-- so re-apply the current readout once it is there.
	Wait.frames(function()
		if controlColor and hudText then ktHudWrite("ktmove_txt_" .. controlColor, hudText) end
	end, 5)
end

-- Show/update this player's HUD row. Global UI changes are synced to every
-- client, so only push when the text changed -- re-sending identical attributes
-- every tick made the HUD flicker remotely.
local function hudShow(color, text)
	if not color or not ktHudWrite then return end
	text = text or " "
	if text == hudText then return end
	hudText = text
	ktHudWrite("ktmove_txt_" .. color, text)
end

local function hudHide(color)
	hudText = nil
	if not color or not ktHudWrite then return end
	ktHudWrite("ktmove_txt_" .. color, nil)
end

-- ------------------------------------------------------------- update loop ---
local function tick()
	if phase ~= PHASE_MOVE or not controlColor then return end

	-- Drain queued 1/2 budget presses. The key handler only ADDS to the queue
	-- (cheapest possible), so no press is ever lost even when hit faster than the
	-- frame rate; here we apply the whole accumulated total at once.
	if adjustQueue ~= 0 then
		local applied = adjustQueue
		if maxInches() + applied < usedInches then
			applied = usedInches - maxInches()
		end
		modifier = modifier + applied
		adjustQueue = 0
	end

	-- Raised areas' edges: started at move start (Levels.begin); advance a running
	-- trace by one slice.
	if Levels.busy then Levels.step() end

	local pointer = Player[controlColor].getPointerPosition()
	if not pointer then return end
	resizeCatcher()   -- match the catch area to the CURRENT leg's remaining reach (no-op unless it changed)
	followCursor(pointer)

	-- The area lives on the helper and is redrawn only when it changes. When it
	-- moves on/off the helper (spawn finished), force a Global redraw so it isn't
	-- drawn twice or dropped.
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

	-- Skip the whole rebuild when nothing that affects the drawing changed
	-- (pointer still + no budget / leg / mode change). This keeps the tool light
	-- instead of re-sending all vector lines and text every frame.
	-- With no budget left the ghost is frozen at curPos (see legPreview), so drop
	-- the pointer from the signature: roaming the cursor over terrain of different
	-- heights must NOT rebuild the draw or make the ghost bob up/down.
	local px, py, pz = pointer.x, pointer.y, pointer.z
	if remainingInches() <= 1e-6 then px, py, pz = 0, 0, 0 end
	-- Snap the pointer to a coarse grid so sub-grid jitter doesn't re-send lines.
	local g = toUnits(VECTOR_GRID_IN)
	local sig = string.format("%d_%d_%d_%d_%d_%s_%d_%d",
		math.floor(px / g + 0.5), math.floor(py / g + 0.5), math.floor(pz / g + 0.5),
		usedInches, modifier, tostring(autoMode), #committedLegs, Levels.version)
	ticksSinceDraw = ticksSinceDraw + 1
	if sig == lastSig then return end
	-- Throttle: leave lastSig untouched so the change is drawn on a later tick.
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
	-- A drop: also show the base where it steps off (start height, straight
	-- above the landing spot), so you can see it clears the edge.
	if e.y < curPos.y - toUnits(CLIMB_IGNORE_IN) then
		appendGhost(active, e.x, curPos.y, e.z, baseHeading, terrain.blocked and COL_BLOCKED or COL_GHOST)
	end

	-- Live total shows the distance CEIL'd to one decimal (committed whole inches +
	-- the current leg). A leg below FINISH_EPS_IN reads as 0 here because a click
	-- there FINISHES (no step), so a sub-threshold hover doesn't look like it costs
	-- the next whole inch -- you can bring the ghost back onto the committed point to cancel.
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
	readoutText = (autoMode and "" or "[FREE] ") .. ((autoMode and fallbackMode) and "(Fall Back) " or "")
		.. string.format('%.1f" / %d"', liveTotal, maxInches())
	-- Warnings and block reasons go on their OWN lines below the distance, in
	-- orange (the row itself is the player colour), so the readout never gets too
	-- wide however many apply.
	local warns = {}
	if blockText then
		-- Refused anyway: just the distance and why, none of the cost detail.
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
	loopHandle = Wait.time(tick, 1 / PREVIEW_HZ, -1)
end

local function stopLoop()
	if loopHandle then
		Wait.stop(loopHandle)
		loopHandle = nil
	end
end

-- --------------------------------------------------------- click catcher ----
-- An invisible catch area over the CURRENT leg's reach (a square of half-size =
-- REMAINING budget + margin, centred on curPos). LEFT-click = step, RIGHT-click =
-- undo. As you spend budget it re-centres on the new point and shrinks to what's
-- left, so it never claims more than needed. See CATCHER_MODE for the two kinds.

-- Half-reach (inches) of the catch area for the CURRENT leg: the same radius as
-- the grey reach circle (remaining budget + base half-length) plus a small
-- margin, floored so a nearly-spent move still has a clickable area to finish.
local function catcherReachIn()
	local r = remainingInches() + toInches(halfLong()) + CATCHER_MARGIN_IN
	return (r < CATCHER_MIN_REACH_IN) and CATCHER_MIN_REACH_IN or r
end

local function catcherKey()
	if not curPos then return "none" end
	return string.format("%.2f:%.2f:%.2f", curPos.x, curPos.z, catcherReachIn())
end

-- Remove every catcher/follower button currently on the model. Collect indices
-- first and remove high->low: removeButton(index) reshuffles the remaining
-- indices, so removing while iterating by index can skip a button (leaving a
-- stale catcher). Also clears a stale button left by an older version.
local function clearCatcherButtons()
	local idx = {}
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "moveCatcherClick" or b.click_function == "moveFollowerClick" then
			idx[#idx + 1] = b.index
		end
	end
	table.sort(idx, function(a, b) return a > b end)
	for _, i in ipairs(idx) do self.removeButton(i) end
end

-- "button" mode: (re)create the catcher as a FRESH square button centred on the
-- current committed point (curPos -- the model itself only moves on finish).
-- We remove+recreate rather than editButton because editing a button's
-- size/position does not reliably rebuild its invisible click hitbox in TTS.
-- hover/press colours are fully transparent too: the defaults tint the area
-- whenever ANY player's mouse passes over it, which reads as flicker for the
-- opponent.
local function placeCatcherButton()
	clearCatcherButtons()
	local sc   = self.getScale()
	local span = 2 * catcherReachIn() * CATCHER_UNITS_PER_IN
	-- Debug: a light green tint shows the exact catch area (visible to everyone --
	-- buttons can't be per-player).
	local col  = catcherDebug() and { 0.2, 1, 0.2, 0.25 } or { 0, 0, 0, 0 }
	local lp   = self.positionToLocal({ curPos.x, curPos.y + toUnits(CATCHER_LIFT_IN), curPos.z })
	self.createButton({
		click_function = "moveCatcherClick",
		function_owner = self,
		label          = "",
		-- Button positions mirror x vs positionToLocal (see followCursor).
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

-- "player_ui" mode: the catch area is object XML UI on a helper object, scale =
-- 1/helper scale (UI units per inch: CATCHER_UI_UNITS_PER_IN). "square": one
-- Panel covering the reach circle. "round": CATCHER_STRIPS horizontal Panels,
-- each as wide as the circle at its widest point within the strip, so the whole
-- circle is covered with only small steps past its edge (strips overlap a
-- little: no gaps). A resize re-sends the XML. visibility = the driving player
-- makes it INACTIVE (no raycast) for everyone else. onClick is routed to THIS
-- model's script via the "GUID/function" prefix.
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
	-- Negative z = up; lift from the sunk helper to CATCHER_LIFT_IN above the point.
	local lift = -toUnits(CATCHER_HELPER_SINK_IN + CATCHER_LIFT_IN) * u * inv
	local parts = {}
	for i, s in ipairs(catcherRects(catcherReachIn())) do
		parts[#parts + 1] = string.format(
			'<Panel id="ktMoveCatcher%d" visibility="%s" color="%s" raycastTarget="true" '
			.. 'width="%d" height="%d" position="0 %.1f %.1f" rotation="0 0 0" scale="%.4f %.4f %.4f" '
			.. 'onClick="%s/moveCatcherUIClick" tooltip="%s"></Panel>',
			i, controlColor or "", col,
			math.floor(toUnits(s.width) * u + 0.5), math.floor(toUnits(s.depth) * u + 0.5),
			toUnits(s.z) * u * inv, lift, inv, inv, inv, self.getGUID(),
			(CATCHER_TOOLTIP:gsub('"', "&quot;"):gsub("\n", "&#10;")))
	end
	return table.concat(parts)
end

-- Destroy stray helpers: any tagged helper that isn't the one this model is using
-- AND whose owner (memo = owner GUID) isn't moving right now (per the
-- KT_MOVE_ACTIVE_<color> registry). Catches helpers left by a save/reload
-- mid-move or by a model that was respawned with a new GUID.
local function destroyOwnHelpers()
	local ok, list = pcall(getObjectsWithTag, CATCHER_HELPER_TAG)
	if not ok or type(list) ~= "table" then return end
	local me, active = self.getGUID(), {}
	for _, c in ipairs(HUD_COLORS) do
		local g = Global.getVar("KT_MOVE_ACTIVE_" .. c)
		if type(g) == "string" and g ~= "" then active[g] = true end
	end
	for _, o in ipairs(list) do
		if o ~= nil and o ~= catcherHelper then
			local owner = o.getMemo()
			if owner == me or not active[owner] then o.destruct() end
		end
	end
end

-- Where the helper sits: under the current point, sunk below the surface.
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
	spawnObjectData({
		data = {
			Name      = "BlockSquare",
			Transform = { posX = pos[1], posY = pos[2], posZ = pos[3], rotX = 0, rotY = 0, rotZ = 0,
			              scaleX = s, scaleY = s, scaleZ = s },
			Nickname  = "KT move catcher",
			Memo      = self.getGUID(),
			Tags      = { CATCHER_HELPER_TAG },
			Locked    = true,
			Tooltip   = false,
			DragSelectable = false,
		},
		callback_function = function(o)
			catcherSpawning = false
			-- The move ended while the spawn was in flight: don't leave it behind.
			if not catcherActive or not curPos then o.destruct(); return end
			o.setLock(true)
			local debug = catcherDebug()
			o.interactable = (Global.getVar("KT_MOVE_HELPER_INTERACTABLE") == true)
			o.setColorTint(debug and { 1, 0.1, 0.1, 0.8 } or { 0, 0, 0, 0 })
			o.setName("KT move catcher")
			o.setMemo(self.getGUID())
			o.addTag(CATCHER_HELPER_TAG)
			catcherHelper = o
			-- A leg may have been committed while spawning: use the CURRENT point.
			o.setPosition(helperSpot())
			o.UI.setXml(catcherUiXml())
			if debug then
				local hp = o.getPosition()
				msg(controlColor, string.format(
					"[move debug] helper %s at %.2f, %.2f, %.2f  scale %.2f  interactable=%s  catch %.1f\" wide",
					o.getGUID(), hp.x, hp.y, hp.z, CATCHER_HELPER_SCALE, tostring(o.interactable),
					2 * catcherReachIn()), { 0.6, 1, 0.6 })
			end
		end,
	})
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

-- Re-centre + resize the catcher to the CURRENT leg's reachable area (remaining
-- budget around curPos). Guarded so it only rebuilds when the reach/centre
-- actually changes (a leg commits, a 1/2 budget change, or a step-back), never
-- per frame -- so there is no cursor-follow lag. Assigns the forward-declared
-- upvalue so tick() (defined earlier) can call it.
resizeCatcher = function()
	if not catcherActive or not curPos then return end
	local key = catcherKey()
	if key == lastMoveKey then return end   -- nothing changed -> no rebuild (no lag)
	lastMoveKey = key
	placeCatcher()
	if catcherDebug() then
		msg(controlColor, string.format("[move debug] catch area should now be %.1f\" wide", 2 * catcherReachIn()), { 0.6, 1, 0.6 })
	end
end

-- Cursor follower (player_ui mode only; see CURSOR_CATCHER_IN). Created ONCE
-- per move and then only MOVED with editButton: removing + recreating it each
-- time left a trail of stale buttons for the other players (the removals reach
-- them late), blocking those spots of the table. Its click does the same
-- step/undo as the catcher. It carries the key-help tooltip: it is always under
-- the cursor, so the help pops up just like it did on the old shared button.
local followerAt, followerKey, followerTime = nil, nil, -1

local function followerIndex()
	for _, b in ipairs(self.getButtons() or {}) do
		if b.click_function == "moveFollowerClick" then return b.index end
	end
	return nil
end

local function clearFollower()
	followerAt, followerKey = nil, nil
	clearCatcherButtons()
end

followCursor = function(pointer)
	if not catcherActive or activeCatcherMode == "button" or not pointer then return end
	local key = catcherKey()   -- the committed point changes on commit/undo: re-place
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
	-- Button positions use a MIRRORED x axis vs positionToLocal (seen in-game:
	-- unflipped, the follower moved away from the cursor sideways).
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
		click_function = "moveFollowerClick",
		function_owner = self,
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
	clearFollower()
	if catcherHelper ~= nil then catcherHelper.destruct() end
	catcherHelper = nil
end

-- ------------------------------------------------------------ history/undo ---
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

-- ------------------------------------------------------------ state changes --
-- Final height: the highest floor under the WHOLE base (centre + its rim), not
-- just the centre, plus a small lift. Rough floors (stronghold Vantage plates)
-- otherwise leave the rim inside a bump and physics flips the model. Only hits
-- up to 0.5" above the landing count, so an overhang isn't picked.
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
			if o ~= self and o ~= catcherHelper and h.point and h.point.y > best
				and not (o and o.hasTag and o.hasTag("KTUIMini")) and not Ladders.isLadder(o) then
				best = h.point.y
			end
		end
	end
	local r = self.getRotation()
	self.setPosition({ curPos.x, best + toUnits(PLACE_LIFT_IN), curPos.z })
	self.setRotation({ r.x, r.y, r.z })   -- movement doesn't change facing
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
end

local function cancelMove(pc)
	stopLoop()
	clearPreview()
	removeCatcher()
	hudHide(pc or controlColor)
	setActiveMove(pc or controlColor, false)
	-- The model never left its start point (only the ghost moved): nothing to undo.
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
	if pc then msg(pc, "Move cancelled.", COL_RANGE) end
end

-- A quiet teardown for when the player physically PICKS UP the model mid-move:
-- stop the preview, drop the HUD/catcher and clear the active flag, but DON'T
-- snap the model back and DON'T broadcast a "cancelled" message -- the pickup is
-- a deliberate manual reposition, not a cancel, so it shouldn't give false
-- "Move cancelled" feedback.
local function abortMove()
	stopLoop()
	clearPreview()
	removeCatcher()
	hudHide(controlColor)
	setActiveMove(controlColor, false)
	phase        = PHASE_IDLE
	controlColor = nil
	history      = {}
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
	-- A Dash is a fixed 3": Injured only shortens Move and Charge.
	injuredCut   = forcedBase and 0 or injuredMoveCut(moveStat)
	scanOpenings()
	Doors.scan()
	Ladders.scan()
	scanEnemies(pc)
	Rules.scanNear(startPos)
	-- Starting in enemy control range, a Move can only be a Fall Back: it may
	-- move through control range (a Dash can't be done there at all).
	fallbackMode = (mode == nil) and (forcedBase == nil) and inEnemyRange(p.x, p.y, p.z)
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
	-- The ghost is clamped to the distance budget, but a climb/drop can push the
	-- step past it: refuse instead of overspending.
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
	-- The model itself stays put until the move finishes (applyToModel); a ghost
	-- marks the committed point (areaLines) and the catcher follows curPos.
	return true
end

-- LEFT-click: commit the current leg and start the next. A click that would
-- commit a ZERO-length leg finishes the move instead - this happens when the
-- budget is spent (ghost can't advance) or when you click again without moving
-- the cursor (a "double-click" to confirm). Recompute from the live pointer so a
-- double-click faster than a tick still reads the true leg length.
local function advance(pc)
	local pointer = Player[pc] and Player[pc].getPointerPosition()
	if pointer then
		local raw, e = legPreview(pointer)
		prevRaw, prevEndPos = raw, e
		prevTerrain = nil   -- recomputed by commitLeg for this exact end point
	end
	if not prevEndPos then return end
	if prevRaw < FINISH_EPS_IN then
		-- Finish only if we've already moved or the budget is spent; otherwise
		-- ignore, so a stray click at the very start doesn't end the move instantly.
		if #committedLegs > 0 or remainingInches() <= 0 then
			finishMove(pc)
		end
		return
	end
	commitLeg(prevRaw, prevEndPos, prevTerrain)
end

-- RIGHT-click: undo the last leg (or cancel from the first).
local function stepBack(pc)
	if #history == 0 then
		cancelMove(pc)
		return
	end
	local s = table.remove(history)
	restoreFrom(s)
	msg(pc, "Stepped back.", COL_LEG)
end

-- Key 9: commit the current leg (if any) and finish.
local function finishNow(pc)
	if prevEndPos and prevRaw >= FINISH_EPS_IN and not commitLeg(prevRaw, prevEndPos, prevTerrain) then
		return   -- unaffordable step: stay in the move (commitLeg explained why)
	end
	finishMove(pc)
end

-- Key 3: switch between AUTO (terrain + enemy rules) and FREE (distance only).
local function toggleAutoMode(pc)
	autoMode = not autoMode
	prevTerrain = nil
	if autoMode then
		msg(pc, "Auto move: terrain costs, walls and enemy control range are applied.", COL_LEG)
	else
		msg(pc, "Free move: no terrain or enemy rules, distance only. Use 1/2 for any cost by hand. Press 3 for auto.", COL_TOUCH)
	end
end

-- Handle a number key. IMPORTANT: TTS can merge rapid same-key presses on the
-- number row into a single multi-digit number (two quick 1s arrive as 11), so
-- for the budget keys we DECOMPOSE the number into its digits and queue each one
-- (11 -> two -1; 12 -> -1 then +1). The tick loop applies the summed total, so
-- no press is lost no matter how fast you tap. 1 = -1", 2 = +1".
local function handleDigit(pc, number)
	if phase ~= PHASE_MOVE then return false end
	if controlColor and pc ~= controlColor then return false end
	-- Deliberate single-press commands.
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

-- ----------------------------------------------------------------- wiring ----
-- Invisible catcher handler. altClick == true means a right-click (undo).
function moveCatcherClick(_, playerColor, altClick)
	if phase ~= PHASE_MOVE then return end
	if controlColor and playerColor ~= controlColor then return end
	if altClick then
		stepBack(playerColor)
	else
		-- Debounce accidental double-clicks (jittery mice): swallow a left-click that
		-- lands within CLICK_DEBOUNCE_SEC of the last accepted one so it can't eat an
		-- extra step. Intentional step/finish clicks are always well over this apart.
		local now = os.clock()
		if now - lastLeftClickAt < CLICK_DEBOUNCE_SEC then return end
		lastLeftClickAt = now
		advance(playerColor)
	end
end

-- Per-player XML catcher handler ("player_ui" mode). UI events pass (player,
-- mouseButton, id): "-1" left = step, "-2" right = undo, "-3" middle = ignored.
function moveCatcherUIClick(player, mouseButton, _id)
	if mouseButton == "-3" then return end
	moveCatcherClick(nil, player and player.color, mouseButton == "-2")
end

-- Cursor-follower button click (see followCursor): same as the catcher.
function moveFollowerClick(obj, playerColor, altClick)
	moveCatcherClick(obj, playerColor, altClick)
end

function moveScriptingButton(index, playerColor)
	handleDigit(playerColor, index == 10 and 0 or index)
end

-- Hotkey entry point (called on the HOVERED model by the global hotkey below).
function moveHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color) end
end

-- Dash is identical to Move but always starts from a fixed DASH_INCHES budget
-- instead of the model's Move stat.
function dashHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color, DASH_INCHES) end
end

-- Charge: Move stat + CHARGE_BONUS, may move within enemy control range.
function chargeHotkeyTrigger(params)
	if phase == PHASE_IDLE then beginMove((params or {}).color, nil, "charge") end
end

-- Per-action entry points for the global game-keys, called on the active-move
-- model. The +/-1" nudges only ADD to the per-tick queue (like the number keys),
-- so presses are coalesced and applied once per tick (no redraw-per-press cost),
-- yet each press is captured instantly (no number-row multi-digit input wait).
function moveAdjustPlus(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	adjustQueue = adjustQueue + 1
end

function moveAdjustMinus(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	adjustQueue = adjustQueue - 1
end

function moveFinishHotkey(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	finishNow(pc)
end

function moveCancelHotkey(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	cancelMove(pc)
end

function moveToggleRangeHotkey(params)
	local pc = (params or {}).color
	if phase ~= PHASE_MOVE then return end
	if controlColor and pc and pc ~= controlColor then return end
	toggleAutoMode(pc or controlColor)
end

-- Resolve the model a player is currently moving: prefer the active-move
-- registry (works even when the cursor is aimed away from it), fall back to the
-- hovered object.
local function moveAdjustDispatch(color, hovered, fn)
	local obj = nil
	local guid = Global.getVar("KT_MOVE_ACTIVE_" .. color)
	if type(guid) == "string" and guid ~= "" then obj = getObjectFromGUID(guid) end
	if obj == nil and hovered ~= nil and hovered.call ~= nil then obj = hovered end
	if obj ~= nil and obj.call ~= nil then obj.call(fn, { color = color }) end
end

function setupMoveTool()
	destroyOwnHelpers()
	self.addContextMenuItem("Move", function(pc)
		if phase == PHASE_IDLE then beginMove(pc) end
	end, false)
	self.addContextMenuItem("Dash", function(pc)
		if phase == PHASE_IDLE then beginMove(pc, DASH_INCHES) end
	end, false)
	self.addContextMenuItem("Charge", function(pc)
		if phase == PHASE_IDLE then beginMove(pc, nil, "charge") end
	end, false)
	-- Optional keyboard shortcuts. Registered ONCE globally (guarded via Global
	-- vars) so they aren't re-registered by every model; each callback starts the
	-- action on whatever model the player is HOVERING. Bind keys under
	-- Options -> Controls -> Game Keys ("KT: Move/Dash (hovered model)").
	if Global.getVar("KT_MOVE_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_HOTKEY", true)
		addHotkey("KT: Move (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("moveHotkeyTrigger", { color = color })
			end
		end, false)
	end
	if Global.getVar("KT_DASH_HOTKEY") ~= true then
		Global.setVar("KT_DASH_HOTKEY", true)
		addHotkey("KT: Dash (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("dashHotkeyTrigger", { color = color })
			end
		end, false)
	end
	if Global.getVar("KT_CHARGE_HOTKEY") ~= true then
		Global.setVar("KT_CHARGE_HOTKEY", true)
		addHotkey("KT: Charge (hovered model)", function(color, hovered)
			if hovered ~= nil and hovered.call ~= nil then
				hovered.call("chargeHotkeyTrigger", { color = color })
			end
		end, false)
	end
	-- Per-action game-keys (instant, rebindable). They feed the SAME per-tick queue
	-- as the number keys and reach the active-move model via the registry, so
	-- binding them sidesteps the number row's built-in multi-digit input wait.
	if Global.getVar("KT_MOVE_PLUS_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_PLUS_HOTKEY", true)
		addHotkey("KT: Move +1 inch", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveAdjustPlus")
		end, false)
	end
	if Global.getVar("KT_MOVE_MINUS_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_MINUS_HOTKEY", true)
		addHotkey("KT: Move -1 inch", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveAdjustMinus")
		end, false)
	end
	if Global.getVar("KT_MOVE_FINISH_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_FINISH_HOTKEY", true)
		addHotkey("KT: Move finish", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveFinishHotkey")
		end, false)
	end
	if Global.getVar("KT_MOVE_CANCEL_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_CANCEL_HOTKEY", true)
		addHotkey("KT: Move cancel", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveCancelHotkey")
		end, false)
	end
	if Global.getVar("KT_MOVE_RANGE_HOTKEY") ~= true then
		Global.setVar("KT_MOVE_RANGE_HOTKEY", true)
		addHotkey("KT: Move toggle auto / free", function(color, hovered)
			moveAdjustDispatch(color, hovered, "moveToggleRangeHotkey")
		end, false)
	end
end

function moveOnPickUp(playerColor)
	-- A manual pickup is NOT a cancel: tear down the preview/HUD/catcher quietly
	-- and leave the model where the player drops it (no snap-back, no callout).
	if phase ~= PHASE_IDLE then abortMove() end
end

-- The actions the operative UI's Move button cycles (ktui-action-buttons.lua).
KT_MOVE_MODES = {
	{ name = "Reposition", label = "Reposition / Fall Back", icon = "Reposition_Icon" },
	{ name = "Dash", label = "Dash", icon = "Dash_Icon" },
	{ name = "Charge", label = "Charge", icon = "Charge_Icon" },
}
function KT_MOVE_START(color, name)
	if phase ~= PHASE_IDLE then
		if ktHudNotice then ktHudNotice(color, "Finish or cancel the current move first.") end
		return
	end
	if name == "Dash" then
		beginMove(color, DASH_INCHES)
	elseif name == "Charge" then
		beginMove(color, nil, "charge")
	else
		beginMove(color)
	end
end

local _move_prev_onLoad = onLoad
function onLoad(...)
	-- pcall-guard the host's onLoad: a broken host extender (e.g. a third-party
	-- KTUI / Command Node extender that errors inside its own refreshUI) must not
	-- abort loading and drop the Move tool. Our setup always runs; the host keeps
	-- whatever it managed to complete before the error.
	if _move_prev_onLoad then pcall(_move_prev_onLoad, ...) end
	setupMoveTool()
end

local _move_prev_onPickUp = onPickUp
function onPickUp(...)
	if _move_prev_onPickUp then _move_prev_onPickUp(...) end
	moveOnPickUp(...)
end

local _move_prev_onDestroy = onDestroy
function onDestroy(...)
	if _move_prev_onDestroy then pcall(_move_prev_onDestroy, ...) end
	-- Deleting the model mid-move: take the helper (and HUD row) with it.
	if phase ~= PHASE_IDLE then abortMove() end
end

local _move_prev_onScriptingButtonDown = onScriptingButtonDown
function onScriptingButtonDown(...)
	if _move_prev_onScriptingButtonDown then _move_prev_onScriptingButtonDown(...) end
	moveScriptingButton(...)
end

local _move_prev_onNumberTyped = onNumberTyped
function onNumberTyped(playerColor, number, alt)
	if phase ~= PHASE_IDLE and (not controlColor or playerColor == controlColor) then
		handleDigit(playerColor, number)
		return true
	end
	if _move_prev_onNumberTyped then return _move_prev_onNumberTyped(playerColor, number, alt) end
end

end)()
