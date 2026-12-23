local ServerStorage = game:GetService("ServerStorage")
local Server = game:GetService("ServerScriptService").Server
local Kit = require(Server.Kit)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

-- Personaje falso con solo la mano izquierda (`LeftHand` en R15, `Left Arm` en R6).
local function fakeCharacter(handName: string): (Model, BasePart)
	local character = Instance.new("Model")
	local hand = Instance.new("Part")
	hand.Name = handName
	hand.Size = Vector3.new(1, 1, 1)
	hand.Parent = character
	return character, hand
end

-- Pone (o quita, con nil) ServerStorage.Modelos.Prop_MinerLamp mientras corre fn, y lo deja como estaba.
local function withLampModel(template: Instance?, fn: () -> ())
	local folder = ServerStorage:FindFirstChild("Modelos")
	local created = folder == nil
	if created then
		folder = Instance.new("Folder")
		folder.Name = "Modelos"
		folder.Parent = ServerStorage
	end
	local previous = folder:FindFirstChild("Prop_MinerLamp")
	if previous then
		previous.Parent = nil
	end
	if template then
		template.Name = "Prop_MinerLamp"
		template.Parent = folder
	end
	local ok, err = pcall(fn)
	if template then
		template:Destroy()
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

-- Comprueba una lámpara soldada: una sola `Lampara`, soldada a la mano, sin colisión ni masa, con su luz.
local function checkLamp(t, character: Model, hand: BasePart, main: BasePart?)
	local lamp = character:FindFirstChild("Lampara")
	t.truthy(lamp ~= nil, "falta Lampara")
	t.truthy(main ~= nil and main:IsDescendantOf(character), "attachLamp no devolvió la pieza")
	local welded, light, solid = false, nil, 0
	for _, d in lamp:GetDescendants() do
		if d:IsA("WeldConstraint") and ((d.Part0 == hand and d.Part1 == main) or (d.Part0 == main and d.Part1 == hand)) then
			welded = true
		elseif d:IsA("PointLight") then
			light = d
		end
	end
	local parts = lamp:GetDescendants()
	table.insert(parts, lamp)
	for _, p in parts do
		if p:IsA("BasePart") and (p.CanCollide or not p.Massless or p.Anchored) then
			solid += 1
		end
	end
	t.truthy(welded, "no está soldada a la mano")
	t.eq(solid, 0, "piezas con colisión, masa o ancladas")
	t.truthy(light ~= nil, "falta la luz")
	t.eq(light.Range, Config.Lamp.LightRange)
	t.near(light.Brightness, Config.Lamp.LightBrightness, 0.001)
end

-- Jugador falso con el pico guardado, como queda al aparecer; el personaje va en workspace para poder equipar.
local function withStoredPick(fn: (any, Model, Instance) -> ())
	local character = Instance.new("Model")
	Instance.new("Humanoid").Parent = character
	character.Parent = workspace
	local backpack = Instance.new("Backpack")
	Kit.make(1).Parent = backpack
	local player = {
		Character = character,
		FindFirstChildOfClass = function(_, class: string)
			return if class == "Backpack" then backpack else nil
		end,
	}
	local ok, err = pcall(fn, player, character, backpack)
	character:Destroy()
	backpack:Destroy()
	if not ok then
		error(err, 0)
	end
end

return {
	["equipar pone en la mano el pico guardado"] = function(t)
		withStoredPick(function(player, character, backpack)
			Kit.equip(player)
			t.truthy(character:FindFirstChild("Pico") ~= nil, "el pico no está en la mano")
			t.eq(backpack:FindFirstChild("Pico"), nil, "quedó otro pico guardado")
		end)
	end,
	["equipar con el pico ya en la mano lo deja ahí"] = function(t)
		withStoredPick(function(player, character)
			Kit.equip(player)
			local held = character:FindFirstChild("Pico")
			Kit.equip(player)
			t.eq(character:FindFirstChild("Pico"), held)
		end)
	end,
	["equipar sin personaje o sin pico no falla"] = function(t)
		withStoredPick(function(player, character, backpack)
			backpack:ClearAllChildren()
			Kit.equip(player)
			t.eq(character:FindFirstChild("Pico"), nil)
			player.Character = nil
			Kit.equip(player)
		end)
	end,
	["el pico armado de los tiers 3 a 10 tiene su propio color de cabeza"] = function(t)
		local folder = ServerStorage:FindFirstChild("Modelos")
		local stash = {}
		for _, name in { "PicoTier1", "PicoTier2", "PicoTier3", "PicoTier4", "PicoTier5", "PicoTier6", "PicoTier7", "PicoTier8", "PicoTier9", "PicoTier10" } do
			local m = folder and folder:FindFirstChild(name)
			if m then
				m.Parent = nil
				table.insert(stash, m)
			end
		end
		local ok, err = pcall(function()
			local c1 = Kit.make(1):FindFirstChild("Cabeza").Color
			local c2 = Kit.make(2):FindFirstChild("Cabeza").Color
			local c3 = Kit.make(3):FindFirstChild("Cabeza").Color
			t.truthy(c3 ~= c1, "el tier 3 usa el color del tier 1")
			t.truthy(c3 ~= c2, "el tier 3 usa el color del tier 2")
			local c4 = Kit.make(4):FindFirstChild("Cabeza").Color
			t.truthy(c4 ~= c1, "el tier 4 usa el color del tier 1")
			t.truthy(c4 ~= c2, "el tier 4 usa el color del tier 2")
			t.truthy(c4 ~= c3, "el tier 4 usa el color del tier 3")
			local c5 = Kit.make(5):FindFirstChild("Cabeza").Color
			for i, c in { c1, c2, c3, c4 } do
				t.truthy(c5 ~= c, "el tier 5 usa el color del tier " .. i)
			end
			local c6 = Kit.make(6):FindFirstChild("Cabeza").Color
			for i, c in { c1, c2, c3, c4, c5 } do
				t.truthy(c6 ~= c, "el tier 6 usa el color del tier " .. i)
			end
			local c7 = Kit.make(7):FindFirstChild("Cabeza").Color
			for i, c in { c1, c2, c3, c4, c5, c6 } do
				t.truthy(c7 ~= c, "el tier 7 usa el color del tier " .. i)
			end
			t.eq(c7, Color3.fromRGB(101, 163, 13))
			local c8 = Kit.make(8):FindFirstChild("Cabeza").Color
			for i, c in { c1, c2, c3, c4, c5, c6, c7 } do
				t.truthy(c8 ~= c, "el tier 8 usa el color del tier " .. i)
			end
			t.eq(c8, Color3.fromRGB(139, 92, 246))
			local c9 = Kit.make(9):FindFirstChild("Cabeza").Color
			for i, c in { c1, c2, c3, c4, c5, c6, c7, c8 } do
				t.truthy(c9 ~= c, "el tier 9 usa el color del tier " .. i)
			end
			t.eq(c9, Color3.fromRGB(251, 191, 36))
			local c10 = Kit.make(10):FindFirstChild("Cabeza").Color
			for i, c in { c1, c2, c3, c4, c5, c6, c7, c8, c9 } do
				t.truthy(c10 ~= c, "el tier 10 usa el color del tier " .. i)
			end
			t.eq(c10, Color3.fromRGB(34, 211, 238))
		end)
		for _, m in stash do
			m.Parent = folder
		end
		if not ok then
			error(err, 0)
		end
	end,
	["el pico de cada tier"] = function(t)
		local tool = Kit.make(2)
		t.truthy(tool:IsA("Tool"))
		t.eq(tool.Name, "Pico")
		t.eq(tool:GetAttribute("Tier"), 2)
		t.eq(tool.ToolTip, "Pico de hierro")
		t.truthy(tool:FindFirstChild("Handle"))
	end,
	["si hay modelo importado se usa como mango"] = function(t)
		local folder = ServerStorage:FindFirstChild("Modelos")
		local created = folder == nil
		if created then
			folder = Instance.new("Folder")
			folder.Name = "Modelos"
			folder.Parent = ServerStorage
		end
		local previous = folder:FindFirstChild("PicoTier1")
		if previous then
			previous.Parent = nil
		end
		local fake = Instance.new("Part")
		fake.Name = "PicoTier1"
		fake:SetAttribute("Marca", true)
		fake.Parent = folder
		local handle = Kit.make(1):FindFirstChild("Handle")
		fake:Destroy()
		if previous then
			previous.Parent = folder
		end
		if created then
			folder:Destroy()
		end
		t.truthy(handle and handle:GetAttribute("Marca"), "no usó el modelo")
		t.eq(handle.CanCollide, false)
	end,
	["el mango importado queda suelto y con el agarre de su tier"] = function(t)
		local folder = ServerStorage:FindFirstChild("Modelos")
		local created = folder == nil
		if created then
			folder = Instance.new("Folder")
			folder.Name = "Modelos"
			folder.Parent = ServerStorage
		end
		local saved = {}
		for _, tier in { 1, 2 } do
			local old = folder:FindFirstChild("PicoTier" .. tier)
			if old then
				old.Parent = nil
			end
			saved[tier] = old
			local fake = Instance.new("Part")
			fake.Name = "PicoTier" .. tier
			fake.Anchored = true
			fake.Parent = folder
		end
		local tool1 = Kit.make(1)
		local tool2 = Kit.make(2)
		local h1 = tool1:FindFirstChild("Handle")
		local h2 = tool2:FindFirstChild("Handle")
		local original1 = folder:FindFirstChild("PicoTier1")
		local originalAnchored = original1 and original1.Anchored
		local originalIsHandle = original1 == h1
		for _, tier in { 1, 2 } do
			local fake = folder:FindFirstChild("PicoTier" .. tier)
			if fake then
				fake:Destroy()
			end
			if saved[tier] then
				saved[tier].Parent = folder
			end
		end
		if created then
			folder:Destroy()
		end
		t.eq(h1.Anchored, false)
		t.eq(h2.Anchored, false)
		t.eq(h1.CanCollide, false)
		t.eq(h1.Massless, true)
		t.eq(tool1.GripPos, Vector3.new(0, -0.535, 0))
		t.eq(tool2.GripPos, Vector3.new(0, -0.61, 0))
		t.eq(originalIsHandle, false, "no se clonó")
		t.eq(originalAnchored, true, "se tocó el original de ServerStorage")
		-- La cabeza del pico va a lo largo del eje X del mango: en la mano debe apuntar al frente, no a los lados.
		for _, tool in { tool1, tool2 } do
			local headAxis = tool.Grip:Inverse().RightVector
			t.truthy(math.abs(headAxis.X) < 0.01, "las puntas del pico importado miran a los lados")
		end
	end,
	["el pico de piezas también apunta al frente"] = function(t)
		local folder = ServerStorage:FindFirstChild("Modelos")
		local saved = folder and folder:FindFirstChild("PicoTier1")
		if saved then
			saved.Parent = nil
		end
		local tool = Kit.make(1)
		if saved then
			saved.Parent = folder
		end
		t.truthy(tool:FindFirstChild("Cabeza"), "no usó el pico de piezas")
		local headAxis = tool.Grip:Inverse().RightVector
		t.truthy(math.abs(headAxis.X) < 0.01, "las puntas del pico de piezas miran a los lados")
	end,
	["la lámpara se suelda a la mano izquierda (R15)"] = function(t)
		withLampModel(nil, function()
			local character, hand = fakeCharacter("LeftHand")
			checkLamp(t, character, hand, Kit.attachLamp(character))
			character:Destroy()
		end)
	end,
	["la lámpara también va en R6"] = function(t)
		withLampModel(nil, function()
			local character, hand = fakeCharacter("Left Arm")
			checkLamp(t, character, hand, Kit.attachLamp(character))
			character:Destroy()
		end)
	end,
	["sin mano izquierda no se suelda nada"] = function(t)
		local character = Instance.new("Model")
		local main = Kit.attachLamp(character)
		local found = character:FindFirstChild("Lampara")
		character:Destroy()
		t.eq(main, nil)
		t.eq(found, nil)
	end,
	["soldar dos veces deja una sola lámpara"] = function(t)
		local character = fakeCharacter("LeftHand")
		Kit.attachLamp(character)
		Kit.attachLamp(character)
		local count = 0
		for _, c in character:GetChildren() do
			if c.Name == "Lampara" then
				count += 1
			end
		end
		character:Destroy()
		t.eq(count, 1)
	end,
	["removeLamp la quita"] = function(t)
		local character = fakeCharacter("LeftHand")
		Kit.attachLamp(character)
		Kit.removeLamp(character)
		local found = character:FindFirstChild("Lampara")
		character:Destroy()
		t.eq(found, nil)
	end,
	["si hay Prop_MinerLamp, se usa"] = function(t)
		local fake = Instance.new("MeshPart")
		fake.Size = Vector3.new(0.56, 1.13, 0.56)
		fake:SetAttribute("Marca", true)
		Instance.new("SurfaceAppearance").Parent = fake -- su aspecto se conserva
		Instance.new("PointLight").Parent = fake -- una luz suelta del modelo no se copia
		withLampModel(fake, function()
			local character, hand = fakeCharacter("LeftHand")
			local main = Kit.attachLamp(character)
			t.truthy(main ~= nil and main:GetAttribute("Marca"), "no usó el modelo")
			t.truthy(main:FindFirstChildOfClass("SurfaceAppearance") ~= nil, "perdió su SurfaceAppearance")
			local lights = 0
			for _, d in main:GetDescendants() do
				if d:IsA("Light") then
					lights += 1
				end
			end
			t.eq(lights, 1, "luces en la lámpara")
			checkLamp(t, character, hand, main)
			character:Destroy()
		end)
	end,
}
