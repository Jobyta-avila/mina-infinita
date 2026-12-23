-- Marcador de la pelea contra un jefe: qué cristales quedan y que las piezas no se tapen en ninguna pantalla.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Layout = require(Client.BossHudLayout)
local HudScreen = require(Client.HudScreen)
local Sprites = require(Client.VetaSprites)
local VetaArt = require(Client.VetaArt)
local BossConfig = require(game:GetService("ReplicatedStorage").Shared.BossConfig)

local PHASES = BossConfig.Brumito.phases -- 8, 10 y 12 golpes
local TOP = 58 -- barra de Roblox

local function count(list: { boolean }): number
	local n = 0
	for _, on in list do
		n += if on then 1 else 0
	end
	return n
end

local function apart(a: Rect, b: Rect): boolean
	return a.Max.X <= b.Min.X or b.Max.X <= a.Min.X or a.Max.Y <= b.Min.Y or b.Max.Y <= a.Min.Y
end

return {
	["un cristal por golpe, todos llenos al empezar"] = function(t)
		local list = Layout.crystals(PHASES, 1, 0)
		t.eq(#list, 30); t.eq(count(list), 30)
	end,
	["los golpes apagan cristales de derecha a izquierda"] = function(t)
		local list = Layout.crystals(PHASES, 1, 3)
		t.eq(count(list), 27)
		t.eq(list[27], true); t.eq(list[28], false); t.eq(list[30], false)
	end,
	["la fase 2 empieza con el tramo de la fase 1 apagado"] = function(t)
		local list = Layout.crystals(PHASES, 2, 0)
		t.eq(count(list), 22); t.eq(list[22], true); t.eq(list[23], false)
	end,
	["repetir la fase devuelve solo los cristales de esa fase"] = function(t)
		t.eq(count(Layout.crystals(PHASES, 3, 5)), 7)
		t.eq(count(Layout.crystals(PHASES, 3, 0)), 12)
	end,
	["el último golpe la deja vacía, y nunca baja de cero"] = function(t)
		t.eq(count(Layout.crystals(PHASES, 3, 12)), 0)
		t.eq(count(Layout.crystals(PHASES, 3, 99)), 0)
	end,
	["las piezas caben y no se tapan en ninguna pantalla"] = function(t)
		local screens = {
			{ Vector2.new(1920, 1080), false, true, false }, { Vector2.new(1366, 768), false, true, false },
			{ Vector2.new(1920, 1080), false, false, true }, { Vector2.new(844, 390), true, false, false },
			{ Vector2.new(667, 375), true, false, false }, { Vector2.new(390, 844), true, false, false },
			{ Vector2.new(320, 568), true, false, false }, { Vector2.new(1194, 834), true, false, false },
		}
		for _, s in screens do
			local size = s[1] :: Vector2
			local m = HudScreen.measure(size, s[2] :: boolean, s[3] :: boolean, s[4] :: boolean)
			local free = (size - Vector2.new(0, TOP)) / m.scale -- la pantalla en medidas de diseño
			local at = Layout.layout(m, free)
			local list = { at.bar, at.hearts, at.notice }
			for i, a in list do
				if a.Min.X < 0 or a.Min.Y < 0 or a.Max.X > free.X or a.Max.Y > free.Y then
					error(string.format("la pieza %d se sale en %s: %s", i, tostring(size), tostring(a)))
				end
				for j = i + 1, #list do
					if not apart(a, list[j]) then
						error(string.format("las piezas %d y %d se tapan en %s", i, j, tostring(size)))
					end
				end
			end
		end
	end,
	["cada aviso de la pelea tiene su dibujo, en una lámina subida"] = function(t)
		for _, icon in { "ico_brumito", "ico_brumito_cansado", "ico_corazon", "ico_corazon_vacio", "ico_puno", "ico_tempano", "ico_pick" } do
			t.truthy(Sprites[icon] ~= nil)
			t.truthy(VetaArt.Sheets[Sprites[icon].sheet] ~= nil)
		end
	end,
}
