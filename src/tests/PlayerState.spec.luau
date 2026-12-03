local PlayerState = require(game:GetService("ServerScriptService").Server.PlayerState)

return {
	["estado nuevo"] = function(t)
		local s = PlayerState.new(1)
		t.eq(s.money, 0)
		t.eq(PlayerState.stat(s, "Power"), 2)
		t.eq(s.backpack.capacity, 20)
		t.eq(s.deepestLayer, 0)
		t.eq(s.inPit, false)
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
