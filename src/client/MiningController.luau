--!strict
-- Picar desde el cliente: apuntar, resaltar el bloque, mostrar su vida y pedir golpes al ritmo de la Velocidad.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local MiningInput = require(Shared.MiningInput)
local Remotes = require(Shared.Remotes)

local FloatingText = require(script.Parent.FloatingText)
local HitEffects = require(script.Parent.HitEffects)

local player = Players.LocalPlayer
local HitBlock = Remotes.get("HitBlock")

local MiningController = {}

local MAX_RAY = 100

local function maxHpOf(oreId: string): number?
	local ore = Formulas.oreById(oreId)
	return if ore then ore.hp else nil
end

local press = MiningInput.new()
local lastSent = 0
local target: BasePart? = nil
local aimPoint = Vector3.zero
local aimNormal = Vector3.yAxis
local BREAK_WINDOW = 1.5 -- segundos: si el bloque desaparece justo después de golpearlo, se rompió
local watched: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any -- bloque -> último golpe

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
	local pointer = press.pointer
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
		aimPoint = result.Position
		aimNormal = result.Normal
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
		label.Text = string.format("%s · %d/%d", oreId, hp, maxHpOf(oreId) or hp)
	else
		highlight.Parent = nil
		billboard.Parent = nil
	end
end

local function inReach(block: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and (block.Position - root.Position).Magnitude <= Config.Reach
end

-- La primera vez que se golpea un bloque se vigila: si el servidor lo quita poco después, se rompió.
local function watchForBreak(block: BasePart)
	local first = watched[block] == nil
	watched[block] = os.clock()
	if not first then
		return
	end
	local color, material, center = block.Color, block.Material, block.Position
	local size = block.Size.X
	local oreId = block:GetAttribute("Ore")
	local rank = if typeof(oreId) == "string" then Formulas.oreRank(oreId) else nil
	local connection
	connection = block.AncestryChanged:Connect(function(child, parent)
		if child ~= block or parent ~= nil then
			return
		end
		connection:Disconnect()
		local last = watched[block]
		watched[block] = nil
		if last and os.clock() - last <= BREAK_WINDOW then
			HitEffects.broken(color, material, center, size, rank)
		end
	end)
end

local function backpackFull(): boolean
	local used = player:GetAttribute("BackpackUsed")
	local capacity = player:GetAttribute("BackpackCapacity")
	return typeof(used) == "number" and typeof(capacity) == "number" and capacity > 0 and used >= capacity
end

local function strike(block: BasePart)
	-- Mochila llena: no se pica (ni brazo, ni polvo, ni sonido). El servidor responde con el aviso.
	if backpackFull() then
		HitBlock:FireServer(block)
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChild("Pico")
	if tool and tool:IsA("Tool") then
		HitEffects.swing(tool)
	end
	watchForBreak(block) -- antes del temblor, para guardar la posición real del bloque
	HitEffects.hit(block, aimPoint, aimNormal)
	HitBlock:FireServer(block)
end

function MiningController.start()
	-- El servidor avisa solo cuando el mineral entró en la mochila.
	Remotes.get("OreMined").OnClientEvent:Connect(function(oreId: any, position: any)
		local ore = if typeof(oreId) == "string" then Formulas.oreById(oreId) else nil
		if not ore or typeof(position) ~= "Vector3" then
			return
		end
		FloatingText.world(position, "+1 " .. ore.name, ore.color, Formulas.oreRank(ore.id) == 3)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		MiningInput.began(press, input, processed)
	end)
	UserInputService.InputChanged:Connect(function(input)
		MiningInput.changed(press, input)
	end)
	UserInputService.InputEnded:Connect(function(input)
		MiningInput.ended(press, input)
	end)

	RunService.RenderStepped:Connect(function()
		if not pickaxeEquipped() then
			target = nil
			updateVisuals()
			return
		end
		target = aimTarget()
		updateVisuals()
		if press.holding and target and inReach(target) then
			local speed = player:GetAttribute("Stat_Speed")
			local tier, pit = player:GetAttribute("Tier"), player:GetAttribute("Pit")
			local slowdown = if typeof(tier) == "number" and typeof(pit) == "number" and pit > 0
				then Formulas.slowdown(tier, pit)
				else 1
			local interval = slowdown / (if typeof(speed) == "number" and speed > 0 then speed else 1)
			local now = os.clock()
			if now - lastSent >= interval then
				lastSent = now
				strike(target)
			end
		end
	end)
end

return MiningController
