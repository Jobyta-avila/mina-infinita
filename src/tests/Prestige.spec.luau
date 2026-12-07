local Server = game:GetService("ServerScriptService").Server
local PrestigeService = require(Server.PrestigeService)
local TravelService = require(Server.TravelService)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local PitMemory = require(Server.PitMemory)

local function fakePlayer(): (any, Model)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = model
	model.PrimaryPart = root
	local player = {
		Character = model,
		SetAttribute = function() end,
		RequestStreamAroundAsync = function() end,
	}
	return player, model
end

-- Una ronda avanzada: lista para prestigiar desde el spawn.
local function bigRound(userId: number): PlayerState.State
	local s = PlayerState.new(userId)
	s.money = 5000
	s.levels.Power = 3
	s.levels.Capacity = 2
	s.tier = 2
	s.unlockedPit = 2
	s.deepest = { [1] = 30, [2] = 4 }
	s.roundEarned = 10000
	s.backpack.used = 3
	s.backpack.counts = { Roca = 3 }
	return s
end

return {
	["sin Pozo 2 no se prestigia"] = function(t)
		local s = PlayerState.new(8001)
		s.unlockedPit = 1
		s.money = 500
		local n, reason = PrestigeService.prestige(s)
		t.eq(n, nil)
		t.eq(reason, "NotReady")
		t.eq(s.money, 500)
		t.eq(s.crystals, 0)
		t.eq(s.prestiges, 0)
	end,
	["dentro de un pozo no se prestigia"] = function(t)
		local s = PlayerState.new(8002)
		s.unlockedPit = 2
		s.pit = 1
		local n, reason = PrestigeService.prestige(s)
		t.eq(n, nil)
		t.eq(reason, "NotAtSpawn")
	end,
	["en un viaje no se prestigia"] = function(t)
		local s = PlayerState.new(8003)
		s.unlockedPit = 2
		s.travelling = true
		local n, reason = PrestigeService.prestige(s)
		t.eq(n, nil)
		t.eq(reason, "Busy")
	end,
	["prestigiar reinicia la ronda"] = function(t)
		local s = bigRound(8004)
		local n = PrestigeService.prestige(s)
		t.eq(n, 6)
		t.eq(s.crystals, 6)
		t.eq(s.money, 0)
		t.eq(s.levels.Power, 0)
		t.eq(s.tier, 1)
		t.eq(s.unlockedPit, 1)
		t.eq(next(s.deepest), nil)
		t.eq(s.roundEarned, 0)
		t.eq(s.backpack.used, 0)
		t.eq(s.backpack.capacity, 20)
		t.eq(s.prestiges, 1)
		t.eq(s.permDirty, true)
	end,
	["prestigiar conserva lo permanente"] = function(t)
		local s = bigRound(8005)
		s.crystals = 4
		s.perks.Fuerza = 1
		s.perks.Capital = 2
		s.prestiges = 2
		PrestigeService.prestige(s)
		t.eq(s.crystals, 10)
		t.eq(s.perks.Fuerza, 1)
		t.eq(s.prestiges, 3)
		t.eq(s.money, 1000)
	end,
	["después de prestigiar, las reliquias y el título equipado siguen"] = function(t)
		local s = bigRound(8005)
		s.relics = { Relic_P01_1 = true }
		s.titles = { Title_P01 = true }
		s.equippedTitle = "Title_P01"
		s.museum = { Mon_P01 = { Roca = 350, Cobre = 180, Hierro = 50 }, Mon_P02 = { Cuarzo = 10 } }
		PrestigeService.prestige(s)
		t.eq(s.museum.Mon_P01.Hierro, 50)
		t.eq(s.museum.Mon_P02.Cuarzo, 10)
		t.eq(s.relics.Relic_P01_1, true)
		t.eq(s.titles.Title_P01, true)
		t.eq(s.equippedTitle, "Title_P01")
	end,
	["el segundo prestigio seguido se rechaza"] = function(t)
		local s = bigRound(8006)
		PrestigeService.prestige(s)
		local before = s.crystals
		local n, reason = PrestigeService.prestige(s)
		t.eq(n, nil)
		t.eq(reason, "NotReady")
		t.eq(s.crystals, before)
	end,
	["después del prestigio el pozo está nuevo"] = function(t)
		local player, model = fakePlayer()
		local s = bigRound(8007)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		PitMemory.record(PitService.memoryOf(slot) :: PitMemory.Memory, 1, 1, 1, 0)
		TravelService.toSpawn(player, s)
		local n = PrestigeService.prestige(s)
		local empty = next(s.memory) == nil
		local count = PitService.blockCount(slot)
		model:Destroy()
		PitService.freeSlot(slot)
		t.truthy(n ~= nil, "prestigió")
		t.eq(empty, true)
		t.eq(count, 0)
	end,
	["comprar una mejora permanente"] = function(t)
		local s = PlayerState.new(8008)
		s.crystals = 3
		local ok = PrestigeService.buyPerk(s, "Fuerza")
		t.eq(ok, true)
		t.eq(s.perks.Fuerza, 1)
		t.eq(s.crystals, 0)
		t.eq(s.permDirty, true)
	end,
	["sin Cristales no compra"] = function(t)
		local s = PlayerState.new(8009)
		s.crystals = 2
		local ok, reason = PrestigeService.buyPerk(s, "Fuerza")
		t.eq(ok, false)
		t.eq(reason, "NotEnoughCrystals")
		t.eq(s.crystals, 2)
		t.eq(s.perks.Fuerza, 0)
		t.eq(s.permDirty, false)
	end,
	["mejora permanente al máximo"] = function(t)
		local s = PlayerState.new(8010)
		s.perks.Capital = 10
		s.crystals = 1000
		local ok, reason = PrestigeService.buyPerk(s, "Capital")
		t.eq(ok, false)
		t.eq(reason, "MaxLevel")
		t.eq(s.crystals, 1000)
	end,
	["mejora permanente inventada"] = function(t)
		local s = PlayerState.new(8011)
		s.crystals = 1000
		local ok, reason = PrestigeService.buyPerk(s, "Hack")
		t.eq(ok, false)
		t.eq(reason, "UnknownPerk")
		local ok2, reason2 = PrestigeService.buyPerk(s, 5)
		t.eq(ok2, false)
		t.eq(reason2, "UnknownPerk")
	end,
	["la confirmación del prestigio ignora un doble clic rápido"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		t.eq(Config.Prestige.ConfirmMinSeconds, 0.4)
		t.truthy(Config.Prestige.ConfirmMinSeconds < Config.Prestige.ConfirmSeconds, "el mínimo cabe en la ventana")
	end,
	["con unlockedPit = 3 se suman PerPit × 2 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 3), Config.Prestige.PerPit * 2)
	end,
	["con unlockedPit = 4 se suman PerPit × 3 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 4), Config.Prestige.PerPit * 3)
	end,
	["con unlockedPit = 5 se suman PerPit × 4 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 5), Config.Prestige.PerPit * 4)
	end,
	["con unlockedPit = 6 se suman PerPit × 5 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 6), Config.Prestige.PerPit * 5)
	end,
	["con unlockedPit = 7 se suman PerPit × 6 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 7), Config.Prestige.PerPit * 6)
		t.eq(Formulas.crystalsFor(0, 8), Config.Prestige.PerPit * 7)
	end,
	["con unlockedPit = 9 se suman PerPit × 8 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 9), Config.Prestige.PerPit * 8)
	end,
	["con unlockedPit = 10 se suman PerPit × 9 Cristales"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		t.eq(Formulas.crystalsFor(0, 10), Config.Prestige.PerPit * 9)
	end,
	["el desglose del panel suma los Cristales del prestigio"] = function(t)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Config = require(ReplicatedStorage.Shared.Config)
		local Formulas = require(ReplicatedStorage.Shared.Formulas)
		for _, case in { { 0, 1 }, { 4000, 2 }, { 250000, 4 } } do
			local earned, pit = case[1], case[2]
			local fromMoney = Formulas.crystalsFor(earned, 1)
			local fromPits = Config.Prestige.PerPit * (pit - 1)
			t.eq(fromMoney + fromPits, Formulas.crystalsFor(earned, pit))
		end
	end,
	["prestigiar cierra los cofres"] = function(t)
		local s = PlayerState.new(8100)
		s.unlockedPit = 2
		s.chestsClaimed[1] = true
		PrestigeService.prestige(s)
		t.eq(s.chestsClaimed[1], nil)
	end,
	["prestigiar quita la lámpara"] = function(t)
		local s = bigRound(8101)
		s.hasLamp = true
		s.lampOn = false
		local gained = PrestigeService.prestige(s)
		t.truthy(gained ~= nil, "no prestigió")
		t.eq(s.hasLamp, false)
		t.eq(s.lampOn, true, "la próxima lámpara se compra encendida")
	end,
}
