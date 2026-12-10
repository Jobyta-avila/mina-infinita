local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local DailyReward = require(Shared.DailyReward)
local DailyService = require(Server.DailyService)
local AdminService = require(Server.AdminService)
local PlayerState = require(Server.PlayerState)
local SaveService = require(Server.SaveService)

local DAY = 86400
local TODAY = 20430 -- un día cualquiera (días desde 1970)

local function loaded(id: number)
	local s = PlayerState.new(id)
	s.saveEnabled = true
	return s
end

return {
	["el día cambia a medianoche UTC"] = function(t)
		t.eq(DailyReward.dayOf(TODAY * DAY), TODAY)
		t.eq(DailyReward.dayOf(TODAY * DAY + DAY - 1), TODAY)
		t.eq(DailyReward.dayOf((TODAY + 1) * DAY), TODAY + 1)
	end,
	["la racha sube, se corta al faltar un día y vuelve a empezar tras el 7"] = function(t)
		t.eq(DailyReward.nextDay(0, 0, TODAY), 1) -- nunca reclamó
		t.eq(DailyReward.nextDay(TODAY, 3, TODAY), nil) -- ya reclamó hoy
		t.eq(DailyReward.nextDay(TODAY - 1, 3, TODAY), 4)
		t.eq(DailyReward.nextDay(TODAY - 2, 3, TODAY), 1)
		t.eq(DailyReward.nextDay(TODAY - 1, 7, TODAY), 1)
	end,
	["premios: 5, 5, 10, 10, 15, 15 y 40"] = function(t)
		local total = 0
		for day = 1, 7 do
			total += DailyReward.reward(day)
		end
		t.eq(DailyReward.reward(1), 5)
		t.eq(DailyReward.reward(7), 40)
		t.eq(total, 100)
	end,
	["reclamar suma Cristales una vez por día"] = function(t)
		local s = loaded(9101)
		local ok, day = DailyService.claim(s, TODAY * DAY + 100)
		t.eq(ok, true)
		t.eq(day, 1)
		t.eq(s.crystals, 5)
		t.eq(s.dailyLast, TODAY)
		t.eq(s.dailyStreak, 1)
		t.eq(s.permDirty, true)
		local again, reason = DailyService.claim(s, TODAY * DAY + 200)
		t.eq(again, false)
		t.eq(reason, "DailyClaimed")
		t.eq(s.crystals, 5)
		t.eq(DailyService.claim(s, (TODAY + 1) * DAY), true)
		t.eq(s.dailyStreak, 2)
		t.eq(s.crystals, 10)
	end,
	["mientras carga el guardado no se reclama (la carga lo pisaría)"] = function(t)
		local s = PlayerState.new(9102)
		local ok, reason = DailyService.claim(s, TODAY * DAY)
		t.eq(ok, false)
		t.eq(reason, "Loading")
		t.eq(s.crystals, 0)
	end,
	["Día +1 de admin: solo en modo prueba y al apagar vuelve la racha"] = function(t)
		local s = loaded(9103)
		DailyService.claim(s, TODAY * DAY)
		t.eq(AdminService.nextDay(s), false)
		AdminService.enable(s)
		t.eq(AdminService.nextDay(s), true)
		t.eq(DailyService.claim(s, TODAY * DAY + 50), true)
		t.eq(s.dailyStreak, 2)
		AdminService.disable(s)
		t.eq(s.dailyLast, TODAY)
		t.eq(s.dailyStreak, 1)
		t.eq(s.crystals, 5)
	end,
	["la racha se guarda y se limpia al cargar"] = function(t)
		local clean = SaveService.clean({ dailyLast = TODAY, dailyStreak = 9 })
		t.eq(clean.dailyLast, TODAY)
		t.eq(clean.dailyStreak, 7)
		local empty = SaveService.clean({})
		t.eq(empty.dailyLast, 0)
		t.eq(empty.dailyStreak, 0)
		local s = loaded(9104)
		s.dailyLast, s.dailyStreak = TODAY, 4
		local snap = SaveService.snapshot(s)
		t.eq(snap.dailyLast, TODAY)
		t.eq(snap.dailyStreak, 4)
	end,
}
