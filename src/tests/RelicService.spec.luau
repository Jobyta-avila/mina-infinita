local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local RelicService = require(Server.RelicService)
local PlayerState = require(Server.PlayerState)
local Config = require(Shared.Config)
local RelicConfig = require(Shared.RelicConfig)

local function mythicBand(pit: number): number
	return Config.Relics.mythic * Config.Relics.pitMult[pit]
end

return {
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
}
