--!strict
-- Primera vista: al aparecer, la cámara se pone detrás del personaje, que sale mirando a la mina (giro del SpawnLocation).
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

-- Al volver con Teletransportar el atributo Pit pasa a 0 antes de que llegue la nueva posición;
-- se espera a que el personaje esté junto al SpawnLocation (hasta 3 s) para no apuntar desde el pozo.
local function aimWhenHome(character: Model)
	local spawnLocation = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (spawnLocation and spawnLocation:IsA("BasePart") and root and root:IsA("BasePart")) then
		return
	end
	for _ = 1, 30 do
		if (root.Position - spawnLocation.Position).Magnitude < 10 then
			aim(character)
			return
		end
		task.wait(0.1)
	end
end

function SpawnView.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(aim)
	if player.Character then
		task.spawn(aim, player.Character)
	end
	player:GetAttributeChangedSignal("Pit"):Connect(function()
		local character = player.Character
		if player:GetAttribute("Pit") == 0 and character then
			task.spawn(aimWhenHome, character)
		end
	end)
end

return SpawnView
