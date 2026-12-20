-- Animacion local. El agua no genera movimiento de red para los demas jugadores.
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
	for _, key in {"Pits", "Slot_" .. (i + 1), "Structure", "Recinto", "EntradaCristalina02"} do
		node = node:FindFirstChild(key)
		if not node then return nil end
	end
	return node
end

local function activate(scene)
	local clean = {}
	for _, item in scene:GetDescendants() do
		if item:IsA("AudioPlayer") then
			item:Play()
			table.insert(clean, function() if item.Parent then item:Stop() end end)
		elseif item:IsA("ParticleEmitter") then
			item.Enabled = true
			table.insert(clean, function() if item.Parent then item.Enabled = false end end)
		end
	end
	local function wave(part, seconds, delta)
		local initial = part.CFrame
		local tween = TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {CFrame = initial + delta})
		tween:Play()
		table.insert(clean, function()
			tween:Cancel()
			if part.Parent then part.CFrame = initial end
		end)
	end
	wave(scene.GeoEspuma, 0.63, Vector3.new(0, 0.11, 0.06))
	for i = 0, 3 do
		wave(scene["GeoAgua" .. i], 0.47 + i * 0.11, Vector3.new(0, -0.04, 0.065))
	end
	return function() for _, stop in clean do stop() end end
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
