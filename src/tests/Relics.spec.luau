local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)

-- Franjas del pozo `pit`, ya con su multiplicador.
local function bands(pit: number)
	local R = Config.Relics
	local k = R.pitMult[pit]
	return R.mythic * k, R.rare * k, R.common * k
end

local function setOf(ids: { string }): { [string]: boolean }
	local s = {}
	for _, id in ids do
		s[id] = true
	end
	return s
end

local function all(): { [string]: boolean }
	local s = {}
	for _, r in RelicConfig.Relics do
		s[r.id] = true
	end
	return s
end

return {
	["el catálogo tiene 4 reliquias por pozo con rarezas 2/1/1 e ids únicos"] = function(t)
		t.eq(#RelicConfig.Relics, 40)
		local seen = {}
		for _, r in RelicConfig.Relics do
			t.eq(seen[r.id], nil, "id repetido " .. r.id)
			seen[r.id] = true
			t.truthy(#r.name > 0 and #r.lore > 0, "sin nombre o historia: " .. r.id)
		end
		for pit = 1, 10 do
			local list = RelicConfig.ofPit(pit)
			t.eq(#list, 4)
			t.eq(list[1].rarity, "Comun"); t.eq(list[2].rarity, "Comun")
			t.eq(list[3].rarity, "Rara"); t.eq(list[4].rarity, "Mitica")
			t.eq(list[1].id, string.format("Relic_P%02d_1", pit))
		end
		t.eq(#RelicConfig.Titles, 11)
		t.eq(RelicConfig.titleById.Title_Legend.pit, nil)
		t.eq(RelicConfig.titleById.Title_P03.pit, 3)
	end,
	["el catálogo usa los nombres del documento"] = function(t)
		t.eq(RelicConfig.byId.Relic_P01_1.name, "Lata de Soda Aplastada")
		t.eq(RelicConfig.byId.Relic_P01_4.name, "Peluche de Osito Polvoriento")
		t.eq(RelicConfig.byId.Relic_P10_4.name, "Micro-Singularidad Embotellada")
		t.eq(RelicConfig.titleById.Title_P08.name, "Caminante del Vacío")
		t.eq(RelicConfig.titleById.Title_Legend.name, "Leyenda del Subsuelo")
		t.eq(RelicConfig.titleById.Title_P04.style, "Bronce")
		t.eq(RelicConfig.titleById.Title_P05.style, "Gelido")
		t.eq(RelicConfig.titleById.Title_P09.style, "Dorado")
		t.eq(RelicConfig.titleById.Title_Legend.style, "Leyenda")
	end,
	["la franja mítica da la mítica con 1 prestigio y nada con 0"] = function(t)
		local m = bands(1)
		t.eq(Relics.roll({}, 1, m / 2, 1), "Relic_P01_4")
		t.eq(Relics.roll({}, 1, m / 2, 0), nil)
	end,
	["la franja rara da la rara"] = function(t)
		local m, ra = bands(1)
		t.eq(Relics.roll({}, 1, m + ra / 2, 0), "Relic_P01_3")
	end,
	["la franja común da la que falta, primero la primera"] = function(t)
		local m, ra, c = bands(1)
		t.eq(Relics.roll({}, 1, m + ra + c / 2, 0), "Relic_P01_1")
		t.eq(Relics.roll({}, 1, m + ra + 1.5 * c, 0), "Relic_P01_2")
		local owned = setOf({ "Relic_P01_1" })
		t.eq(Relics.roll(owned, 1, m + ra + c / 2, 0), "Relic_P01_2")
		t.eq(Relics.roll(owned, 1, m + ra + 1.5 * c, 0), "Relic_P01_2")
	end,
	["fuera de las franjas no sale nada"] = function(t)
		local m, ra, c = bands(1)
		t.eq(Relics.roll({}, 1, m + ra + 2 * c + 1e-9, 5), nil)
		t.eq(Relics.roll({}, 1, 0.999, 5), nil)
	end,
	["sin repetidas"] = function(t)
		local m, ra, c = bands(1)
		local full = setOf({ "Relic_P01_1", "Relic_P01_2", "Relic_P01_3", "Relic_P01_4" })
		for _, r in { m / 2, m + ra / 2, m + ra + c / 2, m + ra + 1.5 * c } do
			t.eq(Relics.roll(full, 1, r, 5), nil)
		end
		local commons = setOf({ "Relic_P01_1", "Relic_P01_2" })
		t.eq(Relics.roll(commons, 1, m + ra + c / 2, 5), nil)
		t.eq(Relics.roll(commons, 1, m + ra + 1.5 * c, 5), nil)
	end,
	["el pozo se respeta"] = function(t)
		local m = bands(7)
		t.eq(Relics.roll({}, 7, m / 2, 30), "Relic_P07_4")
		for _, bad in { 0, 11, 1.5 } do
			t.eq(Relics.roll({}, bad, 0.0001, 30), nil, tostring(bad))
		end
		t.eq(Relics.roll({}, nil :: any, 0.0001, 30), nil)
	end,
	["títulos"] = function(t)
		local three = setOf({ "Relic_P02_1", "Relic_P02_2", "Relic_P02_3" })
		t.eq(Relics.titleFor(three, 2), nil)
		three.Relic_P02_4 = true
		t.eq(Relics.titleFor(three, 2), "Title_P02")
		t.eq(Relics.legendComplete(three), false)
		local everything = all()
		t.eq(Relics.legendComplete(everything), true)
		local titles = Relics.titlesFrom(everything)
		local n = 0
		for _ in titles do
			n += 1
		end
		t.eq(n, 11)
		t.eq(titles.Title_Legend, true)
		local mixed = setOf({ "Relic_P01_1", "Falsa" })
		t.eq(Relics.count(mixed), 1)
	end,
	["fragmentos: 20 bloques son uno, y armar cuesta 5, 12 y 20"] = function(t)
		t.eq(Relics.fragments(1999), 0); t.eq(Relics.fragments(2000), 1); t.eq(Relics.fragments(nil), 0)
		t.eq(Relics.pointsPerBlock(1) * 20, 2000)
		t.eq(Relics.pointsPerBlock(1.15), 115); t.eq(Relics.pointsPerBlock(1.75), 175)
		t.eq(Relics.cost("Relic_P03_1"), 5); t.eq(Relics.cost("Relic_P03_2"), 5)
		t.eq(Relics.cost("Relic_P03_3"), 12); t.eq(Relics.cost("Relic_P03_4"), 20)
		t.eq(Relics.cost("Falsa"), nil)
	end,
	["fragmentos: el tope es lo que cuestan las reliquias que faltan en ese pozo"] = function(t)
		t.eq(Relics.clampPoints({}, 1, 1e9), 42 * 2000)
		t.eq(Relics.clampPoints({}, 1, 4321), 4321)
		t.eq(Relics.clampPoints(setOf({ "Relic_P01_1", "Relic_P01_4" }), 1, 1e9), 17 * 2000)
		t.eq(Relics.clampPoints(setOf({ "Relic_P02_1" }), 1, 1e9), 42 * 2000)
		t.eq(Relics.clampPoints(all(), 1, 5000), 0)
		t.eq(Relics.clampPoints({}, 99, 5000), 0)
	end,
	["fragmentos: se puede armar si falta, alcanza y (la mítica) hay un prestigio"] = function(t)
		t.eq(Relics.canBuild({}, "Relic_P01_1", 9999, 0), false)
		t.eq(Relics.canBuild({}, "Relic_P01_1", 10000, 0), true)
		t.eq(Relics.canBuild(setOf({ "Relic_P01_1" }), "Relic_P01_1", 10000, 0), false)
		t.eq(Relics.canBuild({}, "Relic_P01_4", 40000, 0), false)
		t.eq(Relics.canBuild({}, "Relic_P01_4", 40000, 1), true)
		t.eq(Relics.canBuild({}, "Falsa", 1e9, 9), false)
	end,
	["fragmentos: avisa solo al alcanzar un costo de algo que falta"] = function(t)
		t.eq(Relics.reached({}, 1, 9990, 10010, 0), true)
		t.eq(Relics.reached({}, 1, 10010, 12100, 0), false)
		t.eq(Relics.reached({}, 1, 23900, 24000, 0), true)
		t.eq(Relics.reached({}, 1, 39900, 40000, 0), false, "la mítica pide un prestigio")
		t.eq(Relics.reached({}, 1, 39900, 40000, 1), true)
		local noCommons = setOf({ "Relic_P01_1", "Relic_P01_2" })
		t.eq(Relics.reached(noCommons, 1, 9900, 10000, 1), false)
	end,
}
