local Server = game:GetService("ServerScriptService").Server
local LeaderboardService = require(Server.LeaderboardService)
local PlayerState = require(Server.PlayerState)
local MuseumConfig = require(game:GetService("ReplicatedStorage").Shared.MuseumConfig)

local function noWait() end

-- OrderedDataStore falso: guarda en una tabla, cuenta escrituras y falla las primeras N llamadas.
local function fakeOrdered(failFirst: number?)
	local store = { data = {}, sets = 0, failsLeft = failFirst or 0 }
	function store:SetAsync(key: string, value: number)
		if self.failsLeft > 0 then
			self.failsLeft -= 1
			error("falla")
		end
		self.sets += 1
		self.data[key] = value
	end
	function store:GetSortedAsync(ascending: boolean, pageSize: number)
		if self.failsLeft > 0 then
			self.failsLeft -= 1
			error("falla")
		end
		local rows = {}
		for key, value in self.data do
			table.insert(rows, { key = key, value = value })
		end
		table.sort(rows, function(a, b)
			return if ascending then a.value < b.value else a.value > b.value
		end)
		local page = {}
		for i = 1, math.min(pageSize, #rows) do
			page[i] = rows[i]
		end
		return {
			GetCurrentPage = function()
				return page
			end,
		}
	end
	return store
end

local function stores(failFirst: number?)
	local all = {}
	for _, metric in { "Prestiges", "MaxDepthScore", "BlocksMinedTotal", "RelicsFound", "MonumentsBuilt" } do
		all[metric] = fakeOrdered(failFirst)
	end
	return all
end

local function loaded(): PlayerState.State
	local s = PlayerState.new(7)
	s.saveEnabled = true
	return s
end

return {
	["las métricas salen del estado"] = function(t)
		local s = loaded()
		s.prestiges = 2
		s.relics = { A = true, B = true, C = true }
		local first = MuseumConfig.Monuments[1]
		local done = {}
		for _, ing in first.recipe do
			done[ing.ore] = ing.amount
		end
		s.museum = { [first.id] = done, [MuseumConfig.Monuments[2].id] = { Cuarzo = 1 } }
		s.maxDepth = 40
		s.blocksMined = 9
		local m = LeaderboardService.stats(s)
		t.eq(m.Prestiges, 2)
		t.eq(m.RelicsFound, 3)
		t.eq(m.MonumentsBuilt, 1)
		t.eq(m.MaxDepthScore, 40)
		t.eq(m.BlocksMinedTotal, 9)
	end,
	["subir escribe solo lo que cambió"] = function(t)
		local all = stores()
		local s = loaded()
		s.blocksMined = 5
		local last = {}
		t.eq(LeaderboardService.push(all, s, last, noWait), true)
		t.eq(all.BlocksMinedTotal.data.u_7, 5)
		t.eq(all.Prestiges.data.u_7, 0)
		t.eq(LeaderboardService.push(all, s, last, noWait), true)
		t.eq(all.BlocksMinedTotal.sets, 1, "sin cambios no se vuelve a escribir")
		s.blocksMined = 6
		LeaderboardService.push(all, s, last, noWait)
		t.eq(all.BlocksMinedTotal.sets, 2)
		t.eq(all.Prestiges.sets, 1)
	end,
	["no se sube en modo prueba ni sin cargar"] = function(t)
		local all = stores()
		local s = loaded()
		s.testMode = true
		t.eq(LeaderboardService.push(all, s, {}, noWait), false)
		local s2 = PlayerState.new(8)
		t.eq(LeaderboardService.push(all, s2, {}, noWait), false)
		t.eq(all.Prestiges.sets, 0)
	end,
	["un almacén que falla queda para la próxima"] = function(t)
		local all = stores()
		all.BlocksMinedTotal.failsLeft = 99
		local s = loaded()
		s.blocksMined = 3
		local last = {}
		t.eq(LeaderboardService.push(all, s, last, noWait), false)
		t.eq(last.BlocksMinedTotal, nil)
		t.eq(last.Prestiges, 0)
		all.BlocksMinedTotal.failsLeft = 0
		t.eq(LeaderboardService.push(all, s, last, noWait), true)
		t.eq(all.BlocksMinedTotal.data.u_7, 3)
		t.eq(LeaderboardService.fetchTop(fakeOrdered(99), 10), nil)
	end,
	["el top se lee ordenado"] = function(t)
		local store = fakeOrdered()
		store.data = { u_1 = 5, u_2 = 50, u_3 = 20, raro = 30 } -- una clave rara se salta
		local top = LeaderboardService.fetchTop(store, 3) :: any
		t.eq(#top, 2)
		t.eq(top[1].userId, 2)
		t.eq(top[1].value, 50)
		t.eq(top[2].userId, 3)
	end,
	["stats incluye solo los parkour vencidos"] = function(t)
		local s = loaded()
		s.parkour = { [1] = 41230, [3] = 90000 }
		local m = LeaderboardService.stats(s)
		t.eq(LeaderboardService.parkourMetric(2), "Parkour_P2")
		t.eq(m.Parkour_P1, 41230)
		t.eq(m.Parkour_P3, 90000)
		t.eq(m.Parkour_P2, nil)
	end,
	["fetchTop ascendente pide de menor a mayor"] = function(t)
		local store = fakeOrdered()
		local asked = nil
		local sorted = store.GetSortedAsync
		function store:GetSortedAsync(ascending: boolean, pageSize: number)
			asked = ascending
			return sorted(self, ascending, pageSize)
		end
		store.data = { u_1 = 50000, u_2 = 41000, u_3 = 90000 }
		local top = LeaderboardService.fetchTop(store, 2, true) :: any
		t.eq(asked, true)
		t.eq(#top, 2)
		t.eq(top[1].userId, 2)
		t.eq(top[2].userId, 1)
		LeaderboardService.fetchTop(store, 2)
		t.eq(asked, false, "sin decir nada sigue de mayor a menor")
	end,
	["formato de tiempo"] = function(t)
		local Leaderboard = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Leaderboard)
		t.eq(Leaderboard.formatValue("Parkour", 41230), "0:41.23")
		t.eq(Leaderboard.formatValue("Parkour", 65000), "1:05.00")
		t.eq(Leaderboard.formatValue("Parkour", 720990), "12:00.99")
	end,
}
