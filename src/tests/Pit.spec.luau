local PitService = require(game:GetService("ServerScriptService").Server.PitService)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local PitMemory = require(game:GetService("ServerScriptService").Server.PitMemory)

local SLOT = 12
local OWNER_ID = 999
local PER_LAYER = 6 * 6

local ServerStorage = game:GetService("ServerStorage")
local PitLayout = require(game:GetService("ReplicatedStorage").Shared.PitLayout)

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
			count = #structure:GetChildren()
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
		t.eq(count, 7, "paredes, roca madre, carpeta de faroles y una sola plataforma")
	end,
	["la roca madre queda bajo la sala"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1, 1)
		local structure = workspace.Pits["Slot_" .. SLOT].Structure
		local rock = structure.RocaMadre
		local north = structure.ParedNorte
		local rockTop = rock.Position.Y + rock.Size.Y / 2
		local rockBottom = rock.Position.Y - rock.Size.Y / 2
		local wallBottom = north.Position.Y - north.Size.Y / 2
		PitService.clear(SLOT)
		t.near(rockTop, PitLayout.roomFloorY(SLOT), 0.01, "cara superior de la roca madre")
		t.truthy(wallBottom <= rockBottom + 0.01, "la pared queda por encima de la base de la roca madre")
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
			t.near(y, PitLayout.roomFloorY(SLOT) + Config.Room.LanternHeight, 1)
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
}
