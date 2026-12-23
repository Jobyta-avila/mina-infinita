-- Potenciadores en el servidor: ofrecer, elegir, efectos al picar, guardado y limpieza.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = game:GetService("ServerScriptService").Server
local AdminService = require(Server.AdminService)
local Analytics = require(Server.Analytics)
local BoostService = require(Server.BoostService)
local MiningService = require(Server.MiningService)
local PitMemory = require(Server.PitMemory)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local PrestigeService = require(Server.PrestigeService)
local SaveService = require(Server.SaveService)
local TravelService = require(Server.TravelService)
local VeinService = require(Server.VeinService)
local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)

local SLOT = 12
local OWNER = 999

-- Jugador en `pit`, con las capas de arriba ya terminadas: la primera abierta es `layer`.
local function setup(pit: number, layer: number)
	local mem = PitMemory.forPit({}, pit)
	PitService.build(SLOT, OWNER, pit, layer, layer, mem)
	local s = PlayerState.new(OWNER)
	s.slot, s.pit = SLOT, pit
	s.tier = Config.Pits[pit].minTier
	s.blocksMined = 100
	s.levels.Capacity = 20
	PlayerState.refreshCapacity(s)
	return s
end

-- Bloques normales de una capa (sin bomba, rayo ni otros especiales).
local function plain(layer: number): { BasePart }
	local out = {}
	for _, b in workspace.Pits["Slot_" .. SLOT].Blocks["Layer_" .. layer]:GetChildren() do
		if b:IsA("BasePart") and not b:GetAttribute("Special") then
			table.insert(out, b)
		end
	end
	return out
end

local function break1(s, block: BasePart, now: number, report: any?)
	block:SetAttribute("HP", 1)
	return MiningService.applyHit(s, block, now, report)
end

-- Limpia el espacio de pruebas aunque falle.
local function run(fn: () -> ())
	local ok, err = pcall(fn)
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

local function withRoll(value: number, fn: () -> ())
	local saved = VeinService.roll
	VeinService.roll = function()
		return value
	end
	local ok, err = pcall(fn)
	VeinService.roll = saved
	if not ok then
		error(err, 0)
	end
end

return {
	-- ---------- ofrecer ----------
	["romper en la capa 11 del Pozo 2 ofrece una sola vez"] = function(t)
		run(function()
			local s = setup(2, 11)
			local blocks = plain(11)
			local report = { hits = {} } :: any
			t.eq((break1(s, blocks[1], 100, report)), "Broken")
			t.eq(report.offer, 1)
			t.eq(s.boostOffer[2], 1)
			local again = { hits = {} } :: any
			break1(s, blocks[2], 110, again)
			t.eq(again.offer, nil, "no se repite con cada bloque")
			t.eq(s.boostOffer[2], 1)
		end)
	end,
	["en la capa 10 y en el Pozo 1 no ofrece"] = function(t)
		run(function()
			local s = setup(2, 10)
			break1(s, plain(10)[1], 100)
			t.eq(s.boostOffer[2], nil)
			PitService.clear(SLOT)
			s = setup(1, 11)
			break1(s, plain(11)[1], 100)
			t.eq(s.boostOffer[1], nil)
		end)
	end,
	["con pico de nivel bajo no ofrece"] = function(t)
		run(function()
			local s = setup(2, 11)
			s.tier = 1
			t.eq((break1(s, plain(11)[1], 100)), "BrokenNoOre")
			t.eq(s.boostOffer[2], nil)
		end)
	end,
	["espera a que se apague la veta y el Poder"] = function(t)
		run(function()
			local s = setup(2, 11)
			local blocks = plain(11)
			VeinService.spawn(SLOT, blocks[5], 100)
			break1(s, blocks[1], 100)
			t.eq(s.boostOffer[2], nil, "veta encendida")
			VeinService.clear(SLOT)
			s.rainbowUntil = 115
			break1(s, blocks[2], 110)
			t.eq(s.boostOffer[2], nil, "Poder activo")
			break1(s, blocks[3], 120)
			t.eq(s.boostOffer[2], 1)
		end)
	end,
	["ofrecer deja el combo en pausa y un golpe en camino no lo reanuda"] = function(t)
		run(function()
			local s = setup(2, 11)
			local blocks = plain(11)
			s.levels.Speed = 10
			s.fever = { pit = 2, count = 7, deadline = 104 }
			break1(s, blocks[1], 100)
			t.eq(s.fever.count, 8)
			t.eq(s.fever.paused, Config.Fever.Window)
			blocks[2]:SetAttribute("HP", 1e12)
			t.eq((MiningService.applyHit(s, blocks[2], 100.9)), "Hit")
			t.truthy(s.fever.paused, "golpe que ya venía")
			t.eq((MiningService.applyHit(s, blocks[2], 102)), "Hit")
			t.eq(s.fever.paused, nil, "pasado un segundo sigue el combo")
		end)
	end,
	["el bloque que llena la mochila también ofrece"] = function(t)
		run(function()
			local s = setup(2, 11)
			s.backpack.used = s.backpack.capacity - 1
			s.fever = { pit = 2, count = 7, deadline = 104 }
			break1(s, plain(11)[1], 100)
			t.eq(s.backpack.used, s.backpack.capacity)
			t.eq(s.boostOffer[2], 1)
			t.eq(s.fever.paused, Config.Fever.Window)
		end)
	end,

	-- ---------- elegir ----------
	["elegir guarda la ayuda en ese pozo"] = function(t)
		local s = PlayerState.new(1)
		s.pit = 2
		s.deepest[2] = 11
		s.boostOffer[2] = 1
		t.eq(BoostService.choose(s, "Ojo", 1), true)
		t.eq(table.concat(s.boosts[2], ","), "Ojo")
		t.eq(s.boostOffer[2], nil)
	end,
	["elegir sin oferta, con id raro o en otro pozo no hace nada"] = function(t)
		local s = PlayerState.new(1)
		s.pit = 2
		s.deepest[2] = 11
		t.eq(BoostService.choose(s, "Ojo", 1), false, "sin oferta")
		s.boostOffer[2] = 1
		for _, id in { "Nada", "", 3, {}, true } :: { any } do
			t.eq(BoostService.choose(s, id, 1), false)
		end
		t.eq(BoostService.choose(s, nil, 1), false)
		t.eq(BoostService.choose(s, "Ojo", 2), false, "número de otra elección")
		t.eq(BoostService.choose(s, "Ojo", nil), false)
		s.pit = 3
		t.eq(BoostService.choose(s, "Ojo", 1), false, "otro pozo")
		s.pit = nil
		t.eq(BoostService.choose(s, "Ojo", 1), false, "en el spawn")
		t.eq(s.boosts[2], nil)
		t.eq(s.boostOffer[2], 1, "la elección sigue pendiente")
	end,
	["un doble toque no gasta la segunda elección"] = function(t)
		local s = PlayerState.new(1)
		s.pit = 2
		s.deepest[2] = 30
		s.boostOffer[2] = 1
		t.eq(BoostService.choose(s, "Pico", 1), true)
		t.eq(s.boostOffer[2], 2, "la segunda sale enseguida")
		t.eq(BoostService.choose(s, "Pico", 1), false)
		t.eq(#s.boosts[2], 1)
		t.eq(BoostService.choose(s, "Pico", 2), true)
		t.eq(table.concat(s.boosts[2], ","), "Pico,Pico")
		t.eq(s.boostOffer[2], nil)
	end,
	["Después se cuenta una vez y deja la elección pendiente"] = function(t)
		local s = PlayerState.new(1)
		s.pit = 2
		t.eq(BoostService.later(s, 1), false, "sin oferta")
		s.boostOffer[2] = 1
		t.eq(BoostService.later(s, 1), true)
		t.eq(BoostService.later(s, 1), false)
		t.eq(BoostService.later(s, "1"), false)
		t.eq(s.boostOffer[2], 1)
	end,
	["los atributos muestran lo del pozo actual"] = function(t)
		local seen = {}
		local player = { SetAttribute = function(_, name, value)
			seen[name] = value
		end } :: any
		local s = PlayerState.new(1)
		s.boosts[2] = { "Pico", "Racha" }
		s.boostOffer[3] = 1
		s.pit = 2
		PlayerState.publish(player, s)
		t.eq(seen.Boosts, "Pico,Racha")
		t.eq(seen.BoostOffer, 0)
		s.pit = 3
		PlayerState.publish(player, s)
		t.eq(seen.Boosts, "")
		t.eq(seen.BoostOffer, 1)
		s.pit = nil
		PlayerState.publish(player, s)
		t.eq(seen.BoostOffer, 0)
	end,
	["la analítica dice ayuda, pozo y capa"] = function(t)
		local calls = {}
		Analytics.sink = function(kind, args)
			table.insert(calls, { kind = kind, args = args })
		end
		local s = PlayerState.new(1)
		local ok, err = pcall(function()
			Analytics.boost({} :: any, s, "Racha", 4, 2)
			Analytics.boostLater({} :: any, s, 4, 1)
		end)
		Analytics.sink = nil
		t.truthy(ok, tostring(err))
		local F = Enum.AnalyticsCustomFieldKeys
		t.eq(calls[1].args[2], "Potenciador")
		t.eq(calls[1].args[4][F.CustomField01.Name], "Ayuda - Racha")
		t.eq(calls[1].args[4][F.CustomField02.Name], "Pozo - 4")
		t.eq(calls[1].args[4][F.CustomField03.Name], "Capa - 21")
		t.eq(calls[2].args[2], "PotenciadorDespues")
		t.eq(calls[2].args[4][F.CustomField02.Name], "Capa - 11")
	end,

	-- ---------- efectos ----------
	["Pico afilado pega más solo en su pozo y no cambia el poder del menú"] = function(t)
		run(function()
			local s = setup(2, 11)
			local power = PlayerState.power(s)
			local block = plain(11)[1]
			block:SetAttribute("HP", 1e9)
			s.boosts[3] = { "Pico" }
			MiningService.applyHit(s, block, 100)
			t.near(block:GetAttribute("HP"), 1e9 - power, 1e-3, "ayuda de otro pozo")
			s.boosts[2] = { "Pico" }
			MiningService.applyHit(s, block, 110)
			t.near(block:GetAttribute("HP"), 1e9 - power * 2.1, 1e-3)
			s.rainbowUntil = 130
			MiningService.applyHit(s, block, 120)
			t.near(block:GetAttribute("HP"), 1e9 - power * (2.1 + 1.1 * Config.Special.Power), 1e-3, "con el Poder")
			t.eq(PlayerState.power(s), power)
		end)
	end,
	["Buen ojo enciende más vetas"] = function(t)
		for _, case in { { 0.30, {}, false }, { 0.30, { "Ojo" }, true }, { 0.50, { "Ojo" }, false }, { 0.50, { "Ojo", "Ojo" }, true } } :: { any } do
			withRoll(case[1], function()
				run(function()
					local s = setup(2, 11)
					s.boosts[2] = case[2]
					break1(s, plain(11)[1], 100)
					t.eq(VeinService.active(SLOT) ~= nil, case[3], "azar " .. case[1] .. " con " .. #case[2])
				end)
			end)
		end
	end,
	["con Buen ojo la veta rota a tiempo debilita a sus vecinos"] = function(t)
		-- Rompe una veta de la capa 11 y cuenta los vecinos que quedaron a un golpe.
		local function weakened(chosen: { string }, breakAt: number): (number, number)
			local s = setup(2, 11)
			s.boosts[2] = chosen
			local vein: BasePart? = nil
			for _, b in plain(11) do
				local x, z = b:GetAttribute("X"), b:GetAttribute("Z")
				if x > 1 and x < Config.Pit.Width and z > 1 and z < Config.Pit.Width then
					vein = b
				end
			end
			local v = vein :: BasePart
			local vx, vz = v:GetAttribute("X"), v:GetAttribute("Z")
			VeinService.spawn(SLOT, v, 100)
			break1(s, v, breakAt)
			local weak, noted = 0, 0
			local mem = PitService.memoryOf(SLOT) :: any
			for _, b in workspace.Pits["Slot_" .. SLOT].Blocks.Layer_11:GetChildren() do
				local x, z = b:GetAttribute("X"), b:GetAttribute("Z")
				if math.abs(x - vx) + math.abs(z - vz) == 1 and b:GetAttribute("HP") == 1 then
					weak += 1
					if PitMemory.hpAt(mem, 11, x, z) == 1 then
						noted += 1
					end
				end
			end
			PitService.clear(SLOT)
			return weak, noted
		end
		run(function()
			local weak, noted = weakened({ "Ojo" }, 101)
			t.eq(weak, 4)
			t.eq(noted, 4, "anotados en la memoria")
			t.eq((weakened({}, 101)), 0, "sin la ayuda")
			t.eq((weakened({ "Ojo" }, 100 + Config.Vein.Duration + 1)), 0, "vencida")
		end)
	end,
	["Racha fiera acepta golpes más seguidos"] = function(t)
		run(function()
			local s = setup(2, 11)
			s.boosts[2] = { "Racha", "Racha" }
			local block = plain(11)[1]
			block:SetAttribute("HP", 1e12)
			local wait = Formulas.minHitInterval(PlayerState.stat(s, "Speed") * 1.4) * Formulas.slowdown(s.tier, 2)
			s.fever = { pit = 2, count = 10, deadline = 200 }
			s.lastHit = 100
			t.eq((MiningService.applyHit(s, block, 100 + wait * 0.98)), "Rejected")
			t.eq((MiningService.applyHit(s, block, 100 + wait * 1.02)), "Hit")
		end)
	end,

	-- ---------- guardado y limpieza ----------
	["las ayudas van y vuelven en la ronda"] = function(t)
		local data = {}
		local store = {
			GetAsync = function(_, key)
				return data[key]
			end,
			UpdateAsync = function(_, key, fn)
				local result = fn(data[key])
				if result ~= nil then
					data[key] = result
				end
				return data[key]
			end,
		} :: any
		local s = PlayerState.new(1)
		data[SaveService.key(1)] = { lock = { id = SaveService.session.id, at = SaveService.session.now() } }
		s.saveEnabled, s.lockHeld, s.permDirty = true, true, true
		s.bestPit, s.unlockedPit = 3, 3
		s.boosts[3] = { "Racha", "Pico" }
		SaveService.save(store, s, function() end)
		t.eq(data.u_1.round.boosts["3"][1], "Racha")
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, function() end)
		t.eq(table.concat(s2.boosts[3], ","), "Racha,Pico")
	end,
	["un guardado viejo o raro no rompe la ronda"] = function(t)
		local function boostsOf(value: any): any
			local r = SaveService.clean({ bestPit = 3, round = { money = 50, unlockedPit = 3, boosts = value } }).round :: any
			t.eq(r.money, 50)
			return r.boosts
		end
		t.eq(next(boostsOf(nil)), nil)
		t.eq(next(boostsOf("x")), nil)
		local b = boostsOf({ ["2"] = { "Pico", "Nada", "Ojo", "Racha" }, ["1"] = { "Pico" }, ["99"] = { "Pico" }, ["3"] = "Pico" })
		t.eq(table.concat(b["2"], ","), "Pico,Ojo")
		t.eq(b["1"], nil)
		t.eq(b["99"], nil)
		t.eq(b["3"], nil)
	end,
	["prestigiar borra las ayudas y lo pendiente"] = function(t)
		local s = PlayerState.new(1)
		s.unlockedPit = 2
		s.boosts[2] = { "Pico" }
		s.boostOffer[2] = 2
		t.truthy((PrestigeService.prestige(s)))
		t.eq(next(s.boosts), nil)
		t.eq(next(s.boostOffer), nil)
	end,
	["regenerar borra solo las de ese pozo"] = function(t)
		local s = PlayerState.new(1)
		s.saveEnabled = true
		s.unlockedPit, s.money = 3, 1e9
		s.deepest[2] = 30
		s.boosts = { [2] = { "Pico" }, [3] = { "Ojo" } }
		s.boostOffer[2] = 2
		t.eq((TravelService.regenerate(s, 2)), true)
		t.eq(s.boosts[2], nil)
		t.eq(s.boostOffer[2], nil)
		t.eq(s.boosts[3][1], "Ojo")
	end,
	["apagar el modo prueba devuelve las ayudas de antes"] = function(t)
		local s = PlayerState.new(1)
		s.saveEnabled = true
		s.boosts[2] = { "Pico" }
		s.boostOffer[2] = 2
		AdminService.enable(s)
		table.insert(s.boosts[2], "Ojo")
		s.boosts[4] = { "Racha" }
		s.boostOffer = { [4] = 2 }
		AdminService.disable(s)
		t.eq(table.concat(s.boosts[2], ","), "Pico")
		t.eq(s.boosts[4], nil)
		t.eq(s.boostOffer[2], 2)
		t.eq(s.boostOffer[4], nil)
	end,
}
