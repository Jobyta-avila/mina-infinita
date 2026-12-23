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
	[3] = Color3.fromRGB(40, 42, 50), -- acero oscuro
	[4] = Color3.fromRGB(120, 220, 240), -- diamante
	[5] = Color3.fromRGB(90, 200, 255), -- hielo (criogénico)
	[6] = Color3.fromRGB(212, 175, 55), -- oro antiguo (ancestral)
	[7] = Color3.fromRGB(101, 163, 13), -- verde uranio (fisión)
	[8] = Color3.fromRGB(139, 92, 246), -- amatista (vacío)
	[9] = Color3.fromRGB(251, 191, 36), -- oro solar
	[10] = Color3.fromRGB(34, 211, 238), -- cian astral
}

-- Altura del agarre del modelo importado por tier (el origen de la malla es el centro de su caja).
local IMPORTED_GRIP_POS: { [number]: Vector3 } = {
	[1] = Vector3.new(0, -0.535, 0),
	[2] = Vector3.new(0, -0.61, 0),
	[3] = Vector3.new(0, -0.61, 0), -- mismo mango que el 2 (la cabeza crece solo a lo ancho)
	[4] = Vector3.new(0, -0.62, 0), -- copia del 3 con la cabeza facetada (sube 0.02)
	[5] = Vector3.new(0, -0.63, 0), -- copia del 4 con la cabeza más ancha y facetada (sube 0.01)
	[6] = Vector3.new(0, -0.63, 0), -- copia del 5 con gema de jade (solo crece en Y: el agarre no cambia)
	[7] = Vector3.new(0, -0.63, 0), -- copia del 5 con barra de uranio y placas (medido: -0.628)
	[8] = Vector3.new(0, -0.63, 0), -- copia del 5 con núcleo y cristales de amatista (medido: -0.628)
	[9] = Vector3.new(0, -0.63, 0), -- copia del 5 con estrella solar y cristales de topacio (medido: -0.628)
	[10] = Vector3.new(0, -0.63, 0), -- copia del 5 con núcleo cian y cristales astrales (medido: -0.628)
}

-- La cabeza del pico va a lo largo del eje X del mango; girado 90° en Y, las puntas miran al frente.
local HEAD_FORWARD = CFrame.Angles(0, math.rad(90), 0)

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
		tool.Grip = CFrame.new(IMPORTED_GRIP_POS[tier] or IMPORTED_GRIP_POS[1]) * HEAD_FORWARD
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

	tool.Grip = CFrame.new(0, -1, 0) * HEAD_FORWARD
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

-- Pone en la mano el pico guardado: sin él en la mano, picar no hace nada.
function Kit.equip(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local tool = backpack and backpack:FindFirstChild("Pico")
	if tool and tool:IsA("Tool") then
		humanoid:EquipTool(tool)
	end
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

-- Lámpara de minero ---------------------------------------------------------------------------------

local LAMP_NAME = "Lampara"
local LAMP_GRIP = 0.05 -- el tope del asa queda apenas sobre el centro de la mano: el puño la agarra

-- Pieza suelta, sin colisión ni masa, que no la tocan los rayos de picar.
local function loose(part: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- Lámpara de piezas simples, para cuando no está Prop_MinerLamp. Devuelve el modelo, la pieza principal
-- (el cristal) y cuánto sube el asa por encima del centro de esa pieza.
local function simpleLamp(): (Instance, BasePart, number)
	local model = Instance.new("Model")
	local glass = Instance.new("Part")
	glass.Name = "Cristal"
	glass.Size = Vector3.new(0.5, 0.6, 0.5)
	glass.Material = Enum.Material.Neon
	glass.Color = Color3.fromRGB(255, 205, 110)
	loose(glass)
	glass.Parent = model
	model.PrimaryPart = glass
	local metal = Color3.fromRGB(58, 60, 70)
	for _, spec in {
		{ "Base", Vector3.new(0.6, 0.2, 0.6), -0.4 },
		{ "Tapa", Vector3.new(0.6, 0.15, 0.6), 0.375 },
		{ "Asa", Vector3.new(0.1, 0.4, 0.1), 0.65 },
	} do
		local part = Instance.new("Part")
		part.Name = spec[1] :: string
		part.Size = spec[2] :: Vector3
		part.Material = Enum.Material.Metal
		part.Color = metal
		loose(part)
		part.CFrame = glass.CFrame * CFrame.new(0, spec[3] :: number, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = glass
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	return model, glass, 0.85
end

-- Quita la lámpara del personaje, si la tiene.
function Kit.removeLamp(character: Model)
	local existing = character:FindFirstChild(LAMP_NAME)
	while existing do
		existing:Destroy()
		existing = character:FindFirstChild(LAMP_NAME)
	end
end

-- Suelda la lámpara colgando de la mano izquierda (LeftHand en R15, Left Arm en R6), con su luz.
-- Reemplaza la que hubiera. Devuelve la pieza soldada, o nil si el personaje no tiene mano izquierda.
function Kit.attachLamp(character: Model): BasePart?
	local hand = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	Kit.removeLamp(character)
	local lamp: Instance, main: BasePart, top: number
	local folder = ServerStorage:FindFirstChild("Modelos")
	local template = folder and folder:FindFirstChild("Prop_MinerLamp")
	if template and template:IsA("BasePart") then
		local clone = template:Clone()
		-- Se quitan luces, soldaduras y scripts que traiga el modelo; su aspecto (SurfaceAppearance, Decal...) se queda.
		for _, child in clone:GetChildren() do
			if child:IsA("Light") or child:IsA("JointInstance") or child:IsA("WeldConstraint")
				or child:IsA("Attachment") or child:IsA("LuaSourceContainer") then
				child:Destroy()
			end
		end
		loose(clone)
		lamp, main, top = clone, clone, clone.Size.Y / 2
	else
		lamp, main, top = simpleLamp()
	end
	lamp.Name = LAMP_NAME
	-- PivotTo mueve todo el modelo junto (las piezas ya están soldadas al cristal).
	local target = hand.CFrame * CFrame.new(0, LAMP_GRIP - top, 0)
	if lamp:IsA("Model") then
		lamp:PivotTo(target)
	else
		main.CFrame = target
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = main
	weld.Parent = main
	-- La luz va un poco por delante del cristal para que la lámpara no se tape a sí misma.
	local spot = Instance.new("Attachment")
	spot.Name = "Luz"
	spot.Position = Vector3.new(0, 0, -Config.Lamp.LightForward)
	spot.Parent = main
	local light = Instance.new("PointLight")
	light.Range = Config.Lamp.LightRange
	light.Brightness = Config.Lamp.LightBrightness
	light.Color = Config.Lamp.LightColor
	light.Shadows = false -- con sombras, el propio cuerpo dejaría a oscuras lo que está detrás del jugador
	light.Parent = spot
	lamp.Parent = character
	return main
end

return Kit
