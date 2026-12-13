local PlayerState = require(game:GetService("ServerScriptService").Server.PlayerState)
local SPEED = require(game:GetService("ReplicatedStorage").Shared.Config).MiningSpeed -- ritmo: multiplica el poder

return {
	["estado nuevo"] = function(t)
		local s = PlayerState.new(1)
		t.eq(s.money, 0)
		t.eq(PlayerState.stat(s, "Power"), 2)
		t.eq(s.backpack.capacity, 20)
		t.eq(PlayerState.deepestIn(s, 1), 0)
		t.eq(s.pit == nil, true)
	end,
	["estado nuevo por pozo y tier"] = function(t)
		local s = PlayerState.new(1)
		t.eq(s.pit, nil); t.eq(s.unlockedPit, 1); t.eq(s.tier, 1)
		t.eq(PlayerState.deepestIn(s, 1), 0); t.eq(PlayerState.deepestIn(s, 2), 0)
	end,
	["el poder efectivo multiplica por el tier"] = function(t)
		local s = PlayerState.new(1); s.levels.Power = 3
		t.near(PlayerState.power(s), 5 * SPEED, 1e-9); s.tier = 2; t.near(PlayerState.power(s), 10 * SPEED, 1e-9)
	end,
	["subir capacidad conserva lo que había"] = function(t)
		local s = PlayerState.new(1)
		s.backpack.counts.Roca = 3
		s.backpack.used = 3
		s.levels.Capacity = 2
		PlayerState.refreshCapacity(s)
		t.eq(s.backpack.capacity, 30)
		t.eq(s.backpack.used, 3)
		t.eq(s.backpack.counts.Roca, 3)
	end,
	["un estado nuevo empieza sin reliquias"] = function(t)
		local s = PlayerState.new(1)
		t.eq(next(s.relics), nil)
		t.eq(next(s.titles), nil)
		t.eq(s.equippedTitle, "")
	end,
	["el estado nuevo trae lo permanente en cero"] = function(t)
		local s = PlayerState.new(1)
		t.eq(s.crystals, 0); t.eq(s.prestiges, 0); t.eq(s.roundEarned, 0)
		t.eq(s.perks.Fuerza, 0); t.eq(s.perks.Tasador, 0); t.eq(s.perks.Capital, 0)
		t.eq(s.saveEnabled, false); t.eq(s.loadFailed, false); t.eq(s.permDirty, false)
	end,
	["Fuerza de cristal multiplica el poder"] = function(t)
		local s = PlayerState.new(1)
		s.perks.Fuerza = 2
		t.near(PlayerState.power(s), 3.6 * SPEED, 1e-9)
	end,
	["una ronda nueva no tiene cofres reclamados"] = function(t)
		t.eq(next(PlayerState.new(1).chestsClaimed), nil)
	end,
}
