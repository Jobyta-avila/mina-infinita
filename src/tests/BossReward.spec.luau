-- Lo que se gana al vencer a un jefe: sala, cofre, portal, atajo, guardado, récord y mascota.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = game:GetService("ServerScriptService").Server
local Shared = ReplicatedStorage.Shared
local AdminService = require(Server.AdminService)
local ChestService = require(Server.ChestService)
local LeaderboardService = require(Server.LeaderboardService)
local ParkourService = require(Server.ParkourService)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local PortalService = require(Server.PortalService)
local PrestigeService = require(Server.PrestigeService)
local SaveService = require(Server.SaveService)
local TravelService = require(Server.TravelService)
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local PitLayout = require(Shared.PitLayout)

local PIT = 5
local SLOT = Config.Pit.MaxSlots
local OWNER = 77

local function newState()
	local s = PlayerState.new(OWNER)
	s.slot = SLOT
	s.pit = PIT
	s.unlockedPit = PIT
	s.bestPit = PIT
	s.tier = 5
	s.prestiges = 11
	s.saveEnabled = true
	return s
end

local function withPit(fn)
	PitService.build(SLOT, OWNER, PIT, 30, 30)
	local ok, err = pcall(fn, workspace.Pits["Slot_" .. SLOT])
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

return {
	onlyPitFiveHasBoss = function(t)
		for pit in Config.Pits do
			t.eq(BossConfig.forPit(pit) ~= nil, pit == PIT, "pozo " .. pit)
		end
		t.eq(BossConfig.forPit("5"), nil)
		t.eq(BossConfig.timeMetric(5), "Boss_P5")
		t.eq(BossConfig.timeMetric(2), "Parkour_P2")
	end,
	roomReplacesParkour = function(t)
		withPit(function(root)
			local arena = ParkourService.arenaOf(SLOT)
			t.truthy(arena, "hay arena")
			t.eq(ParkourService.runFor(SLOT), nil, "sin intento de parkour")
			t.eq(ParkourService.pitOf(SLOT), PIT)
			t.near((arena.ledge - PitLayout.startStand(SLOT)).Magnitude, 0, 0.01, "la repisa queda bajo el pozo")
			local meta = root.Parkour.Meta
			t.near((meta.Position + Vector3.new(0, meta.Size.Y / 2, 0) - PitLayout.finishCenter(SLOT, PIT)).Magnitude, 0, 0.01, "balcón")
			local chest = root.Cofre.Base
			t.truthy((chest.Position - PitLayout.finishCenter(SLOT, PIT)).Magnitude < 14, "cofre en el balcón")
			t.truthy(root.Parkour:FindFirstChild("Atajo") and root.Parkour:FindFirstChild("Reinicio"))
		end)
		t.eq(ParkourService.arenaOf(SLOT), nil, "al borrar el pozo se va la arena")
	end,
	otherPitsKeepParkour = function(t)
		PitService.build(SLOT, OWNER, 1, 30, 30)
		local arena, run = ParkourService.arenaOf(SLOT), ParkourService.runFor(SLOT)
		PitService.clear(SLOT)
		t.eq(arena, nil)
		t.truthy(run)
	end,
	passedByBossOrOldParkour = function(t)
		local s = newState()
		t.eq(PlayerState.passed(s, PIT), false)
		s.boss[PIT] = 90000
		t.eq(PlayerState.passed(s, PIT), true)
		s.boss[PIT] = nil
		s.parkour[PIT] = 50000
		t.eq(PlayerState.passed(s, PIT), true, "quien ya pasó el parkour conserva el acceso")
		t.eq(PlayerState.passed(s, 4), false)
	end,
	chestNeedsWin = function(t)
		withPit(function(root)
			local s = newState()
			local chest = root.Cofre.Base
			local ok, why = ChestService.claim(s, chest, chest.Position)
			t.eq(ok, false)
			t.eq(why, "BossFirst")
			t.eq(s.tier, 5)
			s.boss[PIT] = 90000
			t.eq(ChestService.claim(s, chest, chest.Position), true)
			t.eq(s.tier, 6)
			local again, reason = ChestService.claim(s, chest, chest.Position)
			t.eq(again, false)
			t.eq(reason, "AlreadyClaimed")
		end)
	end,
	portalNeedsWinAndPrestiges = function(t)
		withPit(function()
			local s = newState()
			local portal = PortalService.openIn(s)
			t.truthy(portal)
			t.eq(PortalService.use(s, portal), "BossFirst")
			s.boss[PIT] = 90000
			s.prestiges = 10
			t.eq(PortalService.use(s, portal), "NeedPrestiges")
			s.prestiges = 11
			t.eq(PortalService.use(s, portal), "Unlocked")
		end)
	end,
	shortcutNeedsWin = function(t)
		withPit(function(root)
			local s = newState()
			local target, why = ParkourService.shortcutTarget(s, root.Parkour.Atajo)
			t.eq(target, nil)
			t.eq(why, "Locked")
			s.boss[PIT] = 90000
			t.eq(ParkourService.shortcutTarget(s, root.Parkour.Atajo), PitLayout.finishStand(SLOT, PIT))
		end)
	end,
	recordKeepsBest = function(t)
		local s = newState()
		s.parkour[PIT] = 40000
		local first, best = ParkourService.record(s, PIT, 90000)
		t.eq(first, true)
		t.eq(best, true)
		first, best = ParkourService.record(s, PIT, 95000)
		t.eq(first, false)
		t.eq(best, false)
		first, best = ParkourService.record(s, PIT, 80000)
		t.eq(first, false)
		t.eq(best, true)
		t.eq(s.boss[PIT], 80000)
		t.eq(s.parkour[PIT], 40000, "el tiempo del parkour viejo no se toca")
		t.eq(s.permDirty, true)
	end,
	savedAndLoaded = function(t)
		local s = newState()
		s.boss[PIT] = 80000
		s.parkour[PIT] = 40000
		local snap = SaveService.snapshot(s)
		t.eq(snap.boss["5"], 80000)
		local store = { data = snap }
		function store:GetAsync()
			return self.data
		end
		function store:UpdateAsync(_, fn)
			local new = fn(self.data)
			if new ~= nil then
				self.data = new
			end
			return new
		end
		local loaded = PlayerState.new(OWNER)
		t.eq(SaveService.loadInto(store, loaded, function() end), true)
		t.eq(loaded.boss[PIT], 80000)
		t.eq(loaded.parkour[PIT], 40000)
		t.eq(next(SaveService.clean({}).boss), nil, "un perfil viejo carga sin jefes")
		t.eq(next(SaveService.clean({ boss = { ["5"] = -1, x = 3, ["99"] = 5 } }).boss), nil)
	end,
	prestigeKeepsWin = function(t)
		local s = newState()
		s.boss[PIT] = 80000
		s.deepest[PIT] = Config.Pit.Layers
		s.pit = nil
		t.truthy(PrestigeService.prestige(s))
		t.eq(s.boss[PIT], 80000)
		t.eq(TravelService.finishedThisRound(s, PIT), false, "en la ronda nueva vuelve a la repisa")
	end,
	testModeRestores = function(t)
		local s = newState()
		AdminService.enable(s)
		s.boss[PIT] = 1000
		AdminService.disable(s)
		t.eq(s.boss[PIT], nil)
	end,
	ownBoard = function(t)
		local s = newState()
		s.parkour[PIT] = 40000
		s.parkour[2] = 30000
		local stats = LeaderboardService.stats(s)
		t.eq(stats.Boss_P5, nil)
		t.eq(stats.Parkour_P5, nil, "el récord viejo ya no se sube")
		t.eq(stats.Parkour_P2, 30000)
		s.boss[PIT] = 80000
		t.eq(LeaderboardService.stats(s).Boss_P5, 80000)
	end,
	petOnlyFromBoss = function(t)
		t.eq(Cosmetics.owned(50, 10, {}, nil, {}).Pet_MiniBrumito, nil)
		t.eq(Cosmetics.owned(0, 5, {}, nil, { [5] = 80000 }).Pet_MiniBrumito, true)
		t.eq(Cosmetics.lockText("Pet_MiniBrumito"), "Vence a Brumito en el Pozo 5")
	end,
	rewardGivesPetOnce = function(t)
		local CosmeticService = require(Server.CosmeticService)
		local s = newState()
		t.eq(CosmeticService.wearNewPet(s, "Pet_MiniBrumito"), false, "sin vencerlo no")
		s.boss[PIT] = 80000
		t.eq(CosmeticService.wearNewPet(s, "Pet_MiniBrumito"), true)
		t.eq(s.equippedPet, "Pet_MiniBrumito")
		s.equippedPet = "Pet_Mole"
		t.eq(CosmeticService.wearNewPet(s, "Pet_MiniBrumito"), false, "no quita la que lleva")
		t.eq(s.equippedPet, "Pet_Mole")
	end,
}
