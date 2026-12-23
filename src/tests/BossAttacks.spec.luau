local Shared = game:GetService("ReplicatedStorage").Shared
local BossConfig = require(Shared.BossConfig)
local BossAttacks = require(Shared.BossAttacks)

local S = BossConfig.Brumito
local WALK = 16

local function polar(r: number, degrees: number, y: number?): Vector3
	local a = math.rad(degrees)
	return Vector3.new(math.sin(a) * r, y or 3, math.cos(a) * r)
end

-- Distancia al punto libre más cercano de la arena (rejilla de 1 stud), o math.huge.
local function nearestSafe(attack: any, pos: Vector3): number
	local best = math.huge
	for x = -39, 39 do
		for z = -39, 39 do
			local r = math.sqrt(x * x + z * z)
			if r >= 9 and r <= 39 then
				local p = Vector3.new(x, 3, z)
				local d = Vector3.new(x - pos.X, 0, z - pos.Z).Magnitude
				if d < best and not BossAttacks.hits(S, attack, p) then
					best = d
				end
			end
		end
	end
	return best
end

return {
	punchCentersOnPlayer = function(t)
		local a = BossAttacks.make(S, "Punch", Vector3.new(20, 3, 5), Random.new(1))
		t.eq(#a.circles, 1)
		t.near(a.circles[1].x, 20, 1e-6)
		t.near(a.circles[1].z, 5, 1e-6)
		t.eq(BossAttacks.hits(S, a, Vector3.new(27.9, 3, 5)), true)
		t.eq(BossAttacks.hits(S, a, Vector3.new(28.1, 3, 5)), false)
	end,
	rainKeepsGaps = function(t)
		for seed = 1, 200 do
			local rng = Random.new(seed)
			local pos = polar(rng:NextNumber(9, 39), rng:NextNumber(0, 360))
			local a = BossAttacks.make(S, "Rain", pos, rng)
			t.eq(#a.circles, 6, "semilla " .. seed)
			t.eq(BossAttacks.hits(S, a, pos), true, "sobre el jugador, semilla " .. seed)
			for i = 1, 6 do
				for j = i + 1, 6 do
					local p, q = a.circles[i], a.circles[j]
					local d = math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
					t.truthy(d >= 16 - 1e-6, "separación, semilla " .. seed)
				end
			end
		end
	end,
	waveAlternates = function(t)
		for seed = 1, 50 do
			local a = BossAttacks.make(S, "Wave", polar(25, seed * 7), Random.new(seed))
			local base = math.deg(a.angle)
			for _, d in { 30, 150, 270 } do
				t.eq(BossAttacks.hits(S, a, polar(25, base + d)), true, "marcada " .. d)
			end
			for _, d in { 90, 210, 330 } do
				t.eq(BossAttacks.hits(S, a, polar(25, base + d)), false, "libre " .. d)
			end
			t.eq(BossAttacks.hits(S, a, polar(25, seed * 7)), true, "incluye al jugador")
		end
	end,
	waveEdgeFavorsPlayer = function(t)
		local a = BossAttacks.make(S, "Wave", polar(30, 0), Random.new(3))
		local base = math.deg(a.angle)
		local half = math.deg(0.9 / 30) -- 0.9 studs dentro del borde
		local more = math.deg(1.2 / 30)
		t.eq(BossAttacks.hits(S, a, polar(30, base + half)), false)
		t.eq(BossAttacks.hits(S, a, polar(30, base + 60 - half)), false)
		t.eq(BossAttacks.hits(S, a, polar(30, base + more)), true)
	end,
	alwaysEscapable = function(t)
		for _, kind in { "Punch", "Rain", "Wave" } do
			for seed = 1, 200 do
				local rng = Random.new(seed)
				local pos = polar(rng:NextNumber(9, 39), rng:NextNumber(0, 360))
				local a = BossAttacks.make(S, kind :: any, pos, rng)
				local limit = WALK * (S.warnSeconds[kind] - 0.4)
				t.truthy(nearestSafe(a, pos) <= limit, kind .. " semilla " .. seed)
			end
			task.wait()
		end
	end,
	heightIgnored = function(t)
		local a = BossAttacks.make(S, "Punch", Vector3.new(20, 3, 0), Random.new(1))
		t.eq(BossAttacks.hits(S, a, Vector3.new(20, 10, 0)), true)
	end,
}
