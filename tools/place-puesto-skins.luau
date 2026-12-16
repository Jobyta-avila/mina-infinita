-- Cambia el puesto de Skins por el de tools/blender-puesto-skins.py (ver "Diseño técnico - Puesto de Skins nuevo").
-- Se corre en la barra de comandos de Studio, en modo Edit, con ServerStorage.KitSkins importado.
-- La primera vez guarda el puesto viejo y su vitrina en ServerStorage.Respaldo_Puestos; se puede repetir.
--
-- Del Blender al juego: (x, y, z) pasa a (-x, z, y). Los adornos van respecto del centro de la base del puesto.
-- Lo que lleva puesto el maniquí lo pone cada cliente (StandEffects).

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local PALETTE = "rbxassetid://130612315738993"
local MASK = "rbxassetid://109480641041620"
local ROUGH = "rbxassetid://80766639943609"
local TINT = Color3.new(0.8, 0.75, 0.74) -- el de Vender y Mejoras
local GROUND = 0.5
local NAME, TAG = "StandSkins", "SkinStand"

local spawnFolder = workspace.Spawn
local kit = ServerStorage.KitSkins
local someLook = spawnFolder.AltarPrestigio:FindFirstChildWhichIsA("SurfaceAppearance", true)
local cosmetics = game:GetService("ReplicatedStorage").Cosmetics

local backup = ServerStorage:FindFirstChild("Respaldo_Puestos")
if not backup then
	backup = Instance.new("Folder")
	backup.Name = "Respaldo_Puestos"
	backup.Parent = ServerStorage
end

local function dress(part)
	local look = someLook:Clone()
	look.ColorMap = PALETTE
	look.RoughnessMap = ROUGH
	look.EmissiveMaskContent = Content.fromUri(MASK)
	look.EmissiveStrength = 1
	look.Color = TINT
	look.Parent = part
	part.Anchored = true
end

local old = backup:FindFirstChild(NAME)
if old then
	spawnFolder[NAME]:Destroy()
else
	old = spawnFolder[NAME]
	CollectionService:RemoveTag(old, TAG) -- el respaldo no debe contar como puesto
	old.Parent = backup
	spawnFolder.ExhibicionSkins.Parent = backup
end

local stand = kit.Puesto_Skins:Clone()
stand.Name = NAME
dress(stand)
local edge = old.CFrame * CFrame.new(0, 0, -old.Size.Z / 2 + stand.Size.Z / 2) -- el frente queda donde estaba
stand.CFrame = CFrame.new(edge.X, GROUND + stand.Size.Y / 2, edge.Z) * old.CFrame.Rotation
stand.CanCollide = true
local sign = old:FindFirstChildWhichIsA("BillboardGui")
if sign then
	sign:Clone().Parent = stand
end
stand.Parent = spawnFolder
stand.CollisionFidelity = Enum.CollisionFidelity.Hull
CollectionService:AddTag(stand, TAG)
stand:SetAttribute("AlturaFlecha", 6.3)

local base = stand.CFrame * CFrame.new(0, -stand.Size.Y / 2, 0)

local function point(name, at)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = CFrame.new(0, -stand.Size.Y / 2, 0) * at
	a.Parent = stand
	return a
end

local function quiet(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- El maniquí: gira sobre EjeManiqui.
local axis = CFrame.new(0, 0.72, -0.85)
point("EjeManiqui", axis)
local dummy = kit.Skins_Maniqui:Clone()
dummy.Name = "Maniqui"
dress(dummy)
quiet(dummy)
dummy.Parent = stand
dummy:PivotTo(base * axis)
dummy.CollisionFidelity = Enum.CollisionFidelity.Box

-- Accesorios quietos de los exhibidores: copias de los reales, con su Attachment en `at`.
local function show(id, at)
	local copy = cosmetics[id]:Clone()
	local handle = copy.Handle
	local hook = handle:FindFirstChildWhichIsA("Attachment")
	local target = base * at * hook.CFrame:Inverse()
	local model = Instance.new("Model")
	model.Name = id
	local parts = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			parts[d] = handle.CFrame:ToObjectSpace(d.CFrame)
		end
	end
	for part, offset in parts do
		for _, c in part:GetChildren() do
			if c:IsA("JointInstance") or c:IsA("Attachment") then
				c:Destroy()
			end
		end
		quiet(part)
		part.CFrame = target * offset
		part.Parent = model
	end
	copy:Destroy()
	model.Parent = stand
end
show("Acc_Hat_Explorer", CFrame.new(3, 3.02, -1.5) * CFrame.Angles(0, -0.3, 0))
show("Acc_Hat_CrystalCrown", CFrame.new(2, 3.5, -0.85))
show("Acc_Backpack_CosmicCore", CFrame.new(-2.6, 2.5, -1.55) * CFrame.Angles(0, math.pi, 0))

-- Luces de noche: StandEffects las sube.
local function light(name, at, color, range)
	local l = Instance.new("PointLight")
	l.Name = "Luz"
	l.Color = color
	l.Brightness = 0
	l.Range = range
	l.Parent = point(name, at)
end
light("LuzNoche", CFrame.new(0, 4.6, -2.7), Color3.fromRGB(255, 205, 165), 13)
light("LuzLila", CFrame.new(0, 4.7, 0.7), Color3.fromRGB(190, 120, 255), 10)

local glitter = Instance.new("ParticleEmitter")
glitter.Name = "Destellos"
glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
glitter.Color = ColorSequence.new(Color3.fromRGB(255, 232, 150), Color3.fromRGB(200, 130, 255))
glitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
glitter.Lifetime = NumberRange.new(0.6, 1.2)
glitter.Speed = NumberRange.new(4, 8)
glitter.SpreadAngle = Vector2.new(180, 180)
glitter.Drag = 3
glitter.LightEmission = 1
glitter.LightInfluence = 0
glitter.Rate = 0
glitter.Parent = point("Brillos", CFrame.new(0, 3, -0.85))

game:GetService("ChangeHistoryService"):SetWaypoint("Puesto de Skins nuevo")
return tostring(stand.Size) .. " | " .. tostring(stand.CFrame) .. " | " .. tostring(stand.CollisionFidelity) .. " | " .. tostring(dummy.Size) .. " " .. tostring(dummy.PivotOffset.Position)
