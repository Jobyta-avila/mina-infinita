local PlayerState = require(game:GetService("ServerScriptService").Server.PlayerState)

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
		t.eq(PlayerState.power(s), 5); s.tier = 2; t.eq(PlayerState.power(s), 10)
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
}
