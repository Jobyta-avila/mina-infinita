--!strict
-- Picos del jugador, uno por tier. (La mochila es una estadística; no tiene modelo.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local Kit = {}

-- Colores de la cabeza por tier, para el pico armado con piezas.
local HEAD_COLORS: { [number]: Color3 } = {
	[1] = Color3.fromRGB(150, 150, 155),
	[2] = Color3.fromRGB(60, 62, 72),
}

-- Agarre del modelo importado por tier (el origen de la malla es el centro de su caja).
local IMPORTED_GRIP: { [number]: { pos: Vector3, forward: Vector3, up: Vector3 } } = {
	[1] = { pos = Vector3.new(0, -0.535, 0), forward = Vector3.new(0, 0, -1), up = Vector3.new(0, 1, 0) },
	[2] = { pos = Vector3.new(0, -0.61, 0), forward = Vector3.new(0, 0, -1), up = Vector3.new(0, 1, 0) },
}

-- Mango importado de Blender (ServerStorage.Modelos.PicoTier<n>), si existe.
local function importedHandle(tier: number): BasePart?
	local folder = ServerStorage:FindFirstChild("Modelos")
	local model = folder and folder:FindFirstChild("PicoTier" .. tier)
	if model and model:IsA("BasePart") then
		local handle = model:Clone()
		handle.Name = "Handle"
		handle.Anchored = false
		handle.CanCollide = false
		handle.Massless = true
		return handle
	end
	return nil
end

function Kit.make(tier: number): Tool
	local def = Config.Tiers[tier]
	local tool = Instance.new("Tool")
	tool.Name = "Pico"
	tool.CanBeDropped = false
	tool.ToolTip = if def then def.name else "Pico"
	tool:SetAttribute("Tier", tier)

	local imported = importedHandle(tier)
	if imported then
		imported.Parent = tool
		local grip = IMPORTED_GRIP[tier] or IMPORTED_GRIP[1]
		tool.GripPos = grip.pos
		tool.GripForward = grip.forward
		tool.GripUp = grip.up
		return tool
	end

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 3, 0.4)
	handle.Color = Color3.fromRGB(110, 80, 50)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local head = Instance.new("Part")
	head.Name = "Cabeza"
	head.Size = Vector3.new(2, 0.4, 0.4)
	head.Color = HEAD_COLORS[tier] or HEAD_COLORS[1]
	head.Material = Enum.Material.Metal
	head.CanCollide = false
	head.Massless = true
	head.CFrame = handle.CFrame * CFrame.new(0, 1.4, 0)
	head.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = head
	weld.Parent = handle

	tool.GripPos = Vector3.new(0, -1, 0)
	return tool
end

-- Da el pico del tier si el jugador no lo tiene ya (en la mochila de Roblox o en la mano).
function Kit.give(player: Player, tier: number)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local character = player.Character
	if backpack:FindFirstChild("Pico") or (character and character:FindFirstChild("Pico")) then
		return
	end
	Kit.make(tier).Parent = backpack
end

-- Cambia el pico por el del nuevo tier; si estaba en la mano, lo vuelve a equipar.
function Kit.swap(player: Player, tier: number)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local character = player.Character
	local equipped = character and character:FindFirstChild("Pico")
	local wasEquipped = equipped ~= nil and equipped:IsA("Tool")
	if equipped then
		equipped:Destroy()
	end
	local stored = backpack:FindFirstChild("Pico")
	while stored do
		stored:Destroy()
		stored = backpack:FindFirstChild("Pico")
	end
	local tool = Kit.make(tier)
	tool.Parent = backpack
	if wasEquipped and character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:EquipTool(tool)
		end
	end
end

return Kit
