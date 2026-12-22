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
	for _, key in {"Pits", "Slot_" .. (i + 1), "Structure", "Recinto", "EntradaAurea03"} do
		node = node:FindFirstChild(key)
		if not node then return nil end
	end
	return node
end

local function activate(scene)
	local clean = {}
	local rng = Random.new()
	local function start(item)
		if item:IsA("AudioPlayer") then
			local hammer = item.Parent.Name == "Martillo"
			local worker = task.spawn(function()
				if hammer then task.wait(4) end
				while item:IsDescendantOf(workspace) do
					if item.IsReady and not item.IsPlaying then
						item.PlaybackSpeed = rng:NextNumber(0.94, 1.04)
						item.TimePosition = 0
						item:Play()
					end
					task.wait(if hammer then rng:NextNumber(34, 51) else rng:NextNumber(13, 23))
				end
			end)
			table.insert(clean, function()
				if coroutine.status(worker) ~= "dead" then task.cancel(worker) end
				if item.Parent then item:Stop() end
			end)
		elseif item:IsA("ParticleEmitter") then
			item.Enabled = true
			table.insert(clean, function()
				if item.Parent then
					item.Enabled = false
					item:Clear()
				end
			end)
		end
	end
	-- la entrada llega al jugador por partes: lo que falte se enciende al llegar
	local added = scene.DescendantAdded:Connect(start)
	table.insert(clean, function() added:Disconnect() end)
	for _, item in scene:GetDescendants() do start(item) end
	return function() for _, release in clean do release() end end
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
