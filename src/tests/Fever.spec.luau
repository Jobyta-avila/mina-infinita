local Shared = game:GetService("ReplicatedStorage").Shared
local Fever = require(Shared.Fever)
local cfg = require(Shared.Config).Fever

local function chain(n)
	local c
	for i = 1, n do c = Fever.hit(c, 1, i, true, false) end
	return c
end

return {
	["la velocidad cambia al romper y la onda sale una vez"] = function(t)
		local c
		for i = 1, 20 do
			local nextChain, wave = Fever.hit(c, 1, i, true, false)
			c = nextChain
			t.eq(c.count, i)
			t.eq(wave, i == 15)
			t.eq(Fever.speed(i), if i == 20 then 1.75 elseif i >= 10 then 1.2 elseif i >= 5 then 1.1 else 1)
		end
	end,
	["golpear roca dura mantiene el tiempo sin sumar bloques"] = function(t)
		local c = Fever.hit(chain(5), 1, 9, false, false)
		t.eq(c.count, 5)
		t.eq(c.deadline, 9 + cfg.Window)
		t.eq(Fever.active(c, 1, c.deadline), nil)
		t.eq(Fever.active(c, 2, 9), nil)
	end,
	["la mochila de 20 con veta doble permite llegar al frenesí tras vender"] = function(t)
		local c = Fever.hit(chain(18), 1, 19, true, true)
		t.eq(c.count, 19)
		t.eq(c.paused, cfg.Window)
		c = Fever.hit(c, 1, 180, true, false)
		t.eq(c.count, 20)
		t.eq(c.deadline, 188)
		t.eq(c.paused, nil)
	end,
	["el frenesí conserva solo el tiempo restante al volver"] = function(t)
		local c = Fever.hit(chain(20), 1, 25, true, true)
		t.eq(c.paused, 3)
		c = Fever.hit(c, 1, 150, false, false)
		c = Fever.hit(c, 1, 152, true, false)
		t.eq(c.deadline, 153)
		c = Fever.hit(c, 1, 153, true, false)
		t.eq(c.count, 1)
	end,
	["cambiar de pozo descarta la pausa y un golpe solo no inicia combo"] = function(t)
		local c = Fever.hit(chain(10), 1, 11, true, true)
		t.eq(Fever.hit(c, 2, 111, false, false), nil)
		t.eq(Fever.hit(c, 2, 111, true, false).count, 1)
	end,
}
