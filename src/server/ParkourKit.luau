--!strict
-- Lo que comparten los temas de la caverna del parkour (ParkourFoso, ParkourGeoda): colocar piezas de un kit de
-- Blender (Models en ServerStorage), las cuatro paredes, filas de paneles y la niebla del fondo.
-- Todas las piezas quedan ancladas y sin chocar, tocar ni detectarse: donde se pisa siguen siendo las cajas.

local ParkourKit = {}

-- Bordes interiores de la caverna y cara de arriba del suelo, relativos al origen del recorrido.
export type Box = { minX: number, maxX: number, minZ: number, maxZ: number, floorTop: number }
export type Wall = { a: Vector3, b: Vector3, inward: Vector3 }

local PANEL_W = 24 -- ancho de los paneles de pared de los kits

function ParkourKit.settle(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d:SetAttribute("Unbreakable", true)
		end
	end
end

-- Copia la pieza `name` del kit, la escala, la lleva a `cf` (su pivote) y la deja en `parent`. nil si el kit no la tiene.
function ParkourKit.place(kit: Instance, name: string, cf: CFrame, scale: number, parent: Instance): Model?
	local template = kit:FindFirstChild(name)
	if not template or not template:IsA("Model") then
		return nil
	end
	local model = template:Clone()
	if math.abs(scale - 1) > 1e-3 then
		model:ScaleTo(model:GetScale() * scale)
	end
	model:PivotTo(cf)
	ParkourKit.settle(model)
	model.Parent = parent
	return model
end

-- Distancia en planta de (x, z) a la caja más cercana donde se pisa.
function ParkourKit.gapToBoxes(x: number, z: number, boxes: { BasePart }): number
	local best = math.huge
	for _, b in boxes do
		local dx = math.max(math.abs(x - b.Position.X) - b.Size.X / 2, 0)
		local dz = math.max(math.abs(z - b.Position.Z) - b.Size.Z / 2, 0)
		best = math.min(best, math.sqrt(dx * dx + dz * dz))
	end
	return best
end

-- Las cuatro paredes: punto de inicio y fin sobre la cara interior (a la altura 0) y hacia dónde mira la cara.
function ParkourKit.walls(origin: Vector3, box: Box): { Wall }
	local function at(x: number, z: number): Vector3
		return Vector3.new(origin.X + x, 0, origin.Z + z)
	end
	return {
		{ a = at(box.minX, box.minZ), b = at(box.minX, box.maxZ), inward = Vector3.new(1, 0, 0) },
		{ a = at(box.maxX, box.minZ), b = at(box.maxX, box.maxZ), inward = Vector3.new(-1, 0, 0) },
		{ a = at(box.minX, box.minZ), b = at(box.maxX, box.minZ), inward = Vector3.new(0, 0, 1) },
		{ a = at(box.minX, box.maxZ), b = at(box.maxX, box.maxZ), inward = Vector3.new(0, 0, -1) },
	}
end

-- Una fila de paneles a lo largo de cada pared, centrada a la altura y.
function ParkourKit.panelRow(kit: Instance, name: string, origin: Vector3, box: Box, y: number, scale: number, parent: Instance)
	local width = PANEL_W * scale
	for _, w in ParkourKit.walls(origin, box) do
		local length = (w.b - w.a).Magnitude
		local n = math.max(math.ceil(length / width), 1)
		for k = 0, n - 1 do
			-- de punta a punta sin pasarse de la esquina: si sobra, los paneles se enciman un poco
			local along = if n == 1 or length <= width then length / 2 else width / 2 + (length - width) * k / (n - 1)
			local pos = w.a:Lerp(w.b, along / length) + Vector3.new(0, y, 0)
			ParkourKit.place(kit, name, CFrame.lookAt(pos, pos + w.inward), scale, parent)
		end
	end
end

-- Pinta de pizarra las paredes de la caverna (las partes que arma ParkourService) y, si se dan, el techo y el suelo.
function ParkourKit.paintCavern(parkour: Instance, wall: Color3, ceiling: Color3?, floor: Color3?)
	local cavern = parkour:FindFirstChild("Caverna")
	if not cavern then
		return
	end
	for _, part in cavern:GetChildren() do
		if part:IsA("BasePart") then
			local kind = string.sub(part.Name, 1, 5)
			local color = if kind == "Pared" then wall elseif kind == "Techo" then ceiling elseif part.Name == "SueloCaida" then floor else nil
			if color then
				part.Color = color
				part.Material = Enum.Material.Slate
			end
		end
	end
end

-- Niebla que flota a `height` sobre el suelo de la caverna.
function ParkourKit.fog(origin: Vector3, box: Box, height: number, color: Color3, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "Niebla"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(box.maxX - box.minX, 2, box.maxZ - box.minZ)
	part.Position = origin + Vector3.new((box.minX + box.maxX) / 2, box.floorTop + height, (box.minZ + box.maxZ) / 2)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Niebla"
	fx.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fx.Color = ColorSequence.new(color)
	fx.LightInfluence = 0
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 24) })
	fx.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.45),
		NumberSequenceKeypoint.new(0.7, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	fx.Lifetime = NumberRange.new(9, 13)
	fx.Rate = 14
	fx.Speed = NumberRange.new(0.3, 0.8)
	fx.SpreadAngle = Vector2.new(180, 10)
	fx.Rotation = NumberRange.new(0, 360)
	fx.RotSpeed = NumberRange.new(-6, 6)
	fx.Parent = part
	part.Parent = parent
	return part
end

-- Las cajas donde se pisa, en orden (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourKit.boxList(pieces: { [number]: BasePart }): { BasePart }
	local out = {}
	for i = 0, #pieces do
		table.insert(out, pieces[i])
	end
	return out
end

return ParkourKit
