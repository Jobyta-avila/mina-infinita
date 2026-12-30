-- Celebración de un rescate: que quepa en cada pantalla, que nada se encime, que los movimientos no peguen brincos y que
-- la configuración apunte a cosas que existen.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.RescueConfig)
local Show = require(Shared.RescueShow)
local Sprites = require(Client.VetaSprites)

-- { ancho, alto, táctil }
local SCREENS = {
	{ 1920, 1080, false }, { 2560, 1440, false }, { 1366, 768, false }, { 1280, 720, false }, { 1024, 768, true }, { 1180, 820, true },
	{ 844, 390, true }, { 932, 430, true }, { 667, 375, true }, { 740, 360, true }, { 390, 844, true }, { 360, 640, true }, { 820, 1180, true },
}

local function each(fn)
	for _, s in SCREENS do
		fn(Show.layout(Vector2.new(s[1], s[2]), false), Vector2.new(s[1], s[2]), s[3], s[1] .. "x" .. s[2])
	end
end

local function apart(a, b): boolean
	return a.x + a.w <= b.x or b.x + b.w <= a.x or a.y + a.h <= b.y or b.y + b.h <= a.y
end

local function inside(a, b): boolean
	return a.x >= b.x and a.y >= b.y and a.x + a.w <= b.x + b.w and a.y + a.h <= b.y + b.h
end

return {
	["la ventana cabe entera en cada pantalla"] = function(t)
		each(function(l, size, _, name)
			t.truthy(l.w * l.scale <= size.X and l.h * l.scale <= size.Y, name)
			t.truthy(inside(l.title, { x = 0, y = 0, w = l.w, h = l.h }), name .. " título")
			t.truthy(l.card.y + l.card.h + 10 <= l.h, name .. " tarjeta")
		end)
	end,
	["cada pantalla usa su acomodo"] = function(t)
		t.eq(Show.layout(Vector2.new(1920, 1080), false).form, "pc")
		t.eq(Show.layout(Vector2.new(1180, 820), false).form, "pc")
		t.eq(Show.layout(Vector2.new(844, 390), false).form, "movil")
		t.eq(Show.layout(Vector2.new(390, 844), false).form, "vertical")
	end,
	["el escenario, el premio y el botón van dentro y no se enciman"] = function(t)
		each(function(l, _, _, name)
			for _, part in { l.stage, l.reward, l.go, l.skip } do
				t.truthy(inside(part, l.card), name)
			end
			t.truthy(apart(l.stage, l.reward) and apart(l.reward, l.go) and apart(l.stage, l.go), name)
			t.truthy(apart(l.bubble, l.reward) and apart(l.bubble, l.title), name .. " globo")
		end)
	end,
	["en pantallas táctiles los botones miden 36 px o más"] = function(t)
		each(function(l, _, touch, name)
			if touch then
				t.truthy(l.go.h * l.scale >= 36 and l.skip.h * l.scale >= 36, name)
			end
		end)
	end,
	["el personaje no pega brincos de un instante al siguiente"] = function(t)
		local last = nil
		for i = 0, 1200 do
			local now = i / 200
			local p = Show.pose(now)
			if p and last then
				t.truthy(math.abs(p.y - last.y) < 0.05, "altura en " .. now)
				t.truthy(math.abs(p.left - last.left) < 0.1 and math.abs(p.right - last.right) < 0.1, "manos en " .. now)
				t.truthy(math.abs(p.wave - last.wave) < 0.2, "saludo en " .. now)
			end
			last = p
		end
	end,
	["sale de la madriguera, salta y termina en el suelo saludando"] = function(t)
		t.eq(Show.pose(0.5), nil)
		t.eq(Show.pose(1.2).inside, true)
		t.truthy(Show.pose(1.75).y > 0.1)
		local last = Show.pose(Show.End)
		t.eq(last.y, 0)
		t.eq(last.right, 1)
		t.near(last.left, 0, 0.001)
	end,
	["al final todo está en su sitio y de tamaño normal"] = function(t)
		t.eq(Show.title(0), 0)
		t.truthy(Show.title(0.8) > 1.1)
		t.eq(Show.title(Show.End), 1)
		t.eq(Show.go(Show.End), 1)
		for _, name in { "veil", "light", "card", "bubble", "reward", "state" } do
			t.near(Show.back(Show.End, Show.T[name]), 1, 0.001, name)
		end
	end,
	["el confeti sale al caer y se acaba"] = function(t)
		t.eq(Show.confetti(1, 0), nil)
		t.truthy(Show.confetti(1, 0.5))
		t.eq(Show.confetti(1, Show.ConfettiSeconds), nil)
	end,
	["cada rescate apunta a un modelo, unas manos y un dibujo que existen"] = function(t)
		for id, rescue in Config do
			local model = ReplicatedStorage.Cosmetics:FindFirstChild(rescue.model)
			t.truthy(model and model.PrimaryPart, id)
			for _, side in { rescue.hands.left, rescue.hands.right } do
				for _, name in side do
					t.truthy(model:FindFirstChild(name), id .. " " .. name)
				end
			end
			t.truthy(Sprites[rescue.icon], id)
			for _, name in { "Escena", "Monton", "Madriguera" } do
				t.eq(Sprites[name .. rescue.scene.suffix].sheet, rescue.scene.sheet, id)
			end
			t.truthy(Sprites["Escena" .. rescue.scene.suffix .. "M"], id)
			t.truthy(rescue.pet == nil or rescue.pet == rescue.model, id)
			t.truthy(rescue.name ~= "", id)
		end
	end,
	["la lámina trae las piezas de la celebración"] = function(t)
		for _, name in { "Rotulo", "RotuloM", "Escena", "EscenaM", "Monton", "Destellos", "Estrella", "EstrellaClara", "Triangulo", "Ovalo", "Madriguera", "Cola" } do
			t.truthy(Sprites[name], name)
		end
	end,
}
