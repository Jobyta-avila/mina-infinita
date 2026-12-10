local Server = game:GetService("ServerScriptService").Server
local PrestigeService = require(Server.PrestigeService)
local TravelService = require(Server.TravelService)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local PitMemory = require(Server.PitMemory)
local CRYSTALS_P2 = require(game:GetService("ReplicatedStorage").Shared.Config).Pits[2].crystals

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
		t.eq(n, CRYSTALS_P2)
		t.eq(s.crystals, CRYSTALS_P2)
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
		t.eq(s.crystals, 4 + CRYSTALS_P2)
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
	["la Mochila de cristal agranda la mochila al comprarla y tras prestigiar"] = function(t)
		local s = PlayerState.new(8012)
		s.crystals = 25
		t.eq(PrestigeService.buyPerk(s, "Mochila"), true)
		t.eq(s.backpack.capacity, 24)
		local b = bigRound(8013)
		b.perks.Mochila = 5
		PrestigeService.prestige(b)
		t.eq(b.backpack.capacity, 40)
	end,
	["el Minado automático se compra una sola vez"] = function(t)
		local s = PlayerState.new(8014)
		s.crystals = 400
		t.eq(PrestigeService.buyPerk(s, "Auto"), true)
		t.eq(s.crystals, 250)
		local ok, reason = PrestigeService.buyPerk(s, "Auto")
		t.eq(ok, false)
		t.eq(reason, "MaxLevel")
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
	["con el Pozo 4 abierto el prestigio da los Cristales del Pozo 4"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local s = bigRound(8090)
		s.unlockedPit = 4
		local n = PrestigeService.prestige(s)
		t.eq(n, Config.Pits[4].crystals)
		t.eq(s.crystals, Config.Pits[4].crystals)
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
	["empezando en el Pozo 5 hay que llegar al fondo para prestigiar"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local s = PlayerState.new(15)
		s.startPit, s.bestPit = 5, 5
		PlayerState.applyStart(s)
		local gained, reason = PrestigeService.prestige(s)
		t.eq(gained, nil)
		t.eq(reason, "NeedBottom")
		s.deepest[5] = Config.Pit.Layers
		s.money = 123
		gained = PrestigeService.prestige(s)
		t.eq(gained, Config.Pits[5].crystals)
		t.eq(s.unlockedPit, 5)
		t.truthy(s.tier >= Config.Pits[5].minTier, "pico del Pozo 5")
		t.eq(s.money, Config.Pits[5].startMoney)
		t.eq(s.deepest[5], nil)
	end,
	["los desbloqueos se compran en orden y hay que haber llegado"] = function(t)
		local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
		local s = PlayerState.new(16)
		s.saveEnabled = true
		s.bestPit = 3
		s.crystals = 1000
		t.eq(PrestigeService.buyStart(s), true)
		t.eq(s.startPit, 2)
		t.eq(s.crystals, 1000 - Formulas.unlockCost(2))
		t.eq(s.permDirty, true)
		t.eq(s.unlockedPit, 1, "la ronda en curso no cambia")
		t.eq(PrestigeService.buyStart(s), true)
		t.eq(s.startPit, 3)
		local ok, reason = PrestigeService.buyStart(s)
		t.eq(ok, false)
		t.eq(reason, "NotReached")
		t.eq(s.startPit, 3)
	end,
	["sin Cristales, al máximo o cargando no se compra el desbloqueo"] = function(t)
		local s = PlayerState.new(17)
		s.saveEnabled = true
		s.bestPit = 5
		s.crystals = 1
		local ok, reason = PrestigeService.buyStart(s)
		t.eq(ok, false)
		t.eq(reason, "NotEnoughCrystals")
		t.eq(s.startPit, 1)
		t.eq(s.crystals, 1)
		s.crystals = 99999
		s.startPit, s.bestPit = 10, 10
		ok, reason = PrestigeService.buyStart(s)
		t.eq(reason, "MaxLevel")
		t.eq(s.crystals, 99999)
		local loading = PlayerState.new(18)
		loading.bestPit = 3
		loading.crystals = 1000
		ok, reason = PrestigeService.buyStart(loading)
		t.eq(ok, false)
		t.eq(reason, "Loading")
	end,
}
