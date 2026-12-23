--!strict
-- Arte de la sala de Brumito: viste las cajas de BossArena con el kit de Blender (ServerStorage.KitSalaBrumito, de
-- tools/blender-sala-brumito-final.py). Las cajas donde se pisa y se choca no cambian: el kit no choca ni se apunta.
-- Sin kit queda la sala sencilla.

local BossRoom = {}

BossRoom.KIT = "KitSalaBrumito"

local R = 40 -- radio de la arena para la que está hecho el kit
local LEDGE, FAR, HALF = 24, 64, 12 -- alto de la repisa; fondo y medio ancho de la repisa y del balcón
local GLOW = Color3.fromRGB(0, 225, 210)

-- Colores de las cajas que quedan de fondo
local COLORS: { [string]: Color3 } = {
	Suelo = Color3.fromRGB(96, 150, 200),
	Pared = Color3.fromRGB(50, 80, 128),
	Techo = Color3.fromRGB(30, 56, 108),
	Inicio = Color3.fromRGB(56, 104, 168),
	Meta = Color3.fromRGB(222, 236, 250),
}

local function piece(kit: Instance, name: string): BasePart?
	local found = kit:FindFirstChild(name)
	if not found or not found:IsA("BasePart") then
		return nil
	end
	local p = found:Clone()
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false -- bajo tierra no hay sol: solo costaría fluidez
	p:SetAttribute("Unbreakable", true)
	return p
end

-- Coloca el arte de la sala dentro de "folder". Devuelve cuántas piezas puso.
function BossRoom.dress(folder: Instance, center: Vector3, kit: Instance?): number
	if not kit then
		return 0
	end
	local art = Instance.new("Folder")
	art.Name = "Sala"
	local function put(name: string, turn: number, at: Vector3): BasePart?
		local p = piece(kit, name)
		if p then
			p.Anchored = true
			p:PivotTo(CFrame.new(center + at) * CFrame.Angles(0, math.rad(turn), 0))
			p.Parent = art
		end
		return p
	end
	put("Suelo_Detalle", 0, Vector3.zero)
	put("Repisa", 0, Vector3.zero)
	put("Anillo", 0, Vector3.zero)
	for _, turn in { 0, 180 } do
		put("Pared_1", turn, Vector3.zero)
		put("Pared_2", turn, Vector3.zero)
		put("Marco", turn, Vector3.zero)
	end
	-- cristales que alumbran la sala, de espaldas a la pared
	for _, a in { 52, 128, 232, 308 } do
		local at = Vector3.new(math.sin(math.rad(a)) * (R - 1.6), 0, math.cos(math.rad(a)) * (R - 1.6))
		put("Cristales", a, at)
		local glow = put("Cristal_Luz", a, at)
		if glow then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(120, 235, 255)
			light.Range = 26
			light.Brightness = 0.8
			light.Parent = glow
		end
	end
	-- columnas de los rincones: crecen hacia adentro
	put("Esquina", 0, Vector3.new(HALF, LEDGE, -FAR))
	put("Esquina", 90, Vector3.new(-HALF, LEDGE, -FAR))
	put("Esquina", 180, Vector3.new(-HALF, 0, FAR))
	put("Esquina", 270, Vector3.new(HALF, 0, FAR))
	for _, p in art:GetChildren() do
		if p.Name == "Cristal_Luz" or p.Name == "Anillo" then
			(p :: BasePart).Material = Enum.Material.Neon;
			(p :: BasePart).Color = GLOW
		end
	end
	for _, p in folder:GetChildren() do
		local color = COLORS[p.Name]
		if color and p:IsA("BasePart") then
			p.Color = color
			p.Material = Enum.Material.SmoothPlastic
		end
	end
	art.Parent = folder
	return #art:GetChildren()
end

-- Viste una plataforma redonda (cilindro acostado: el ancho es Size.Y) con su témpano: "Fija", "Movil" o "Final".
function BossRoom.skin(step: BasePart, kind: string, kit: Instance?)
	local skin = kit and piece(kit, "Plataforma_" .. kind)
	if not skin then
		return
	end
	local grow = step.Size.Y / skin.Size.X
	local offset = skin.PivotOffset
	skin.Size *= grow
	skin.PivotOffset = CFrame.new(offset.Position * grow) * offset.Rotation
	skin:PivotTo(CFrame.new(step.Position + Vector3.new(0, step.Size.X / 2, 0)))
	skin.Name = "Piel"
	skin:SetAttribute("Kind", kind)
	skin.Massless = true
	skin.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = step
	weld.Part1 = skin
	weld.Parent = skin
	step.Transparency = 1
	skin.Parent = step
end

return BossRoom
