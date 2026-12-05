local L = require(game:GetService("ReplicatedStorage").Shared.PitLayout)

return {
	["origen de cada espacio de pozo"] = function(t)
		t.eq(L.slotOrigin(1), Vector3.new(2000, 0, 0))
		t.eq(L.slotOrigin(2), Vector3.new(2200, 0, 0))
	end,
	["centro de los bloques"] = function(t)
		t.eq(L.blockPosition(1, 1, 1, 1), Vector3.new(1990, -2, -10))
		t.eq(L.blockPosition(1, 30, 6, 6), Vector3.new(2010, -118, 10))
	end,
	["punto donde aparece el jugador"] = function(t)
		t.eq(L.standPosition(1, 1), Vector3.new(2000, 3, 0))
		t.eq(L.standPosition(1, 10), Vector3.new(2000, -33, 0))
	end,
	["capa de una altura"] = function(t)
		t.eq(L.layerAtY(-2), 1)
		t.eq(L.layerAtY(-118), 30)
		t.eq(L.layerAtY(-0.01), 1)
		t.truthy(L.layerAtY(3) <= 0)
	end,
	["la sala deja 16 studs bajo la capa 30"] = function(t)
		t.eq(L.roomFloorY(1), L.slotOrigin(1).Y - 30 * 4 - 16)
	end,
	["la posición en la sala está 3 studs sobre su suelo, en el centro"] = function(t)
		local p = L.roomStandPosition(1)
		local center = L.standPosition(1, 1)
		t.eq(p.X, center.X)
		t.eq(p.Z, center.Z)
		t.eq(p.Y, L.roomFloorY(1) + 3)
	end,
	["portal y cofre en paredes opuestas de la sala"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local origin = L.slotOrigin(1)
		local portal, chest = L.portalSpot(1), L.chestSpot(1)
		t.eq(portal.Y, L.roomFloorY(1))
		t.eq(chest.Y, L.roomFloorY(1))
		t.truthy(portal.Z < origin.Z and origin.Z < chest.Z)
		t.truthy((portal - chest).Magnitude > 2 * Config.Room.PromptDistance)
		t.truthy(math.abs(portal.Z - origin.Z) < 12)
		t.truthy(math.abs(chest.Z - origin.Z) < 12)
	end,
}
