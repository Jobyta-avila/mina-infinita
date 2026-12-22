--!strict
-- Templo Esmeralda (tema "Templo", el del Pozo 6): pilares de piedra sobre un pozo de agua encendida, dos columpios que
-- cuelgan de un arco, dos losas de jade que se desvanecen y un balcón con portal redondo. Viste la caverna con el kit de
-- Blender (ServerStorage.KitTemploEsmeralda, de tools/blender-templo-esmeralda.py) y pone el agua, la bruma, las motas,
-- los haces de luz, las cuerdas y unas pocas luces. Ver "Diseño técnico - Templo Esmeralda del Pozo 6".
-- Mismo esquema que ParkourCalzada: las cajas donde se pisa no cambian (solo se vuelven invisibles), las piezas del kit no
-- chocan y detrás del inicio hay una barrera invisible. El agua no choca: killDepth cuenta la caída bajo la superficie.
-- Los columpios van pegados a su caja; las losas de jade se esconden cuando su caja deja de chocar.
-- Todos los efectos viven en la carpeta del parkour: no tocan Lighting ni los demás pozos.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.ParkourKit)
local ParkourFoso = require(script.Parent.ParkourFoso)

local E = Config.ParkourTemplo
local P = Config.Parkour

local ParkourTemplo = {}

local function effectPart(name: string, size: Vector3, position: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Position = position
	part:SetAttribute("Unbreakable", true)
	part.Parent = parent
	return part
end

-- El agua: un volumen desde la superficie hasta el suelo (el kit pone encima la superficie en facetas).
local function water(origin: Vector3, box: Kit.Box, parent: Instance)
	local height = E.WaterY - box.floorTop
	local part = effectPart("Agua", Vector3.new(box.maxX - box.minX, height, box.maxZ - box.minZ),
		origin + Vector3.new((box.minX + box.maxX) / 2, box.floorTop + height / 2, (box.minZ + box.maxZ) / 2), parent)
	part.Transparency = 0
	part.Color = E.WaterColor
	part.Material = Enum.Material.SmoothPlastic
end

-- Bruma verde que flota sobre el agua.
local function mist(origin: Vector3, box: Kit.Box, parent: Instance)
	local part = effectPart("Bruma", Vector3.new(box.maxX - box.minX, 2, box.maxZ - box.minZ),
		origin + Vector3.new((box.minX + box.maxX) / 2, E.MistY, (box.minZ + box.maxZ) / 2), parent)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Bruma"
	fx.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fx.Color = ColorSequence.new(E.MistColor)
	fx.LightInfluence = 0
	fx.LightEmission = 0.15
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 24) })
	fx.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, E.MistTransparency),
		NumberSequenceKeypoint.new(0.7, E.MistTransparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	fx.Lifetime = NumberRange.new(10, 14)
	fx.Rate = E.MistRate
	fx.Speed = NumberRange.new(0.3, 0.8)
	fx.SpreadAngle = Vector2.new(180, 8)
	fx.Rotation = NumberRange.new(0, 360)
	fx.RotSpeed = NumberRange.new(-5, 5)
	fx.Parent = part
end

-- Motas verdes y doradas que suben despacio por toda la cámara.
local function motes(origin: Vector3, box: Kit.Box, parent: Instance)
	local low, high = E.WaterY, E.MotesHigh
	local part = effectPart("Motas", Vector3.new(box.maxX - box.minX - 8, high - low, box.maxZ - box.minZ - 8),
		origin + Vector3.new((box.minX + box.maxX) / 2, (low + high) / 2, (box.minZ + box.maxZ) / 2), parent)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Motas"
	fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	fx.Color = ColorSequence.new(Color3.fromRGB(130, 255, 180), Color3.fromRGB(255, 226, 130))
	fx.LightEmission = 1
	fx.LightInfluence = 0
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0) })
	fx.Transparency = NumberSequence.new(0.15)
	fx.Lifetime = NumberRange.new(6, 9)
	fx.Rate = E.MotesRate
	fx.Speed = NumberRange.new(0.5, 1.5)
	fx.SpreadAngle = Vector2.new(30, 30)
	fx.EmissionDirection = Enum.NormalId.Top
	fx.Shape = Enum.ParticleEmitterShape.Box
	fx.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	fx.Parent = part
end

local function pin(name: string, holder: BasePart, at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = holder.CFrame:PointToObjectSpace(at)
	a.Parent = holder
	return a
end

local function beam(name: string, a: Attachment, b: Attachment, w0: number, w1: number, color: Color3, parent: Instance): Beam
	local line = Instance.new("Beam")
	line.Name = name
	line.Attachment0 = a
	line.Attachment1 = b
	line.Width0 = w0
	line.Width1 = w1
	line.Segments = 1
	line.FaceCamera = true
	line.Color = ColorSequence.new(color)
	line.Parent = parent
	return line
end

-- Haces de luz que bajan de la bóveda.
local function shafts(origin: Vector3, holder: BasePart)
	for i, spot in E.Shafts do
		local top = pin("HazArriba" .. i, holder, origin + spot)
		local foot = pin("HazAbajo" .. i, holder, origin + Vector3.new(spot.X - 9, E.WaterY, spot.Z + 5))
		local ray = beam("Haz", top, foot, 5, 12, Color3.fromRGB(255, 232, 170), holder)
		ray.LightEmission = 1
		ray.LightInfluence = 0
		ray.Transparency = NumberSequence.new(E.ShaftTransparency, 1)
	end
end

-- Cuerdas del columpio: de la viga (quieta) a un nudo que viaja con él, y del nudo a sus esquinas.
local function ropes(origin: Vector3, piece: BasePart, box: BasePart, holder: BasePart)
	local hang = piece:GetAttribute("Viga") :: Vector3? -- centro entre las dos vigas, desde el origen
	if not hang then
		return
	end
	local top = box.Position + Vector3.new(0, box.Size.Y / 2, 0)
	local half = box.Size.X / 2 + 0.05
	local function rope(a: Attachment, b: Attachment)
		local line = beam("Cuerda", a, b, 0.26, 0.26, E.RopeColor, piece)
		line.LightInfluence = 1
		line.Transparency = NumberSequence.new(0)
	end
	for _, sx in { -1, 1 } do
		local above = pin("Viga", holder, Vector3.new(origin.X + hang.X + sx * 2.1, origin.Y + hang.Y, top.Z))
		local knot = pin("Nudo", piece, top + Vector3.new(sx * half * 0.96, 9, 0))
		rope(above, knot)
		for _, sz in { -1, 1 } do
			rope(knot, pin("Esquina", piece, top + Vector3.new(sx * half, 0.1, sz * half)))
		end
	end
end

-- Luces suaves del kit (atributos "Luz1", "Luz2"...: posición desde el origen, color, alcance y brillo).
local function lights(kit: Instance, origin: Vector3, holder: BasePart)
	local i = 1
	while kit:GetAttribute("Luz" .. i) do
		local at = pin("Luz" .. i, holder, origin + (kit:GetAttribute("Luz" .. i) :: Vector3))
		local light = Instance.new("PointLight")
		light.Color = kit:GetAttribute("LuzColor" .. i) :: Color3
		light.Range = kit:GetAttribute("LuzAlcance" .. i) :: number
		light.Brightness = (kit:GetAttribute("LuzBrillo" .. i) :: number) * E.LightScale
		light.Shadows = false
		light.Parent = at
		i += 1
	end
end

-- Viste la caverna: `pieces` son las cajas (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourTemplo.dress(parkour: Instance, origin: Vector3, box: Kit.Box, pieces: { [number]: BasePart }, kit: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "TemploEsmeralda"
	water(origin, box, folder)
	mist(origin, box, folder)
	motes(origin, box, folder)
	Kit.paintCavern(parkour, E.CavernColor, E.CavernColor, E.FloorColor)
	if kit and ParkourFoso.fits(kit, origin, pieces) then
		local holder: BasePart? = nil
		local swings: { [BasePart]: BasePart } = {}
		for _, template in kit:GetChildren() do
			local spot = template:GetAttribute("Lugar")
			if template:IsA("BasePart") and spot then
				local piece = template:Clone()
				piece.CFrame = CFrame.new(origin + spot)
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
				piece.Anchored = true
				piece:SetAttribute("Unbreakable", true)
				local index = tonumber(string.match(piece.Name, "^Tem_P(%d+)$"))
				local step = index and pieces[index]
				local kind = step and step:GetAttribute("Kind")
				if step and kind == "Moving" then
					-- se arma antes de que corra el vaivén: la caja está en su sitio de reposo
					piece.Anchored = false
					piece.Massless = true
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = step
					weld.Part1 = piece
					weld.Parent = piece
					swings[piece] = step
				elseif step and kind == "Vanishing" then
					step:GetPropertyChangedSignal("CanCollide"):Connect(function()
						piece.Transparency = if step.CanCollide then 0 else 1
					end)
				end
				piece.Parent = folder
				if piece.Name == "Tem_Arco" then
					holder = piece
				end
			end
		end
		if holder then
			lights(kit, origin, holder)
			shafts(origin, holder)
			for piece, step in swings do
				ropes(origin, piece, step, holder)
			end
		end
		-- barrera invisible justo detrás del inicio, a lo alto de la fachada que se ve
		local half = P.EndSize / 2
		local wall = effectPart("BarreraInicio", Vector3.new(P.EndSize + 6, 24, 1),
			origin + Vector3.new(0, -P.StartDrop + 8, -half - 0.6 - 0.5), folder)
		wall.CanCollide = true
		for i = 0, #pieces do
			pieces[i].Transparency = 1
			-- las cajas no llevan luz propia: alumbran los braseros, el agua y el portal
			local light = pieces[i]:FindFirstChildOfClass("PointLight")
			if light then
				light:Destroy()
			end
		end
	end
	folder.Parent = parkour
end

return ParkourTemplo
