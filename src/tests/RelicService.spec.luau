local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local RelicService = require(Server.RelicService)
local PlayerState = require(Server.PlayerState)
local Config = require(Shared.Config)
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)

local function mythicBand(pit: number): number
	return Config.Relics.mythic * Config.Relics.pitMult[pit]
end

local realNew = PlayerState.new
-- Jugador con el guardado ya cargado (las tiradas esperan a la carga).
local PlayerState = table.clone(PlayerState)
function PlayerState.new(id: number)
	local s = realNew(id)
	s.saveEnabled = true
	return s
end

return {
	["el Buscador de reliquias agranda las franjas"] = function(t)
		local total = Config.Relics.mythic + Config.Relics.rare + 2 * Config.Relics.common
		local r = total * 1.1 -- justo fuera de las franjas del Pozo 1
		local plain = PlayerState.new(2)
		plain.prestiges = 1
		t.eq(RelicService.onBlockBroken(plain, 1, r), nil)
		local lucky = PlayerState.new(3)
		lucky.prestiges = 1
		lucky.perks.Reliquias = 1
		t.truthy(RelicService.onBlockBroken(lucky, 1, r) ~= nil, "con nivel 1 sale una reliquia")
	end,
	["mientras carga el guardado no sale nada (la carga lo pisaría)"] = function(t)
		local s = realNew(1)
		s.prestiges = 1
		local id, titles = RelicService.onBlockBroken(s, 1, mythicBand(1) / 2)
		t.eq(id, nil)
		t.eq(#titles, 0)
		t.eq(next(s.relics), nil)
		s.loadFailed = true -- sin guardado se juega igual
		t.eq(RelicService.onBlockBroken(s, 1, mythicBand(1) / 2), "Relic_P01_4")
	end,
	["romper con r en la franja mítica guarda la reliquia y avisa el título al completar"] = function(t)
		local s = PlayerState.new(1)
		s.prestiges = 1
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true }
		local id, titles = RelicService.onBlockBroken(s, 1, mythicBand(1) / 2)
		t.eq(id, "Relic_P01_4")
		t.eq(#titles, 1)
		t.eq(titles[1], "Title_P01")
		t.eq(s.relics.Relic_P01_4, true)
		t.eq(s.titles.Title_P01, true)
		t.eq(s.permDirty, true)
	end,
	["con las 4 del pozo no cambia nada"] = function(t)
		local s = PlayerState.new(1)
		s.prestiges = 5
		s.money = 42
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true, Relic_P01_4 = true }
		local id, titles = RelicService.onBlockBroken(s, 1, mythicBand(1) / 2)
		t.eq(id, nil)
		t.eq(#titles, 0)
		t.eq(s.money, 42)
		t.eq(s.permDirty, false)
		local n = 0
		for _ in s.relics do
			n += 1
		end
		t.eq(n, 4)
	end,
	["la reliquia 40 da también la Leyenda"] = function(t)
		local s = PlayerState.new(1)
		s.prestiges = 1
		for _, r in RelicConfig.Relics do
			s.relics[r.id] = true
		end
		s.relics.Relic_P10_4 = nil
		local id, titles = RelicService.onBlockBroken(s, 10, mythicBand(10) / 2)
		t.eq(id, "Relic_P10_4")
		t.eq(#titles, 2)
		t.eq(titles[1], "Title_P10")
		t.eq(titles[2], "Title_Legend")
		t.eq(s.titles.Title_Legend, true)
	end,
	["sin pozo no sale nada"] = function(t)
		local s = PlayerState.new(1)
		local id, titles = RelicService.onBlockBroken(s, nil :: any, 0)
		t.eq(id, nil)
		t.eq(#titles, 0)
	end,
	["picar suma fragmentos del pozo: 20 bloques, uno; el Buscador acelera"] = function(t)
		local s = PlayerState.new(1)
		local gained, ready = RelicService.addBlocks(s, 1, 19)
		t.eq(gained, 0); t.eq(ready, false); t.eq(s.fragments[1], 1900)
		gained, ready = RelicService.addBlocks(s, 1, 1)
		t.eq(gained, 1); t.eq(ready, false); t.eq(s.fragments[1], 2000); t.eq(s.fragments[2], nil)
		gained, ready = RelicService.addBlocks(s, 1, 80)
		t.eq(gained, 4); t.eq(ready, true)
		local fast = PlayerState.new(2)
		fast.perks.Reliquias = 5
		RelicService.addBlocks(fast, 1, 1)
		t.eq(fast.fragments[1], 175)
	end,
	["sin fragmentos mientras carga el guardado, sin pozo o con el pozo completo"] = function(t)
		local loading = realNew(1)
		t.eq((RelicService.addBlocks(loading, 1, 40)), 0); t.eq(next(loading.fragments), nil)
		local s = PlayerState.new(1)
		t.eq((RelicService.addBlocks(s, nil :: any, 40)), 0)
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true, Relic_P01_4 = true }
		t.eq((RelicService.addBlocks(s, 1, 40)), 0)
		t.eq(next(s.fragments), nil)
	end,
	["un fragmento de geoda es exacto, para en el tope y avisa cuando ya alcanza"] = function(t)
		local s = PlayerState.new(1)
		s.perks.Reliquias = 10
		local gained, ready = RelicService.addFragment(s, 1)
		t.eq(gained, 1); t.eq(ready, false); t.eq(s.fragments[1], 2000)
		s.fragments[1] = 4 * 2000 + 700
		gained, ready = RelicService.addFragment(s, 1)
		t.eq(gained, 1); t.eq(ready, true); t.eq(s.fragments[1], 5 * 2000 + 700)
		s.fragments[1] = Relics.clampPoints(s.relics, 1, math.huge)
		t.eq((RelicService.addFragment(s, 1)), 0, "ya no caben más")
		s.fragments[1] = nil
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true, Relic_P01_4 = true }
		t.eq((RelicService.addFragment(s, 1)), 0)
		t.eq((RelicService.addFragment(realNew(2), 1)), 0, "sin partida cargada")
	end,
	["armar cobra una vez, guarda la reliquia y deja el resto"] = function(t)
		local s = PlayerState.new(1)
		s.fragments[1] = 7 * 2000 + 300
		local ok, titles = RelicService.build(s, "Relic_P01_2")
		t.eq(ok, true); t.eq(#titles, 0)
		t.eq(s.relics.Relic_P01_2, true); t.eq(s.fragments[1], 2 * 2000 + 300); t.eq(s.permDirty, true)
		t.eq((RelicService.build(s, "Relic_P01_2")), false, "dos pulsaciones cobran una vez")
		t.eq(s.fragments[1], 2 * 2000 + 300)
	end,
	["armar la última da el título y borra lo que sobra"] = function(t)
		local s = PlayerState.new(1)
		s.prestiges = 1
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true }
		s.fragments[1] = 20 * 2000
		local ok, titles = RelicService.build(s, "Relic_P01_4")
		t.eq(ok, true); t.eq(titles[1], "Title_P01"); t.eq(s.titles.Title_P01, true); t.eq(s.fragments[1], nil)
	end,
	["armar se rechaza con datos raros, sin alcanzar, sin prestigio o cargando"] = function(t)
		local s = PlayerState.new(1)
		s.fragments[1] = 42 * 2000
		for _, bad in { 7, {}, "Falsa", "Relic_P02_1", "Relic_P01_4" } :: { any } do
			t.eq((RelicService.build(s, bad)), false)
		end
		t.eq((RelicService.build(s, nil)), false)
		t.eq(s.fragments[1], 42 * 2000); t.eq(next(s.relics), nil); t.eq(s.permDirty, false)
		local loading = realNew(2)
		loading.fragments[1] = 42 * 2000
		t.eq((RelicService.build(loading, "Relic_P01_1")), false)
	end,
	["hallar por suerte recorta lo ahorrado al nuevo tope"] = function(t)
		local s = PlayerState.new(1)
		s.prestiges = 1
		s.fragments[1] = 42 * 2000
		t.eq((RelicService.onBlockBroken(s, 1, mythicBand(1) / 2)), "Relic_P01_4")
		t.eq(s.fragments[1], 22 * 2000)
	end,
}
