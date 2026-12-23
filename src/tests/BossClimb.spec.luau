local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local ParkourGen = require(Shared.ParkourGen)
local BossConfig = require(Shared.BossConfig)
local BossClimb = require(Shared.BossClimb)

local S = BossConfig.Brumito

return {
	counts = function(t)
		local want = { { 5, 8 }, { 6, 7 }, { 7, 6 } }
		for phase, w in want do
			local steps = BossClimb.steps(S, phase, 0.7)
			t.eq(#steps, w[1])
			for i, s in steps do
				t.eq(s.size, w[2])
				t.eq(s.moving, phase == 3 and (i == 3 or i == 5), "fase " .. phase .. " móvil " .. i)
			end
		end
	end,
	jumpsWithin65 = function(t)
		for phase = 1, 3 do
			local steps = BossClimb.steps(S, phase, 2)
			t.truthy(steps[1].y <= 0.65 * Config.Parkour.JumpHeight, "primera subida")
			for i = 2, #steps do
				local a, b = steps[i - 1], steps[i]
				local worst = 0
				for _, da in (if a.moving then { -2, 0, 2 } else { 0 }) do
					for _, db in (if b.moving then { -2, 0, 2 } else { 0 }) do
						local ax, az = a.x + math.sin(a.angle) * da, a.z + math.cos(a.angle) * da
						local bx, bz = b.x + math.sin(b.angle) * db, b.z + math.cos(b.angle) * db
						worst = math.max(worst, math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2) - (a.size + b.size) / 2)
					end
				end
				t.truthy(worst <= 0.65 * ParkourGen.reach(b.y - a.y), string.format("fase %d salto %d: %.2f", phase, i, worst))
			end
		end
	end,
	endsAtCore = function(t)
		for phase = 1, 3 do
			local yaw = 1.1
			local steps = BossClimb.steps(S, phase, yaw)
			local last = steps[#steps]
			local core = Vector3.new(math.sin(yaw) * S.coreRadius, S.coreHeight, math.cos(yaw) * S.coreRadius)
			t.truthy((core - Vector3.new(last.x, last.y + 3, last.z)).Magnitude < Config.Reach)
		end
	end,
	onFinalOnlyThere = function(t)
		local yaw = 0.4
		for phase = 1, 3 do
			local steps = BossClimb.steps(S, phase, yaw)
			local last, prev = steps[#steps], steps[#steps - 1]
			t.eq(BossClimb.onFinal(S, phase, yaw, Vector3.new(last.x, last.y + 3, last.z)), true)
			t.eq(BossClimb.onFinal(S, phase, yaw, Vector3.new(last.x, 3, last.z)), false, "debajo")
			t.eq(BossClimb.onFinal(S, phase, yaw, Vector3.new(prev.x, prev.y + 3, prev.z)), false, "penúltima")
		end
	end,
}
