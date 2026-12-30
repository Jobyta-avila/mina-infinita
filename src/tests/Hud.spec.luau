-- HUD "Veta Viva": medidas por pantalla y dibujos de todos los minerales.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local HudScreen = require(Client.HudScreen)
local EventSign = require(Client.EventSign)
local Sprites = require(Client.VetaSprites)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

return {
	["computadora a 1080p va a tamaño de diseño"] = function(t)
		local m = HudScreen.measure(Vector2.new(1920, 1080), false, true, false)
		t.eq(m.compact, false); t.eq(m.scale, 1)
	end,
	["una laptop chica no baja del mínimo legible"] = function(t)
		local m = HudScreen.measure(Vector2.new(1366, 768), false, true, false)
		t.eq(m.compact, false); t.eq(m.scale, 0.8)
	end,
	["laptop con pantalla táctil y teclado sigue como computadora"] = function(t)
		t.eq(HudScreen.measure(Vector2.new(1920, 1080), true, true, false).compact, false)
	end,
	["teléfono acostado y iPad usan el modo compacto"] = function(t)
		local phone = HudScreen.measure(Vector2.new(844, 390), true, false, false)
		t.eq(phone.compact, true); t.eq(phone.stacked, false); t.eq(phone.scale, 1)
		local pad = HudScreen.measure(Vector2.new(1194, 834), true, false, false)
		t.eq(pad.compact, true); t.truthy(pad.scale > 1.3)
	end,
	["teléfono de pie pasa la ubicación a otra fila"] = function(t)
		t.eq(HudScreen.measure(Vector2.new(390, 844), true, false, false).stacked, true)
		t.eq(HudScreen.measure(Vector2.new(390, 844), true, true, false).stacked, true) -- aunque haya teclado
	end,
	["en teléfono, el cartel del pozo y el del evento no tapan la misión rápida"] = function(t)
		local phone = HudScreen.Phone
		local questRight = phone.QuestLeft + phone.QuestWidth * phone.QuestScale
		for _, size in { Vector2.new(320, 568), Vector2.new(360, 640), Vector2.new(390, 844), Vector2.new(430, 932), Vector2.new(690, 1100), Vector2.new(844, 390), Vector2.new(568, 320), Vector2.new(834, 1194) } do
			local m = HudScreen.measure(size, true, false, false)
			local width = size.X / m.scale
			local center = width / 2 + HudScreen.signShift(m)
			local event = EventSign.place(size.X, m)
			t.eq(event.X.Offset, HudScreen.signShift(m), "el evento va justo debajo del cartel")
			t.truthy(center - phone.SignWidth / 2 >= questRight + 8, size.X .. "×" .. size.Y .. " se encima con la misión")
			t.truthy(center + phone.SignWidth / 2 <= width - 8, size.X .. "×" .. size.Y .. " se sale por la derecha")
		end
	end,
	["la consola va más grande que la computadora"] = function(t)
		t.truthy(HudScreen.measure(Vector2.new(1920, 1080), false, false, true).scale > 1.1)
	end,
	["cada mineral tiene su dibujo"] = function(t)
		for _, pit in Config.Pits do
			for _, ore in pit.ores do
				t.truthy(Sprites["min_" .. string.gsub(ore.model or "", "^Block_", "")] ~= nil)
			end
		end
	end,
	["la barra de combo cabe entre la misión y el medidor de capas"] = function(t)
		local left = HudScreen.Left
		local combo = left.QuestTop + left.QuestHeight + left.Gap
		t.truthy(combo + left.ComboHeight + left.Gap <= left.ShaftTop, "el medidor empieza en " .. left.ShaftTop)
	end,
}
