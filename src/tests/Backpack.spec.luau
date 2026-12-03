local Backpack = require(game:GetService("ReplicatedStorage").Shared.Backpack)

return {
	["añade hasta llenarse"] = function(t)
		local bp = Backpack.new(2)
		t.eq(Backpack.add(bp, "Roca"), true)
		t.eq(Backpack.add(bp, "Cobre"), true)
		t.eq(Backpack.add(bp, "Roca"), false)
		t.eq(bp.used, 2)
		t.eq(bp.counts.Roca, 1)
	end,
	["vaciar deja la capacidad igual"] = function(t)
		local bp = Backpack.new(5)
		Backpack.add(bp, "Roca")
		Backpack.clear(bp)
		t.eq(bp.used, 0)
		t.eq(next(bp.counts), nil)
		t.eq(bp.capacity, 5)
	end,
}
