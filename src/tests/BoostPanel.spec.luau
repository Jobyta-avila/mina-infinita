-- Ventana "Elige una ayuda": que quepa en cada pantalla, que no responda a un toque que ya venía y que sus textos
-- salgan de los números de Config.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local Boosts = require(Shared.Boosts)
local HudScreen = require(Client.HudScreen)
local Sprites = require(Client.VetaSprites)
local BoostView = require(Client.BoostView)
local BoostPanel = require(Client.BoostPanel)

-- { ancho, alto, táctil }
local SCREENS = {
	{ 1920, 1080, false }, { 1366, 768, false }, { 1280, 720, false }, { 1024, 768, true }, { 1180, 820, true },
	{ 844, 390, true }, { 667, 375, true }, { 740, 360, true }, { 390, 844, true }, { 360, 640, true }, { 820, 1180, true },
}

local function each(fn)
	for _, s in SCREENS do
		local size = Vector2.new(s[1], s[2])
		fn(BoostView.layout(size, HudScreen.measure(size, s[3], not s[3], false)), size, s[3])
	end
end

return {
	["la ventana cabe entera en cada pantalla"] = function(t)
		each(function(l, size)
			local w, h = l.w * l.scale, l.h * l.scale
			t.truthy(w <= size.X, size.X .. " ancho")
			t.truthy(l.centerY - h / 2 >= 0 and l.centerY + h / 2 <= size.Y, size.X .. "x" .. size.Y .. " alto")
			t.eq(#l.cards, 3)
		end)
	end,
	["las tarjetas, el rótulo y Después no se enciman"] = function(t)
		each(function(l, size)
			local all = { l.title, l.later, l.cards[1], l.cards[2], l.cards[3] }
			for i, a in all do
				for j, b in all do
					if i < j then
						local apart = a.x + a.w <= b.x or b.x + b.w <= a.x or a.y + a.h <= b.y or b.y + b.h <= a.y
						t.truthy(apart, size.X .. "x" .. size.Y .. ": " .. i .. " y " .. j)
					end
				end
			end
		end)
	end,
	["en teléfono los botones miden 36 px o más"] = function(t)
		each(function(l, size, touch)
			if touch then
				t.truthy(l.pick * l.scale >= 36, size.X .. " Elegir")
				t.truthy(l.later.h * l.scale >= 36, size.X .. " Después")
			end
		end)
	end,
	["los botones responden a partir de 0.6 s"] = function(t)
		t.eq(BoostPanel.accepts(0, 0.59), false)
		t.eq(BoostPanel.accepts(0, 0.6), true)
	end,
	["cada ayuda tiene dibujo"] = function(t)
		for _, boost in Boosts.List do
			t.truthy(Sprites[BoostView.icon(boost.id)] ~= nil, boost.id)
		end
	end,
	["los textos dicen los números de verdad"] = function(t)
		t.eq(table.concat(Boosts.describe("Pico", 1), "|"), "+10 % de daño|Cada golpe|pega más fuerte")
		t.eq(table.concat(Boosts.describe("Pico", 2), "|"), "+20 % de daño|Cada golpe|pega mucho más fuerte")
		t.eq(table.concat(Boosts.describe("Ojo", 1), "|"), "Más vetas doradas|Rómpelas a tiempo y|debilitan a sus vecinos")
		t.eq(table.concat(Boosts.describe("Ojo", 2), "|"), "Aún más vetas|Salen en más|de la mitad de las capas")
		t.eq(table.concat(Boosts.describe("Racha", 1), "|"), "Combo más veloz|+10 % de velocidad extra|y frenesí de 10 s")
		t.eq(table.concat(Boosts.describe("Racha", 2), "|"), "Combo aún más veloz|+20 % de velocidad extra|y frenesí de 12 s")
	end,
}
