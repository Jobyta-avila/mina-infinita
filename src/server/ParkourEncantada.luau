--!strict
-- Geoda Encantada (tema "Encantada", el del Pozo 2): una gran cámara de amatista con un santuario perdido al final.
-- Viste la caverna con el kit de Blender (ServerStorage.KitGeodaEncantada, de tools/blender-geoda-encantada.py) y pone la
-- niebla violeta, las motas de luz y unas pocas luces. Ver "Diseño técnico - Geoda Encantada del Pozo 2".
-- Las cajas donde se pisa no cambian (solo se vuelven invisibles). Las piezas de la caverna no chocan: detrás del inicio
-- hay una barrera invisible (no deja caer por detrás del muro). En la sala (Modelos.SalaSantuario) chocan el arco, las
-- columnas y el altar.
-- El kit está hecho a la medida del recorrido: si el recorrido cambió (o no hay kit), quedan la niebla y las cajas.
-- Todos los efectos viven en la carpeta del parkour: no tocan Lighting ni los demás pozos.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.ParkourKit)
local ParkourFoso = require(script.Parent.ParkourFoso)

local E = Config.ParkourEncantada
local P = Config.Parkour

local ParkourEncantada = {}

local function effectPart(name: string, size: Vector3, position: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = size
	part.Position = position
	part:SetAttribute("Unbreakable", true)
	part.Parent = parent
	return part
end

-- Capa de niebla violeta: humo lento y grande, sin luz propia (se ve igual con cualquier iluminación).
local function fogLayer(name: string, origin: Vector3, box: Kit.Box, y: number, rate: number, transparency: number, parent: Instance)
	local part = effectPart(name, Vector3.new(box.maxX - box.minX, 2, box.maxZ - box.minZ),
		origin + Vector3.new((box.minX + box.maxX) / 2, y, (box.minZ + box.maxZ) / 2), parent)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Niebla"
	fx.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fx.Color = ColorSequence.new(E.FogColor)
	fx.LightInfluence = 0
	fx.LightEmission = 0.15
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 16), NumberSequenceKeypoint.new(1, 28) })
	fx.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, transparency),
		NumberSequenceKeypoint.new(0.7, transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	fx.Lifetime = NumberRange.new(10, 14)
	fx.Rate = rate
	fx.Speed = NumberRange.new(0.3, 0.8)
	fx.SpreadAngle = Vector2.new(180, 8)
	fx.Rotation = NumberRange.new(0, 360)
	fx.RotSpeed = NumberRange.new(-5, 5)
	fx.Parent = part
end

-- Motas de luz que suben despacio por todo el volumen de la cámara.
local function motes(origin: Vector3, box: Kit.Box, parent: Instance)
	local low, high = E.MotesLow, E.MotesHigh
	local part = effectPart("Motas", Vector3.new(box.maxX - box.minX - 8, high - low, box.maxZ - box.minZ - 8),
		origin + Vector3.new((box.minX + box.maxX) / 2, (low + high) / 2, (box.minZ + box.maxZ) / 2), parent)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Motas"
	fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	fx.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(216, 164, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(101, 245, 237)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(216, 164, 255)),
	})
	fx.LightEmission = 1
	fx.LightInfluence = 0
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0) })
	fx.Transparency = NumberSequence.new(0.15)
	fx.Lifetime = NumberRange.new(7, 11)
	fx.Rate = E.MotesRate
	fx.Speed = NumberRange.new(0.4, 1.1)
	fx.Acceleration = Vector3.new(0, 0.15, 0)
	fx.SpreadAngle = Vector2.new(180, 180)
	fx.Shape = Enum.ParticleEmitterShape.Box
	fx.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	fx.Parent = part
end

-- Luces suaves del kit (atributos "Luz1", "Luz2"...: { posición desde el origen, color, alcance, brillo }).
local function lights(kit: Instance, origin: Vector3, holder: BasePart)
	local i = 1
	while kit:GetAttribute("Luz" .. i) do
		local spot = kit:GetAttribute("Luz" .. i) :: Vector3
		local at = Instance.new("Attachment")
		at.Name = "Luz" .. i
		at.Position = holder.CFrame:PointToObjectSpace(origin + spot)
		local light = Instance.new("PointLight")
		light.Color = kit:GetAttribute("LuzColor" .. i) :: Color3
		light.Range = kit:GetAttribute("LuzAlcance" .. i) :: number
		light.Brightness = (kit:GetAttribute("LuzBrillo" .. i) :: number) * E.LightScale
		light.Shadows = false
		light.Parent = at
		at.Parent = holder
		i += 1
	end
end

-- Viste la caverna: `pieces` son las cajas (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourEncantada.dress(parkour: Instance, origin: Vector3, box: Kit.Box, pieces: { [number]: BasePart }, kit: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "GeodaEncantada"
	fogLayer("NieblaHonda", origin, box, box.floorTop + E.FogHeight, 16, 0.35, folder)
	fogLayer("NieblaMedia", origin, box, E.FogMidY, 7, 0.62, folder)
	motes(origin, box, folder)
	Kit.paintCavern(parkour, E.CavernColor, E.CavernColor, E.FloorColor)
	if kit and ParkourFoso.fits(kit, origin, pieces) then
		local holder: BasePart? = nil
		for _, template in kit:GetChildren() do
			local spot = template:GetAttribute("Lugar")
			if template:IsA("BasePart") and spot then
				local piece = template:Clone()
				piece.CFrame = CFrame.new(origin + spot)
				piece.Anchored = true
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
				piece:SetAttribute("Unbreakable", true)
				piece.Parent = folder
				if piece.Name == "Enc_Chimenea" then
					holder = piece
				end
			end
		end
		if holder then
			lights(kit, origin, holder)
		end
		-- barrera invisible justo detrás del inicio, a lo alto del muro de roca que se ve
		local half = P.EndSize / 2
		local wall = effectPart("BarreraInicio", Vector3.new(P.EndSize + 6, 24, 1),
			origin + Vector3.new(0, -P.StartDrop + 8, -half - 0.6 - 0.5), folder)
		wall.CanCollide = true
		for i = 0, #pieces do
			pieces[i].Transparency = 1
			-- solo el inicio conserva una luz suave; la meta la alumbran el cofre y las runas
			local light = pieces[i]:FindFirstChildOfClass("PointLight")
			if light and i == 0 then
				light.Brightness = E.StartBrightness
			elseif light then
				light:Destroy()
			end
		end
	end
	folder.Parent = parkour
end

return ParkourEncantada
