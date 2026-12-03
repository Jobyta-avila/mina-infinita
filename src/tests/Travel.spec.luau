local Server = game:GetService("ServerScriptService").Server
local TravelService = require(Server.TravelService)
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
		t.eq(TravelService.deepestStartLayer(s), 1)
	end,
	["la última profundidad es la capa más honda"] = function(t)
		local s = PlayerState.new(1)
		s.deepestLayer = 17
		t.eq(TravelService.deepestStartLayer(s), 17)
	end,
}
