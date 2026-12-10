local Server = game:GetService("ServerScriptService").Server
local CosmeticService = require(Server.CosmeticService)
local PlayerState = require(Server.PlayerState)
local CosmeticConfig = require(game:GetService("ReplicatedStorage").Shared.CosmeticConfig)

local function noWait() end

-- Corre fn con un gamePassId de prueba en el Sombrero de excavador, y lo deja como estaba.
local function withPass(passId: number, fn: () -> ())
	local item = CosmeticConfig.byId.Acc_Hat_Explorer
	local saved = item.gamePassId
	item.gamePassId = passId
	local ok, err = pcall(fn)
	item.gamePassId = saved
	if not ok then
		error(err, 0)
	end
end

-- Accesorio con su Handle y un Attachment de ranura (HatAttachment o BackAttachment).
local function accessory(name: string, attachmentName: string): Accessory
	local acc = Instance.new("Accessory")
	acc.Name = name
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Transparency = 0.2
	handle.Parent = acc
	local att = Instance.new("Attachment")
	att.Name = attachmentName
	att.Parent = handle
	return acc
end

-- Personaje falso con Humanoid y cabeza, y una carpeta con dos piezas del stand.
local function scene(): (Model, Folder)
	local character = Instance.new("Model")
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Parent = character
	Instance.new("Humanoid").Parent = character
	local source = Instance.new("Folder")
	accessory("Acc_Hat_ClassicMiner", "HatAttachment").Parent = source
	accessory("Acc_Backpack_Explorer", "BodyBackAttachment").Parent = source
	return character, source
end

local function named(character: Model, name: string): number
	local n = 0
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child.Name == name then
			n += 1
		end
	end
	return n
end

return {
	["las piezas del place están completas y bien soldadas"] = function(t)
		local folder = game:GetService("ReplicatedStorage"):FindFirstChild("Cosmetics")
		t.truthy(folder, "falta ReplicatedStorage.Cosmetics")
		for _, item in CosmeticConfig.items do
			if item.slot == "Pet" then
				continue -- las mascotas son Model: las revisa Pets.spec
			end
			local acc = (folder :: Instance):FindFirstChild(item.id)
			t.truthy(acc and acc:IsA("Accessory"), "falta " .. item.id)
			local handle = (acc :: any).Handle
			local attName = if item.slot == "Hat" then "HatAttachment" else "BodyBackAttachment"
			t.truthy(handle:FindFirstChild(attName), item.id .. " sin " .. attName)
			for _, part in (acc :: Instance):GetChildren() do
				if part:IsA("BasePart") and part ~= handle then
					-- WeldConstraint no sirve: el clon se mueve fuera del workspace y las partes quedan atrás.
					local weld = part:FindFirstChildOfClass("Weld")
					t.truthy(weld and weld.Part0 == handle, item.id .. ": " .. part.Name .. " sin Weld al Handle")
					t.eq(part.Anchored, false)
				end
			end
		end
	end,
	["poner las piezas en el personaje sin duplicarlas"] = function(t)
		local character, source = scene()
		CosmeticService.apply(character, { Hat = "Acc_Hat_ClassicMiner", Back = "" }, source)
		CosmeticService.apply(character, { Hat = "Acc_Hat_ClassicMiner", Back = "" }, source)
		t.eq(named(character, "Acc_Hat_ClassicMiner"), 1)
		CosmeticService.apply(character, { Hat = "", Back = "Acc_Backpack_Explorer" }, source)
		t.eq(named(character, "Acc_Hat_ClassicMiner"), 0)
		t.eq(named(character, "Acc_Backpack_Explorer"), 1)
		character:Destroy()
	end,
	["la gorra propia se oculta con el casco y vuelve al quitarlo"] = function(t)
		local character, source = scene()
		local cap = accessory("GorraPropia", "HatAttachment")
		cap.Parent = character
		local bag = accessory("MochilaPropia", "BodyBackAttachment")
		bag.Parent = character
		CosmeticService.apply(character, { Hat = "Acc_Hat_ClassicMiner", Back = "" }, source)
		t.eq((cap :: any).Handle.Transparency, 1)
		t.near((bag :: any).Handle.Transparency, 0.2, 1e-6, "la mochila propia no se toca")
		CosmeticService.apply(character, { Hat = "", Back = "" }, source)
		t.near((cap :: any).Handle.Transparency, 0.2, 1e-6)
		character:Destroy()
	end,
	["el pelo se oculta con el casco y la mochila propia con la del stand"] = function(t)
		local character, source = scene()
		local hair = accessory("PeloPropio", "HairAttachment")
		hair.Parent = character
		local bag = accessory("MochilaPropia", "BodyBackAttachment")
		bag.Parent = character
		CosmeticService.apply(character, { Hat = "Acc_Hat_ClassicMiner", Back = "Acc_Backpack_Explorer" }, source)
		t.eq((hair :: any).Handle.Transparency, 1, "el pelo no atraviesa el casco")
		t.eq((bag :: any).Handle.Transparency, 1)
		CosmeticService.apply(character, { Hat = "", Back = "" }, source)
		t.near((hair :: any).Handle.Transparency, 0.2, 1e-6)
		t.near((bag :: any).Handle.Transparency, 0.2, 1e-6)
		character:Destroy()
	end,
	["una pieza que falta en la carpeta no rompe nada"] = function(t)
		local character, source = scene()
		CosmeticService.apply(character, { Hat = "Acc_Hat_CrystalCrown", Back = "Acc_Backpack_Explorer" }, source)
		t.eq(named(character, "Acc_Backpack_Explorer"), 1)
		character:Destroy()
	end,
	["equipar el casco clásico y quitarlo"] = function(t)
		local s = PlayerState.new(1)
		t.eq(CosmeticService.equip(s, "Hat", "Acc_Hat_ClassicMiner"), true)
		t.eq(s.equippedHat, "Acc_Hat_ClassicMiner")
		t.eq(s.permDirty, true)
		t.eq(CosmeticService.equip(s, "Hat", ""), true)
		t.eq(s.equippedHat, "")
	end,
	["no se equipa lo que no tienes ni lo de otra ranura"] = function(t)
		local s = PlayerState.new(1)
		t.eq(CosmeticService.equip(s, "Hat", "Acc_Hat_Explorer"), false)
		t.eq(CosmeticService.equip(s, "Hat", "Acc_Backpack_Explorer"), false)
		t.eq(CosmeticService.equip(s, "Pies", ""), false)
		t.eq(CosmeticService.equip(s, nil, 5), false)
		t.eq(s.equippedHat, "")
		t.eq(s.equippedBack, "")
		t.eq(s.permDirty, false)
	end,
	["cada pieza de pase tiene su id y no se repiten"] = function(t)
		local seen = {}
		for _, item in CosmeticConfig.items do
			if item.unlock == "Pass" then
				-- Los pases de mascotas los crea la usuaria; mientras tanto su botón dice "Próximamente".
				t.truthy(item.gamePassId > 0 or item.slot == "Pet", item.id .. " sin gamePassId")
				t.truthy(item.gamePassId == 0 or not seen[item.gamePassId], item.id .. " repite id")
				seen[item.gamePassId] = true
			else
				t.eq(item.gamePassId, 0, item.id .. " no es de pase")
			end
		end
	end,
	["la consulta de pases anota los comprados"] = function(t)
		-- Un pase sin id (0) no se pregunta: la Mochila cósmica pasa a 0 mientras dura el test.
		local cosmic = CosmeticConfig.byId.Acc_Backpack_CosmicCore
		local savedCosmic = cosmic.gamePassId
		cosmic.gamePassId = 0
		local ok, err = pcall(withPass, 111, function()
			local s = PlayerState.new(1)
			local asked = {}
			local expected = 0
			for _, item in CosmeticConfig.items do
				if item.unlock == "Pass" and item.gamePassId > 0 then
					expected += 1
				end
			end
			local answered = CosmeticService.checkPasses(s, function(passId)
				table.insert(asked, passId)
				return passId == 111
			end, noWait)
			t.eq(answered, true)
			t.eq(#asked, expected, "solo se preguntan los pases con id")
			t.eq(table.find(asked, 0), nil)
			t.eq(s.passes.Acc_Hat_Explorer, true)
			t.eq(s.passes.Acc_Backpack_MagmaTank, nil, "el que no tiene no se anota")
			t.eq(CosmeticService.owned(s).Acc_Hat_Explorer, true)
		end)
		cosmic.gamePassId = savedCosmic
		if not ok then
			error(err, 0)
		end
	end,
	["si la consulta falla no se anota nada"] = function(t)
		withPass(111, function()
			local s = PlayerState.new(1)
			local ok = CosmeticService.checkPasses(s, function()
				error("sin conexión")
			end, noWait)
			t.eq(ok, false)
			t.eq(s.passes.Acc_Hat_Explorer, nil)
		end)
	end,
	["lo guardado sin confirmar no se pone ni se borra"] = function(t)
		local s = PlayerState.new(1)
		s.equippedBack = "Acc_Backpack_CosmicCore"
		s.equippedHat = "Acc_Hat_ClassicMiner"
		local worn = CosmeticService.worn(s)
		t.eq(worn.Back, "")
		t.eq(worn.Hat, "Acc_Hat_ClassicMiner")
		t.eq(s.equippedBack, "Acc_Backpack_CosmicCore")
	end,
	["comprar un pase lo anota y devuelve su pieza"] = function(t)
		withPass(111, function()
			local s = PlayerState.new(1)
			t.eq(CosmeticService.grantPass(s, 111), "Acc_Hat_Explorer")
			t.eq(CosmeticService.owned(s).Acc_Hat_Explorer, true)
			t.eq(CosmeticService.grantPass(s, 999), nil)
			t.eq(CosmeticService.grantPass(s, 0), nil)
		end)
	end,
}
