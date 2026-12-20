--!strict
-- Calzada Volcánica (tema "Calzada", el del Pozo 4): columnas de basalto sobre un lago de lava, dos balsas que se mueven y
-- un balcón con un arco de lava al final. Viste la caverna con el kit de Blender (ServerStorage.KitCalzadaVolcanica, de
-- tools/blender-calzada-volcanica.py) y pone la lava, las brasas que suben y unas pocas luces.
-- Ver "Diseño técnico - Calzada Volcánica del Pozo 4". Mismo esquema que ParkourAurea: las cajas donde se pisa no cambian
-- (solo se vuelven invisibles), las piezas del kit no chocan y detrás del inicio hay una barrera invisible.
-- La lava no choca: quien cae se hunde y el recorrido (killDepth) lo cuenta como caída justo bajo la superficie.
-- Las piezas de las balsas van pegadas a su caja y la siguen en el vaivén.
-- Todos los efectos viven en la carpeta del parkour: no tocan Lighting ni los demás pozos.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.ParkourKit)
local ParkourFoso = require(script.Parent.ParkourFoso)

local E = Config.ParkourCalzada
local P = Config.Parkour

local ParkourCalzada = {}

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

-- El lago: un volumen de lava desde la superficie hasta el suelo. Se ve, pero no choca ni se detecta.
local function lava(origin: Vector3, box: Kit.Box, parent: Instance)
	local height = E.LavaY - box.floorTop
	local part = effectPart("Lava", Vector3.new(box.maxX - box.minX, height, box.maxZ - box.minZ),
		origin + Vector3.new((box.minX + box.maxX) / 2, box.floorTop + height / 2, (box.minZ + box.maxZ) / 2), parent)
	part.Transparency = 0
	part.Color = E.LavaColor
	part.Material = Enum.Material.CrackedLava
end

-- Brasas que suben despacio desde la lava por todo el volumen de la cámara.
local function embers(origin: Vector3, box: Kit.Box, parent: Instance)
	local low, high = E.EmberLow, E.EmberHigh
	local part = effectPart("Brasas", Vector3.new(box.maxX - box.minX - 8, high - low, box.maxZ - box.minZ - 8),
		origin + Vector3.new((box.minX + box.maxX) / 2, (low + high) / 2, (box.minZ + box.maxZ) / 2), parent)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Brasas"
	fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	fx.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 90)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 120, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 40, 10)),
	})
	fx.LightEmission = 1
	fx.LightInfluence = 0
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0) })
	fx.Transparency = NumberSequence.new(0.1)
	fx.Lifetime = NumberRange.new(5, 8)
	fx.Rate = E.EmberRate
	fx.Speed = NumberRange.new(1, 2.5)
	fx.Acceleration = Vector3.new(0, 0.6, 0)
	fx.SpreadAngle = Vector2.new(25, 25)
	fx.EmissionDirection = Enum.NormalId.Top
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

-- La pieza Cal_P<i> de una balsa: queda pegada a su caja (que se mueve) en vez de anclada.
local function riderOf(name: string, pieces: { [number]: BasePart }): BasePart?
	local index = tonumber(string.match(name, "^Cal_P(%d+)$"))
	local box = index and pieces[index]
	if box and box:GetAttribute("Kind") == "Moving" then
		return box
	end
	return nil
end

-- Viste la caverna: `pieces` son las cajas (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourCalzada.dress(parkour: Instance, origin: Vector3, box: Kit.Box, pieces: { [number]: BasePart }, kit: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "CalzadaVolcanica"
	lava(origin, box, folder)
	embers(origin, box, folder)
	Kit.paintCavern(parkour, E.CavernColor, E.CavernColor, E.FloorColor)
	if kit and ParkourFoso.fits(kit, origin, pieces) then
		local holder: BasePart? = nil
		for _, template in kit:GetChildren() do
			local spot = template:GetAttribute("Lugar")
			if template:IsA("BasePart") and spot then
				local piece = template:Clone()
				piece.CFrame = CFrame.new(origin + spot)
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
				piece:SetAttribute("Unbreakable", true)
				local rider = riderOf(piece.Name, pieces)
				if rider then
					-- se arma antes de que corra el vaivén: la caja está en su sitio de reposo
					piece.Anchored = false
					piece.Massless = true
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = rider
					weld.Part1 = piece
					weld.Parent = piece
				else
					piece.Anchored = true
				end
				piece.Parent = folder
				if piece.Name == "Cal_Lago" then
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
			-- las cajas no llevan luz propia: alumbran la lava, los braseros y el portal
			local light = pieces[i]:FindFirstChildOfClass("PointLight")
			if light then
				light:Destroy()
			end
		end
	end
	folder.Parent = parkour
end

return ParkourCalzada
