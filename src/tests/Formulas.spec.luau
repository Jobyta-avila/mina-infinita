local F = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

return {
	["el puesto del mineral es su lugar en el pozo"] = function(t)
		t.eq(F.oreRank("Roca"), 1)
		t.eq(F.oreRank("Cobre"), 2)
		t.eq(F.oreRank("Hierro"), 3)
		t.eq(F.oreRank("Esmeralda"), 3)
		t.eq(F.oreRank("Nada"), nil)
	end,
	["las estadísticas de mejora se abrevian desde mil"] = function(t)
		t.eq(F.formatStat("Power", 3), "3")
		t.eq(F.formatStat("Power", 1.5), "1.5")
		t.eq(F.formatStat("Power", 999), "999")
		t.eq(F.formatStat("Power", 1920000000), "1.92B")
		t.eq(F.formatStat("Power", 2560000000), "2.56B")
		t.eq(F.formatStat("Power", 48000), "48K")
		t.eq(F.formatStat("Speed", 2.4), "2.4/s")
		t.eq(F.formatStat("Value", 1.1), "x1.1")
		t.eq(F.formatStat("Value", 3.75), "x3.75")
		t.eq(F.formatStat("Value", 12500), "x12.5K")
		t.eq(F.formatStat("Capacity", 25), "25")
		t.eq(F.formatMult(640000000), "×640M")
		t.eq(F.formatMult(8), "×8")
	end,
	["los contadores se abrevian sin $"] = function(t)
		t.eq(F.formatCount(0), "0")
		t.eq(F.formatCount(999), "999")
		t.eq(F.formatCount(1234), "1.23K")
		t.eq(F.formatCount(4.5e6), "4.5M")
		t.eq(F.formatCount(12.8e9), "12.8B")
		t.eq(F.formatCount(1.5e15), "1.5Qa")
	end,
	["la profundidad es (pozo − 1) × 30 + capa"] = function(t)
		t.eq(F.depthScore(1, 1), 1)
		t.eq(F.depthScore(2, 1), 31)
		t.eq(F.depthScore(10, 30), 300)
	end,
	["max: niveles que alcanzan con el dinero"] = function(t)
		-- costos desde 0: 10, 11, 13, 15, 17
		local n, cost = F.maxAffordable("Power", 0, 49)
		t.eq(n, 4)
		t.eq(cost, 49)
		n, cost = F.maxAffordable("Power", 0, 48)
		t.eq(n, 3)
		t.eq(cost, 34)
		n, cost = F.maxAffordable("Power", 0, 9)
		t.eq(n, 0)
		t.eq(cost, 0)
	end,
	["max: la velocidad se corta en su tope"] = function(t)
		local n, cost = F.maxAffordable("Speed", 38, 1e12)
		t.eq(n, 2)
		t.eq(cost, F.upgradeCost(38) + F.upgradeCost(39))
		t.eq((F.maxAffordable("Speed", 40, 1e12)), 0)
	end,
	["max: con muchísimo dinero no se pasa"] = function(t)
		local n, cost = F.maxAffordable("Power", 0, 1e30)
		t.truthy(n > 100)
		t.truthy(cost <= 1e30)
		t.truthy(cost + F.upgradeCost(n) > 1e30)
	end,
	["max: dinero infinito o NaN no cuelga y no compra"] = function(t)
		local n, cost = F.maxAffordable("Power", 0, math.huge)
		t.eq(n, 0)
		t.eq(cost, 0)
		n, cost = F.maxAffordable("Power", 0, 0 / 0)
		t.eq(n, 0)
		t.eq(cost, 0)
	end,
	["costo de mejora por nivel"] = function(t)
		t.eq(F.upgradeCost(0), 10)
		t.eq(F.upgradeCost(1), 11)
		t.eq(F.upgradeCost(5), 20)
		t.eq(F.upgradeCost(10), 40)
	end,
	["valor de cada estadística"] = function(t)
		t.eq(F.statValue("Power", 0), 2)
		t.eq(F.statValue("Power", 3), 5)
		t.near(F.statValue("Speed", 5), 3, 1e-9)
		t.eq(F.statValue("Speed", 100), 10)
		t.near(F.statValue("Value", 4), 1.4, 1e-9)
		t.eq(F.statValue("Capacity", 2), 30)
	end,
	["mineral de cada capa por pozo"] = function(t)
		t.eq(F.oreForLayer(1, 1).id, "Roca"); t.eq(F.oreForLayer(1, 30).id, "Hierro")
		t.eq(F.oreForLayer(2, 1).id, "Cuarzo"); t.eq(F.oreForLayer(2, 11).id, "Amatista")
		t.eq(F.oreForLayer(2, 30).id, "Esmeralda"); t.eq(F.oreForLayer(2, 31), nil)
		t.eq(F.oreForLayer(1, 0), nil); t.eq(F.oreForLayer(3, 1).id, "Plata"); t.eq(F.oreForLayer(4, 1).id, "Basalto"); t.eq(F.oreForLayer(5, 1).id, "Permafrost"); t.eq(F.oreForLayer(6, 1).id, "Jade"); t.eq(F.oreForLayer(6, 30).id, "Reliquia"); t.eq(F.oreForLayer(7, 1).id, "Titanio"); t.eq(F.oreForLayer(7, 30).id, "Plutonio"); t.eq(F.oreForLayer(8, 1).id, "Sombrita"); t.eq(F.oreForLayer(8, 30).id, "MateriaOscura"); t.eq(F.oreForLayer(9, 1).id, "Topacio"); t.eq(F.oreForLayer(9, 30).id, "NucleoEstelar"); t.eq(F.oreForLayer(10, 1).id, "Meteorito"); t.eq(F.oreForLayer(10, 30).id, "Singularidad"); t.eq(F.oreForLayer(11, 1), nil)
	end,
	["valor de venta con minerales de varios pozos"] = function(t)
		t.eq(F.sellValue({ Cuarzo = 1, Hierro = 1 }, 1), 350) -- Cuarzo 270 + Hierro 80
		t.eq(F.sellValue({ Esmeralda = 2 }, 1.5), 7500) -- Esmeralda 2,500 c/u
	end,
	["mineral por id"] = function(t)
		t.eq(F.oreById("Amatista").hp, 2000); t.eq(F.oreById("Roca").reward, 2); t.eq(F.oreById("Nada"), nil)
	end,
	["pozos disponibles"] = function(t)
		t.eq(F.pitAvailable(1), true); t.eq(F.pitAvailable(2), true); t.eq(F.pitAvailable(3), true)
		t.eq(F.pitAvailable(4), true); t.eq(F.pitAvailable(5), true); t.eq(F.pitAvailable(6), true); t.eq(F.pitAvailable(7), true); t.eq(F.pitAvailable(8), true); t.eq(F.pitAvailable(9), true); t.eq(F.pitAvailable(10), true); t.eq(F.pitAvailable(11), false)
		t.eq(F.pitAvailable(0), false); t.eq(F.pitAvailable(1.5), false); t.eq(F.pitAvailable("2"), false)
		t.eq(F.pitAvailable(nil), false); t.eq(F.pitAvailable(0 / 0), false)
	end,
	["tier del pico y pozo"] = function(t)
		t.eq(F.canExtract(1, 1), true); t.eq(F.canExtract(1, 2), false); t.eq(F.canExtract(2, 2), true)
		t.eq(F.slowdown(1, 2), 2); t.eq(F.slowdown(2, 2), 1); t.eq(F.slowdown(1, 1), 1)
		t.eq(F.tierPowerMult(1), 1); t.eq(F.tierPowerMult(2), 2)
	end,
	["el cliente nunca pica más rápido que lo que acepta el servidor"] = function(t)
		for _, speed in { 2, 3.4, 10 } do
			for _, case in { { 1, 1 }, { 1, 2 }, { 2, 2 } } do
				local slow = F.slowdown(case[1], case[2])
				t.truthy(slow / speed >= F.minHitInterval(speed) * slow, "velocidad " .. speed)
			end
		end
	end,
	["dinero con separador de miles"] = function(t)
		t.eq(F.formatMoney(0), "$0"); t.eq(F.formatMoney(999), "$999")
		t.eq(F.formatMoney(2500), "$2,500"); t.eq(F.formatMoney(999999), "$999,999")
		t.eq(F.formatMoney(2500.9), "$2,500")
	end,
	["dinero abreviado desde un millón"] = function(t)
		t.eq(F.formatMoney(1000000), "$1M"); t.eq(F.formatMoney(1234567), "$1.23M")
		t.eq(F.formatMoney(1999999), "$1.99M"); t.eq(F.formatMoney(1150000), "$1.15M")
		t.eq(F.formatMoney(10000000), "$10M"); t.eq(F.formatMoney(3500000000), "$3.5B")
		t.eq(F.formatMoney(1050000000), "$1.05B"); t.eq(F.formatMoney(12500000000000), "$12.5T")
		t.eq(F.formatMoney(1250000000000), "$1.25T"); t.eq(F.formatMoney(5e15), "$5Qa")
		t.eq(F.formatMoney(2e18), "$2Qi"); t.eq(F.formatMoney(1e21), "$1,000Qi")
		t.eq(F.formatMoney(11000000000), "$11B"); t.eq(F.formatMoney(36000000000), "$36B")
		t.eq(F.formatMoney(120000000000), "$120B"); t.eq(F.formatMoney(2500000000000), "$2.5T")
		t.eq(F.formatMoney(350000000000), "$350B"); t.eq(F.formatMoney(1100000000000), "$1.1T")
		t.eq(F.formatMoney(3400000000000), "$3.4T"); t.eq(F.formatMoney(2500000000000000), "$2.5Qa")
		t.eq(F.formatMoney(11000000000000), "$11T"); t.eq(F.formatMoney(35000000000000), "$35T")
		t.eq(F.formatMoney(110000000000000), "$110T"); t.eq(F.formatMoney(12000000000000000), "$12Qa")
		t.eq(F.formatMoney(352000000000000), "$352T"); t.eq(F.formatMoney(1120000000000000), "$1.12Qa")
		t.eq(F.formatMoney(3520000000000000), "$3.52Qa"); t.eq(F.formatMoney(12000000000000000000), "$12Qi")
		t.eq(F.formatMoney(2e19), "$20Qi"); t.eq(F.formatMoney(8000000000000000000), "$8Qi")
		for _, v in { 11000000000000, 35000000000000, 110000000000000, 12000000000000000, 352000000000000, 1120000000000000, 3520000000000000, 12000000000000000000, 2e19, 8000000000000000000 } do
			t.eq(string.find(F.formatMoney(v), "e+", 1, true), nil)
		end
	end,
	["valor de venta redondeado hacia abajo"] = function(t)
		t.eq(F.sellValue({ Roca = 3, Cobre = 1 }, 1), 18)
		t.eq(F.sellValue({ Hierro = 1 }, 1.15), 92)
		t.eq(F.sellValue({}, 2), 0)
	end,
	["intervalo mínimo entre golpes"] = function(t)
		t.near(F.minHitInterval(2), 0.4, 1e-9)
	end,
	["cristales por prestigio según el pozo"] = function(t)
		for p = 1, 10 do
			t.eq(F.crystalsFor(p), Config.Pits[p].crystals or 0)
		end
		for p = 3, 10 do
			t.truthy(F.crystalsFor(p) > F.crystalsFor(p - 1), "crecen con el pozo " .. p)
		end
	end,
	["precio de los desbloqueos"] = function(t)
		t.eq(F.unlockCost(1), nil)
		t.eq(F.unlockCost(11), nil)
		t.eq(F.unlockCost(2), Config.Pits[2].unlockCrystals)
		t.truthy(F.unlockCost(10) ~= nil)
	end,
	["requisito para prestigiar"] = function(t)
		t.eq(F.canPrestige(1, 1, 30), false)
		t.eq(F.canPrestige(2, 1, 0), true)
		t.eq(F.canPrestige(5, 5, 29), false)
		t.eq(F.canPrestige(5, 5, 30), true)
		t.eq(F.canPrestige(6, 5, 0), true)
	end,
	["costo de las mejoras permanentes"] = function(t)
		t.eq(F.perkCost("Fuerza", 0), 3)
		t.eq(F.perkCost("Fuerza", 1), 6)
		t.eq(F.perkCost("Tasador", 2), 9)
		t.eq(F.perkCost("Capital", 0), 2)
		t.eq(F.perkCost("Auto", 0), 150)
		t.eq(F.perkCost("Mochila", 0), 25)
		t.eq(F.perkCost("Mochila", 9), 250)
		t.eq(F.perkCost("Reliquias", 4), 300)
	end,
	["efecto de las mejoras permanentes"] = function(t)
		t.eq(F.perkEffect("Fuerza", 2), 1.8)
		t.near(F.perkEffect("Tasador", 1), 1.2, 1e-9)
		t.eq(F.perkEffect("Capital", 3), 1500)
		t.eq(F.perkEffect("Fuerza", 0), 1)
		t.eq(F.perkEffect("Auto", 0), 0)
		t.eq(F.perkEffect("Auto", 1), 1)
		t.near(F.perkEffect("Mochila", 10), 3, 1e-9)
		t.near(F.perkEffect("Reliquias", 5), 1.75, 1e-9)
	end,
	["el cofre del Pozo 1 da el Tier 2"] = function(t)
		t.eq(F.chestPitFor(2), 1)
		t.eq(F.chestPitFor(1), nil)
		t.eq(F.chestPitFor(3), 2)
		t.eq(F.chestPitFor(4), 3)
		t.eq(F.chestPitFor(5), 4)
		t.eq(F.chestPitFor(6), 5)
		t.eq(F.chestPitFor(7), 6)
		t.eq(F.chestPitFor(8), 7)
		t.eq(F.chestPitFor(9), 8)
		t.eq(F.chestPitFor(10), 9)
		t.eq(F.chestPitFor(11), nil)
	end,
	["el nombre del pozo lleva su artículo"] = function(t)
		t.eq(F.pitWithArticle(2), "la Caverna Cristalina")
		t.eq(F.pitWithArticle(4), "el Núcleo Volcánico")
		t.eq(F.pitWithArticle(5), "el Glaciar Abisal")
		t.eq(F.toPit(3), "a la Cámara Áurea")
		t.eq(F.toPit(4), "al Núcleo Volcánico")
	end,
	["los artículos arman bien los textos"] = function(t)
		t.eq(F.toPit(6), "a las Ruinas Preciosas")
		t.eq(F.toPit(5), "al Glaciar Abisal")
		t.eq(F.toPit(3), "a la Cámara Áurea")
		t.eq(F.pitWithArticle(6), "las Ruinas Preciosas")
		t.eq(F.toPit(7), "a la Fosa Radiactiva")
		t.eq(F.toPit(8), "al Abismo del Vacío")
		t.eq(F.toPit(9), "a la Fragua Solar")
		t.eq(F.toPit(10), "a la Dimensión Cósmica")
	end,
	["el Pozo 10 tiene Meteorito, Cristal Astral y Singularidad sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[10].ores
		t.eq(#ores, 3)
		local expected = {
			{ "Meteorito", "Meteorito", 17600000000000, 352000000000000 },
			{ "CristalAstral", "Cristal Astral", 48000000000000, 1120000000000000 },
			{ "Singularidad", "Singularidad", 128000000000000, 3520000000000000 },
		}
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].name, e[2]); t.eq(ores[i].hp, e[3]); t.eq(ores[i].reward, e[4])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[10].minTier, 10)
		t.eq(Config.Pits[10].minPrestiges, 23)
		t.eq(Config.Pits[10].portalTo, nil)
		t.eq(Config.Pits[10].chestTier, nil)
		t.eq(Config.Tiers[10].name, "Pico cósmico")
		t.eq(Config.Tiers[10].powerMult % 1, 0)
		t.eq(Config.Pits[9].portalTo, 10)
		t.eq(Config.Pits[9].chestTier, 10)
		t.eq(Config.Pits[11].name, "???")
	end,
	["el Pozo 9 tiene Topacio, Rubí Solar y Núcleo Estelar sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[9].ores
		t.eq(#ores, 3)
		local expected = {
			{ "Topacio", "Topacio", 880000000000, 11000000000000 },
			{ "RubiSolar", "Rubí Solar", 2400000000000, 35000000000000 },
			{ "NucleoEstelar", "Núcleo Estelar", 6400000000000, 110000000000000 },
		}
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].name, e[2]); t.eq(ores[i].hp, e[3]); t.eq(ores[i].reward, e[4])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[9].minTier, 9)
		t.eq(Config.Pits[9].minPrestiges, 20)
		t.eq(Config.Pits[9].portalTo, 10)
		t.eq(Config.Pits[9].chestTier, 10)
		t.eq(Config.Tiers[9].name, "Pico solar")
		t.eq(Config.Tiers[9].powerMult % 1, 0)
		t.eq(Config.Pits[8].portalTo, 9)
		t.eq(Config.Pits[8].chestTier, 9)
		t.eq(Config.Pits[10].name, "Dimensión Cósmica")
	end,
	["el Pozo 8 tiene Sombrita, Amatista Oscura y Materia Oscura sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[8].ores
		t.eq(#ores, 3)
		local expected = {
			{ "Sombrita", "Sombrita", 44000000000, 350000000000 },
			{ "AmatistaOscura", "Amatista Oscura", 120000000000, 1100000000000 },
			{ "MateriaOscura", "Materia Oscura", 320000000000, 3400000000000 },
		}
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].name, e[2]); t.eq(ores[i].hp, e[3]); t.eq(ores[i].reward, e[4])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[8].minTier, 8)
		t.eq(Config.Pits[8].minPrestiges, 17)
		t.eq(Config.Pits[8].portalTo, 9)
		t.eq(Config.Pits[8].chestTier, 9)
		t.eq(Config.Tiers[8].name, "Pico del vacío")
		t.eq(Config.Tiers[8].powerMult % 1, 0)
		t.eq(Config.Pits[7].portalTo, 8)
		t.eq(Config.Pits[7].chestTier, 8)
		t.eq(Config.Pits[9].name, "Fragua Solar")
	end,
	["el Pozo 7 tiene Titanio, Uranio y Plutonio sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[7].ores
		t.eq(#ores, 3)
		local expected = {
			{ "Titanio", "Titanio", 2200000000, 11000000000 },
			{ "Uranio", "Uranio", 6000000000, 36000000000 },
			{ "Plutonio", "Plutonio", 16000000000, 120000000000 },
		}
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].name, e[2]); t.eq(ores[i].hp, e[3]); t.eq(ores[i].reward, e[4])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[7].minTier, 7)
		t.eq(Config.Pits[7].minPrestiges, 14)
		t.eq(Config.Tiers[7].name, "Pico de fisión")
		t.eq(Config.Tiers[7].powerMult % 1, 0)
		t.eq(Config.Pits[6].portalTo, 7)
		t.eq(Config.Pits[6].chestTier, 7)
		t.eq(Config.Pits[8].name, "Abismo del Vacío")
	end,
	["el Pozo 6 tiene Jade, Malaquita y Reliquia Antigua sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[6].ores
		t.eq(#ores, 3)
		local expected = {
			{ "Jade", "Jade", 110000000, 320000000 },
			{ "Malaquita", "Malaquita", 300000000, 1050000000 },
			{ "Reliquia", "Reliquia Antigua", 800000000, 3500000000 },
		}
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].name, e[2]); t.eq(ores[i].hp, e[3]); t.eq(ores[i].reward, e[4])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[6].minTier, 6)
		t.eq(Config.Pits[6].minPrestiges, 11)
		t.eq(Config.Tiers[6].name, "Pico ancestral")
		t.eq(Config.Tiers[6].powerMult % 1, 0)
		t.eq(Config.Pits[5].portalTo, 6)
		t.eq(Config.Pits[5].chestTier, 6)
		t.eq(Config.Pits[7].name, "Fosa Radiactiva")
	end,
	["el Pozo 5 tiene Permafrost, Zafiro y Criocristal sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[5].ores
		t.eq(#ores, 3)
		local expected = { { "Permafrost", 5500000, 9000000 }, { "Zafiro", 15000000, 30000000 }, { "Criocristal", 40000000, 100000000 } }
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].hp, e[2]); t.eq(ores[i].reward, e[3])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[5].minTier, 5)
		t.eq(Config.Pits[5].minPrestiges, 8)
		t.eq(Config.Tiers[5].name, "Pico criogénico")
		t.eq(Config.Tiers[5].powerMult % 1, 0)
		t.eq(Config.Pits[4].portalTo, 5)
		t.eq(Config.Pits[4].chestTier, 5)
		t.eq(Config.Pits[6].name, "Ruinas Preciosas")
	end,
	["el Pozo 4 tiene Basalto, Obsidiana y Magma sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[4].ores
		t.eq(#ores, 3)
		local expected = { { "Basalto", 280000, 260000 }, { "Obsidiana", 750000, 850000 }, { "Magma", 2000000, 2800000 } }
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].hp, e[2]); t.eq(ores[i].reward, e[3])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[4].name, "Núcleo Volcánico")
		t.eq(Config.Pits[4].minTier, 4)
		t.eq(Config.Tiers[4].name, "Pico de diamante")
		t.eq(Config.Tiers[4].powerMult % 1, 0)
		t.eq(Config.Pits[3].portalTo, 4)
		t.eq(Config.Pits[3].chestTier, 4)
		t.eq(Config.Pits[5].name, "Glaciar Abisal")
	end,
	["el Pozo 3 tiene Plata, Oro y Platino sin huecos de capas"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local ores = Config.Pits[3].ores
		t.eq(#ores, 3)
		local expected = { { "Plata", 14000, 8500 }, { "Oro", 38000, 26000 }, { "Platino", 100000, 80000 } }
		for i, e in expected do
			t.eq(ores[i].id, e[1]); t.eq(ores[i].hp, e[2]); t.eq(ores[i].reward, e[3])
		end
		t.eq(ores[1].firstLayer, 1)
		for i = 2, #ores do
			t.eq(ores[i].firstLayer, ores[i - 1].lastLayer + 1)
		end
		t.eq(ores[#ores].lastLayer, Config.Pit.Layers)
		t.eq(Config.Pits[3].name, "Cámara Áurea")
		t.eq(Config.Pits[3].minTier, 3)
		t.eq(Config.Tiers[3].name, "Pico de acero")
		t.eq(Config.Tiers[3].powerMult % 1, 0)
		t.eq(Config.Pits[2].portalTo, 3)
		t.eq(Config.Pits[2].chestTier, 3)
		t.eq(Config.Pits[4].name, "Núcleo Volcánico")
	end,
	["se pica hasta 3 capas desde la primera sin terminar"] = function(t)
		t.eq(Config.Pit.MaxShaft, 3)
		t.eq(F.canDigLayer(1, 1), true)
		t.eq(F.canDigLayer(3, 1), true)
		t.eq(F.canDigLayer(4, 1), false)
		t.eq(F.canDigLayer(7, 5), true)
		t.eq(F.canDigLayer(8, 5), false)
	end,
	["el dinero de arranque vale unos mil bloques de la primera capa del pozo"] = function(t)
		local before = 0
		for p = 2, 10 do
			local def = Config.Pits[p]
			local blocks = def.startMoney / def.ores[1].reward
			t.truthy(blocks >= 500 and blocks <= 3000, string.format("Pozo %d: %.0f bloques", p, blocks))
			t.truthy(def.startMoney > before, "Pozo " .. p .. ": no baja respecto al anterior")
			before = def.startMoney
		end
	end,
	["una ganancia lleva un solo signo de dinero"] = function(t)
		t.eq(F.formatGain(15), "+$15"); t.eq(F.formatGain(2500), "+$2,500"); t.eq(F.formatGain(1250000), "+$1.25M")
	end,
}
