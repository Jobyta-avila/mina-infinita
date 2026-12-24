local Server = game:GetService("ServerScriptService").Server
local SaveService = require(Server.SaveService)
local PlayerState = require(Server.PlayerState)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)

local function noWait() end

-- Almacén falso: guarda en una tabla, cuenta llamadas y falla las primeras N veces.
local function fakeStore(failFirst: number, initial: { [string]: any }?)
	local store = { data = initial or {}, gets = 0, updates = 0, failsLeft = failFirst }
	function store:GetAsync(key: string)
		self.gets += 1
		if self.failsLeft > 0 then
			self.failsLeft -= 1
			error("falla")
		end
		return self.data[key]
	end
	function store:UpdateAsync(key: string, fn: (any) -> any)
		self.updates += 1
		if self.failsLeft > 0 then
			self.failsLeft -= 1
			error("falla")
		end
		-- Como el real: devolver nil cancela la escritura.
		local result = fn(self.data[key])
		if result ~= nil then
			self.data[key] = result
		end
		return self.data[key]
	end
	return store
end

-- Da a s la marca de sesión en el almacén sin cargar (para probar el guardado con un estado armado a mano).
local function claim(store: any, s: PlayerState.State)
	store.data[SaveService.key(s.userId)] = { lock = { id = SaveService.session.id, at = SaveService.session.now() } }
	s.saveEnabled = true
	s.lockHeld = true
end

local function size(tbl: { [any]: any }): number
	local n = 0
	for _ in tbl do
		n += 1
	end
	return n
end

local Backpack = require(game:GetService("ReplicatedStorage").Shared.Backpack)
local PitMemory = require(Server.PitMemory)
local HttpService = game:GetService("HttpService")

-- Partida con una ronda a medias en el Pozo 2.
local function midRound(): PlayerState.State
	local s = PlayerState.new(1)
	s.bestPit = 2
	s.money = 1234.5
	s.roundEarned = 999
	s.levels.Power = 3
	s.tier = 2
	s.unlockedPit = 2
	s.deepest = { [1] = 30, [2] = 4 }
	s.chestsClaimed = { [1] = true }
	s.hasLamp = true
	s.lampOn = false
	for _ = 1, 5 do
		Backpack.add(s.backpack, "Roca")
	end
	local mem = PitMemory.forPit(s.memory, 2)
	PitMemory.record(mem, 3, 0, 1, 0)
	return s
end

return {
	["profundidad y bloques van y vuelven"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		claim(store, s)
		s.bestPit = 5
		s.maxDepth = 123
		s.blocksMined = 4567
		s.permDirty = true
		SaveService.save(store, s, noWait)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.maxDepth, 123)
		t.eq(s2.blocksMined, 4567)
	end,
	["un perfil viejo calcula su profundidad"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 6, bestPit = 4, round = { unlockedPit = 4, deepest = { ["4"] = 7 } } } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(s.maxDepth, 97)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(fakeStore(0), s2, noWait)
		t.eq(s2.maxDepth, 0)
	end,
	["la profundidad rara se limpia"] = function(t)
		t.eq(SaveService.clean({ bestPit = 10, maxDepth = -3 }).maxDepth, 0)
		t.eq(SaveService.clean({ bestPit = 10, maxDepth = 999 }).maxDepth, 300)
		t.eq(SaveService.clean({ blocksMined = "x" }).blocksMined, 0)
	end,
	["el prestigio conserva las métricas"] = function(t)
		local PrestigeService = require(Server.PrestigeService)
		local s = midRound()
		s.deepest[2] = Config.Pit.Layers
		s.maxDepth = 95
		s.blocksMined = 500
		s.relics = { Falsa = true }
		t.truthy(PrestigeService.prestige(s), "no se pudo prestigiar")
		t.eq(s.maxDepth, 95)
		t.eq(s.blocksMined, 500)
		t.eq(s.relics.Falsa, true)
		t.eq(s.prestiges, 1)
	end,
	["recién cargado no hay nada pendiente"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 5, perks = { Capital = 1 } } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(SaveService.pending(s), false)
	end,
	["un cambio de ronda queda pendiente sin permDirty"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		Backpack.add(s.backpack, "Roca")
		t.eq(s.permDirty, false)
		t.eq(SaveService.pending(s), true)
		t.eq(SaveService.save(store, s, noWait), true)
		t.eq(SaveService.pending(s), false)
		t.eq(store.data.u_1.round.bag.Roca, 1)
	end,
	["el prestigio guarda la ronda nueva"] = function(t)
		local PrestigeService = require(Server.PrestigeService)
		local store = fakeStore(0)
		local s = midRound()
		s.perks.Capital = 1
		s.deepest[2] = Config.Pit.Layers
		claim(store, s)
		local gained = PrestigeService.prestige(s)
		t.truthy(gained, "no se pudo prestigiar")
		t.eq(SaveService.save(store, s, noWait), true)
		local saved = store.data.u_1
		t.eq(saved.round.money, Formulas.perkEffect("Capital", 1))
		t.eq(saved.round.unlockedPit, 1)
		t.eq(next(saved.round.bag), nil)
		t.eq(next(saved.round.memory), nil)
		t.eq(saved.crystals, gained)
		t.eq(saved.prestiges, 1)
	end,
	["la ronda va y vuelve"] = function(t)
		local store = fakeStore(0)
		local s = midRound()
		claim(store, s)
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), true)
		local s2 = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, s2, noWait), true)
		t.eq(s2.money, 1234.5)
		t.eq(s2.roundEarned, 999)
		t.eq(s2.levels.Power, 3)
		t.eq(s2.tier, 2)
		t.eq(s2.unlockedPit, 2)
		t.eq(s2.deepest[1], 30)
		t.eq(s2.deepest[2], 4)
		t.eq(s2.chestsClaimed[1], true)
		t.eq(s2.chestsClaimed[2], nil)
		t.eq(s2.hasLamp, true)
		t.eq(s2.lampOn, false)
		t.eq(s2.backpack.counts.Roca, 5)
		t.eq(s2.backpack.used, 5)
		t.eq(s2.backpack.capacity, PlayerState.stat(s2, "Capacity"))
		local mem2 = s2.memory[2]
		t.truthy(mem2, "falta la memoria del Pozo 2")
		t.eq(PitMemory.hpAt(mem2, 3, 0, 1), 0)
	end,
	["volver a entrar no suma el Capital otra vez"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 5, perks = { Capital = 2 } } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(s.money, 1000)
		s.permDirty = true
		SaveService.save(store, s, noWait)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.money, 1000)
		s2.permDirty = true
		SaveService.save(store, s2, noWait)
		local s3 = PlayerState.new(1)
		SaveService.loadInto(store, s3, noWait)
		t.eq(s3.money, 1000)
	end,
	["la ronda rara se limpia"] = function(t)
		local c = SaveService.clean({
			startPit = 1,
			bestPit = 3,
			round = {
				money = -5,
				levels = { Speed = 99, Power = -1 },
				tier = 99,
				unlockedPit = 9,
				deepest = { ["11"] = 5, ["2"] = 999 },
				bag = { Roca = 2, Falso = 9 },
				memory = { ["1"] = { lo = 1, blocks = { x = 1, ["1:0:0"] = -3 } } },
			},
		})
		local r = c.round :: any
		t.truthy(r, "falta la ronda")
		t.eq(r.money, 0)
		t.eq(r.levels.Speed, 10)
		t.eq(r.levels.Power, 0)
		t.eq(r.tier, #Config.Tiers)
		t.eq(r.unlockedPit, 3)
		t.eq(r.deepest["11"], nil)
		t.eq(r.deepest["2"], Config.Pit.Layers)
		t.eq(r.bag.Roca, 2)
		t.eq(r.bag.Falso, nil)
		t.eq(r.memory["1"].blocks.x, nil)
		t.eq(r.memory["1"].blocks["1:0:0"], 0)
		t.eq(SaveService.clean({ round = { money = 0 / 0 } }).round.money, 0)
		t.eq(SaveService.clean({ round = "x" }).round, nil)
		t.eq(SaveService.clean({}).round, nil)
	end,
	["pozos sueltos van y vuelven"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		claim(store, s)
		s.bestPit = 3
		s.unlockedPit = 3
		s.deepest = { [3] = 7 }
		PitMemory.record(PitMemory.forPit(s.memory, 3), 7, 1, 1, 2)
		s.permDirty = true
		SaveService.save(store, s, noWait)
		local saved = store.data.u_1.round
		t.eq(saved.deepest["3"], 7)
		t.truthy(saved.memory["3"], "la memoria va con clave de texto")
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.deepest[3], 7)
		t.eq(PitMemory.hpAt(s2.memory[3], 7, 1, 1), 2)
	end,
	["el dinero enorme va y vuelve"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		claim(store, s)
		s.money = 2e19
		s.permDirty = true
		SaveService.save(store, s, noWait)
		store.data = HttpService:JSONDecode(HttpService:JSONEncode(store.data))
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.money, 2e19)
	end,
	["el progreso del museo va y vuelve, y se recorta al cargar"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(size(s.museum), 0) -- partida nueva o vieja sin museo
		s.museum = { Mon_P01 = { Roca = 350, Cobre = 20 } }
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), true)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.museum.Mon_P01.Roca, 350)
		t.eq(s2.museum.Mon_P01.Cobre, 20)
		local c = SaveService.clean({ museum = { Mon_P01 = { Roca = 9999 }, Falso = { Roca = 1 } } })
		t.eq(c.museum.Mon_P01.Roca, 350)
		t.eq(c.museum.Falso, nil)
		t.eq(size(SaveService.clean({ museum = "x" }).museum), 0)
	end,
	["las reliquias, títulos y título equipado van y vuelven"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true, Relic_P01_4 = true }
		s.titles = { Title_P01 = true }
		s.equippedTitle = "Title_P01"
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), true)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(size(s2.relics), 4)
		t.eq(s2.relics.Relic_P01_4, true)
		t.eq(s2.titles.Title_P01, true)
		t.eq(s2.equippedTitle, "Title_P01")
	end,
	["el mejor tiempo del parkour se guarda y se limpia"] = function(t)
		local data = SaveService.clean({ parkour = { ["2"] = 4100.7, ["99"] = 5, ["3"] = -1, x = 2, ["4"] = 0 } })
		t.eq(data.parkour["2"], 4100)
		t.eq(size(data.parkour), 1)
	end,
	["un perfil viejo sin parkour carga vacío"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 8, crystals = 5 } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(size(s.parkour), 0)
	end,
	["el parkour va y vuelve"] = function(t)
		local s = PlayerState.new(1)
		s.parkour[2] = 41230
		s.parkour[5] = 90000
		local snap = SaveService.snapshot(s)
		t.eq(snap.parkour["2"], 41230)
		local store = fakeStore(0, { u_1 = snap })
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.parkour[2], 41230)
		t.eq(s2.parkour[5], 90000)
	end,
	["el prestigio no borra el parkour"] = function(t)
		local PrestigeService = require(Server.PrestigeService)
		local s = midRound()
		s.deepest[2] = Config.Pit.Layers
		s.parkour[1] = 30000
		t.truthy(PrestigeService.prestige(s), "no se pudo prestigiar")
		t.eq(s.parkour[1], 30000)
	end,
	["una partida vieja carga reliquias vacías"] = function(t)
		local store = fakeStore(0, { u_1 = { crystals = 5, prestiges = 2 } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(size(s.relics), 0)
		t.eq(size(s.titles), 0)
		t.eq(s.equippedTitle, "")
		t.eq(s.crystals, 5)
		t.eq(s.prestiges, 2)
	end,
	["la basura no rompe la carga"] = function(t)
		local a = SaveService.clean({ relics = 5, equippedTitle = 7 })
		t.eq(size(a.relics), 0)
		t.eq(a.equippedTitle, "")
		local b = SaveService.clean({ relics = { Falsa = true, Relic_P01_1 = "x" } })
		t.eq(size(b.relics), 0)
		t.eq(b.equippedTitle, "")
		local c = SaveService.clean({ relics = { Relic_P01_1 = true }, titles = "x" })
		t.eq(c.relics.Relic_P01_1, true)
	end,
	["un título sin sus reliquias no se carga ni se equipa"] = function(t)
		local c = SaveService.clean({ titles = { Title_P05 = true }, equippedTitle = "Title_P05" })
		t.eq(c.titles.Title_P05, nil)
		t.eq(c.equippedTitle, "")
	end,
	["en modo prueba no se guarda"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.testMode = true
		s.crystals = 50
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), false)
		t.eq(store.updates, 1) -- solo la carga (la marca)
		t.eq(s.permDirty, true)
	end,
	["si el modo prueba se prende durante el guardado, no se escribe"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.crystals = 50
		s.permDirty = true
		local update = store.UpdateAsync
		function store:UpdateAsync(key: string, fn: (any) -> any)
			s.testMode = true -- el jugador prende mientras el UpdateAsync espera
			return update(self, key, fn)
		end
		SaveService.save(store, s, noWait)
		t.eq(store.data.u_1.crystals, nil)
	end,
	["un reintento no escribe si se prendió el modo prueba en la espera"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		store.failsLeft = 1
		s.crystals = 50
		s.permDirty = true
		SaveService.save(store, s, function()
			s.testMode = true
		end)
		t.eq(store.updates, 2) -- la carga y un intento fallido
		t.eq(store.data.u_1.crystals, nil)
	end,
	["cargar sin datos deja todo en cero y activa el guardado"] = function(t)
		local s = PlayerState.new(1)
		t.eq(SaveService.loadInto(fakeStore(0), s, noWait), true)
		t.eq(s.crystals, 0)
		t.eq(s.saveEnabled, true)
	end,
	["cargar aplica lo guardado y suma el Capital"] = function(t)
		local store = fakeStore(0, {
			u_1 = { version = 1, crystals = 12, perks = { Capital = 2, Fuerza = 1 }, prestiges = 3 },
		})
		local s = PlayerState.new(1)
		s.money = 30
		t.eq(SaveService.loadInto(store, s, noWait), true)
		t.eq(s.crystals, 12)
		t.eq(s.perks.Fuerza, 1)
		t.eq(s.prestiges, 3)
		t.eq(s.money, 1030)
	end,
	["los datos raros se limpian"] = function(t)
		local c = SaveService.clean({ crystals = -5, prestiges = "abc", perks = { Fuerza = 99, Tasador = 1.7, Hack = 3 } })
		t.eq(c.crystals, 0)
		t.eq(c.prestiges, 0)
		t.eq(c.perks.Fuerza, 10)
		t.eq(c.perks.Tasador, 1)
		t.eq(c.perks.Hack, nil)
		t.eq(c.perks.Capital, 0)
		t.eq(SaveService.clean("basura").crystals, 0)
	end,
	["si la carga falla no se guarda"] = function(t)
		local store = fakeStore(math.huge)
		local s = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, s, noWait), false)
		t.eq(store.updates, 3)
		t.eq(s.loadFailed, true)
		t.eq(s.saveEnabled, false)
		t.eq(SaveService.save(store, s, noWait), false)
		t.eq(store.updates, 3) -- ni uno más que los de la carga
	end,
	["la carga reintenta"] = function(t)
		local store = fakeStore(2, { u_1 = { version = 1, crystals = 5, perks = {}, prestiges = 0 } })
		local s = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, s, noWait), true)
		t.eq(s.crystals, 5)
	end,
	["sin cargar no se guarda"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		t.eq(SaveService.save(store, s, noWait), false)
		t.eq(store.gets + store.updates, 0)
	end,
	["guardar escribe lo permanente"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(7)
		SaveService.loadInto(store, s, noWait)
		s.crystals = 7
		s.perks.Capital = 1
		s.prestiges = 2
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), true)
		local saved = store.data["u_7"]
		t.eq(saved.version, 13)
		t.eq(saved.crystals, 7)
		t.eq(saved.perks.Fuerza, 0)
		t.eq(saved.perks.Tasador, 0)
		t.eq(saved.perks.Capital, 1)
		t.eq(saved.prestiges, 2)
		t.eq(s.permDirty, false)
	end,
	["guardar reintenta y si no puede deja el cambio pendiente"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.permDirty = true
		store.failsLeft = 1
		t.eq(SaveService.save(store, s, noWait), true)
		local store2 = fakeStore(0)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store2, s2, noWait)
		s2.permDirty = true
		store2.failsLeft = math.huge
		t.eq(SaveService.save(store2, s2, noWait), false)
		t.eq(store2.updates, 4) -- la carga y 3 intentos
		t.eq(s2.permDirty, true)
	end,
	["un cambio durante el guardado queda pendiente"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.permDirty = true
		local base = store.UpdateAsync
		function store:UpdateAsync(key: string, fn: (any) -> any)
			s.crystals += 1
			s.permDirty = true
			return base(self, key, fn)
		end
		t.eq(SaveService.save(store, s, noWait), true)
		t.eq(s.permDirty, true)
	end,
	["un reintento tardío no escribe datos viejos"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.permDirty = true
		store.failsLeft = 1
		-- Entre el intento que falla y el reintento, el jugador prestigia (+6 Cristales).
		local function prestigeWhileWaiting()
			s.crystals += 6
			s.prestiges += 1
			s.permDirty = true
		end
		t.eq(SaveService.save(store, s, prestigeWhileWaiting), true)
		t.eq(store.data["u_1"].crystals, 6)
		t.eq(store.data["u_1"].prestiges, 1)
	end,
	["dos guardados a la vez no llaman a UpdateAsync en paralelo"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		local base = store.UpdateAsync
		local inside, maxInside = 0, 0
		local hold = true
		function store:UpdateAsync(key: string, fn: (any) -> any)
			inside += 1
			maxInside = math.max(maxInside, inside)
			if hold then
				hold = false
				coroutine.yield() -- el primer guardado queda a medias, como un UpdateAsync lento
			end
			local result = base(self, key, fn)
			inside -= 1
			return result
		end
		s.crystals = 1
		s.permDirty = true
		local first = coroutine.create(SaveService.save)
		coroutine.resume(first, store, s, noWait)
		t.eq(coroutine.status(first), "suspended")
		s.crystals = 7
		s.permDirty = true
		SaveService.save(store, s, noWait)
		t.eq(maxInside, 1)
		local resumed, ok = coroutine.resume(first)
		t.eq(resumed, true)
		t.eq(ok, true)
		t.eq(coroutine.status(first), "dead")
		t.eq(maxInside, 1)
		t.eq(store.data["u_1"].crystals, 7)
		t.eq(s.permDirty, false)
		t.eq((s :: any).saving, false)
	end,
	["el pozo de inicio y el más hondo se recortan al leer y van en la foto"] = function(t)
		local c = SaveService.clean({})
		t.eq(c.startPit, 1)
		t.eq(c.bestPit, 1)
		c = SaveService.clean({ startPit = 99, bestPit = 99 })
		t.eq(c.startPit, 10)
		t.eq(c.bestPit, 10)
		c = SaveService.clean({ startPit = 6, bestPit = 3 })
		t.eq(c.startPit, 3)
		t.eq(c.bestPit, 3)
		t.eq(SaveService.clean({ startPit = "5", bestPit = 5 }).startPit, 1)
		t.eq(SaveService.clean({ startPit = 0, bestPit = 0 }).bestPit, 1)
		local s = PlayerState.new(1)
		s.startPit, s.bestPit = 3, 7
		local snap = SaveService.snapshot(s)
		t.eq(snap.startPit, 3)
		t.eq(snap.bestPit, 7)
	end,
	["cargar con pozo de inicio deja la ronda en ese pozo"] = function(t)
		local store = fakeStore(0, {
			u_1 = { version = 4, crystals = 0, perks = { Capital = 2 }, prestiges = 9, startPit = 4, bestPit = 5 },
		})
		local s = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, s, noWait), true)
		t.eq(s.startPit, 4)
		t.eq(s.bestPit, 5)
		t.eq(s.unlockedPit, 4)
		t.truthy(s.tier >= Config.Pits[4].minTier, "pico del Pozo 4")
		t.eq(s.money, 1000 + Config.Pits[4].startMoney)
	end,
	["una partida vieja empieza en el Pozo 1"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 3, crystals = 40, perks = {}, prestiges = 6 } })
		local s = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, s, noWait), true)
		t.eq(s.startPit, 1)
		t.eq(s.bestPit, 1)
		t.eq(s.unlockedPit, 1)
		t.eq(s.crystals, 40)
		t.eq(s.money, 0)
	end,
	["si la carga falla la ronda sigue en el Pozo 1"] = function(t)
		local s = PlayerState.new(1)
		s.money = 30
		t.eq(SaveService.loadInto(fakeStore(math.huge), s, noWait), false)
		t.eq(s.unlockedPit, 1)
		t.eq(s.startPit, 1)
		t.eq(s.money, 30)
	end,
	["lo puesto del stand va y vuelve, y se limpia al leer"] = function(t)
		local c = SaveService.clean({})
		t.eq(c.equippedHat, "")
		t.eq(c.equippedBack, "")
		t.eq(SaveService.clean({ equippedHat = "Acc_Backpack_Explorer" }).equippedHat, "")
		t.eq(SaveService.clean({ equippedHat = 5, equippedBack = "Acc_Inventada" }).equippedBack, "")
		local s = PlayerState.new(1)
		s.equippedHat, s.equippedBack = "Acc_Hat_ClassicMiner", "Acc_Backpack_CosmicCore"
		local snap = SaveService.snapshot(s)
		t.eq(snap.equippedHat, "Acc_Hat_ClassicMiner")
		t.eq(snap.equippedBack, "Acc_Backpack_CosmicCore", "una de pase se guarda aunque no esté confirmada")
		local store = fakeStore(0, { u_1 = { version = 4, crystals = 2, perks = {}, prestiges = 0 } })
		local loaded = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, loaded, noWait), true)
		t.eq(loaded.equippedHat, "")
		t.eq(loaded.equippedBack, "")
	end,
	["la carga marca el perfil con este servidor"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		t.eq(SaveService.loadInto(store, s, noWait), true)
		t.eq(store.data.u_1.lock.id, SaveService.session.id)
		t.eq(s.lockHeld, true)
	end,
	["la carga espera a que otro servidor suelte la marca"] = function(t)
		local now = SaveService.session.now()
		local store = fakeStore(0, { u_1 = { crystals = 4, lock = { id = "otro", at = now } } })
		local s = PlayerState.new(1)
		local waits = 0
		t.eq(
			SaveService.loadInto(store, s, function()
				waits += 1
				if waits == 2 then
					store.data.u_1.lock = nil -- el otro servidor termina de guardar y la suelta
				end
			end),
			true
		)
		t.eq(waits, 2)
		t.eq(s.crystals, 4)
		t.eq(store.data.u_1.lock.id, SaveService.session.id)
	end,
	["una marca vencida se toma enseguida"] = function(t)
		local old = SaveService.session.now() - Config.Save.LockStaleSeconds - 1
		local store = fakeStore(0, { u_1 = { crystals = 4, lock = { id = "otro", at = old } } })
		local s = PlayerState.new(1)
		local waits = 0
		t.eq(SaveService.loadInto(store, s, function()
			waits += 1
		end), true)
		t.eq(waits, 0)
		t.eq(store.data.u_1.lock.id, SaveService.session.id)
	end,
	["si nunca sueltan la marca, se toma tras la espera"] = function(t)
		local store = fakeStore(0, { u_1 = { crystals = 4, lock = { id = "otro", at = SaveService.session.now() } } })
		local s = PlayerState.new(1)
		local waits = 0
		t.eq(SaveService.loadInto(store, s, function()
			waits += 1
		end), true)
		t.eq(waits, math.ceil(Config.Save.LockWaitSeconds / Config.Save.LockPollSeconds))
		t.eq(s.crystals, 4)
		t.eq(store.data.u_1.lock.id, SaveService.session.id)
	end,
	["guardar con la marca propia escribe y renueva la hora"] = function(t)
		local clock = SaveService.session.now
		local now = 1000
		SaveService.session.now = function()
			return now
		end
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		now = 1050
		s.crystals = 3
		s.permDirty = true
		local ok = SaveService.save(store, s, noWait)
		SaveService.session.now = clock
		t.eq(ok, true)
		t.eq(store.data.u_1.crystals, 3)
		t.eq(store.data.u_1.lock.at, 1050)
		t.eq(store.data.u_1.lock.id, SaveService.session.id)
	end,
	["con la marca de otro servidor no se escribe y se pierde la sesión"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		store.data.u_1.lock = { id = "otro", at = SaveService.session.now() }
		s.crystals = 9
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), false)
		t.eq(store.data.u_1.crystals, nil)
		t.eq(s.sessionLost, true)
		t.eq(s.saveEnabled, false)
	end,
	["guardar soltando quita la marca"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.crystals = 2
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait, true), true)
		t.eq(store.data.u_1.crystals, 2)
		t.eq(store.data.u_1.lock, nil)
		t.eq(s.lockHeld, false)
		-- Ya soltada, este servidor no vuelve a escribir.
		s.crystals = 5
		s.permDirty = true
		t.eq(SaveService.save(store, s, noWait), false)
		t.eq(store.data.u_1.crystals, 2)
	end,
	["renovar cambia solo la hora de la marca"] = function(t)
		local clock = SaveService.session.now
		local now = 1000
		SaveService.session.now = function()
			return now
		end
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.crystals = 9 -- sin guardar
		now = 1060
		local ok = SaveService.touch(store, s, false, noWait)
		SaveService.session.now = clock
		t.eq(ok, true)
		t.eq(store.data.u_1.lock.at, 1060)
		t.eq(store.data.u_1.crystals, nil)
	end,
	["en modo prueba, soltar la marca no escribe los datos de prueba"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		s.testMode = true
		s.crystals = 99
		t.eq(SaveService.touch(store, s, true, noWait), true)
		t.eq(store.data.u_1.lock, nil)
		t.eq(store.data.u_1.crystals, nil)
		t.eq(s.lockHeld, false)
	end,
	["renovar con la marca de otro pierde la sesión"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		store.data.u_1.lock = { id = "otro", at = SaveService.session.now() }
		t.eq(SaveService.touch(store, s, false, noWait), false)
		t.eq(s.sessionLost, true)
		t.eq(store.data.u_1.lock.id, "otro")
	end,
	["soltar durante un guardado en curso se hace al terminar"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		local base = store.UpdateAsync
		local hold = true
		function store:UpdateAsync(key: string, fn: (any) -> any)
			if hold then
				hold = false
				coroutine.yield()
			end
			return base(self, key, fn)
		end
		s.crystals = 1
		s.permDirty = true
		local first = coroutine.create(SaveService.save)
		coroutine.resume(first, store, s, noWait)
		t.eq(SaveService.save(store, s, noWait, true), true)
		coroutine.resume(first)
		t.eq(coroutine.status(first), "dead")
		t.eq(store.data.u_1.lock, nil)
		t.eq(s.lockHeld, false)
	end,
	["el silencio de la música va y vuelve"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		claim(store, s)
		s.musicMuted = true
		s.permDirty = true
		SaveService.save(store, s, noWait)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.musicMuted, true)
	end,
	["un perfil viejo carga con música"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 7, crystals = 1 } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(s.musicMuted, false)
		t.eq(SaveService.clean({ musicMuted = "sí" }).musicMuted, false)
	end,
	["haber pedido la opinión se guarda y vuelve al cargar"] = function(t)
		local store = fakeStore(0)
		local s = PlayerState.new(1)
		claim(store, s)
		s.feedbackAsked = true
		s.permDirty = true
		SaveService.save(store, s, noWait)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(store, s2, noWait)
		t.eq(s2.feedbackAsked, true)
	end,
	["un perfil viejo carga sin opinión pedida"] = function(t)
		local store = fakeStore(0, { u_1 = { version = 9, crystals = 1 } })
		local s = PlayerState.new(1)
		SaveService.loadInto(store, s, noWait)
		t.eq(s.feedbackAsked, false)
		t.eq(SaveService.clean({ feedbackAsked = "sí" }).feedbackAsked, false)
	end,
	["los fragmentos van y vuelven, y se limpian"] = function(t)
		local s = PlayerState.new(1)
		s.fragments[2] = 4321
		s.fragments[7] = 10000
		local snap = SaveService.snapshot(s)
		t.eq(snap.fragments["2"], 4321)
		local s2 = PlayerState.new(1)
		SaveService.loadInto(fakeStore(0, { u_1 = snap }), s2, noWait)
		t.eq(s2.fragments[2], 4321); t.eq(s2.fragments[7], 10000)
		local relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true, Relic_P01_4 = true }
		local data = SaveService.clean({ relics = relics, fragments = { ["1"] = 500, ["2"] = 1e12, ["3"] = -4, ["4"] = "x", ["5"] = 0, ["99"] = 5, x = 2 } })
		t.eq(size(data.fragments), 1); t.eq(data.fragments["2"], 42 * 2000)
		t.eq(size(SaveService.clean({ version = 12 }).fragments), 0)
		t.eq(size(SaveService.clean({ fragments = "x" }).fragments), 0)
	end,
	["el prestigio no borra los fragmentos"] = function(t)
		local PrestigeService = require(Server.PrestigeService)
		local s = midRound()
		s.deepest[2] = Config.Pit.Layers
		s.fragments[1] = 5000
		t.truthy(PrestigeService.prestige(s), "no se pudo prestigiar")
		t.eq(s.fragments[1], 5000)
	end,
}
