-- Botón "Vender" del HUD: qué muestra en cada caso y dónde cabe.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local HudScreen = require(Client.HudScreen)
local SellButton = require(game:GetService("ReplicatedStorage").Shared.SellButton)

local function mode(over: { [string]: any }): string
	local info: any = { inPit = true, owned = true, hasSold = true, forSale = true, checked = true, used = 12, capacity = 40 }
	for k, v in over do
		info[k] = v
	end
	return SellButton.mode(info)
end

return {
	["fuera del pozo no sale ni con el pase"] = function(t)
		t.eq(mode({ inPit = false }), "hidden")
		t.eq(mode({ inPit = false, owned = false, used = 40 }), "hidden")
	end,
	["con el pase cambia según lo que lleva la mochila"] = function(t)
		t.eq(mode({ used = 0 }), "empty")
		t.eq(mode({}), "sell")
		t.eq(mode({ used = 40 }), "full")
		t.eq(mode({ used = 45 }), "full")
	end,
	["con el pase funciona aunque nunca haya vendido"] = function(t)
		t.eq(mode({ hasSold = false }), "sell")
	end,
	["sin el pase se ofrece solo con la mochila llena"] = function(t)
		t.eq(mode({ owned = false, used = 39 }), "hidden")
		t.eq(mode({ owned = false, used = 40 }), "offer")
	end,
	["antes de la primera venta no se ofrece"] = function(t)
		t.eq(mode({ owned = false, used = 40, hasSold = false }), "hidden")
	end,
	["sin número de pase no se ofrece"] = function(t)
		t.eq(mode({ owned = false, used = 40, forSale = false }), "hidden")
	end,
	["mientras no se sepa si tiene el pase no se ofrece"] = function(t)
		t.eq(mode({ owned = false, used = 40, checked = false }), "hidden")
		t.eq(mode({ used = 40, checked = false }), "full")
	end,
	["la oferta ignora los toques recién aparecida"] = function(t)
		t.eq(SellButton.canBuy(10, 10.3), false)
		t.eq(SellButton.canBuy(10, 10.8), true)
		t.eq(SellButton.canBuy(nil, 10), false)
	end,
	["mientras carga la capacidad no sale como llena"] = function(t)
		t.eq(mode({ owned = false, used = 0, capacity = 0 }), "hidden")
		t.eq(mode({ used = 0, capacity = 0 }), "empty")
	end,
	["en un teléfono acostado va junto a la lámpara y de pie encima de la barra"] = function(t)
		t.truthy(SellButton.touchPlace(Vector2.new(844, 390), 1, 150).x >= 95)
		t.eq(SellButton.touchPlace(Vector2.new(390, 844), 0.83, 104).x, -52)
	end,
	["en pantallas táctiles no tapa la lámpara, la barra ni el salto"] = function(t)
		for _, size in { Vector2.new(320, 568), Vector2.new(390, 844), Vector2.new(568, 320), Vector2.new(667, 375), Vector2.new(844, 390), Vector2.new(932, 430), Vector2.new(834, 1194), Vector2.new(1194, 834) } do
			local m = HudScreen.measure(size, true, false, false)
			for _, offer in { true, false } do
				local w, h = SellButton.size(true, offer)
				local box = SellButton.touchPlace(size, m.scale, w)
				local left, right = size.X / 2 + box.x * m.scale, size.X / 2 + (box.x + w) * m.scale
				local bottom = box.up * m.scale -- desde el borde de abajo
				local top = bottom + h * m.scale
				local name = size.X .. "×" .. size.Y .. (if offer then " oferta" else " vender")
				t.truthy(left >= 0 and right <= size.X, name .. " se sale")
				t.truthy(left >= size.X / 2 + 95 or bottom >= 65, name .. " tapa la barra")
				-- Botón de salto de Roblox: 70 px (120 en tabletas).
				local small = math.min(size.X, size.Y) <= 500
				local jump = if small then 70 else 120
				local jumpLeft, jumpBottom = size.X - (jump * 1.5 - 10), if small then 20 else 90
				t.truthy(right <= jumpLeft or top <= jumpBottom or bottom >= jumpBottom + jump, name .. " tapa el salto")
			end
		end
	end,
}
