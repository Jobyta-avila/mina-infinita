--!strict
-- Puesto del Taller del Museo: arma la mesa de restauración, el cartel y la plataforma (ServerStorage.KitTaller, de
-- tools/blender-taller.py) alrededor de la caja con la etiqueta MuseumWorkshop. Ver "Diseño técnico - Puesto del
-- Taller del Museo".
-- La caja sigue abriendo el taller: queda invisible, del tamaño de la mesa y sólida. Sin el kit, no se toca nada.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UiStyle = require(Shared.UiStyle)

local MuseumStation = {}

MuseumStation.SignText = "TALLER DEL MUSEO"
MuseumStation.HintText = "Entrega minerales para las estatuas"
MuseumStation.TableSize = Vector3.new(7, 3.6, 3.6) -- ancho, alto (cara de arriba) y fondo de la mesa
MuseumStation.PlatformAhead = 4.2 -- del centro de la mesa al de la plataforma, hacia el frente

local FOLDER = "PuestoTaller"
local FLOOR_ATTR = "PisoTaller" -- el piso donde se apoyaba la caja original (para rearmar sin moverla)
local GOLD = Color3.fromRGB(255, 206, 110)
local CREAM = Color3.fromRGB(255, 240, 200)

local function settle(model: Instance, solid: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = solid
			d.CanTouch = false
			d.CanQuery = false
		end
	end
end

local function place(kit: Instance, name: string, cf: CFrame, solid: boolean, parent: Instance): Model
	local model = (kit:FindFirstChild(name) :: Model):Clone()
	model:PivotTo(cf)
	settle(model, solid)
	model.Parent = parent
	return model
end

-- La cara (Front o Back) de `part` que mira hacia `dir`.
local function faceToward(part: BasePart, dir: Vector3): Enum.NormalId
	local best, bestDot = Enum.NormalId.Front, -math.huge
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local dot = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(face)):Dot(dir)
		if dot > bestDot then
			best, bestDot = face, dot
		end
	end
	return best
end

local function sign(board: BasePart, front: Vector3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Letrero"
	gui.Face = faceToward(board, front)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.2
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, 0.8)
	label.Position = UDim2.fromScale(0.04, 0.1)
	label.Text = MuseumStation.SignText
	label.TextScaled = true
	label.TextColor3 = CREAM
	UiStyle.title(label, 4)
	label.Parent = gui
	gui.Parent = board
end

local function hint(board: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Aviso"
	gui.Size = UDim2.fromScale(16, 1.4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = MuseumStation.HintText
	label.TextScaled = true
	label.TextColor3 = GOLD
	UiStyle.title(label, 3)
	label.Parent = gui
	gui.Parent = board
end

local function sparkle(platform: BasePart)
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 10
	light.Brightness = 0.8
	light.Shadows = false
	light.Parent = platform
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Destellos"
	fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	fx.Color = ColorSequence.new(GOLD, CREAM)
	fx.LightEmission = 0.8
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	fx.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	fx.Lifetime = NumberRange.new(1.5, 2.5)
	fx.Rate = 5
	fx.Speed = NumberRange.new(0.6, 1.2)
	fx.SpreadAngle = Vector2.new(25, 25)
	fx.EmissionDirection = Enum.NormalId.Top
	fx.Acceleration = Vector3.new(0, 0.6, 0)
	fx.Shape = Enum.ParticleEmitterShape.Box
	fx.Parent = platform
end

-- Arma (o rearma) el puesto alrededor de `box`. Sin el kit, o si le falta una pieza, deja la caja como está.
function MuseumStation.build(box: BasePart, kit: Instance?): Instance?
	local parent = box.Parent :: Instance
	local old = parent:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	if not kit then
		return nil
	end
	for _, name in { "Tal_Mesa", "Tal_Cartel", "Tal_Plataforma" } do
		local piece = kit:FindFirstChild(name)
		if not piece or not piece:IsA("Model") or not piece.PrimaryPart then
			return nil
		end
	end
	local floorY = box:GetAttribute(FLOOR_ATTR)
	if typeof(floorY) ~= "number" then
		floorY = box.Position.Y - box.Size.Y / 2
		box:SetAttribute(FLOOR_ATTR, floorY)
	end
	local floor = floorY :: number
	local origin = CFrame.new(box.Position.X, floor, box.Position.Z) * box.CFrame.Rotation
	local front = origin.LookVector
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	place(kit, "Tal_Mesa", origin, false, folder)
	local cartel = place(kit, "Tal_Cartel", origin, false, folder)
	local plataforma = place(kit, "Tal_Plataforma", origin * CFrame.new(0, 0, -MuseumStation.PlatformAhead), true, folder)
	local board = cartel.PrimaryPart :: BasePart
	sign(board, front)
	hint(board)
	sparkle(plataforma.PrimaryPart :: BasePart)
	-- la caja: invisible, sólida, del tamaño de la mesa, sobre el mismo piso (sigue abriendo el taller)
	box.Size = MuseumStation.TableSize
	box.CFrame = origin * CFrame.new(0, MuseumStation.TableSize.Y / 2, 0)
	box.Transparency = 1
	box.CanCollide = true
	folder.Parent = parent
	return folder
end

return MuseumStation
