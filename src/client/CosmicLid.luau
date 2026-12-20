-- Las piezas se mueven en el espacio del Handle, sin acumular rotaciones.
local Lid = {}

function Lid.full(player)
	local capacity = player:GetAttribute("BackpackCapacity") or 0
	return capacity > 0 and (player:GetAttribute("BackpackUsed") or 0) >= capacity
end

local function hinge(center, y, z, angle)
	local pivot = CFrame.new(Vector3.new(0, y, z) - center)
	return pivot * CFrame.Angles(-math.rad(angle), 0, 0) * pivot:Inverse()
end

function Lid.pose(bag, fraction)
	local handle = bag:FindFirstChild("Handle")
	local center = handle and handle:GetAttribute("Centro")
	if not center then return false end
	local u = fraction * fraction * (3 - 2 * fraction)
	local rise = math.clamp((u - 0.32) / 0.68, 0, 1)
	local top = hinge(center, 0.702, 0.146, 54 * u)
	local poses = {
		CFrame.new(0, 0.335 * rise * rise * (3 - 2 * rise), 0),
		top,
		top * hinge(center, 0.683, 0.777, 99 * u),
	}
	local moved = 0
	for _, part in bag:GetChildren() do
		local group = part:GetAttribute("Grupo")
		if poses[group] then
			local weld = part:FindFirstChild("PiezaWeld")
			local mid = part:GetAttribute("Centro")
			if weld and mid and weld.Part0 == handle and weld.Part1 == part then
				weld.C0 = poses[group] * CFrame.new(mid - center)
				moved += 1
			end
		end
	end
	return moved == bag:GetAttribute("MovingParts")
end

function Lid.step(bag, player, previous, dt)
	local target = Lid.full(player) and 1 or 0
	if previous == target then return previous end
	local delta = dt / 0.85
	local nextPose = previous == nil and target or previous + math.clamp(target - previous, -delta, delta)
	if Lid.pose(bag, nextPose) then return nextPose end
	return previous
end

return Lid
