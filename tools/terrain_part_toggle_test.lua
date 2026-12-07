-- Run via: tts lua run --file tools/terrain_part_toggle_test.lua
-- Can a hit on a COMPOUND object be resolved to its part by switching child
-- colliders off and re-casting? Ground truth: the same ray, offset, on the
-- SEPARATE copy (each part its own object, same layout).
local function find(name)
	for _, o in ipairs(getObjects()) do if o.getName() == name then return o end end
end

local function firstHit(origin, dir, dist, target)
	for _, h in ipairs(Physics.cast({ origin = origin, direction = dir, type = 1, max_distance = dist }) or {}) do
		if target == nil or h.hit_object == target then return h end
	end
end

local function topHitTagged(origin, dir, dist)
	for _, h in ipairs(Physics.cast({ origin = origin, direction = dir, type = 1, max_distance = dist }) or {}) do
		if h.hit_object.hasTag("KTUITerrain") then return h end
	end
end

local function partOf(root, colliders, names, origin, dir, dist)
	local base = firstHit(origin, dir, dist, root)
	if not base then return nil end
	for i, c in ipairs(colliders) do
		c.set("enabled", false)
		local h = firstHit(origin, dir, dist, root)
		c.set("enabled", true)
		if h == nil or math.abs(h.distance - base.distance) > 1e-3 then return names[i] or ("collider " .. i) end
	end
	return "?"
end

local out = {}
local function test(prefix, rootPart)
	local root = find(prefix .. " (compound) - " .. rootPart)
	local sep = find(prefix .. " (separate) - " .. rootPart)
	if not root or not sep then out[#out + 1] = prefix .. ": objects not found" return end
	local colliders = root.getComponentsInChildren("Collider")
	-- Collider order: root first, then attachments in order (checked below).
	local names = { rootPart }
	for _, a in ipairs(root.getAttachments()) do names[#names + 1] = a.name end
	local okEnabled, en = pcall(function() return colliders[1].get("enabled") end)
	out[#out + 1] = string.format("%s: %d colliders, %d names, enabled readable=%s (%s)",
		prefix, #colliders, #names, tostring(okEnabled), tostring(en))

	local off = root.getPosition() - sep.getPosition()
	local b = sep.getBounds()
	local c, s = b.center, b.size
	local agree, total, wrong, miss = 0, 0, {}, 0
	local N = 9
	local function check(o, d, dist)
		local truth = topHitTagged(o, d, dist)
		if not truth then return end
		local expected = truth.hit_object.getName():gsub("^.- %- ", "")
		local got = partOf(root, colliders, names, o + off, d, dist)
		total = total + 1
		if got == nil then miss = miss + 1
		elseif got == expected then agree = agree + 1
		else wrong[#wrong + 1] = expected .. " -> " .. got end
	end
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local x = c.x - s.x / 2 + s.x * (i + 0.5) / N
			local z = c.z - s.z / 2 + s.z * (j + 0.5) / N
			check(Vector(x, c.y + s.y / 2 + 2, z), Vector(0, -1, 0), s.y + 4)
		end
	end
	for k = 1, 6 do
		local y = c.y - s.y / 2 + s.y * k / 7
		for _, f in ipairs({ -0.3, 0, 0.3 }) do
			check(Vector(c.x - s.x / 2 - 2, y, c.z + s.z * f), Vector(1, 0, 0), s.x + 4)
			check(Vector(c.x + s.x * f, y, c.z - s.z / 2 - 2), Vector(0, 0, 1), s.z + 4)
		end
	end
	out[#out + 1] = string.format("  rays %d: part matches %d, compound missed %d, wrong %d", total, agree, miss, #wrong)
	local seen = {}
	for _, w in ipairs(wrong) do
		if not seen[w] then seen[w] = true out[#out + 1] = "    wrong: " .. w end
	end
end

test("Bheta-Decima Tower", "Tower floor")
test("Moroch Bunker", "Bunker roof")
return table.concat(out, "\n")
