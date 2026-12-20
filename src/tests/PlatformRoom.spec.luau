--!strict
-- Recinto de la plataforma: nadie salta hacia afuera y desde arriba no se ve nada de lo de alrededor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local PitLayout = require(ReplicatedStorage.Shared.PitLayout)
local PitService = require(ServerScriptService.Server.PitService)

local SLOT = 15

local function withSlot(fn: (Instance) -> ())
	local function reset()
		PitService.clear(SLOT)
		local pits = workspace:FindFirstChild("Pits")
		local existing = pits and pits:FindFirstChild("Slot_" .. SLOT)
		if existing then
			existing:Destroy()
		end
	end
	reset()
	PitService.build(SLOT, 1, 1, 1, 1)
	local ok, err = pcall(fn, (workspace :: any).Pits["Slot_" .. SLOT].Structure)
	reset()
	if not ok then
		error(err, 0)
	end
end

return {
	["la barrera detiene un salto sobre la baranda en toda la vuelta"] = function(t)
		withSlot(function(structure)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { structure:FindFirstChild("Recinto") :: Instance }
			local deck = PitLayout.slotOrigin(SLOT) + Vector3.new(0, Config.Pit.PlatformHeight, 0)
			for angle = 0, 355, 5 do
				local dir = Vector3.new(math.cos(math.rad(angle)), 0, math.sin(math.rad(angle)))
				for _, height in { 1, 4.5, Config.Parkour.JumpHeight + 4, Config.Parkour.JumpHeight + 10 } do
					local hit = workspace:Raycast(deck + Vector3.new(0, height, 0), dir * 60, params)
					t.truthy(hit and hit.Instance.Name == "Barrera", "hueco a " .. angle .. "° y " .. height)
				end
			end
		end)
	end,
	["desde la plataforma, toda mirada termina en roca"] = function(t)
		withSlot(function(structure)
			local visible: { Instance } = {}
			for _, d in structure:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					table.insert(visible, d)
				end
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = visible
			local origin = PitLayout.slotOrigin(SLOT)
			local far = Config.PlatformRoom.HalfWidth - 3
			for _, eye in { PitLayout.platformPosition(SLOT), origin + Vector3.new(far, 30, far), origin + Vector3.new(-far, 5, 0) } do
				for yaw = 0, 350, 10 do
					for pitch = -80, 80, 10 do
						local dir = (CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, 0)).LookVector
						local hit = workspace:Raycast(eye, dir * 400, params)
						-- por la boca se mira hacia dentro del pozo: ahí solo hay bloques
						local down = origin.Y - eye.Y
						local mouth = eye + dir * (if dir.Y < 0 then down / dir.Y else 0)
						local inMouth = dir.Y < 0 and math.max(math.abs(mouth.X - origin.X), math.abs(mouth.Z - origin.Z)) < 13
						t.truthy(hit ~= nil or inMouth, "se ve afuera: giro " .. yaw .. ", inclinación " .. pitch)
					end
				end
			end
		end)
	end,
	["el recinto no tapa el sol ni se sale de su espacio"] = function(t)
		withSlot(function(structure)
			for _, part in (structure:FindFirstChild("Recinto") :: Instance):GetChildren() do
				t.eq((part :: BasePart).CastShadow, false, part.Name)
			end
			t.truthy(Config.PlatformRoom.HalfWidth * 2 + 8 < Config.Pit.SlotSpacing, "choca con el vecino")
		end)
	end,
}
