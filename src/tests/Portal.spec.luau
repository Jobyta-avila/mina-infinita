local Server = game:GetService("ServerScriptService").Server
local CollectionService = game:GetService("CollectionService")
local PortalService = require(Server.PortalService)
local PitService = require(Server.PitService)
local MiningService = require(Server.MiningService)
local PlayerState = require(Server.PlayerState)

local SLOT = 12
local OWNER = 999

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PitLayout = require(ReplicatedStorage.Shared.PitLayout)
local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)

-- Pone (o quita, con nil) ServerStorage.Modelos.Portal mientras corre fn, y lo deja como estaba.
local function withPortalTemplate(template, fn)
	local folder = ServerStorage:FindFirstChild("Modelos")
	local created = folder == nil
	if created then
		folder = Instance.new("Folder")
		folder.Name = "Modelos"
		folder.Parent = ServerStorage
	end
	local previous = folder:FindFirstChild("Portal")
	if previous then
		previous.Parent = nil
	end
	if template then
		template.Name = "Portal"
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

local function floorTop()
	return PitLayout.finishCenter(SLOT, 1).Y -- en estas pruebas el portal es el del Pozo 1, sobre su meta
end

-- Estado con el parkour de todos los pozos ya vencido: las pruebas de pago de antes no dependen de él.
local function cleared(s)
	for pit in Config.Pits do
		s.parkour[pit] = 1000
	end
	return s
end

local function fakePortal(owner, to)
	local p = Instance.new("Part")
	p:SetAttribute("Owner", owner)
	p:SetAttribute("PortalTo", to)
	return p
end

return {
	["el texto del portal según el desbloqueo"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		t.eq(PortalService.promptText(s, 2), "Abrir portal ($2,500)")
		s.unlockedPit = 2
		t.eq(PortalService.promptText(s, 2), "Ir a la Caverna Cristalina")
	end,
	["pagar el portal desbloquea el Pozo 2 una sola vez"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.money = 3000
		local portal = fakePortal(OWNER, 2)
		t.eq(PortalService.use(s, portal), "Unlocked")
		t.eq(s.money, 500)
		t.eq(s.unlockedPit, 2)
		t.eq(PortalService.use(s, portal), "Open")
		t.eq(s.money, 500)
	end,
	["sin dinero el portal no se abre"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.money = 2499
		t.eq(PortalService.use(s, fakePortal(OWNER, 2)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 1)
		t.eq(s.money, 2499)
	end,
	["el portal de otro o uno raro se rechaza"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.money = 1e9
		t.eq(PortalService.use(s, fakePortal(123, 2)), "Rejected")
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "Rejected")
		t.eq(PortalService.use(s, fakePortal(OWNER, "2")), "Rejected")
		t.eq(PortalService.use(s, Instance.new("Folder")), "Rejected")
		t.eq(PortalService.use(s, nil), "Rejected")
		t.eq(s.unlockedPit, 1)
		t.eq(s.money, 1e9)
	end,
	["romper la capa 30 del Pozo 1 abre el portal"] = function(t)
		PitService.build(SLOT, OWNER, 1, 30, 30)
		local s = cleared(PlayerState.new(OWNER))
		s.slot = SLOT
		s.pit = 1
		local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
		block:SetAttribute("HP", 1)
		local before = PitService.portal(SLOT)
		local result = MiningService.applyHit(s, block, 100)
		local portal = PitService.portal(SLOT)
		local text, tagged = portal and portal:GetAttribute("ActionText"), portal and CollectionService:HasTag(portal, "Portal")
		PitService.clear(SLOT)
		t.eq(before, nil)
		t.eq(result, "Broken")
		t.truthy(portal, "no apareció el portal")
		t.eq(text, "Abrir portal ($2,500)")
		t.eq(tagged, true)
		t.eq(PitService.portal(SLOT), nil, "el portal sigue tras limpiar")
	end,
	["PortalService.openIn solo devuelve el portal la primera vez"] = function(t)
		PitService.build(SLOT, OWNER, 1, 30, 30)
		local s = cleared(PlayerState.new(OWNER))
		s.slot = SLOT
		s.pit = 1
		local first = PortalService.openIn(s)
		local second = PortalService.openIn(s)
		PitService.clear(SLOT)
		t.truthy(first, "la primera vez debe crear el portal")
		t.eq(second, nil, "la segunda vez ya estaba abierto")
	end,
	["applyHit avisa que abrió el portal solo en el primer bloque de la capa 30"] = function(t)
		PitService.build(SLOT, OWNER, 1, 30, 30)
		local s = cleared(PlayerState.new(OWNER))
		s.slot = SLOT
		s.pit = 1
		local blocks = {}
		for _, b in workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:GetChildren() do
			if b:IsA("BasePart") then
				table.insert(blocks, b)
			end
		end
		blocks[1]:SetAttribute("HP", 1)
		blocks[2]:SetAttribute("HP", 1)
		local _, firstOpened = MiningService.applyHit(s, blocks[1], 100)
		local _, secondOpened = MiningService.applyHit(s, blocks[2], 101)
		PitService.clear(SLOT)
		t.eq(firstOpened, true)
		t.eq(secondOpened, false)
	end,
	["al fondo del Pozo 2 se abre el portal al Pozo 3"] = function(t)
		PitService.build(SLOT, OWNER, 2, 30, 30)
		local s = cleared(PlayerState.new(OWNER))
		s.slot = SLOT
		s.pit = 2
		s.tier = 2
		s.unlockedPit = 2
		local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
		block:SetAttribute("HP", 1)
		MiningService.applyHit(s, block, 100)
		local portal = PitService.portal(SLOT)
		local to = portal and portal:GetAttribute("PortalTo")
		PitService.clear(SLOT)
		t.truthy(portal, "no apareció el portal")
		t.eq(to, 3)
	end,
	["pagar el portal al Pozo 3 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[3].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 2
		s.money = price - 1
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 2)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 3)
	end,
	["al fondo del Pozo 3 se abre el portal al Pozo 4"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 3, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 3
			s.tier = 3
			s.unlockedPit = 3
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 4)
		t.eq(color, Config.Pits[4].portalColor)
	end,
	["pagar el portal al Pozo 4 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[4].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 3
		s.prestiges = 5
		s.money = price - 1
		t.eq(PortalService.use(s, fakePortal(OWNER, 4)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 3)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 4)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 4)
	end,
	["el portal al Pozo 4 pide 5 prestigios"] = function(t)
		local price = Config.Pits[4].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 3
		s.prestiges = 4
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 4)), "NeedPrestiges")
		t.eq(s.unlockedPit, 3)
		t.eq(s.money, price)
		s.prestiges = 5
		t.eq(PortalService.use(s, fakePortal(OWNER, 4)), "Unlocked")
		t.eq(s.unlockedPit, 4)
	end,
	["sin los prestigios, el portal al Pozo 4 lo dice en su texto"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 3
		s.prestiges = 2
		t.eq(PortalService.promptText(s, 4), "Necesitas 5 prestigios (tienes 2)")
		s.prestiges = 1
		t.eq(PortalService.promptText(s, 4), "Necesitas 5 prestigios (tienes 1)")
	end,
	["los portales de los Pozos 2 y 3 no piden prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.money = 1e12
		t.eq(PortalService.use(s, fakePortal(OWNER, 2)), "Unlocked")
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "Unlocked")
		t.eq(Config.Pits[2].minPrestiges, nil)
		t.eq(Config.Pits[3].minPrestiges, nil)
		t.eq(Config.Pits[4].minPrestiges, 5)
	end,
	["al fondo del Pozo 4 se abre el portal al Pozo 5"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 4, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 4
			s.tier = 4
			s.unlockedPit = 4
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 5)
		t.eq(color, Config.Pits[5].portalColor)
	end,
	["el portal al Pozo 5 pide 8 prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 4
		s.prestiges = 7
		s.money = 1e18
		t.eq(PortalService.use(s, fakePortal(OWNER, 5)), "NeedPrestiges")
		t.eq(s.unlockedPit, 4)
		t.eq(s.money, 1e18)
		t.eq(PortalService.promptText(s, 5), "Necesitas 8 prestigios (tienes 7)")
	end,
	["pagar el portal al Pozo 5 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[5].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 4
		s.prestiges = 8
		s.money = price - 1
		t.eq(PortalService.use(s, fakePortal(OWNER, 5)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 4)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 5)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 5)
	end,
	["el texto del portal al Pozo 5 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 4
		s.prestiges = 8
		local text = PortalService.promptText(s, 5)
		t.eq(text, "Abrir portal (" .. Formulas.formatMoney(Config.Pits[5].portalPrice) .. ")")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["al fondo del Pozo 5 se abre el portal al Pozo 6"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 5, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 5
			s.tier = 5
			s.unlockedPit = 5
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 6)
		t.eq(color, Config.Pits[6].portalColor)
	end,
	["el portal al Pozo 6 pide 11 prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 5
		s.prestiges = 10
		s.money = 1e18
		t.eq(PortalService.use(s, fakePortal(OWNER, 6)), "NeedPrestiges")
		t.eq(s.unlockedPit, 5)
		t.eq(s.money, 1e18)
		t.eq(PortalService.promptText(s, 6), "Necesitas 11 prestigios (tienes 10)")
	end,
	["pagar el portal al Pozo 6 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[6].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 5
		s.prestiges = 11
		s.money = price - 1
		t.eq(PortalService.use(s, fakePortal(OWNER, 6)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 5)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 6)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 6)
	end,
	["el texto del portal al Pozo 6 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 5
		s.prestiges = 11
		local text = PortalService.promptText(s, 6)
		t.eq(text, "Abrir portal ($400B)")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["al fondo del Pozo 6 se abre el portal al Pozo 7"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 6, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 6
			s.tier = 6
			s.unlockedPit = 6
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 7)
		t.eq(color, Config.Pits[7].portalColor)
	end,
	["el portal al Pozo 7 pide 14 prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 6
		s.prestiges = 13
		s.money = 1e18
		t.eq(PortalService.use(s, fakePortal(OWNER, 7)), "NeedPrestiges")
		t.eq(s.unlockedPit, 6)
		t.eq(s.money, 1e18)
		t.eq(PortalService.promptText(s, 7), "Necesitas 14 prestigios (tienes 13)")
	end,
	["pagar el portal al Pozo 7 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[7].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 6
		s.prestiges = 14
		s.money = price - 1
		t.eq(PortalService.use(s, fakePortal(OWNER, 7)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 6)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 7)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 7)
	end,
	["el texto del portal al Pozo 7 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 6
		s.prestiges = 14
		local text = PortalService.promptText(s, 7)
		t.eq(text, "Abrir portal ($15T)")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["al fondo del Pozo 7 se abre el portal al Pozo 8"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 7, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 7
			s.tier = 7
			s.unlockedPit = 7
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 8)
		t.eq(color, Config.Pits[8].portalColor)
	end,
	["el portal al Pozo 8 pide 17 prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 7
		s.prestiges = 16
		s.money = 1e18
		t.eq(PortalService.use(s, fakePortal(OWNER, 8)), "NeedPrestiges")
		t.eq(s.unlockedPit, 7)
		t.eq(s.money, 1e18)
		t.eq(PortalService.promptText(s, 8), "Necesitas 17 prestigios (tienes 16)")
	end,
	["pagar el portal al Pozo 8 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[8].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 7
		s.prestiges = 17
		s.money = price - 1
		t.eq(PortalService.use(s, fakePortal(OWNER, 8)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 7)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 8)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 8)
	end,
	["el texto del portal al Pozo 8 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 7
		s.prestiges = 17
		local text = PortalService.promptText(s, 8)
		t.eq(text, "Abrir portal ($500T)")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["al fondo del Pozo 8 se abre el portal al Pozo 9"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 8, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 8
			s.tier = 8
			s.unlockedPit = 8
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 9)
		t.eq(color, Config.Pits[9].portalColor)
	end,
	["el portal al Pozo 9 pide 20 prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 8
		s.prestiges = 19
		s.money = 1e18
		t.eq(PortalService.use(s, fakePortal(OWNER, 9)), "NeedPrestiges")
		t.eq(s.unlockedPit, 8)
		t.eq(s.money, 1e18)
		t.eq(PortalService.promptText(s, 9), "Necesitas 20 prestigios (tienes 19)")
	end,
	["pagar el portal al Pozo 9 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[9].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 8
		s.prestiges = 20
		s.money = price * 0.99 -- sobre 2^53, price - 1 == price
		t.eq(PortalService.use(s, fakePortal(OWNER, 9)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 8)
		t.eq(s.money, price * 0.99)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 9)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 9)
	end,
	["pagar el portal al Pozo 9 con dinero sobre 2^53"] = function(t)
		local price = Config.Pits[9].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 8
		s.prestiges = 20
		s.money = price + 12e15
		t.eq(PortalService.use(s, fakePortal(OWNER, 9)), "Unlocked")
		t.eq(s.unlockedPit, 9)
		t.truthy(s.money >= 0, "dinero negativo: " .. tostring(s.money))
	end,
	["el texto del portal al Pozo 9 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 8
		s.prestiges = 20
		local text = PortalService.promptText(s, 9)
		t.eq(text, "Abrir portal ($100Qa)")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["al fondo del Pozo 9 se abre el portal al Pozo 10"] = function(t)
		local to, color
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 9, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 9
			s.tier = 9
			s.unlockedPit = 9
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			MiningService.applyHit(s, block, 100)
			local portal = PitService.portal(SLOT)
			to = portal and portal:GetAttribute("PortalTo")
			color = portal and portal.Color
			PitService.clear(SLOT)
		end)
		t.eq(to, 10)
		t.eq(color, Config.Pits[10].portalColor)
	end,
	["el portal al Pozo 10 pide 23 prestigios"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 9
		s.prestiges = 22
		s.money = 1e21
		t.eq(PortalService.use(s, fakePortal(OWNER, 10)), "NeedPrestiges")
		t.eq(s.unlockedPit, 9)
		t.eq(s.money, 1e21)
		t.eq(PortalService.promptText(s, 10), "Necesitas 23 prestigios (tienes 22)")
	end,
	["pagar el portal al Pozo 10 cobra su precio y desbloquea"] = function(t)
		local price = Config.Pits[10].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 9
		s.prestiges = 23
		s.money = price * 0.99 -- sobre 2^53, price - 1 == price
		t.eq(PortalService.use(s, fakePortal(OWNER, 10)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 9)
		t.eq(s.money, price * 0.99)
		s.money = price
		t.eq(PortalService.use(s, fakePortal(OWNER, 10)), "Unlocked")
		t.eq(s.money, 0)
		t.eq(s.unlockedPit, 10)
	end,
	["pagar el portal al Pozo 10 con dinero sobre 2^63"] = function(t)
		local price = Config.Pits[10].portalPrice
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 9
		s.prestiges = 23
		s.money = price + 2e19
		t.eq(PortalService.use(s, fakePortal(OWNER, 10)), "Unlocked")
		t.eq(s.unlockedPit, 10)
		t.truthy(s.money >= 0, "dinero negativo: " .. tostring(s.money))
	end,
	["el texto del portal al Pozo 10 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 9
		s.prestiges = 23
		local text = PortalService.promptText(s, 10)
		t.eq(text, "Abrir portal ($8Qi)")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["al fondo del Pozo 10 no aparece portal"] = function(t)
		local opened, portal
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 10, 30, 30)
			local s = cleared(PlayerState.new(OWNER))
			s.slot = SLOT
			s.pit = 10
			s.tier = 10
			s.unlockedPit = 10
			local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
			block:SetAttribute("HP", 1)
			_, opened = MiningService.applyHit(s, block, 100)
			portal = PitService.portal(SLOT)
			PitService.clear(SLOT)
		end)
		t.eq(opened, false)
		t.eq(portal, nil)
	end,
	["al Pozo 11 no se abre portal aunque sobre dinero"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 10
		s.prestiges = 99
		s.money = 1e21
		t.eq(PortalService.use(s, fakePortal(OWNER, 11)), "Rejected")
		t.eq(s.unlockedPit, 10)
	end,
	["el texto del portal al Pozo 4 abrevia el precio"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 3
		s.prestiges = 5
		local text = PortalService.promptText(s, 4)
		t.eq(text, "Abrir portal ($1B)")
		t.eq(string.find(text, "e+", 1, true), nil)
	end,
	["el portal abierto al Pozo 4 usa el artículo masculino"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 4
		t.eq(PortalService.promptText(s, 4), "Ir al Núcleo Volcánico")
		t.eq(PortalService.promptText(s, 3), "Ir a la Cámara Áurea")
	end,
	["el portal de piezas simples apoya su base en el suelo y brilla"] = function(t)
		local bottom, hasLight
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 1, 30, 30)
			local portal = PitService.openPortal(SLOT, OWNER, "x")
			bottom = portal.Position.Y - portal.Size.X / 2
			local light = portal:FindFirstChildOfClass("PointLight")
			hasLight = light ~= nil and light.Color.B > light.Color.G
			PitService.clear(SLOT)
		end)
		t.near(bottom, floorTop(), 0.01, "base del portal")
		t.truthy(hasLight, "falta la luz morada")
	end,
	["el portal al Pozo 3 sale dorado (pieza simple)"] = function(t)
		local partColor, lightColor
		withPortalTemplate(nil, function()
			PitService.build(SLOT, OWNER, 2, 30, 30)
			local portal = PitService.openPortal(SLOT, OWNER, "x")
			partColor = portal.Color
			lightColor = portal:FindFirstChildOfClass("PointLight").Color
			PitService.clear(SLOT)
		end)
		t.eq(partColor, Config.Pits[3].portalColor)
		t.eq(lightColor, Config.Pits[3].portalColor)
	end,
	["el portal al Pozo 3 tiñe la SurfaceAppearance del clon y no la plantilla"] = function(t)
		local cloneColor, templateColor
		local mesh = Instance.new("MeshPart")
		mesh.Size = Vector3.new(8, 0.59, 8)
		local look = Instance.new("SurfaceAppearance")
		look.Parent = mesh
		withPortalTemplate(mesh, function()
			PitService.build(SLOT, OWNER, 2, 30, 30)
			local portal = PitService.openPortal(SLOT, OWNER, "x")
			cloneColor = portal:FindFirstChildWhichIsA("MeshPart"):FindFirstChildOfClass("SurfaceAppearance").Color
			templateColor = look.Color
			PitService.clear(SLOT)
		end)
		t.eq(cloneColor, Config.Pits[3].portalColor)
		t.eq(templateColor, Color3.new(1, 1, 1))
	end,
	["el portal del Pozo 1 sigue morado y sin teñir"] = function(t)
		local partColor, lightColor, cloneColor
		local mesh = Instance.new("MeshPart")
		mesh.Size = Vector3.new(8, 0.59, 8)
		Instance.new("SurfaceAppearance").Parent = mesh
		withPortalTemplate(mesh, function()
			PitService.build(SLOT, OWNER, 2, 30, 30)
			PitService.openPortal(SLOT, OWNER, "x")
			PitService.clear(SLOT)
			PitService.build(SLOT, OWNER, 1, 30, 30)
			local portal = PitService.openPortal(SLOT, OWNER, "x")
			partColor = portal.Color
			lightColor = portal:FindFirstChildOfClass("PointLight").Color
			cloneColor = portal:FindFirstChildWhichIsA("MeshPart"):FindFirstChildOfClass("SurfaceAppearance").Color
			PitService.clear(SLOT)
		end)
		t.eq(partColor, Color3.fromRGB(150, 90, 255))
		t.eq(lightColor, Color3.fromRGB(150, 80, 200))
		t.eq(cloneColor, Color3.new(1, 1, 1))
	end,
	["el portal importado (MeshPart) apoya su base en el suelo, en su lugar, con luz"] = function(t)
		local bottom, offX, offZ, hasLight, mat
		local mesh = Instance.new("MeshPart")
		mesh.Size = Vector3.new(8, 0.59, 8)
		mesh.Material = Enum.Material.Slate
		withPortalTemplate(mesh, function()
			PitService.build(SLOT, OWNER, 1, 30, 30)
			local portal = PitService.openPortal(SLOT, OWNER, "x")
			local placed = portal:FindFirstChildWhichIsA("MeshPart")
			local spot = PitLayout.portalSpot(SLOT, 1)
			bottom = placed.Position.Y - placed.Size.Y / 2
			offX = placed.Position.X - spot.X
			offZ = placed.Position.Z - spot.Z
			mat = placed.Material
			hasLight = portal:FindFirstChildOfClass("PointLight") ~= nil
			PitService.clear(SLOT)
		end)
		t.near(bottom, floorTop(), 0.01, "base del modelo")
		t.near(offX, 0, 0.01)
		t.near(offZ, 0, 0.01)
		t.eq(mat, Enum.Material.Slate, "cambió el material")
		t.truthy(hasLight, "falta la luz")
	end,
	["el portal importado como Model apoya su base en el suelo"] = function(t)
		local bottom
		local model = Instance.new("Model")
		local part = Instance.new("Part")
		part.Size = Vector3.new(8, 0.59, 8)
		part.Parent = model
		model.PrimaryPart = part
		withPortalTemplate(model, function()
			PitService.build(SLOT, OWNER, 1, 30, 30)
			local portal = PitService.openPortal(SLOT, OWNER, "x")
			local placed = portal:FindFirstChildWhichIsA("Model")
			local cf, size = placed:GetBoundingBox()
			bottom = cf.Position.Y - size.Y / 2
			PitService.clear(SLOT)
		end)
		t.near(bottom, floorTop(), 0.01, "base del modelo")
	end,
	["pagar un portal sube el pozo más hondo y lo marca para guardar"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit = 2
		s.money = Config.Pits[3].portalPrice
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "Unlocked")
		t.eq(s.bestPit, 3)
		t.eq(s.permDirty, true)
	end,
	["pagar un portal menor que el más hondo no lo baja"] = function(t)
		local s = cleared(PlayerState.new(OWNER))
		s.unlockedPit, s.startPit, s.bestPit = 2, 2, 5
		s.money = Config.Pits[3].portalPrice
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "Unlocked")
		t.eq(s.bestPit, 5)
		t.eq(s.permDirty, false)
	end,
	["pagar el portal pide el parkour, pasar por uno abierto no"] = function(t)
		local s = PlayerState.new(OWNER)
		s.money = 3000
		local portal = fakePortal(OWNER, 2)
		t.eq(PortalService.use(s, portal), "ParkourFirst")
		t.eq(s.money, 3000)
		t.eq(s.unlockedPit, 1)
		s.parkour[1] = 20000
		t.eq(PortalService.use(s, portal), "Unlocked")
		s.parkour[1] = nil -- un portal ya pagado no lo pide
		t.eq(PortalService.use(s, portal), "Open")
	end,
}
