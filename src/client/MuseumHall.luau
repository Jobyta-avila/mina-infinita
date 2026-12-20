--!strict
-- Sala del museo: en cada pedestal compartido muestra, solo para este jugador, su monumento en uno de
-- 3 estados (sin iniciar, en construcción, terminado), según el atributo "Museum" del jugador.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Museum = require(Shared.Museum)
local MuseumConfig = require(Shared.MuseumConfig)

local player = Players.LocalPlayer
local HOLO = Color3.fromRGB(120, 210, 255)
local GOLD = Color3.fromRGB(255, 205, 80)
local ANIMATE_DISTANCE = 120 -- studs entre la cámara y el centro del Museo

local MuseumHall = {}

function MuseumHall.read(): { [string]: { [string]: number } }
	local raw = player:GetAttribute("Museum")
	if typeof(raw) ~= "string" then
		return {}
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok then Museum.sanitize(data) else {}
end

local function total(mon: MuseumConfig.Monument): number
	local n = 0
	for _, ing in mon.recipe do
		n += ing.amount
	end
	return n
end

-- El texto va pegado a la placa frontal del pedestal (hija "Placa"), en la cara que mira hacia afuera.
-- Si el pedestal no tiene placa, cae a un cartel flotante pequeño.
local function plaque(pedestal: BasePart): (TextLabel, TextLabel, Frame)
	local plate = pedestal:FindFirstChild("Placa")
	local gui: LayerCollector
	if plate and plate:IsA("BasePart") then
		local surface = Instance.new("SurfaceGui")
		local out = plate.CFrame:VectorToObjectSpace(plate.Position - pedestal.Position)
		surface.Face = if out.Z < 0 then Enum.NormalId.Front else Enum.NormalId.Back
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 120
		surface.LightInfluence = 0
		surface.MaxDistance = 30
		surface.Adornee = plate
		gui = surface
	else
		local board = Instance.new("BillboardGui")
		board.Size = UDim2.fromOffset(160, 50)
		board.StudsOffsetWorldSpace = Vector3.new(0, pedestal.Size.Y / 2 + 0.6, 0)
		board.MaxDistance = 20
		board.Adornee = pedestal
		gui = board
	end
	gui.Name = "Rotulo"
	gui.Parent = pedestal
	local function label(y: number, h: number): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, h, 0)
		l.Position = UDim2.fromScale(0, y)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.4
		l.Parent = gui
		return l
	end
	local title = label(0.06, 0.44)
	local sub = label(0.52, 0.3)
	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromScale(0.1, 0.84)
	bar.Size = UDim2.fromScale(0.8, 0.1)
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	bar.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Relleno"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = GOLD
	fill.Parent = bar
	return title, sub, bar
end

type Slot = { pedestal: BasePart, mon: MuseumConfig.Monument, model: MeshPart?, texture: string, color: Color3, scaffold: BasePart?, title: TextLabel, sub: TextLabel, bar: Frame }

-- Se coloca y gira por el pivote (centro de la base): las estatuas que no son simétricas no se descentran.
local function place(part: BasePart, pedestal: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part:PivotTo(pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2, 0))
end

local function paint(slot: Slot, progress: { [string]: number }?)
	local mon = slot.mon
	local p = progress or {}
	local pct = Museum.percent(p, mon)
	local done = Museum.isDone(p, mon)
	local model = slot.model
	if model then
		local light = model:FindFirstChildOfClass("PointLight")
		if done then
			model.Material = Enum.Material.SmoothPlastic
			model.Transparency = 0
			model.TextureID = slot.texture
			model.Color = slot.color
			if not light then
				local l = Instance.new("PointLight")
				l.Color = Config.Pits[mon.pit].ores[1].color
				l.Range = 12
				l.Brightness = 1.5
				l.Parent = model
			end
		else
			model.Material = Enum.Material.Glass
			model.TextureID = "" -- la silueta va lisa, del color del holograma
			model.Color = HOLO
			model.Transparency = if pct > 0 then 0.5 else 0.75
			if light then
				light:Destroy()
			end
		end
	end
	if slot.scaffold then
		slot.scaffold.Transparency = if pct > 0 and not done then 0 else 1
	end
	local fill = slot.bar:FindFirstChild("Relleno") :: Frame
	fill.Size = UDim2.fromScale(pct, 1)
	slot.bar.Visible = pct > 0 and not done
	if done then
		slot.title.Text = mon.name
		slot.title.TextColor3 = GOLD
		slot.sub.Text = "Exhibido"
	elseif pct > 0 then
		slot.title.Text = mon.name
		slot.title.TextColor3 = Color3.new(1, 1, 1)
		slot.sub.Text = string.format("%d%%", math.floor(pct * 100))
	else
		slot.title.Text = "???"
		slot.title.TextColor3 = HOLO
		slot.sub.Text = string.format("Pozo %d · %d minerales", mon.pit, total(mon))
	end
end

function MuseumHall.start()
	local hall = workspace:WaitForChild("Spawn"):WaitForChild("Museo")
	local models = ReplicatedStorage:WaitForChild("MuseoModelos")
	local local_ = Instance.new("Folder")
	local_.Name = "MuseoLocal"
	local_.Parent = workspace
	local slots: { Slot } = {}
	for _, mon in MuseumConfig.Monuments do
		local pedestal = hall:WaitForChild(string.format("Pedestal_%02d", mon.pit)) :: BasePart
		local template = models:FindFirstChild(mon.model)
		local model: MeshPart? = nil
		local texture = ""
		local color = Color3.new(1, 1, 1)
		if template and template:IsA("MeshPart") then
			local m = template:Clone()
			texture = m.TextureID
			color = m.Color
			place(m, pedestal)
			m.Parent = local_
			model = m
		end
		local scaffoldT = models:FindFirstChild("Prop_MuseumScaffold")
		local scaffold: BasePart? = nil
		if scaffoldT and scaffoldT:IsA("BasePart") then
			scaffold = scaffoldT:Clone()
			place(scaffold :: BasePart, pedestal)
			;(scaffold :: BasePart).Parent = local_
		end
		local title, sub, bar = plaque(pedestal)
		table.insert(slots, { pedestal = pedestal, mon = mon, model = model, texture = texture, color = color, scaffold = scaffold, title = title, sub = sub, bar = bar })
	end
	local function refresh()
		local data = MuseumHall.read()
		for _, slot in slots do
			paint(slot, data[slot.mon.id])
		end
	end
	player:GetAttributeChangedSignal("Museum"):Connect(refresh)
	refresh()

	-- Los objetos giran y flotan sobre su pedestal; solo se animan con la cámara cerca del Museo.
	local spinning: { { model: MeshPart, base: CFrame, index: number } } = {}
	local center = Vector3.zero
	for i, slot in slots do
		center += slot.pedestal.Position / #slots
		local model = slot.model
		if model then
			table.insert(spinning, { model = model, base = model:GetPivot(), index = i })
		end
	end
	RunService.RenderStepped:Connect(function()
		if (workspace.CurrentCamera.CFrame.Position - center).Magnitude > ANIMATE_DISTANCE then
			return
		end
		local t = os.clock()
		for _, s in spinning do
			s.model:PivotTo(s.base * Museum.displayOffset(t, s.index))
		end
	end)
end

return MuseumHall
