--!strict
-- Picar desde el cliente: apuntar, resaltar el bloque, mostrar su vida y pedir golpes al ritmo de la Velocidad.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local HitBlock = Remotes.get("HitBlock")

local MiningController = {}

local MAX_RAY = 100

local maxHpByOre: { [string]: number } = {}
for _, ore in Config.Ores do
	maxHpByOre[ore.id] = ore.hp
end

local holding = false
local pointer: Vector2? = nil -- última posición del toque (nil = usar el ratón)
local lastSent = 0
local target: BasePart? = nil

local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.7
highlight.OutlineColor = Color3.fromRGB(255, 230, 120)
highlight.DepthMode = Enum.HighlightDepthMode.Occluded

local billboard = Instance.new("BillboardGui")
billboard.Size = UDim2.fromOffset(140, 36)
billboard.StudsOffset = Vector3.new(0, 3, 0)
billboard.AlwaysOnTop = true
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 0.35
label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
label.TextColor3 = Color3.new(1, 1, 1)
label.TextScaled = true
label.Font = Enum.Font.GothamBold
label.Parent = billboard

local function pickaxeEquipped(): boolean
	local character = player.Character
	return character ~= nil and character:FindFirstChild("Pico") ~= nil
end

local function aimTarget(): BasePart?
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then
		return nil
	end
	-- El toque viene en coordenadas de pantalla (sin la barra de Roblox); el ratón, en coordenadas del viewport.
	local ray
	if pointer then
		ray = camera:ScreenPointToRay(pointer.X, pointer.Y)
	else
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(ray.Origin, ray.Direction * MAX_RAY, params)
	local hit = result and result.Instance
	if hit and hit:IsA("BasePart") and hit:GetAttribute("Ore") ~= nil then
		return hit
	end
	return nil
end

local function updateVisuals()
	if target and target.Parent then
		highlight.Adornee = target
		highlight.Parent = target
		billboard.Adornee = target
		billboard.Parent = player:FindFirstChildOfClass("PlayerGui")
		local oreId = target:GetAttribute("Ore") :: string
		local hp = target:GetAttribute("HP") :: number
		label.Text = string.format("%s · %d/%d", oreId, hp, maxHpByOre[oreId] or hp)
	else
		highlight.Parent = nil
		billboard.Parent = nil
	end
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function MiningController.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not isPress(input) then
			return
		end
		holding = true
		if input.UserInputType == Enum.UserInputType.Touch then
			pointer = Vector2.new(input.Position.X, input.Position.Y)
		else
			pointer = nil
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and holding then
			pointer = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if isPress(input) then
			holding = false
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not pickaxeEquipped() then
			target = nil
			updateVisuals()
			return
		end
		target = aimTarget()
		updateVisuals()
		if holding and target then
			local speed = player:GetAttribute("Stat_Speed")
			local interval = 1 / (if typeof(speed) == "number" and speed > 0 then speed else 1)
			local now = os.clock()
			if now - lastSent >= interval then
				lastSent = now
				HitBlock:FireServer(target)
			end
		end
	end)
end

return MiningController
