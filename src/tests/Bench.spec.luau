local CollectionService = game:GetService("CollectionService")
local Server = game:GetService("ServerScriptService").Server
local BenchService = require(Server.BenchService)
local Prompts = require(Server.Prompts)

return {
	["tocar la banca no sienta a nadie"] = function(t)
		local seat = Instance.new("Seat")
		BenchService.prepare(seat)
		local touch = seat.CanTouch
		seat:Destroy()
		t.eq(touch, false)
	end,
	["todos los asientos del spawn piden el botón"] = function(t)
		-- Las pruebas corren antes de Prompts.setup: se revisa la etiqueta, que es la que pone el botón.
		local seats = 0
		for _, inst in workspace.Spawn:GetDescendants() do
			if inst:IsA("Seat") then
				seats += 1
				t.truthy(CollectionService:HasTag(inst, BenchService.Tag), inst:GetFullName() .. " no tiene la etiqueta")
			end
		end
		t.truthy(seats > 0, "no hay asientos")
	end,
	["solo se sienta quien está vivo y de pie, en un asiento libre"] = function(t)
		t.eq(BenchService.canSit({ Health = 100, Sit = false }, { Occupant = nil }), true)
		t.eq(BenchService.canSit({ Health = 0, Sit = false }, { Occupant = nil }), false)
		t.eq(BenchService.canSit({ Health = 100, Sit = true }, { Occupant = nil }), false)
		t.eq(BenchService.canSit({ Health = 100, Sit = false }, { Occupant = {} }), false)
	end,
	["el botón de la banca se activa de cerca"] = function(t)
		t.eq(Prompts.distanceFor(BenchService.Tag), 6)
	end,
}
