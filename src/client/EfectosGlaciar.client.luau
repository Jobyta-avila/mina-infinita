local Players = game:GetService("Players")
local pit = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")).Pit
local function nearby()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local d = root.Position - pit.Origin
	local i = math.round(d.X / pit.SlotSpacing)
	if i < 0 or math.abs(d.X - i * pit.SlotSpacing) > 55 or math.abs(d.Z) > 55 or math.abs(d.Y - pit.PlatformHeight) > 52 then return nil end
	local node = workspace
	for _, key in {"Pits", "Slot_" .. (i + 1), "Structure", "Recinto", "EntradaGlaciar05"} do
		node = node:FindFirstChild(key)
		if not node then return nil end
	end
	return node
end

local function activate(scene)
	local active = {}
	local function start(item)
		if item:IsA("AudioPlayer") then
			item:Play()
			table.insert(active, item)
		elseif item:IsA("ParticleEmitter") then
			item.Enabled = true
			table.insert(active, item)
		end
	end
	-- la entrada llega al jugador por partes: lo que falte se enciende al llegar
	local added = scene.DescendantAdded:Connect(start)
	for _, item in scene:GetDescendants() do start(item) end
	return function()
		added:Disconnect()
		for _, item in active do
			if item.Parent then
				if item:IsA("AudioPlayer") then
					item:Stop()
				else
					item.Enabled = false
					item:Clear()
				end
			end
		end
	end
end

local current, stop
while true do
	local scene = nearby()
	if scene ~= current then
		if stop then stop() end
		current = scene
		stop = scene and activate(scene)
	end
	task.wait(0.25)
end
