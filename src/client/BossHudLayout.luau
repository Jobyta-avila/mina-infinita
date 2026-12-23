--!strict
-- Cuentas del marcador de la pelea contra un jefe, sin pantalla: medidas, qué cristales quedan y dónde va cada pieza.

local BossConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BossConfig"))
local HudScreen = require(script.Parent.HudScreen)

export type Layout = { bar: Rect, hearts: Rect, notice: Rect }

local BossHudLayout = {}

-- Medidas de diseño de cada pieza: computadora y teléfono.
local BIG = {
	q = "", bar = Vector2.new(660, 100), hearts = Vector2.new(226, 76), notice = Vector2.new(600, 70),
	lifeX = 118, lifeY = 53, lifeRight = 22, gap = 12,
	portrait = Vector3.new(-18, -22, 134), name = Vector3.new(118, 26, 29), phase = Vector3.new(330, 27, 19), clock = Vector3.new(48, 27, 23),
	heart = 60, heartStep = 66, heartY = 8,
	icon = Vector3.new(14, -3, 74), textX = 100, textRight = 30, textSize = 29, textUp = 2,
}
local SMALL: typeof(BIG) = {
	q = "M", bar = Vector2.new(344, 58), hearts = Vector2.new(122, 44), notice = Vector2.new(350, 42),
	lifeX = 60, lifeY = 29.5, lifeRight = 10, gap = 6,
	portrait = Vector3.new(-8, -8, 68), name = Vector3.new(60, 14, 17), phase = Vector3.new(176, 14.5, 12.5), clock = Vector3.new(14, 14.5, 14.5),
	heart = 34, heartStep = 36, heartY = 5,
	icon = Vector3.new(8, -2, 44), textX = 56, textRight = 16, textSize = 17, textUp = 0.5,
}

BossHudLayout.Big = BIG
BossHudLayout.Small = SMALL

-- Qué cristales siguen encendidos, de izquierda a derecha. La vida se vacía de derecha a izquierda: el último tramo de la
-- barra es la fase 1.
function BossHudLayout.crystals(phases: { BossConfig.Phase }, phase: number, hits: number): { boolean }
	local list = {}
	for p = #phases, 1, -1 do
		local n = phases[p].hits
		local left = if p < phase then 0 elseif p > phase then n else n - hits
		for i = 1, n do
			table.insert(list, i <= left)
		end
	end
	return list
end

-- Dónde va cada pieza. `free`: la pantalla bajo la barra de Roblox, en medidas de diseño. El aviso, con su ancho máximo.
function BossHudLayout.layout(metrics: HudScreen.Metrics, free: Vector2): Layout
	local size = if metrics.compact then SMALL else BIG
	local function at(x: number, y: number, piece: Vector2): Rect
		return Rect.new(x, y, x + piece.X, y + piece.Y)
	end
	local function centred(y: number, piece: Vector2, shift: number?): Rect
		return at((free.X - piece.X) / 2 + (shift or 0), y, piece)
	end
	if metrics.stacked then -- teléfono de pie
		return { bar = centred(10, size.bar, 6), hearts = at(20, 78, size.hearts), notice = centred(132, size.notice) }
	elseif metrics.compact then
		return { bar = centred(8, size.bar), hearts = at(18, 8, size.hearts), notice = centred(74, size.notice) }
	end
	local margin = if metrics.tenFoot then 34 else 0
	local hotbar = (if metrics.tenFoot then 130 else 72) / metrics.scale -- la barra de objetos mide siempre lo mismo en píxeles
	return {
		bar = centred(16 + margin, size.bar),
		hearts = centred(free.Y - hotbar - 24 - margin - size.hearts.Y, size.hearts),
		notice = centred(138 + margin, size.notice),
	}
end

return BossHudLayout
