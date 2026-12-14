-- Puesto del Taller del Museo (ver "Diseño técnico - Puesto del Taller del Museo").
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local MuseumStation = require(ServerScriptService.Server.MuseumStation)

local BOX_SIZE = Vector3.new(4, 3, 2.5)
local BOX_POS = Vector3.new(600, 2.04, 600)
local FLOOR = BOX_POS.Y - BOX_SIZE.Y / 2

-- Pieza falsa: un Model con la principal de `size` centrada en `center` (respecto del pivote en el origen).
local function fakePiece(name: string, size: Vector3, center: Vector3): Model
	local model = Instance.new("Model")
	model.Name = name
	local main = Instance.new("Part")
	main.Name = name
	main.Anchored = true
	main.Size = size
	main.CFrame = CFrame.new(center)
	main.Parent = model
	local child = Instance.new("Part")
	child.Name = name .. "_Gold"
	child.Anchored = true
	child.Size = Vector3.new(1, 1, 1)
	child.CFrame = CFrame.new(center)
	child.Parent = model
	model.PrimaryPart = main
	model.WorldPivot = CFrame.new()
	return model
end

-- Corre fn(box, kit) con una caja de prueba (sin etiqueta) y el kit: el del place si está; si no, uno falso.
local function withStation(fn: (BasePart, Instance) -> ())
	local folder = Instance.new("Folder")
	folder.Name = "PruebaTaller"
	local box = Instance.new("Part")
	box.Name = "Taller"
	box.Anchored = true
	box.Size = BOX_SIZE
	box.Position = BOX_POS
	box.Parent = folder
	folder.Parent = workspace
	local kit = ServerStorage:FindFirstChild("KitTaller")
	local fake = nil
	if not kit then
		fake = Instance.new("Folder")
		fake.Name = "KitTallerFalso"
		fakePiece("Tal_Mesa", Vector3.new(7, 3.6, 3.6), Vector3.new(0, 1.8, 0)).Parent = fake
		fakePiece("Tal_Cartel", Vector3.new(6, 1.6, 0.3), Vector3.new(0, 7.2, 2.05)).Parent = fake
		fakePiece("Tal_Plataforma", Vector3.new(7, 0.2, 4), Vector3.new(0, 0.1, 0)).Parent = fake
		kit = fake
	end
	local ok, err = pcall(fn, box, kit :: Instance)
	folder:Destroy()
	if fake then
		fake:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

local function station(box: BasePart): Instance
	return (box.Parent :: Instance):FindFirstChild("PuestoTaller") :: Instance
end

local function descendantOf(root: Instance, class: string): Instance?
	for _, d in root:GetDescendants() do
		if d:IsA(class) then
			return d
		end
	end
	return nil
end

return {
	["arma la mesa, el cartel y la plataforma alrededor de la caja"] = function(t)
		withStation(function(box, kit)
			MuseumStation.build(box, kit)
			local puesto = station(box)
			t.truthy(puesto, "no hay PuestoTaller")
			local mesa = puesto:FindFirstChild("Tal_Mesa") :: Model
			local cartel = puesto:FindFirstChild("Tal_Cartel") :: Model
			local plataforma = puesto:FindFirstChild("Tal_Plataforma") :: Model
			t.truthy(mesa and cartel and plataforma, "falta una pieza")
			local origin = Vector3.new(BOX_POS.X, FLOOR, BOX_POS.Z)
			t.near((mesa:GetPivot().Position - origin).Magnitude, 0, 0.01, "la mesa no está en el piso de la caja")
			t.near((cartel:GetPivot().Position - origin).Magnitude, 0, 0.01)
			local ahead = (plataforma:GetPivot().Position - origin):Dot(box.CFrame.LookVector)
			t.near(ahead, MuseumStation.PlatformAhead, 0.01, "la plataforma no está delante")
		end)
	end,
	["la caja queda invisible, sólida y del tamaño de la mesa, apoyada en el mismo piso"] = function(t)
		withStation(function(box, kit)
			MuseumStation.build(box, kit)
			t.eq(box.Transparency, 1)
			t.eq(box.CanCollide, true)
			t.near((box.Size - MuseumStation.TableSize).Magnitude, 0, 0.001)
			t.near(box.Position.Y - box.Size.Y / 2, FLOOR, 0.001)
			t.near(box.Position.X, BOX_POS.X, 0.001)
		end)
	end,
	["la mesa y el cartel no chocan; todo queda anclado"] = function(t)
		withStation(function(box, kit)
			MuseumStation.build(box, kit)
			local puesto = station(box)
			for _, name in { "Tal_Mesa", "Tal_Cartel" } do
				for _, d in (puesto:FindFirstChild(name) :: Instance):GetDescendants() do
					if d:IsA("BasePart") then
						t.eq(d.Anchored, true, d.Name)
						t.eq(d.CanCollide, false, d.Name)
						t.eq(d.CanTouch, false, d.Name)
					end
				end
			end
		end)
	end,
	["el cartel dice TALLER DEL MUSEO en la cara que mira al jugador"] = function(t)
		withStation(function(box, kit)
			MuseumStation.build(box, kit)
			local board = (station(box):FindFirstChild("Tal_Cartel") :: Model).PrimaryPart :: BasePart
			local gui = board:FindFirstChildWhichIsA("SurfaceGui") :: SurfaceGui
			t.truthy(gui, "sin SurfaceGui")
			local label = gui:FindFirstChildWhichIsA("TextLabel") :: TextLabel
			t.eq(label.Text, "TALLER DEL MUSEO")
			local normal = board.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face))
			t.truthy(normal:Dot(box.CFrame.LookVector) > 0.9, "el texto mira para atrás")
		end)
	end,
	["letrero flotante, luz y destellos dorados en la plataforma"] = function(t)
		withStation(function(box, kit)
			MuseumStation.build(box, kit)
			local puesto = station(box)
			local billboard = descendantOf(puesto, "BillboardGui") :: BillboardGui
			t.truthy(billboard, "sin letrero flotante")
			t.eq((billboard:FindFirstChildWhichIsA("TextLabel") :: TextLabel).Text, MuseumStation.HintText)
			local plataforma = puesto:FindFirstChild("Tal_Plataforma") :: Instance
			t.truthy(descendantOf(plataforma, "ParticleEmitter"), "sin destellos")
			local light = descendantOf(plataforma, "PointLight") :: PointLight
			t.truthy(light and light.Brightness <= 1.5, "sin luz suave")
		end)
	end,
	["armar dos veces no duplica ni mueve la caja"] = function(t)
		withStation(function(box, kit)
			MuseumStation.build(box, kit)
			MuseumStation.build(box, kit)
			local n = 0
			for _, c in (box.Parent :: Instance):GetChildren() do
				if c.Name == "PuestoTaller" then
					n += 1
				end
			end
			t.eq(n, 1)
			t.near(box.Position.Y - box.Size.Y / 2, FLOOR, 0.001)
		end)
	end,
	["sin el kit queda la caja de siempre"] = function(t)
		withStation(function(box)
			MuseumStation.build(box, nil)
			t.eq(station(box), nil)
			t.eq(box.Transparency, 0)
			t.near((box.Size - BOX_SIZE).Magnitude, 0, 0.001)
		end)
	end,
}
