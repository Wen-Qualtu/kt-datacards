-- Exodite Dragon Masters MOUNTED rules, on the operative itself (KT_MODEL_FEATURES,
-- keyword MOUNTED). The KT nodes stay generic: they measure the terrain and ask
-- the model through these hooks; this block decides what the team's rules say.
--
-- ktSprintRules(p) -- Drakesteed Agility, the Leap ploy and the pivot FAQ, asked by
--   the KT Move node's Sprint / Turn / Leap (heights in inches above the killzone
--   floor; the node only asks while the model has KT_SPRINT_RULES):
--     kind "leg":   p.pieces = {{height, wall, insig, razor, name}}, p.wall, p.access
--                   (open doors / mesh doors gone through) -> {extra, costText, blocked, notes}
--     kind "leap":  same pieces                                 -> {blocked}
--     kind "pivot": p.hits = {{height, wall, insig}}             -> {blocked}
--     kind "end":   p.lo, p.hi (surface under the base), p.onOperative -> {blocked}
-- ktTargetCover(p) -- Draconic Cavalry Tactics, asked by the targeting cone about
--   its TARGET: p.rays = number of sight lines, p.pieces = {{key, cover, obscures,
--   rays = {{heavy, height} per line}}} -> {note, ignore = {{key, why}}}.
do
local TALL_IN, TOL_IN, STEP_IN = 2, 0.05, 0.5
local EQUIPMENT = { "portable barricade", "razor wire", "razorwire", "ladder", "mines" }

local function hasKeywords(...)
	local cats = type(state) == "table" and type(state.info) == "table" and state.info.categories
	local have = {}
	for _, k in ipairs(type(cats) == "table" and cats or {}) do have[tostring(k):upper()] = true end
	for _, k in ipairs({ ... }) do
		if not have[k] then return false end
	end
	return true
end

local function isEquipment(name)
	local n = tostring(name or ""):lower()
	n = n:sub((n:find("%S") or 1))
	for _, prefix in ipairs(EQUIPMENT) do
		if n:sub(1, #prefix) == prefix then return true end
	end
	return false
end

KT_SPRINT_RULES = true
KT_TARGET_COVER_RULE = true

function ktSprintRules(p)
	p = type(p) == "table" and p or {}
	local out = { extra = 0, notes = {} }
	local accessible, razor = 0, 0
	if p.kind == "leg" or p.kind == "leap" then
		if p.wall then out.blocked = p.kind == "leap" and "can't Leap through a wall" or "blocked by a wall" end
		for _, piece in ipairs(p.pieces or {}) do
			local h = tonumber(piece.height) or 0
			if piece.wall then
				out.blocked = p.kind == "leap" and "can't Leap through a wall" or "blocked by a wall"
			elseif p.kind == "leg" and piece.razor and not piece.insig and h < TALL_IN - TOL_IN then
				-- Razor wire: Accessible (under 2") and Obstructing, +1" each, however low.
				accessible, razor = accessible + 1, razor + 1
				if isEquipment(piece.name) then
					out.notes[#out.notes + 1] = "remove " .. tostring(piece.name) .. " from the battle (Sprint)"
				end
			elseif not piece.insig and h >= STEP_IN then
				if p.kind == "leap" then
					-- Leap: "can't be measured through terrain features more than 2" tall".
					if h > TALL_IN + TOL_IN then out.blocked = out.blocked or "can't Leap through terrain taller than 2\"" end
				elseif h >= TALL_IN - TOL_IN then
					out.blocked = out.blocked or "can't cross terrain 2\" or taller"
				else
					-- Terrain parts under 2" tall are Accessible: +1" each.
					accessible = accessible + 1
					if isEquipment(piece.name) then
						out.notes[#out.notes + 1] = "remove " .. tostring(piece.name) .. " from the battle (Sprint)"
					end
				end
			end
		end
		-- An access point (open door, breach, a door in a building) is Accessible: +1" each.
		if p.kind == "leg" then accessible = accessible + (tonumber(p.access) or 0) end
		out.extra = accessible + razor
		local parts = {}
		if accessible > 0 then parts[#parts + 1] = string.format('+%d" Accessible', accessible) end
		if razor > 0 then parts[#parts + 1] = string.format('+%d" razor wire', razor) end
		out.costText = table.concat(parts, " ")
	elseif p.kind == "pivot" then
		for _, hit in ipairs(p.hits or {}) do
			if hit.wall then
				out.blocked = "can't pivot through a wall"
			elseif not hit.insig and (tonumber(hit.height) or 0) > TALL_IN + TOL_IN then
				out.blocked = out.blocked or "can't pivot through terrain taller than 2\""
			end
		end
	elseif p.kind == "end" then
		local lo, hi = tonumber(p.lo) or 0, tonumber(p.hi) or 0
		if hi > TALL_IN + TOL_IN and hi - lo < STEP_IN then
			out.blocked = "can't end on Vantage higher than 2\""
		elseif hi - lo >= STEP_IN then
			out.blocked = "can't be placed there: the base isn't level (terrain)"
		elseif p.onOperative then
			out.blocked = "can't end on another operative"
		end
	end
	return out
end

-- Only wholly intervening Heavy terrain parts at least 2" tall give cover or
-- obscure: a piece every line crosses with such a part.
function ktTargetCover(p)
	if not hasKeywords("EXODITE DRAGON MASTER", "MOUNTED") then return { apply = false } end
	p = type(p) == "table" and p or {}
	local n = tonumber(p.rays) or 0
	local out = { apply = true, note = 'MOUNTED: only wholly intervening Heavy 2"+ terrain', ignore = {} }
	for _, piece in ipairs(p.pieces or {}) do
		if piece.cover or piece.obscures then
			local every, any, tallest = n > 0, false, 0
			for i = 1, n do
				local r = type(piece.rays) == "table" and piece.rays[i] or nil
				local h = r and tonumber(r.height) or 0
				if r and r.heavy and h > tallest then tallest = h end
				if r and r.heavy and h >= TALL_IN - TOL_IN then any = true else every = false end
			end
			local why = nil
			if piece.cover ~= "heavy" and not piece.obscures then
				why = "Light"
			elseif not any then
				why = string.format("under 2\" tall: %.1f\"", tallest)
			elseif not every then
				why = "not wholly intervening"
			end
			if why then out.ignore[#out.ignore + 1] = { key = piece.key, why = why } end
		end
	end
	return out
end
end
