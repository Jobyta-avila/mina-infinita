--!strict
-- Kit inicial: el pico básico. (La mochila es una estadística; en la Fase 1 no tiene modelo.)

local Kit = {}

local function makePickaxe(): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Pico"
	tool.CanBeDropped = false
	tool.ToolTip = "Pico básico"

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
	head.Color = Color3.fromRGB(150, 150, 155)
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

-- Da el pico si el jugador no lo tiene ya (en la mochila de Roblox o en la mano).
function Kit.give(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local character = player.Character
	if backpack:FindFirstChild("Pico") or (character and character:FindFirstChild("Pico")) then
		return
	end
	makePickaxe().Parent = backpack
end

return Kit
