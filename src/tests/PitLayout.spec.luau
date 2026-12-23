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
	["el recorrido arranca en la cara inferior de la capa 30"] = function(t)
		t.eq(L.courseOrigin(1), Vector3.new(2000, -120, 0))
		t.eq(L.courseOrigin(2), Vector3.new(2200, -120, 0))
	end,
	["el jugador aparece 3 studs sobre el inicio, bajo la boca del pozo"] = function(t)
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		t.eq(L.startStand(1), L.courseOrigin(1) + Vector3.new(0, -Config.Parkour.StartDrop + 3, 0))
	end,
	["la meta sale del recorrido de cada pozo"] = function(t)
		local Courses = require(game:GetService("ReplicatedStorage").Shared.ParkourCourses)
		local f = Courses[2].finish
		t.eq(L.finishCenter(1, 2), L.courseOrigin(1) + Vector3.new(f.x, f.y, f.z))
		t.eq(L.finishStand(1, 2), L.finishCenter(1, 2) + Vector3.new(0, 3, 0))
		t.eq(L.roomStandPosition(1, 2), L.finishStand(1, 2))
	end,
	["el portal queda al fondo de la meta y el cofre a la derecha"] = function(t)
		-- Se llega desde -Z (el recorrido avanza hacia +Z): mirando hacia +Z, la derecha es -X.
		local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
		local center = L.finishCenter(1, 1)
		local portal, chest = L.portalSpot(1, 1), L.chestSpot(1, 1)
		t.eq(portal.Y, center.Y)
		t.eq(chest.Y, center.Y)
		t.near(L.chestSpot(1, 1, true).Y, center.Y + Config.Room.ChestPedestalHeight, 1e-3)
		t.truthy(portal.Z > center.Z + 4, "el portal no está al fondo")
		t.near(portal.X, center.X, 1e-3)
		t.truthy(chest.X < center.X - 8, "el cofre no está a la derecha")
		t.near(chest.Z, center.Z, 1e-3)
		t.truthy((portal - chest).Magnitude > 2 * Config.Room.PromptDistance)
		t.truthy(math.abs(portal.Z - center.Z) < 12)
		t.truthy(math.abs(chest.X - center.X) < 12)
	end,
	["la boca del pozo más cercano queda al nivel de la plataforma"] = function(t)
		for _, slot in { 1, 3 } do
			local mouth = L.mouthNear(L.platformPosition(slot))
			t.eq(mouth, L.slotOrigin(slot) + Vector3.new(0, 12, 0), "espacio " .. slot)
		end
	end,
	["se distingue estar en la plataforma de estar sobre los bloques"] = function(t)
		t.eq(L.onPlatform(L.platformPosition(1).Y), true)
		t.eq(L.onPlatform(L.standPosition(1, 1).Y), false)
		t.eq(L.onPlatform(L.standPosition(1, 9).Y), false)
	end,
}
