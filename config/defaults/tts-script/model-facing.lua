-- KT model facing: where a model's front is. Composed into every model script we
-- stamp (datacards, UI extender board, command node), after the KTUI extender
-- base and the targeting lines.

-- START KT_MODEL_FACING --
-- One field in the KTUI state, set by the command node (placement heading) and
-- the card's "Special: Rotate base 90":
--   state.kt_front  degrees the front is turned from the model's transform
--                   forward (TTS yaw, clockwise seen from above). Absent = 0.
-- state.base stays {x = width, z = length}, the length along the front. This
-- block turns the base ring and the floating UI with the front; the targeting
-- lines and the movement tools read the same kt_front. Writers keep the UI in
-- line with the front: state.uiAngle = (-kt_front) % 360.
--
-- Before this block, "Rotate base 90" also swapped base x/z; such a model
-- (kt_front set, x > z) is swapped back once when it loads.

function ktModelFront()
	return (tonumber(state and state.kt_front) or 0) % 360
end

local facingOnLoad = onLoad
function onLoad(...)
	local ok, saved = pcall(function() return JSON.decode(self.script_state or "") end)
	if ok and type(saved) == "table" and saved.kt_front ~= nil and type(saved.base) == "table" then
		local x, z = tonumber(saved.base.x), tonumber(saved.base.z)
		if x and z and x > z then
			saved.base.x, saved.base.z = z, x
			self.script_state = JSON.encode(saved)
		end
	end
	if facingOnLoad then return facingOnLoad(...) end
end

-- Base and range rings: the extender draws the oval along the transform axes.
-- A single-segment call measures a radius (range sphere), so it isn't turned.
local facingCirclePoints = getCircleVectorPoints
function getCircleVectorPoints(radius, height, segments)
	local points = facingCirclePoints(radius, height, segments)
	local front = ktModelFront()
	if front == 0 or segments == 1 or not state.base or state.base.x == state.base.z then return points end
	local scale = self.getScale()
	local angle = math.rad(front)
	local cosine, sine = math.cos(angle), math.sin(angle)
	for _, point in ipairs(points) do
		local horizontal, depth = point.x * scale.x, point.z * scale.z
		point.x = (horizontal * cosine + depth * sine) / scale.x
		point.z = (-horizontal * sine + depth * cosine) / scale.z
	end
	return points
end

-- Floating UI: the extender turns the panel by uiAngle but not its offset from
-- the model; turn the offset too so the UI stays in the same place around it.
local facingUIPosition = getUIPosition
function getUIPosition()
	local position = facingUIPosition()
	local angle = math.rad(tonumber(state.uiAngle) or 0)
	if not position or angle == 0 then return position end
	local horizontal, vertical, depth = position:match("^(%S+)%s+(%S+)%s+(%S+)$")
	horizontal, vertical = tonumber(horizontal), tonumber(vertical)
	if not horizontal or not vertical then return position end
	local scale = self.getScale()
	local worldHorizontal = horizontal * scale.x
	local worldVertical = vertical * scale.z
	return string.format("%.6f %.6f %s",
		(worldHorizontal * math.cos(angle) - worldVertical * math.sin(angle)) / scale.x,
		(worldHorizontal * math.sin(angle) + worldVertical * math.cos(angle)) / scale.z,
		depth)
end
-- END KT_MODEL_FACING --
