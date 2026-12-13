local PitService = require(game:GetService("ServerScriptService").Server.PitService)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local PitMemory = require(game:GetService("ServerScriptService").Server.PitMemory)

local SLOT = 12
local OWNER_ID = 999
local PER_LAYER = 6 * 6

local ServerStorage = game:GetService("ServerStorage")
local PitLayout = require(game:GetService("ReplicatedStorage").Shared.PitLayout)

-- Pone (o quita, con nil) Wall_Panel y Wall_PanelAlt en ServerStorage.Modelos mientras corre fn(WALL_SLOT),
-- con Wall_Trim quitado, y lo deja todo como estaba. El espacio se borra antes y después.
local WALL_SLOT = 14
local WALL_NAMES = { "Wall_Panel", "Wall_PanelAlt", "Wall_Trim" }
local function withWallModels(panel, alt, fn)
	local folder = ServerStorage:FindFirstChild("Modelos")
	local created = folder == nil
	if created then
		folder = Instance.new("Folder")
		folder.Name = "Modelos"
		folder.Parent = ServerStorage
	end
	local previous = {}
	for _, child in folder:GetChildren() do
		if table.find(WALL_NAMES, child.Name) then
			table.insert(previous, child)
			child.Parent = nil
		end
	end
	if panel then
		panel.Name = "Wall_Panel"
		panel.Parent = folder
	end
	if alt then
		alt.Name = "Wall_PanelAlt"
		alt.Parent = folder
	end
	local function resetSlot()
		PitService.clear(WALL_SLOT)
		local existing = workspace:FindFirstChild("Pits") and workspace.Pits:FindFirstChild("Slot_" .. WALL_SLOT)
		if existing then
			existing:Destroy()
		end
	end
	resetSlot()
	local ok, err = pcall(fn, WALL_SLOT)
	resetSlot()
	for _, child in folder:GetChildren() do
		if table.find(WALL_NAMES, child.Name) then
			child:Destroy()
		end
	end
	for _, child in previous do
		child.Parent = folder
	end
	if created then
		folder:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

-- Pone `part` como ServerStorage.Modelos.<name> mientras corre fn(WALL_SLOT) y lo deja todo como estaba.
local function withOreModel(name: string, part: BasePart?, fn: (number) -> ())
	local folder = ServerStorage:FindFirstChild("Modelos")
	local created = folder == nil
	if created then
		folder = Instance.new("Folder")
		folder.Name = "Modelos"
		folder.Parent = ServerStorage
	end
	local previous = folder:FindFirstChild(name)
	if previous then
		previous.Parent = nil
	end
	if part then
		part.Name = name
		part.Parent = folder
	end
	PitService.clear(WALL_SLOT)
	local ok, err = pcall(fn, WALL_SLOT)
	PitService.clear(WALL_SLOT)
	if part then
		part:Destroy()
	end
	if previous then
		previous.Parent = folder
	end
	if created then
		folder:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

-- Pone (o quita, con nil) ServerStorage.Modelos.Plataforma mientras corre fn, y lo deja como estaba.
-- La estructura del espacio se arma una sola vez, así que se borra antes y después.
local function withPlatformTemplate(template, fn)
	local folder = ServerStorage:FindFirstChild("Modelos")
	local created = folder == nil
	if created then
		folder = Instance.new("Folder")
		folder.Name = "Modelos"
		folder.Parent = ServerStorage
	end
	local previous = {}
	for _, child in folder:GetChildren() do
		if child.Name == "Plataforma" then
			table.insert(previous, child)
			child.Parent = nil
		end
	end
	if template then
		template.Name = "Plataforma"
		template.Parent = folder
	end
	local function resetSlot()
		PitService.clear(SLOT)
		local existing = workspace:FindFirstChild("Pits") and workspace.Pits:FindFirstChild("Slot_" .. SLOT)
		if existing then
			existing:Destroy()
		end
	end
	resetSlot()
	local ok, err = pcall(fn)
	resetSlot()
	if template then
		template:Destroy()
	end
	for _, child in previous do
		child.Parent = folder
	end
	if created then
		folder:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

return {
	["construir crea las capas cercanas"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 6)
		PitService.clear(SLOT)
	end,
	["ensureLayers no repite capas y precarga"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		PitService.ensureLayers(SLOT, 1, 1)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 6)
		PitService.ensureLayers(SLOT, 1, 3)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 8)
		PitService.clear(SLOT)
	end,
	["al bajar se borran las capas que quedan muy arriba"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		PitService.ensureLayers(SLOT, 1, 10)
		local blocks = workspace.Pits["Slot_" .. SLOT].Blocks
		local count = PitService.blockCount(SLOT)
		local layer4 = blocks:FindFirstChild("Layer_4")
		local layer5 = blocks:FindFirstChild("Layer_5")
		local layer15 = blocks:FindFirstChild("Layer_15")
		PitService.clear(SLOT)
		t.eq(layer4, nil, "la capa 4 sigue")
		t.truthy(layer5 ~= nil, "falta la capa 5")
		t.truthy(layer15 ~= nil, "falta la capa 15")
		t.eq(count, PER_LAYER * 11)
	end,
	["construir cerca del fondo no pasa de la capa 30"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 28, 28)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 3)
		PitService.clear(SLOT)
		t.eq(PitService.blockCount(SLOT), 0)
	end,
	["los bloques llevan sus atributos"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 77, 1, 1, 1)
		local block = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChildWhichIsA("BasePart", true) :: BasePart
		t.eq(block:GetAttribute("Owner"), 77)
		t.eq(block:GetAttribute("Slot"), SLOT)
		t.truthy(block:GetAttribute("HP") ~= nil)
		t.truthy(block:GetAttribute("Ore") ~= nil)
		t.truthy(block:GetAttribute("Layer") ~= nil)
		PitService.clear(SLOT)
	end,
	["asignar y liberar espacios"] = function(t)
		local taken = {}
		local seen = {}
		while true do
			local slot = PitService.allocateSlot(1000 + #taken)
			if slot == nil then
				break
			end
			t.eq(seen[slot], nil, "espacio repetido")
			seen[slot] = true
			table.insert(taken, slot)
			t.truthy(#taken <= 12, "más de 12 espacios")
		end
		t.truthy(#taken >= 1)
		local freed = taken[1]
		PitService.freeSlot(freed)
		t.eq(PitService.allocateSlot(999), freed)
		for _, slot in taken do
			PitService.freeSlot(slot)
		end
	end,
	["liberar un espacio borra sus bloques"] = function(t)
		local slot = PitService.allocateSlot(555)
		t.truthy(slot ~= nil)
		PitService.build(slot :: number, 555, 1, 1, 1)
		t.truthy(PitService.blockCount(slot :: number) > 0)
		PitService.freeSlot(slot :: number)
		t.eq(PitService.blockCount(slot :: number), 0)
	end,
	["el Pozo 2 se arma con sus minerales y paredes"] = function(t)
		PitService.build(SLOT, 1, 2, 1, 1)
		local slotFolder = workspace.Pits["Slot_" .. SLOT]
		local block = slotFolder.Blocks.Layer_1:FindFirstChildWhichIsA("BasePart")
		local ore, pitAttr, wall, current = block:GetAttribute("Ore"), block:GetAttribute("Pit"), slotFolder.Structure.ParedNorte.Color, PitService.currentPit(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		local wallBack = slotFolder.Structure.ParedNorte.Color
		PitService.clear(SLOT)
		t.eq(ore, "Cuarzo"); t.eq(pitAttr, 2); t.eq(current, 2)
		t.eq(wall, Config.Pits[2].wallColor); t.eq(wallBack, Config.Pits[1].wallColor)
		t.eq(PitService.currentPit(SLOT), nil)
	end,
	["los bloques llevan X y Z"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_1:FindFirstChildWhichIsA("BasePart") :: BasePart
		local x, z = block:GetAttribute("X"), block:GetAttribute("Z")
		PitService.clear(SLOT)
		t.truthy(x ~= nil and x >= 1 and x <= 6, "X fuera de 1..6")
		t.truthy(z ~= nil and z >= 1 and z <= 6, "Z fuera de 1..6")
	end,
	["un bloque roto en memoria no se crea"] = function(t)
		local mem = { lo = 1, blocks = {} }
		PitMemory.record(mem, 1, 2, 3, 0)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1, mem)
		local found = false
		for _, b in workspace.Pits["Slot_" .. SLOT].Blocks.Layer_1:GetChildren() do
			if b:GetAttribute("X") == 2 and b:GetAttribute("Z") == 3 then
				found = true
			end
		end
		local count = PitService.blockCount(SLOT)
		PitService.clear(SLOT)
		t.eq(found, false, "el bloque roto se creó")
		t.eq(count, PER_LAYER * 6 - 1)
	end,
	["un bloque dañado conserva su vida"] = function(t)
		local mem = { lo = 1, blocks = {} }
		PitMemory.record(mem, 1, 1, 1, 4)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1, mem)
		local hp
		for _, b in workspace.Pits["Slot_" .. SLOT].Blocks.Layer_1:GetChildren() do
			if b:GetAttribute("X") == 1 and b:GetAttribute("Z") == 1 then
				hp = b:GetAttribute("HP")
			end
		end
		PitService.clear(SLOT)
		t.eq(hp, 4)
	end,
	["se arma desde lo hasta la capa más honda más la precarga"] = function(t)
		local mem = { lo = 1, blocks = {} }
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 8, 12, mem)
		local blocks = workspace.Pits["Slot_" .. SLOT].Blocks
		local folders = 0
		for _, c in blocks:GetChildren() do
			if string.match(c.Name, "^Layer_") then
				folders += 1
			end
		end
		local first, last = blocks:FindFirstChild("Layer_8"), blocks:FindFirstChild("Layer_17")
		PitService.clear(SLOT)
		t.eq(folders, 10)
		t.truthy(first ~= nil and last ~= nil, "faltan capas 8 o 17")
	end,
	["al bajar se recorta la memoria"] = function(t)
		local mem = { lo = 1, blocks = {} }
		PitMemory.record(mem, 1, 1, 1, 0)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1, mem)
		PitService.ensureLayers(SLOT, 1, 10)
		local lo, entry = mem.lo, PitMemory.hpAt(mem, 1, 1, 1)
		PitService.clear(SLOT)
		t.eq(lo, 5)
		t.eq(entry, nil)
	end,
	["las capas precargadas también usan la memoria"] = function(t)
		local mem = { lo = 1, blocks = {} }
		PitMemory.record(mem, 7, 1, 1, 0)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1, mem)
		PitService.ensureLayers(SLOT, 1, 3)
		local found = false
		for _, b in workspace.Pits["Slot_" .. SLOT].Blocks.Layer_7:GetChildren() do
			if b:GetAttribute("X") == 1 and b:GetAttribute("Z") == 1 then
				found = true
			end
		end
		PitService.clear(SLOT)
		t.eq(found, false, "el bloque roto de la capa 7 se creó")
	end,
	["sin modelo, cada espacio tiene plataforma de piezas simples"] = function(t)
		local platform, unbreakable = nil, 0
		withPlatformTemplate(nil, function()
			PitService.build(SLOT, 1, 1, 1, 1)
			platform = workspace.Pits["Slot_" .. SLOT].Structure:FindFirstChild("Plataforma")
			if platform then
				for _, part in platform:GetChildren() do
					if part:GetAttribute("Unbreakable") then
						unbreakable += 1
					end
				end
			end
		end)
		t.truthy(platform ~= nil, "falta la plataforma")
		t.truthy(unbreakable > 0, "ninguna pieza es Unbreakable")
	end,
	["si hay modelo de plataforma, se usa"] = function(t)
		local fake = Instance.new("Part")
		fake.Size = Vector3.new(40, 20, 40)
		local found, anchored, unbreakable, className, position, count
		withPlatformTemplate(fake, function()
			PitService.build(SLOT, 1, 1, 1, 1)
			local structure = workspace.Pits["Slot_" .. SLOT].Structure
			local platform = structure:FindFirstChild("Plataforma") :: BasePart?
			found = platform ~= nil
			count = #structure:GetChildren() - (structure:FindFirstChild("Paneles") and 1 or 0)
			if platform then
				className = platform.ClassName
				anchored = platform.Anchored
				unbreakable = platform:GetAttribute("Unbreakable")
				position = platform.Position
			end
		end)
		local origin = PitLayout.slotOrigin(SLOT)
		t.truthy(found, "falta la plataforma")
		t.eq(className, "Part", "no es un clon del modelo")
		t.eq(anchored, true)
		t.eq(unbreakable, true)
		t.eq(position.X, origin.X)
		t.eq(position.Z, origin.Z)
		-- el piso (base + PlatformModelDeck) queda a Origin.Y + PlatformHeight
		local deckY = position.Y - 10 + Config.Pit.PlatformModelDeck
		t.truthy(math.abs(deckY - (origin.Y + Config.Pit.PlatformHeight)) < 0.01, "piso a otra altura")
		t.eq(count, 6, "paredes, carpeta de faroles y una sola plataforma")
	end,
	["las paredes del pozo terminan en la capa 30 y no hay roca madre"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		local structure = workspace.Pits["Slot_" .. SLOT].Structure
		local north = structure.ParedNorte
		local wallBottom = north.Position.Y - north.Size.Y / 2
		local rock = structure:FindFirstChild("RocaMadre")
		PitService.clear(SLOT)
		t.eq(rock, nil, "la roca madre taparía la caverna")
		t.near(wallBottom, PitLayout.courseOrigin(SLOT).Y, 0.01, "base de la pared")
	end,
	["la sala tiene 4 faroles encendidos"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		local faroles = workspace.Pits["Slot_" .. SLOT].Structure:FindFirstChild("Faroles")
		local count, lit, heights = 0, 0, {}
		if faroles then
			for _, lamp in faroles:GetChildren() do
				if lamp:IsA("BasePart") then
					count += 1
					local light = lamp:FindFirstChildOfClass("PointLight")
					if light and light.Range == Config.Room.LanternRange then
						lit += 1
					end
					table.insert(heights, lamp.Position.Y)
				end
			end
		end
		PitService.clear(SLOT)
		t.truthy(faroles ~= nil, "falta la carpeta Faroles")
		t.eq(count, 4)
		t.eq(lit, 4, "faroles con luz")
		for _, y in heights do
			t.near(y, PitLayout.startStand(SLOT).Y - 3 + Config.Room.LanternHeight, 1)
		end
	end,
	["la luz de los faroles es tenue y casi blanca (no tiñe la sala)"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		local faroles = workspace.Pits["Slot_" .. SLOT].Structure:FindFirstChild("Faroles")
		local lights = {}
		if faroles then
			for _, lamp in faroles:GetChildren() do
				local light = lamp:FindFirstChildOfClass("PointLight")
				if light then table.insert(lights, light) end
			end
		end
		local brightness = {}
		local colors = {}
		for _, light in lights do
			table.insert(brightness, light.Brightness)
			table.insert(colors, light.Color)
		end
		PitService.clear(SLOT)
		t.eq(#lights, 4)
		t.truthy(Config.Room.LanternBrightness <= 0.8, "brillo de los faroles muy alto")
		t.truthy(Config.Room.LanternColor ~= nil, "falta Config.Room.LanternColor")
		local _, saturation = Config.Room.LanternColor:ToHSV()
		t.truthy(saturation <= 0.3, "la luz de los faroles es muy amarilla")
		for i = 1, #lights do
			t.near(brightness[i], Config.Room.LanternBrightness, 1e-6)
			t.eq(colors[i], Config.Room.LanternColor)
		end
	end,
	["si hay modelo de farol, se usa"] = function(t)
		local LANTERN_SLOT = 13
		local function reset()
			local existing = workspace:FindFirstChild("Pits") and workspace.Pits:FindFirstChild("Slot_" .. LANTERN_SLOT)
			if existing then
				existing:Destroy()
			end
		end
		local folder = ServerStorage:FindFirstChild("Modelos")
		local created = folder == nil
		if created then
			folder = Instance.new("Folder")
			folder.Name = "Modelos"
			folder.Parent = ServerStorage
		end
		local previous = folder:FindFirstChild("Prop_WallLantern")
		if previous then
			previous.Parent = nil
		end
		local fake = Instance.new("MeshPart")
		fake.Name = "Prop_WallLantern"
		fake.Size = Vector3.new(1, 1.2, 1)
		fake.Parent = folder
		reset()
		local meshes, total, facing = 0, 0, {}
		local ok, err = pcall(function()
			PitService.build(LANTERN_SLOT, OWNER_ID, 1, 1, 1)
			local center = PitLayout.slotOrigin(LANTERN_SLOT)
			for _, lamp in workspace.Pits["Slot_" .. LANTERN_SLOT].Structure.Faroles:GetChildren() do
				if lamp:IsA("BasePart") then
					total += 1
					if lamp:IsA("MeshPart") then
						meshes += 1
					end
					local toCenter = Vector3.new(center.X - lamp.Position.X, 0, center.Z - lamp.Position.Z).Unit
					table.insert(facing, lamp.CFrame.LookVector:Dot(toCenter))
				end
			end
		end)
		PitService.clear(LANTERN_SLOT)
		reset()
		fake:Destroy()
		if previous then
			previous.Parent = folder
		end
		if created then
			folder:Destroy()
		end
		if not ok then
			error(err, 0)
		end
		t.eq(total, 4)
		t.eq(meshes, 4, "faroles que son MeshPart")
		for _, d in facing do
			t.truthy(d > 0.99, "un farol no mira al centro del pozo")
		end
	end,
	["sin modelo de panel, las paredes son piezas lisas"] = function(t)
		local found, front
		withWallModels(nil, nil, function(slot)
			PitService.build(slot, OWNER_ID, 1, 1, 1)
			local structure = workspace.Pits["Slot_" .. slot].Structure
			found = structure:FindFirstChild("Paneles")
			local north = structure.ParedNorte :: BasePart
			front = north.Position.Z + north.Size.Z / 2
		end)
		t.eq(found, nil, "hay paneles sin modelo")
		local inner = Config.Pit.Width * Config.Pit.BlockSize
		t.near(front, PitLayout.slotOrigin(WALL_SLOT).Z - inner / 2, 0.01, "cara interior de la pared norte")
	end,
	["los minerales del Pozo 2 usan sus modelos de Blender"] = function(t)
		t.eq(Config.Pits[2].ores[1].model, "Block_Quartz")
		t.eq(Config.Pits[2].ores[2].model, "Block_Amethyst")
		t.eq(Config.Pits[2].ores[3].model, "Block_Emerald")
	end,
	["un bloque con modelo es de roca aunque el mineral pida otro material"] = function(t)
		local isMesh, material
		withOreModel("Block_Quartz", Instance.new("MeshPart"), function(slot)
			PitService.build(slot, OWNER_ID, 2, 1, 1)
			local block = workspace.Pits["Slot_" .. slot].Blocks:FindFirstChild("Cuarzo", true) :: BasePart
			isMesh, material = block:IsA("MeshPart"), block.Material
		end)
		t.eq(isMesh, true)
		t.eq(material, Enum.Material.Rock)
	end,
	["un bloque con SurfaceAppearance en la plantilla la conserva"] = function(t)
		local look, color
		local mesh = Instance.new("MeshPart")
		local sa = Instance.new("SurfaceAppearance")
		sa.Color = Color3.new(1, 0.5, 0.5)
		sa.Parent = mesh
		withOreModel("Block_Stone", mesh, function(slot)
			PitService.build(slot, OWNER_ID, 1, 1, 1)
			local block = workspace.Pits["Slot_" .. slot].Blocks:FindFirstChild("Roca", true) :: BasePart
			look = block:FindFirstChildOfClass("SurfaceAppearance")
			color = look and look.Color
		end)
		t.truthy(look ~= nil, "el bloque perdió la SurfaceAppearance")
		t.eq(color, Color3.new(1, 0.5, 0.5))
	end,
	["sin modelo, el bloque usa el material del mineral"] = function(t)
		local material
		withOreModel("Block_Quartz", nil, function(slot)
			PitService.build(slot, OWNER_ID, 2, 1, 1)
			local block = workspace.Pits["Slot_" .. slot].Blocks:FindFirstChild("Cuarzo", true) :: BasePart
			material = block.Material
		end)
		t.eq(material, Enum.Material.Glass)
	end,
	["si hay modelo de panel, recubre las cuatro paredes"] = function(t)
		local panel = Instance.new("MeshPart")
		panel.Size = Vector3.new(10, 2, 3) -- a otra escala a propósito: se ajusta al pozo
		local alt = Instance.new("MeshPart")
		local trim = Instance.new("MeshPart")
		local inner = Config.Pit.Width * Config.Pit.BlockSize
		local B = Config.Pit.BlockSize
		local origin = PitLayout.slotOrigin(WALL_SLOT)
		local floorY = PitLayout.courseOrigin(WALL_SLOT).Y -- las paredes del pozo terminan en la capa 30
		local panels, alts, trims, problems = 0, 0, 0, {}
		local wallTop, northFront, colorBefore, colorAfter
		withWallModels(panel, alt, function(slot)
			local folder = ServerStorage.Modelos
			trim.Name = "Wall_Trim"
			trim.Parent = folder
			PitService.build(slot, OWNER_ID, 1, 1, 1)
			local structure = workspace.Pits["Slot_" .. slot].Structure
			local north = structure.ParedNorte :: BasePart
			wallTop = north.Position.Y + north.Size.Y / 2
			northFront = north.Position.Z + north.Size.Z / 2
			local paneles = structure:FindFirstChild("Paneles")
			if not paneles then
				return
			end
			local byWall: { [string]: { number } } = {}
			for _, p in paneles:GetDescendants() do
				if not p:IsA("BasePart") or p.Name == "Esquina" then
					continue
				end
				local toCenter = Vector3.new(origin.X - p.Position.X, 0, origin.Z - p.Position.Z)
				local dir = toCenter.Unit
				local key = string.format("%d,%d", math.round(dir.X), math.round(dir.Z))
				if p.Name == "Cornisa" then
					trims += 1
					if p.Position.Y < wallTop then
						table.insert(problems, "cornisa bajo el tope de la pared")
					end
				else
					panels += 1
					if p.Name == "PanelAlt" then
						alts += 1
					end
					if (p.Size - Vector3.new(inner, B, 1)).Magnitude > 0.01 then
						table.insert(problems, "tamaño " .. tostring(p.Size))
					end
					if p.CFrame.LookVector:Dot(dir) < 0.99 then
						table.insert(problems, "un panel no mira al centro")
					end
					-- el frente (cara Front) queda al ras de la cara interior del pozo
					local frontDist = toCenter.Magnitude - 0.5
					if math.abs(frontDist - inner / 2) > 0.01 then
						table.insert(problems, "frente a " .. frontDist)
					end
					byWall[key] = byWall[key] or {}
					table.insert(byWall[key], p.Position.Y)
				end
				if not (p.Anchored and p:GetAttribute("Unbreakable")) then
					table.insert(problems, p.Name .. " sin Anchored o Unbreakable")
				end
			end
			local walls = 0
			for _, ys in byWall do
				walls += 1
				table.sort(ys)
				if math.abs(ys[1] - B / 2 - floorY) > 0.01 then
					table.insert(problems, "el panel más bajo no toca el piso de la sala")
				end
				if math.abs(ys[#ys] + B / 2 - wallTop) > 0.01 then
					table.insert(problems, "el panel más alto no llega al tope")
				end
				for i = 2, #ys do
					if math.abs(ys[i] - ys[i - 1] - B) > 0.01 then
						table.insert(problems, "hueco o encime entre paneles")
					end
				end
			end
			if walls ~= 4 then
				table.insert(problems, "paredes con paneles: " .. walls)
			end
			colorBefore = (paneles:FindFirstChild("Panel", true) :: BasePart).Color
			PitService.build(slot, OWNER_ID, 2, 1, 1)
			colorAfter = (paneles:FindFirstChild("Panel", true) :: BasePart).Color
		end)
		t.eq(table.concat(problems, "; "), "")
		local rows = math.round((wallTop - floorY) / B)
		t.eq(panels, rows * 4)
		t.truthy(alts > 0 and alts < panels, "sin variante o todo variante")
		t.eq(trims, 4)
		t.near(northFront, origin.Z - inner / 2 - 1, 0.01, "la pared lisa queda detrás del panel")
		t.eq(colorBefore, Config.Pits[1].wallColor)
		t.eq(colorAfter, Config.Pits[2].wallColor)
	end,
	["un espacio que venía guardado en el lugar se arma de nuevo"] = function(t)
		local STALE = 15
		local root = workspace:FindFirstChild("Pits") or Instance.new("Folder")
		root.Name = "Pits"
		root.Parent = workspace
		local old = Instance.new("Folder")
		old.Name = "Slot_" .. STALE
		local structure = Instance.new("Folder")
		structure.Name = "Structure"
		local rock = Instance.new("Part")
		rock.Name = "RocaMadre"
		rock.Anchored = true
		rock.Parent = structure
		structure.Parent = old
		Instance.new("Folder", old).Name = "Blocks"
		old.Parent = root
		PitService.build(STALE, OWNER_ID, 1, 1, 1)
		local folder = root:FindFirstChild("Slot_" .. STALE)
		local hasRock = folder and folder.Structure:FindFirstChild("RocaMadre") ~= nil
		local hasWall = folder and folder.Structure:FindFirstChild("ParedNorte") ~= nil
		PitService.clear(STALE)
		if folder then
			folder:Destroy()
		end
		t.eq(hasRock, false, "quedó la estructura vieja")
		t.eq(hasWall, true)
	end,
}
