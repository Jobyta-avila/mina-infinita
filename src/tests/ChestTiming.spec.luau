local Shared = game:GetService("ReplicatedStorage").Shared
local ChestTiming = require(Shared.ChestTiming)
local LID = require(Shared.Config).Room.LidOpenDegrees

local CASES = {
	{ name = "reward", pose = ChestTiming.reward, time = 2.5, final = Vector3.one },
	{ name = "buried", pose = ChestTiming.buried, time = 1.5 },
}

return {
	["empieza cerrado, termina abierto y dura lo acordado"] = function(t)
		for _, case in CASES do
			for _, reduced in { false, true } do
				t.eq(case.pose(0, reduced).lid, 0, case.name)
				t.near(case.pose(case.time, reduced).lid, LID, 0.001, case.name)
				t.eq(case.pose(case.time - 0.01, reduced).done, false, case.name)
				t.eq(case.pose(case.time, reduced).done, true, case.name)
			end
		end
	end,
	["la tapa rebota: se pasa y regresa"] = function(t)
		for _, case in CASES do
			local top = 0
			for i = 0, 100 do
				top = math.max(top, case.pose(case.time * i / 100, false).lid)
			end
			t.truthy(top > LID + 3 and top < LID + 20, case.name .. " " .. top)
		end
	end,
	["movimiento reducido: ni temblor, ni brinco, ni cambio de tamaño, ni rebote"] = function(t)
		for _, case in CASES do
			for i = 0, 100 do
				local pose = case.pose(case.time * i / 100, true)
				t.eq(pose.shake, 0, case.name)
				t.eq(pose.lift, 0, case.name)
				t.eq(pose.scale, Vector3.one, case.name)
				t.truthy(pose.lid <= LID + 0.001, case.name)
			end
		end
	end,
	["el cofre del pico queda quieto y de su tamaño antes de cambiar por el real"] = function(t)
		local pose = ChestTiming.reward(2.5, false)
		t.near((pose.scale - Vector3.one).Magnitude, 0, 0.001)
		t.eq(pose.shake, 0)
		t.eq(pose.lift, 0)
		t.eq(pose.fade, 1, "el pico ya no se ve")
	end,
	["el enterrado se encoge sin llegar a cero (Roblox no acepta tamaño 0)"] = function(t)
		for i = 0, 150 do
			local s = ChestTiming.buried(i / 100, false).scale
			t.truthy(s.X > 0 and s.Y > 0 and s.Z > 0)
		end
		t.truthy(ChestTiming.buried(1.5, false).scale.Y < 0.05)
	end,
}
