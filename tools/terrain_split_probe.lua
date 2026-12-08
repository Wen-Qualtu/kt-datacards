-- KT Terrain Split Probe (dev test, tools/build_terrain_split_test.py)
-- Reports what a script can learn about the PARTS of terrain objects tagged
-- KTUITerrain: attachments, child GameObjects, colliders, which API members
-- exist, and every field a Physics.cast hit returns (grid of rays per piece).

local TAG = "KTUITerrain"
local MEMBERS = { "getAttachments", "getChildren", "getChildObjects", "getParts", "getHierarchy",
	"getParent", "getRoot", "getBehavior", "getPositionOnSurface", "getComponentsInChildren",
	"Effects", "VisualUI" }

function onLoad()
	self.createButton({ click_function = "probe", function_owner = self, label = "Probe",
		position = { 0, 0.3, 0 }, width = 1000, height = 450, font_size = 220 })
	self.addContextMenuItem("Probe parts", function() probe() end)
end

local report = {}
local function out(s) report[#report + 1] = s end

local function str(v, depth)
	depth = depth or 0
	if type(v) ~= "table" or depth > 1 then return tostring(v) end
	local parts = {}
	for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. str(x, depth + 1) end
	table.sort(parts)
	return "{" .. table.concat(parts, ", ") .. "}"
end

local function oneLine(s) return (tostring(s or ""):gsub("%s*\n%s*", " / ")) end

local function objLabel(o)
	if o == nil then return "nil" end
	local ok, name = pcall(function() return o.getName() end)
	local ok2, gm = pcall(function() return o.getGMNotes() end)
	local ok3, g = pcall(function() return o.getGUID() end)
	return string.format("%s '%s' gm='%s'", ok3 and g or "?", ok and name or "?", ok2 and oneLine(gm) or "?")
end

local function listGameObjects(go, indent, depth)
	if depth > 3 then return end
	local ok, kids = pcall(function() return go.getChildren() end)
	if not ok or type(kids) ~= "table" then return end
	for _, k in ipairs(kids) do
		local okn, n = pcall(function() return k.name end)
		out(indent .. "- " .. (okn and tostring(n) or "?"))
		listGameObjects(k, indent .. "  ", depth + 1)
	end
end

local function describe(o)
	out("== " .. objLabel(o))
	local present = {}
	for _, m in ipairs(MEMBERS) do
		local ok, v = pcall(function() return o[m] end)
		if ok and v ~= nil then present[#present + 1] = m end
	end
	out("  members present: " .. table.concat(present, ", "))
	local ok, att = pcall(function() return o.getAttachments() end)
	if ok and type(att) == "table" then
		out("  getAttachments(): " .. #att)
		for _, a in ipairs(att) do out("    " .. str(a)) end
	else
		out("  getAttachments(): ERR " .. tostring(att))
	end
	out("  getChildren() GameObjects:")
	listGameObjects(o, "    ", 0)
	for _, cname in ipairs({ "MeshCollider", "BoxCollider", "Collider" }) do
		local okc, cs = pcall(function() return o.getComponentsInChildren(cname) end)
		if okc and type(cs) == "table" and #cs > 0 then
			out(string.format("  %s in children: %d", cname, #cs))
			for i, c in ipairs(cs) do
				if i > 12 then out("    ...") break end
				local okg, gn = pcall(function() return c.game_object.name end)
				local okb, b = pcall(function() return c.get("bounds") end)
				out(string.format("    on '%s' bounds=%s", okg and tostring(gn) or "?", okb and str(b) or "n/a"))
			end
		end
	end
end

-- Cast a ray, record every hit on a KTUITerrain object: who was hit + any
-- extra field in the hit table (beyond point/normal/distance/hit_object).
local function cast(origin, dir, dist, tally, keys)
	local hits = Physics.cast({ origin = origin, direction = dir, type = 1, max_distance = dist }) or {}
	for _, h in ipairs(hits) do
		local extra = {}
		for k, v in pairs(h) do
			keys[k] = true
			if k ~= "point" and k ~= "normal" and k ~= "distance" and k ~= "hit_object" then
				extra[#extra + 1] = tostring(k) .. "=" .. str(v)
			end
		end
		table.sort(extra)
		local o = h.hit_object
		local okt, tagged = pcall(function() return o ~= nil and o.hasTag(TAG) end)
		if okt and tagged then
			local key = objLabel(o) .. (#extra > 0 and ("  EXTRA " .. table.concat(extra, " ")) or "")
			tally[key] = (tally[key] or 0) + 1
		end
	end
end

local function rayProbe(o)
	local b = o.getBounds()
	local c, s = b.center, b.size
	local tally, keys = {}, {}
	local N = 7
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local x = c.x - s.x / 2 + s.x * (i + 0.5) / N
			local z = c.z - s.z / 2 + s.z * (j + 0.5) / N
			cast({ x = x, y = c.y + s.y / 2 + 2, z = z }, { x = 0, y = -1, z = 0 }, s.y + 4, tally, keys)
		end
	end
	-- Side rays (from -x and -z) at several heights: walls / ramparts.
	for k = 1, 6 do
		local y = c.y - s.y / 2 + s.y * k / 7
		for _, off in ipairs({ -0.3, 0, 0.3 }) do
			cast({ x = c.x - s.x / 2 - 2, y = y, z = c.z + s.z * off }, { x = 1, y = 0, z = 0 }, s.x + 4, tally, keys)
			cast({ x = c.x + s.x * off, y = y, z = c.z - s.z / 2 - 2 }, { x = 0, y = 0, z = 1 }, s.z + 4, tally, keys)
		end
	end
	local k = {}
	for name in pairs(keys) do k[#k + 1] = name end
	table.sort(k)
	out("  hit table keys: " .. table.concat(k, ", "))
	local rows = {}
	for key, n in pairs(tally) do rows[#rows + 1] = string.format("    %3d x %s", n, key) end
	table.sort(rows)
	out("  ray hits (count x object):")
	for _, r in ipairs(rows) do out(r) end
end

function probe()
	report = {}
	local objs = getObjectsWithTag(TAG) or {}
	out(string.format("KT Terrain Split Probe: %d object(s) tagged %s", #objs, TAG))
	table.sort(objs, function(a, b) return a.getName() < b.getName() end)
	for _, o in ipairs(objs) do
		describe(o)
		rayProbe(o)
	end
	local text = table.concat(report, "\n")
	log(text)
	for _, line in ipairs(report) do print(line) end
	pcall(function() Notes.setNotes(text) end)
	broadcastToAll("Probe done: full report in chat, the log and Notes.", { 0.4, 0.8, 1 })
end
