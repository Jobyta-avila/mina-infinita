local PickSwing = require(game:GetService("ReplicatedStorage").Shared.PickSwing)

local KINDS = { "Full", "Short", "Chatter" }

return {
	["el movimiento depende de los golpes por segundo"] = function(t)
		t.eq(PickSwing.kind(2), "Full")
		t.eq(PickSwing.kind(3.99), "Full")
		t.eq(PickSwing.kind(4), "Short")
		t.eq(PickSwing.kind(9), "Short")
		t.eq(PickSwing.kind(9.1), "Chatter")
		t.eq(PickSwing.kind(17.5), "Chatter")
		t.eq(PickSwing.kind(2, true), "Short", "movimiento reducido")
	end,
	["una vuelta del clip dura lo mismo que un golpe"] = function(t)
		for _, hits in { 0.5, 2, 3.5, 4, 6, 9 } do
			local kind = PickSwing.kind(hits)
			t.near(PickSwing.Clips[kind].length / PickSwing.speed(kind, 1 / hits), 1 / hits, 1e-6)
		end
		t.eq(PickSwing.speed("Chatter", 1 / 17.5), 1)
		t.eq(PickSwing.speed("Full", 0), 1)
	end,
	["cada clip empieza y termina en el impacto, y sube entre medias"] = function(t)
		for _, kind in KINDS do
			local first, last = PickSwing.pose(kind, 0), PickSwing.pose(kind, 1)
			local top = 0
			for step = 0, 20 do
				top = math.max(top, PickSwing.pose(kind, step / 20).shoulder)
			end
			for _, part in { "shoulder", "elbow", "wrist", "lean", "twist" } do
				t.near(first[part], last[part], 1e-6, kind .. " " .. part)
			end
			t.truthy(top > first.shoulder + 15, kind)
		end
	end,
	["el clip no toca las piernas ni el brazo izquierdo"] = function(t)
		for _, kind in KINDS do
			local sequence = PickSwing.build(kind)
			t.eq(sequence.Loop, true)
			for _, item in sequence:GetDescendants() do
				if item:IsA("Pose") and item.Weight > 0 then
					t.truthy(table.find({ "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand" }, item.Name), item.Name)
				end
			end
			sequence:Destroy()
		end
	end,
}
