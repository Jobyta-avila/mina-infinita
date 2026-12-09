--!strict
-- Primera vista: al aparecer, la cámara se pone detrás del personaje, que sale mirando a la fuente y al Museo.
-- Roblox conserva el giro que traía la cámara, así que sin esto se podía ver el campamento al revés.

local Players = game:GetService("Players")

local SpawnView = {}

local function aim(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not (root and root:IsA("BasePart")) then
		return
	end
	task.wait() -- que el módulo de cámara tome primero al personaje nuevo
	local look = root.CFrame.LookVector
	workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position - look * 14 + Vector3.new(0, 6, 0), root.Position + look * 10)
end

function SpawnView.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(aim)
	if player.Character then
		task.spawn(aim, player.Character)
	end
end

return SpawnView
