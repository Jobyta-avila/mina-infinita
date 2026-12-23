--!strict
-- Recinto de la plataforma: una cueva cerrada alrededor de la boca del pozo, para que desde arriba no se vea el
-- spawn, los pozos vecinos ni el techo de la caverna del parkour, y una barrera invisible sobre la baranda
-- (mide 4 studs y el salto 7.2) para que nadie salte hacia afuera.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)

local Pit = Config.Pit
local Room = Config.PlatformRoom

local PlatformRoom = {}

PlatformRoom.Name = "Recinto"

local THICK = 2
local SHAFT = Pit.Width * Pit.BlockSize / 2 + 2 -- del centro a la cara exterior de las paredes del pozo
local PANEL_DEPTH = 1.5
local LINING = 11.5 -- del centro a lo que más asoman las vigas del brocal de las entradas

local function solid(name: string, size: Vector3, position: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CastShadow = false -- la luz del día sigue entrando a la plataforma y al pozo
	part.Size = size
	part.Position = position
	part:SetAttribute("Unbreakable", true)
	part.Parent = parent
	return part
end

-- La cámara de Roblox solo se detiene ante piezas opacas con choque, y ni el brocal (sin choque) ni los paneles
-- escondidos lo son: se metía detrás de las vigas. Estas cuatro piezas la frenan delante; la malla de escala cero hace
-- que no se dibujen, y la etiqueta, que la mira del pico las salte (MiningController).
local function cameraStops(origin: Vector3, parent: Instance)
	local deck = Pit.PlatformHeight
	local depth = SHAFT - LINING
	for _, out in { Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0) } do
		local along = Vector3.new(math.abs(out.Z), 0, math.abs(out.X))
		local across = Vector3.new(math.abs(out.X), 0, math.abs(out.Z))
		local stop = solid("FrenoCamara", along * SHAFT * 2 + across * depth + Vector3.new(0, deck, 0),
			origin + out * (LINING + depth / 2) + Vector3.new(0, deck / 2, 0), parent)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Brick
		mesh.Scale = Vector3.zero
		mesh.Parent = stop
		CollectionService:AddTag(stop, Room.BarrierTag)
	end
end

-- `panel` y `lantern` son Modelos.Wall_Panel y Prop_WallLantern (Blender); sin ellos, paredes lisas y sin faroles.
function PlatformRoom.build(slot: number, structure: Instance, panel: BasePart?, lantern: BasePart?)
	local origin = PitLayout.slotOrigin(slot)
	local folder = Instance.new("Folder")
	folder:SetAttribute("SlotSierra", slot)
	folder.Name = PlatformRoom.Name
	local half = Room.HalfWidth
	local deck = Pit.PlatformHeight
	local floorTop = deck - Pit.PlatformModelDeck -- donde apoyan las patas de la plataforma
	local ceiling = deck + Room.Headroom
	local function at(x: number, y: number, z: number): Vector3
		return origin + Vector3.new(x, y, z)
	end

	-- suelo en cuatro losas alrededor del pozo
	local ring = half - SHAFT
	local mid = (half + SHAFT) / 2
	local floorY = floorTop - THICK / 2
	solid("Suelo", Vector3.new(half * 2, THICK, ring), at(0, floorY, mid), folder)
	solid("Suelo", Vector3.new(half * 2, THICK, ring), at(0, floorY, -mid), folder)
	solid("Suelo", Vector3.new(ring, THICK, SHAFT * 2), at(mid, floorY, 0), folder)
	solid("Suelo", Vector3.new(ring, THICK, SHAFT * 2), at(-mid, floorY, 0), folder)
	solid("Techo", Vector3.new((half + THICK) * 2, THICK, (half + THICK) * 2), at(0, ceiling + THICK / 2, 0), folder)

	local bottom = floorTop - THICK
	local wallHeight = ceiling - bottom
	local rowHeight = (ceiling - floorTop) / Room.PanelRows
	local panelWidth = half * 2 / Room.PanelColumns
	local barrierHeight = ceiling - deck
	for _, out in { Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0) } do
		local along = Vector3.new(math.abs(out.Z), 0, math.abs(out.X))
		local depth = Vector3.new(math.abs(out.X), 0, math.abs(out.Z))
		solid("Pared", along * (half + THICK) * 2 + depth * THICK + Vector3.new(0, wallHeight, 0),
			origin + out * (half + THICK / 2) + Vector3.new(0, (ceiling + bottom) / 2, 0), folder)
		if panel then
			for row = 1, Room.PanelRows do
				for column = 1, Room.PanelColumns do
					local position = origin + out * (half - PANEL_DEPTH / 2)
						+ along * ((column - 0.5) * panelWidth - half)
						+ Vector3.new(0, floorTop + (row - 0.5) * rowHeight, 0)
					local piece = panel:Clone()
					piece:ClearAllChildren()
					piece.Name = "PanelRecinto"
					piece.Anchored = true
					piece.CanCollide = true -- la cámara se detiene delante del panel, no dentro
					piece.CastShadow = false
					piece.Size = Vector3.new(panelWidth, rowHeight, PANEL_DEPTH)
					piece.CFrame = CFrame.lookAt(position, position - out)
					piece:SetAttribute("Unbreakable", true)
					piece.Parent = folder
				end
			end
		end
		if lantern then
			local lamp = lantern:Clone()
			lamp.Name = "Farol"
			lamp.Anchored = true
			lamp.CanCollide = false
			lamp.CastShadow = false
			lamp.Size = lantern.Size * Room.LanternScale
			local position = origin + out * (half - PANEL_DEPTH - lamp.Size.Z / 2) + Vector3.new(0, deck + Room.LanternHeight, 0)
			lamp.CFrame = CFrame.lookAt(position, position - out)
			lamp:SetAttribute("Unbreakable", true)
			local light = Instance.new("PointLight")
			light.Color = Config.Room.LanternColor
			light.Range = Room.LanternRange
			light.Brightness = Room.LanternBrightness
			light.Parent = lamp
			lamp.Parent = folder
		end
		-- La cámara atraviesa lo transparente; la mira del pico la salta por la etiqueta (MiningController).
		local barrier = solid("Barrera", along * (Room.BarrierReach + THICK) * 2 + depth * THICK + Vector3.new(0, barrierHeight, 0),
			origin + out * (Room.BarrierReach + THICK / 2) + Vector3.new(0, deck + barrierHeight / 2, 0), folder)
		barrier.Transparency = 1
		CollectionService:AddTag(barrier, Room.BarrierTag)
	end
	folder.Parent = structure
end

-- Esconde la plataforma común cuando la escena trae su propio tablado y baranda (la común sigue dando el piso y el
-- choque), y la devuelve cuando el espacio pasa a un pozo que sí la usa. Lo mismo con los paneles y la cornisa que
-- quedan por encima de la primera capa: ahí va la boca de piedra de la escena. La pared lisa de atrás sigue a la
-- vista y frena la cámara.
local function showPlatform(structure: Instance, visible: boolean, floorY: number)
	local parts: { Instance } = {}
	local platform = structure:FindFirstChild("Plataforma")
	if platform then
		parts = platform:GetDescendants()
		table.insert(parts, platform)
	end
	local panels = structure:FindFirstChild("Paneles")
	if panels then
		for _, part in panels:GetDescendants() do
			if part:IsA("BasePart") and part.Position.Y > floorY and part.Name ~= "Esquina" then
				table.insert(parts, part)
			end
		end
	end
	for _, part in parts do
		if part:IsA("BasePart") then
			local original = part:GetAttribute("TransparenciaPropia")
			if visible and typeof(original) == "number" then
				part.Transparency = original
				part:SetAttribute("TransparenciaPropia", nil)
			elseif not visible and original == nil then
				part:SetAttribute("TransparenciaPropia", part.Transparency)
				part.Transparency = 1
			end
		end
	end
end

-- Roca del color del pozo, un poco más clara para que no quede negra.
function PlatformRoom.paint(structure: Instance, pitDef: Config.PitDef)
	local folder = structure:FindFirstChild(PlatformRoom.Name)
	if not folder then
		return
	end
	local name = if pitDef.id == 1 then "EntradaSierra01" elseif pitDef.id == 2 then "EntradaCristalina02" elseif pitDef.id == 3 then "EntradaAurea03" elseif pitDef.id == 4 then "EntradaVolcan04" elseif pitDef.id == 5 then "EntradaGlaciar05" elseif pitDef.id == 6 then "EntradaRuinas06" else nil
	local template = if name then game:GetService("ServerStorage"):FindFirstChild(name) else nil
	local slot = folder:GetAttribute("SlotSierra")
	showPlatform(structure, not (typeof(slot) == "number" and template and template:GetAttribute("PlataformaPropia") == true),
		Pit.Origin.Y)
	if typeof(slot) == "number" then
		if name and template and template:IsA("Model") then
			if not folder:FindFirstChild(name) then
				local scene = template:Clone()
				scene:PivotTo(CFrame.new(PitLayout.slotOrigin(slot) + Vector3.new(0, Pit.PlatformHeight, 0)))
				for _, part in folder:GetChildren() do
					if part.Name ~= "Suelo" and part.Name ~= "Barrera" then
						part:Destroy()
					end
				end
				cameraStops(PitLayout.slotOrigin(slot), scene)
				scene.Parent = folder
				folder:SetAttribute("Sierra01", pitDef.id == 1)
				folder:SetAttribute("Cristalina02", pitDef.id == 2)
				folder:SetAttribute("Aurea03", pitDef.id == 3)
				folder:SetAttribute("Volcan04", pitDef.id == 4)
				folder:SetAttribute("Glaciar05", pitDef.id == 5)
				folder:SetAttribute("Ruinas06", pitDef.id == 6)
			end
		elseif folder:GetAttribute("Sierra01") or folder:GetAttribute("Cristalina02") or folder:GetAttribute("Aurea03") or folder:GetAttribute("Volcan04") or folder:GetAttribute("Glaciar05") or folder:GetAttribute("Ruinas06") then
			local models = game:GetService("ServerStorage"):FindFirstChild("Modelos")
			local panel = models and models:FindFirstChild("Wall_Panel")
			local lamp = models and models:FindFirstChild("Prop_WallLantern")
			folder:Destroy()
			PlatformRoom.build(slot, structure, if panel and panel:IsA("BasePart") then panel else nil,
				if lamp and lamp:IsA("BasePart") then lamp else nil)
			PlatformRoom.paint(structure, pitDef)
			return
		end
	end
	local color = pitDef.wallColor:Lerp(Color3.new(1, 1, 1), Room.Lighten)
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Barrera" and part.Name ~= "Farol" then
			part.Color = color
			part.Material = if part.Name == "PanelRecinto" then Enum.Material.SmoothPlastic else pitDef.wallMaterial
		end
	end
end

return PlatformRoom
