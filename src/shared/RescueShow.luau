--!strict
-- La celebración de un rescate como función del tiempo: qué tan lejos va cada cosa en el segundo `t`. Cuentas puras:
-- saltar la secuencia es pedir el último instante. El dibujo está en RescueView.luau y el reloj en RescueCelebration.luau.
-- Los tiempos y medidas son los del prototipo aprobado (assets/ui/propuestas-rescate).

local TweenService = game:GetService("TweenService")

export type Box = { x: number, y: number, w: number, h: number }
export type Star = { x: number, y: number, r: number }
export type Layout = {
	form: string, -- "pc" (computadora y tableta), "movil" (acostado) o "vertical" (teléfono de pie)
	w: number,
	h: number,
	scale: number,
	title: Box,
	titleSize: number,
	card: Box,
	stage: Box,
	moleX: number, -- centro del personaje
	moleZ: number, -- lado del cuadro donde cabe; su altura es HEIGHT de esto
	ground: number, -- línea del suelo
	bubble: Box,
	bubbleSize: number,
	reward: Box,
	go: Box, -- "¡Vamos!"
	skip: Box, -- "Saltar"
	stars: { Star },
}
export type Pose = {
	inside: boolean, -- todavía dentro de la madriguera
	y: number, -- altura sobre el suelo, en lados del cuadro (negativa: bajo tierra)
	sx: number,
	sy: number,
	roll: number, -- grados
	left: number, -- brazos: 0 abajo, 1 arriba
	right: number,
	wave: number, -- vaivén de la mano derecha, de -1 a 1
	air: number, -- 0 en el suelo, 1 en lo más alto del salto
}
export type Bit = { x: number, y: number, size: number, spin: number, squash: number, fade: number, color: number, shape: number }

local RescueShow = {}

RescueShow.End = 3.5
RescueShow.AutoClose = 8 -- segundos tras el final; luego se va sola
RescueShow.SkipFrom = 1 -- "Saltar" no responde antes: sería un toque de picar que ya venía
RescueShow.GoGuard = 0.5 -- ni "¡Vamos!" recién salido: sería otro toque de "Saltar"
RescueShow.Height = 0.593 -- altura del personaje respecto a su cuadro

local T = {
	veil = { 0.15, 0.45 },
	light = { 0.2, 0.9 },
	card = { 0.25, 0.65 },
	title = { 0.6, 1.1 },
	skip = 0.55,
	peek = { 0.95, 1.3 },
	jump = { 1.5, 2 },
	burrow = { 1.62, 1.94 },
	land = 2,
	bubble = { 2.2, 2.5 },
	wave = { 2.25, 3.4 },
	reward = { 2.6, 2.9 },
	state = { 2.85, 3.05 },
	go = { 3.1, 3.4 },
}
RescueShow.T = T

local Style, Direction = Enum.EasingStyle, Enum.EasingDirection

local function lerp(a: number, b: number, p: number): number
	return a + (b - a) * p
end

local function progress(t: number, span: { number }): number
	return math.clamp((t - span[1]) / (span[2] - span[1]), 0, 1)
end
RescueShow.progress = progress

function RescueShow.quad(t: number, span: { number }): number
	return TweenService:GetValue(progress(t, span), Style.Quad, Direction.Out)
end

function RescueShow.back(t: number, span: { number }): number
	return TweenService:GetValue(progress(t, span), Style.Back, Direction.Out)
end

-- Pasa por varios valores: { { segundo, valor }, … }
local function keys(t: number, list: { { number } }): number
	if t <= list[1][1] then
		return list[1][2]
	end
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if t < b[1] then
			return lerp(a[2], b[2], RescueShow.quad(t, { a[1], b[1] }))
		end
	end
	return list[#list][2]
end

-- Tamaño del título: aparece, se pasa y rebota.
function RescueShow.title(t: number): number
	local a = T.title[1]
	return keys(t, { { a, 0 }, { a + 0.2, 1.16 }, { a + 0.32, 0.94 }, { a + 0.42, 1.03 }, { T.title[2], 1 } })
end

function RescueShow.go(t: number): number
	return keys(t, { { T.go[1], 0.8 }, { 3.24, 1.08 }, { T.go[2], 1 } })
end

-- Estrella `i` (1, 2, …): brotan una tras otra al caer y luego titilan despacio.
function RescueShow.star(t: number, i: number): number
	local from = T.land + (i - 1) * 0.05
	return RescueShow.back(t, { from, from + 0.3 }) * (0.88 + 0.12 * math.sin(t * 3 + i * 1.7))
end

-- El personaje en el segundo `t`, o nil si aún no se asoma.
function RescueShow.pose(t: number): Pose?
	if t < T.peek[1] then
		return nil
	end
	local p: Pose = { inside = false, y = 0, sx = 1, sy = 1, roll = 0, left = 0, right = 0, wave = 0, air = 0 }
	if t < T.jump[1] then
		p.inside = true
		p.y = -lerp(0.72, 0.17, RescueShow.back(t, T.peek))
		p.roll = math.sin(progress(t, { 1.25, 1.5 }) * math.pi * 2) * 4
	elseif t < T.land then
		local q = progress(t, T.jump)
		p.air = math.sin(q * math.pi)
		p.y = p.air * 0.2 - lerp(0.17, 0, q)
		p.sy = 1 + p.air * 0.07
		p.sx = 2 - p.sy
		p.left = math.min(q / 0.3, 1)
		p.right = p.left
	else
		p.sy = keys(t, { { T.land, 0.84 }, { 2.12, 1.06 }, { 2.24, 1 } })
		p.sx = 2 - p.sy
		p.left = 1 - RescueShow.quad(t, { 2.08, 2.3 })
		p.right = 1
		if t >= T.wave[1] and t < T.wave[2] then
			p.wave = math.sin(progress(t, T.wave) * math.pi * 6)
			p.roll = 1.8 * p.wave
		elseif t >= T.wave[2] then
			-- Se queda con la mano arriba, respirando.
			local breath = math.sin((t - T.wave[2]) * 2.4)
			p.sy = 1 + 0.012 * breath
			p.sx = 1 - 0.012 * breath
			p.wave = 0.35 * math.sin((t - T.wave[2]) * 1.6)
		end
	end
	return p
end

-- Papelito `i`, `u` segundos después de la caída; nil si ya no está. x, y en medidas de la tarjeta de computadora.
RescueShow.ConfettiSeconds = 2.3
function RescueShow.confetti(i: number, u: number): Bit?
	if u <= 0 or u >= RescueShow.ConfettiSeconds then
		return nil
	end
	local function random(j: number): number -- siempre el mismo para cada papelito
		local v = math.sin(i * 127.1 + j * 311.7) * 43758.5
		return v - math.floor(v)
	end
	local angle, speed = -math.pi / 2 + (random(1) - 0.5) * 2.7, 1100 + random(2) * 1500
	local far = (1 - math.exp(-3 * u)) / 3
	return {
		x = math.cos(angle) * speed * far * 1.15,
		y = math.sin(angle) * speed * far + (70 + 90 * random(3)) * u * 1.5,
		size = 9 + random(4) * 9,
		spin = random(6) * 360 + u * 160 * (random(7) - 0.5),
		squash = math.abs(math.cos(u * (4 + 4 * random(5)) + i)) * 0.75 + 0.25,
		fade = progress(u, { 1.5, RescueShow.ConfettiSeconds }),
		color = i % 6 + 1,
		shape = i % 3 + 1,
	}
end

local function box(x: number, y: number, w: number, h: number): Box
	return { x = x, y = y, w = w, h = h }
end

local function stars(list: { { number } }): { Star }
	local out = {}
	for _, s in list do
		table.insert(out, { x = s[1], y = s[2], r = s[3] })
	end
	return out
end

local function forms(): { [string]: Layout }
	return {
		pc = {
			form = "pc", w = 1000, h = 870, scale = 1,
			title = box(50, 52, 900, 124), titleSize = 84,
			card = box(80, 126, 840, 720),
			stage = box(120, 200, 760, 354), moleX = 340, moleZ = 440, ground = 483,
			bubble = box(566, 266, 282, 108), bubbleSize = 31,
			reward = box(120, 576, 760, 122),
			go = box(320, 722, 360, 76), skip = box(405, 733, 190, 54),
			stars = stars({ { -8, 200, 34 }, { 1018, 184, 42 }, { -36, 540, 26 }, { 1040, 500, 28 }, { 10, 780, 40 }, { 992, 800, 32 }, { -80, 360, 18 }, { 1096, 340, 20 } }),
		},
		movil = {
			form = "movil", w = 636, h = 356, scale = 1,
			title = box(116, 26, 404, 52), titleSize = 38,
			card = box(8, 58, 620, 288),
			stage = box(24, 86, 286, 244), moleX = 167, moleZ = 282, ground = 281,
			bubble = box(342, 100, 262, 56), bubbleSize = 19,
			reward = box(326, 168, 284, 88),
			go = box(363, 272, 210, 48), skip = box(413, 274, 110, 42),
			stars = stars({ { -20, 98, 15 }, { 660, 90, 18 }, { -12, 284, 18 }, { 652, 278, 13 }, { -44, 188, 11 }, { 682, 192, 11 } }),
		},
		vertical = {
			form = "vertical", w = 340, h = 504, scale = 1,
			title = box(2, 20, 336, 43), titleSize = 31,
			card = box(11, 44, 318, 446),
			stage = box(27, 78, 286, 244), moleX = 114, moleZ = 225, ground = 273,
			bubble = box(192, 90, 112, 48), bubbleSize = 14.5,
			reward = box(28, 334, 284, 88),
			go = box(65, 430, 210, 44), skip = box(115, 431, 110, 42),
			stars = stars({ { 8, 74, 13 }, { 332, 84, 15 }, { 6, 330, 12 }, { 336, 428, 14 } }),
		},
	}
end

-- Dónde va cada cosa y a qué escala. `tenFoot`: consola, que puede recortar los bordes.
function RescueShow.layout(screen: Vector2, tenFoot: boolean): Layout
	local all = forms()
	local wide = all.pc
	local margin = if tenFoot then 100 else 24
	local function fit(l: Layout): number
		return math.min((screen.X - margin) / l.w, (screen.Y - margin) / l.h)
	end
	local l = wide
	if fit(wide) < 0.6 then
		l = if screen.X < screen.Y then all.vertical else all.movil
	end
	local most = if l == wide then math.max(1, math.min(screen.X / 1920, screen.Y / 1080) * (if tenFoot then 1.18 else 1)) else 1.6
	l.scale = math.min(fit(l), most)
	return l
end

return RescueShow
