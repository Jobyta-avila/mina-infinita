local TweenService = game:GetService("TweenService")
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
	for _, key in {"Pits", "Slot_" .. (i + 1), "Structure", "Recinto", "EntradaVolcan04"} do
		node = node:FindFirstChild(key)
		if not node then return nil end
	end
	return node
end

local function activate(scene)
	local clean = {}
	local function wave(part, seconds, target)
		local tween = TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), target)
		tween:Play()
		table.insert(clean, function() tween:Cancel() end)
	end
	local function start(item)
		if item:IsA("AudioPlayer") then
			item:Play()
			table.insert(clean, function() if item.Parent then item:Stop() end end)
		elseif item:IsA("ParticleEmitter") then
			item.Enabled = true
			table.insert(clean, function()
				if item.Parent then item.Enabled = false item:Clear() end
			end)
		elseif item:IsA("PointLight") and item:GetAttribute("Pulso") then
			local initial = item.Brightness
			table.insert(clean, function() if item.Parent then item.Brightness = initial end end)
			wave(item, item:GetAttribute("Pulso"), {Brightness = initial * 1.38})
		elseif item:IsA("MeshPart") and item.Name:match("Flujo$") then
			local initial = item.CFrame
			table.insert(clean, function() if item.Parent then item.CFrame = initial end end)
			wave(item, item.Name == "AurMagmaFlujo" and 1.6 or 1.05, {CFrame = initial + Vector3.new(0, -0.065, 0.085)})
		end
	end
	-- la entrada llega al jugador por partes: lo que falte se enciende al llegar
	local added = scene.DescendantAdded:Connect(start)
	table.insert(clean, function() added:Disconnect() end)
	for _, item in scene:GetDescendants() do start(item) end
	local rng = Random.new()
	local pool = Instance.new("Folder")
	pool.Name = "Burbujas"
	pool.Parent = scene
	local pivot = scene:GetPivot()
	local workers = {}
	for i = 1, 9 do
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Material = Enum.Material.Neon
		ball.Anchored = true
		ball.CanTouch, ball.CanQuery, ball.CanCollide, ball.CastShadow = false, false, false, false
		ball.Transparency = 1
		ball.Parent = pool
		workers[i] = task.spawn(function()
			while pool.Parent do
				local top = i <= 3
				local y = top and 11.04 or 0.3
				local x = (top and -33.6 or -32) + rng:NextNumber(-3.2, 3.2)
				local z = top and rng:NextNumber(-28.4, -25.8) or rng:NextNumber(-21.4, -14.4)
				local size = rng:NextNumber(0.32, 0.91)
				ball.Color = Color3.fromRGB(248, rng:NextInteger(78, 145), 12)
				ball.CFrame = pivot * CFrame.new(x, y - 0.06, z)
				ball.Size = Vector3.one * 0.08
				ball.Transparency = 0.13
				local rise = TweenService:Create(ball, TweenInfo.new(rng:NextNumber(0.52, 1.27)), {Size = Vector3.one * size})
				rise:Play()
				rise.Completed:Wait()
				ball.Transparency = 1
				task.wait(rng:NextNumber(0.25, 1.7))
			end
		end)
	end
	return function()
		for _, worker in workers do
			if coroutine.status(worker) ~= "dead" then task.cancel(worker) end
		end
		pool:Destroy()
		for i = #clean, 1, -1 do clean[i]() end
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
