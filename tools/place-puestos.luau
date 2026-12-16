-- Cambia los puestos de Vender y Mejoras por los de tools/blender-puestos.py (ver "Diseño técnico - Puestos de Vender y
-- Mejoras nuevos"). Se corre en la barra de comandos de Studio, en modo Edit, con ServerStorage.KitPuestos importado.
-- La primera vez guarda los puestos viejos en ServerStorage.Respaldo_Puestos; se puede repetir.
--
-- Del Blender al juego: (x, y, z) pasa a (-x, z, y). Los adornos van respecto del centro de la base del puesto.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local PALETTE = "rbxassetid://125314298162103"
local MASK = "rbxassetid://99767048379627"
local ROUGH = "rbxassetid://128510273316175"
local TINT = Color3.new(0.8, 0.75, 0.74) -- casi el tono de los faroles, menos cálido para que la pizarra se vea azul
local GROUND = 0.5

local spawnFolder = workspace.Spawn
local kit = ServerStorage.KitPuestos
local altarLook = spawnFolder.AltarPrestigio:FindFirstChildWhichIsA("SurfaceAppearance", true)

local backup = ServerStorage:FindFirstChild("Respaldo_Puestos")
if not backup then
	backup = Instance.new("Folder")
	backup.Name = "Respaldo_Puestos"
	backup.Parent = ServerStorage
end

local function dress(part: MeshPart)
	local look = altarLook:Clone()
	look.ColorMap = PALETTE
	look.RoughnessMap = ROUGH
	look.EmissiveMaskContent = Content.fromUri(MASK)
	look.EmissiveStrength = 1
	look.Color = TINT
	look.Parent = part
	part.Anchored = true
end

local function ornament(name: string, stand: BasePart, at: CFrame): MeshPart
	local part = kit[name]:Clone()
	dress(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = stand
	part:PivotTo(at)
	part.CollisionFidelity = Enum.CollisionFidelity.Box
	return part
end

local function point(stand: BasePart, name: string, at: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = CFrame.new(0, -stand.Size.Y / 2, 0) * at
	a.Parent = stand
	return a
end

local function light(a: Attachment, color: Color3, brightness: number, range: number)
	local l = Instance.new("PointLight")
	l.Name = "Luz"
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Parent = a
end

-- Pone el modelo nuevo con el frente y la línea del frente del viejo.
local function swap(name: string, tag: string, model: string): MeshPart
	local current = spawnFolder[name]
	local old = backup:FindFirstChild(name)
	if not old then
		old = current
		CollectionService:RemoveTag(old, tag) -- el respaldo no debe contar como puesto
		old.Parent = backup
	else
		current:Destroy()
	end
	local stand = kit[model]:Clone()
	stand.Name = name
	dress(stand)
	local edge = old.CFrame * CFrame.new(0, 0, -old.Size.Z / 2 + stand.Size.Z / 2)
	stand.CFrame = CFrame.new(edge.X, GROUND + stand.Size.Y / 2, edge.Z) * old.CFrame.Rotation
	stand.CanCollide = true
	local sign = old:FindFirstChildWhichIsA("BillboardGui")
	if sign then
		sign:Clone().Parent = stand
	end
	stand.Parent = spawnFolder
	stand.CollisionFidelity = Enum.CollisionFidelity.Hull
	CollectionService:AddTag(stand, tag)
	stand:SetAttribute("AlturaFlecha", 6.3) -- la flecha del tutorial, por encima del aviso flotante
	return stand
end

local function base(stand: BasePart): CFrame
	return stand.CFrame * CFrame.new(0, -stand.Size.Y / 2, 0)
end

local sell = swap("PuntoVenta", "SellPoint", "Puesto_Vender")
local pivot = CFrame.new(0, 4.98, -1.62)
point(sell, "CentroBalanza", pivot)
ornament("Vender_Balanza", sell, base(sell) * pivot).Name = "Balanza"
point(sell, "Monedas", CFrame.new(0, 3.6, -1.9))
light(point(sell, "LuzNoche", CFrame.new(0, 4.6, -2.6)), Color3.fromRGB(255, 196, 120), 0, 14) -- StandEffects la sube de noche

local forge = swap("StandMejoras", "UpgradeStand", "Puesto_Mejoras")
ornament("Mejoras_Brasas", forge, base(forge)).Name = "Brasas"
light(point(forge, "Horno", CFrame.new(1.55, 2.3, -0.7)), Color3.fromRGB(255, 120, 45), 0.35, 13)

local smoke = Instance.new("ParticleEmitter")
smoke.Name = "Humo"
smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
smoke.Color = ColorSequence.new(Color3.fromRGB(196, 188, 196))
smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2) })
smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
smoke.Lifetime = NumberRange.new(2, 3)
smoke.Speed = NumberRange.new(1.2, 1.8)
smoke.SpreadAngle = Vector2.new(8, 8)
smoke.Rotation = NumberRange.new(0, 360)
smoke.RotSpeed = NumberRange.new(-20, 20)
smoke.LightInfluence = 1
smoke.Rate = 2.5
smoke.Parent = point(forge, "Chimenea", CFrame.new(1.55, 9, 1.05))

local sparks = Instance.new("ParticleEmitter")
sparks.Name = "Chispas"
sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
sparks.Color = ColorSequence.new(Color3.fromRGB(255, 226, 130), Color3.fromRGB(255, 96, 30))
sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
sparks.Lifetime = NumberRange.new(0.35, 0.8)
sparks.Speed = NumberRange.new(8, 15)
sparks.SpreadAngle = Vector2.new(55, 55)
sparks.Acceleration = Vector3.new(0, -28, 0)
sparks.LightEmission = 1
sparks.LightInfluence = 0
sparks.Rate = 0
sparks.Parent = point(forge, "Yunque", CFrame.new(-1.35, 2.9, -1.6))

game:GetService("ChangeHistoryService"):SetWaypoint("Puestos de Vender y Mejoras nuevos")
return tostring(sell.CFrame) .. " | " .. tostring(forge.CFrame) .. " | " .. tostring(sell.CollisionFidelity) .. " | " .. tostring(forge.Brasas.Position)
