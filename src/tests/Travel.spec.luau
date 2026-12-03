local Server = game:GetService("ServerScriptService").Server
local TravelService = require(Server.TravelService)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)

return {
	["se puede viajar al empezar"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.canTravel(s, 0), true)
	end,
	["hay que esperar 5 segundos entre viajes"] = function(t)
		local s = PlayerState.new(1)
		s.lastTravel = 0
		t.eq(TravelService.canTravel(s, 4.9), false)
		t.eq(TravelService.canTravel(s, 5), true)
	end,
	["sin haber picado, la última profundidad es la capa 1"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.deepestStartLayer(s, 1), 1)
	end,
	["solo se entra a pozos desbloqueados"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.canEnter(s, 1), true)
		t.eq(TravelService.canEnter(s, 2), false)
		s.unlockedPit = 2
		t.eq(TravelService.canEnter(s, 2), true)
	end,
	["destinos inválidos se rechazan"] = function(t)
		local s = PlayerState.new(1)
		s.unlockedPit = 3
		for _, bad in { 0, 3, 99, 1.5, "1", nil, {}, 0 / 0 } do
			t.eq(TravelService.canEnter(s, bad :: any), false, tostring(bad))
		end
	end,
	["la última profundidad se cuenta por pozo"] = function(t)
		local s = PlayerState.new(1)
		s.deepest[1] = 17
		t.eq(TravelService.deepestStartLayer(s, 1), 17)
		t.eq(TravelService.deepestStartLayer(s, 2), 1)
	end,
	["quien entró sin pozo libre recibe uno al viajar"] = function(t)
		local s = PlayerState.new(4242)
		local ok = TravelService.ensureSlot(s)
		local slot = s.slot
		if slot then
			PitService.freeSlot(slot)
		end
		t.eq(ok, true)
		t.truthy(slot ~= nil, "no se asignó pozo")
	end,
	["con todos los pozos ocupados no se puede entrar"] = function(t)
		local taken = {}
		while true do
			local slot = PitService.allocateSlot(5000 + #taken)
			if slot == nil then
				break
			end
			table.insert(taken, slot)
		end
		local s = PlayerState.new(4243)
		-- pcall: los espacios se liberan aunque falle, si no el jugador real se queda sin pozo.
		local called, ok = pcall(TravelService.ensureSlot, s)
		for _, slot in taken do
			PitService.freeSlot(slot)
		end
		if s.slot then
			PitService.freeSlot(s.slot)
		end
		t.truthy(called, tostring(ok))
		t.eq(ok, false)
		t.eq(s.slot, nil)
	end,
	["no empieza un viaje mientras otro sigue en curso"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.tryBegin(s), true)
		t.eq(TravelService.tryBegin(s), false)
		TravelService.finish(s)
		t.eq(TravelService.tryBegin(s), true)
	end,
}
