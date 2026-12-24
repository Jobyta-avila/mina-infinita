local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = game:GetService("ServerScriptService").Server
local AdminService = require(Server.AdminService)
local PlayerState = require(Server.PlayerState)
local PitMemory = require(Server.PitMemory)
local PrestigeService = require(Server.PrestigeService)
local Config = require(ReplicatedStorage.Shared.Config)

-- Un jugador cuyo perfil ya terminó de cargar.
local function loaded(): PlayerState.State
	local s = PlayerState.new(1)
	s.saveEnabled = true
	return s
end

-- Un jugador a media ronda, con algo de todo.
local function midRound(): PlayerState.State
	local s = loaded()
	s.money = 777
	s.levels.Power = 3
	s.deepest[1] = 12
	s.chestsClaimed[1] = true
	s.hasLamp = true
	s.lampOn = false
	s.crystals = 5
	s.perks.Fuerza = 2
	s.prestiges = 1
	s.roundEarned = 900
	s.permDirty = true
	PitMemory.record(PitMemory.forPit(s.memory, 1), 3, 2, 4, 0)
	return s
end

return {
	["prender desbloquea pozos, tier y fondos"] = function(t)
		local s = loaded()
		t.eq(AdminService.enable(s), true)
		t.eq(s.unlockedPit, 10)
		t.eq(s.tier, #Config.Tiers)
		t.eq(s.tier, 10)
		t.eq(s.deepest[1], Config.Pit.Layers)
		t.eq(s.deepest[2], Config.Pit.Layers)
		t.eq(s.deepest[3], Config.Pit.Layers)
		t.eq(s.deepest[4], Config.Pit.Layers)
		t.eq(s.deepest[5], Config.Pit.Layers)
		t.eq(s.deepest[6], Config.Pit.Layers)
		t.eq(s.deepest[7], Config.Pit.Layers)
		t.eq(s.deepest[8], Config.Pit.Layers)
		t.eq(s.deepest[9], Config.Pit.Layers)
		t.eq(s.deepest[10], Config.Pit.Layers)
		t.eq(s.deepest[11], nil)
		t.eq(s.testMode, true)
	end,
	["prender mientras el perfil carga se rechaza"] = function(t)
		local s = PlayerState.new(1) -- ni cargado ni con la carga fallida
		local ok, reason = AdminService.enable(s)
		t.eq(ok, false)
		t.eq(reason, "Loading")
		t.eq(s.testMode, false)
		t.eq(s.testSnapshot, nil)
	end,
	["con la carga fallida se puede prender"] = function(t)
		local s = PlayerState.new(1)
		s.loadFailed = true
		t.eq(AdminService.enable(s), true)
	end,
	["prender dos veces se rechaza"] = function(t)
		local s = loaded()
		AdminService.enable(s)
		local ok, reason = AdminService.enable(s)
		t.eq(ok, false)
		t.eq(reason, "AlreadyOn")
	end,
	["prender durante un viaje se rechaza"] = function(t)
		local s = loaded()
		s.travelling = true
		local ok, reason = AdminService.enable(s)
		t.eq(ok, false)
		t.eq(reason, "Busy")
		t.eq(s.testMode, false)
		t.eq(s.unlockedPit, 1)
	end,
	["apagar restaura el estado de antes"] = function(t)
		local s = midRound()
		s.fragments[1] = 3000
		AdminService.enable(s)
		s.money = 1
		s.levels.Power = 50
		s.fragments[1] = 9000
		s.deepest[1] = 30
		s.chestsClaimed[2] = true
		PitMemory.record(PitMemory.forPit(s.memory, 1), 5, 1, 1, 0)
		PitMemory.record(PitMemory.forPit(s.memory, 1), 3, 2, 4, 99)
		t.eq(AdminService.disable(s), true)
		t.eq(s.money, 777)
		t.eq(s.levels.Power, 3)
		t.eq(s.fragments[1], 3000)
		t.eq(s.unlockedPit, 1)
		t.eq(s.tier, 1)
		t.eq(s.deepest[1], 12)
		t.eq(s.deepest[2], nil)
		t.eq(s.chestsClaimed[1], true)
		t.eq(s.chestsClaimed[2], nil)
		t.eq(s.hasLamp, true)
		t.eq(s.lampOn, false)
		t.eq(s.crystals, 5)
		t.eq(s.perks.Fuerza, 2)
		t.eq(s.prestiges, 1)
		t.eq(s.roundEarned, 900)
		t.eq(s.permDirty, true)
		t.eq(PitMemory.hpAt(PitMemory.forPit(s.memory, 1), 3, 2, 4), 0)
		t.eq(PitMemory.hpAt(PitMemory.forPit(s.memory, 1), 5, 1, 1), nil)
		t.eq(s.testMode, false)
		t.eq(s.testSnapshot, nil)
	end,
	["prestigiar en modo prueba y apagar devuelve Cristales y prestigios"] = function(t)
		local s = midRound()
		AdminService.enable(s)
		AdminService.addMoney(s)
		local gained = PrestigeService.prestige(s)
		t.truthy(gained ~= nil, "prestigió")
		PrestigeService.buyPerk(s, "Capital")
		AdminService.disable(s)
		t.eq(s.crystals, 5)
		t.eq(s.perks.Capital, 0)
		t.eq(s.prestiges, 1)
		t.eq(s.permDirty, true)
	end,
	["apagar el modo prueba restaura reliquias y título"] = function(t)
		local s = midRound()
		AdminService.enable(s)
		s.relics.Relic_P02_1 = true
		s.titles.Title_P02 = true
		s.equippedTitle = "Title_P02"
		AdminService.disable(s)
		t.eq(s.relics.Relic_P02_1, nil)
		t.eq(s.titles.Title_P02, nil)
		t.eq(s.equippedTitle, "")
	end,
	["apagar el modo prueba restaura profundidad y bloques"] = function(t)
		local s = midRound()
		s.maxDepth = 12
		s.blocksMined = 30
		AdminService.enable(s)
		s.maxDepth = 300
		s.blocksMined = 9999
		AdminService.disable(s)
		t.eq(s.maxDepth, 12)
		t.eq(s.blocksMined, 30)
	end,
	["la copia no cambia al jugar en modo prueba"] = function(t)
		local s = midRound()
		AdminService.enable(s)
		s.levels.Power = 99
		s.perks.Fuerza = 9
		t.eq(s.testSnapshot.levels.Power, 3)
		t.eq(s.testSnapshot.perks.Fuerza, 2)
	end,
	["dinero sin modo prueba se rechaza"] = function(t)
		local s = loaded()
		local ok, reason = AdminService.addMoney(s)
		t.eq(ok, false)
		t.eq(reason, "NotOn")
		t.eq(s.money, 0)
	end,
	["dinero suma MoneyStep a dinero y ronda"] = function(t)
		local s = loaded()
		AdminService.enable(s)
		t.eq(AdminService.addMoney(s), true)
		t.eq(s.money, Config.Admin.MoneyStep)
		t.eq(s.roundEarned, Config.Admin.MoneyStep)
	end,
	["cristales de prueba: solo en modo prueba y al apagar vuelven los de antes"] = function(t)
		local s = loaded()
		t.eq(AdminService.addCrystals(s), false)
		AdminService.enable(s)
		t.eq(AdminService.addCrystals(s), true)
		t.eq(s.crystals, Config.Admin.CrystalStep)
		AdminService.disable(s)
		t.eq(s.crystals, 0)
	end,
	["apagar sin prender se rechaza"] = function(t)
		local s = loaded()
		local ok, reason = AdminService.disable(s)
		t.eq(ok, false)
		t.eq(reason, "NotOn")
	end,
	["el modo prueba llega a todos los pozos y al apagar restaura inicio y más hondo"] = function(t)
		local s = midRound()
		s.startPit, s.bestPit = 2, 3
		AdminService.enable(s)
		t.eq(s.bestPit, 10)
		s.startPit = 6
		AdminService.disable(s)
		t.eq(s.startPit, 2)
		t.eq(s.bestPit, 3)
	end,
	["apagar el modo prueba restaura lo puesto del stand"] = function(t)
		local s = midRound()
		s.equippedHat = "Acc_Hat_ClassicMiner"
		AdminService.enable(s)
		s.equippedHat, s.equippedBack = "Acc_Hat_CrystalCrown", "Acc_Backpack_Explorer"
		AdminService.disable(s)
		t.eq(s.equippedHat, "Acc_Hat_ClassicMiner")
		t.eq(s.equippedBack, "")
	end,
	["apagar el modo prueba borra los parkour vencidos en prueba"] = function(t)
		local s = midRound()
		s.parkour = { [2] = 50000 }
		AdminService.enable(s)
		s.parkour[1] = 9149
		s.parkour[2] = 30000
		AdminService.disable(s)
		t.eq(s.parkour[1], nil)
		t.eq(s.parkour[2], 50000)
	end,
	["apagar el modo prueba olvida la opinión pedida en prueba"] = function(t)
		local s = midRound()
		AdminService.enable(s)
		s.feedbackAsked = true
		AdminService.disable(s)
		t.eq(s.feedbackAsked, false)
	end,
}
