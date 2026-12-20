--!strict
-- Parkour de la sala del fondo: reglas de dificultad, alcance del personaje, generador con semilla fija y validador.
-- Función pura: no toca el mundo. El script tools/parkour-gen.luau la usa para escribir shared/ParkourCourses.
-- Coordenadas relativas al origen del recorrido: centro del pozo en X/Z, cara inferior de la capa 30.
-- El inicio va implícito en (0, −StartDrop, 0) y mide EndSize.

local Config = require(script.Parent.Config)

local P = Config.Parkour

export type Kind = "Static" | "Moving" | "Vanishing"

-- x, y, z: centro de la cara superior. ax/az: amplitud del vaivén (0 si no se mueve); period en segundos.
export type Platform = { x: number, y: number, z: number, size: number, kind: Kind, ax: number, az: number, period: number }

export type Course = {
	pit: number,
	seed: number,
	handTuned: boolean,
	minTime: number,
	roof: number?, -- alto del techo de la caverna sobre el origen (bóveda); nil = 0, el techo al ras de la capa 30
	killDepth: number?, -- la caída cuenta a tanto bajo el inicio; nil = Config.Parkour.KillDepth (la lava del Pozo 4 usa 7)
	platforms: { Platform },
	finish: { x: number, y: number, z: number },
}

export type Params = {
	jumps: number,
	gapFrac: number,
	size: number,
	moveFrac: number,
	vanishFrac: number,
	riseLo: number,
	riseHi: number,
}

local ParkourGen = {}

local TOP_MAX = -P.Headroom -- ninguna plataforma sube tanto que el personaje no pueda saltar bajo el techo
local TOP_MIN = -P.StartDrop - 16 -- ni baja tanto que quede cerca de la zona de caída
local MIN_GAP = 1.5 -- las plataformas nunca se tocan
local SKIP_MARGIN = 0.5 -- dos plataformas no seguidas quedan al menos esto más lejos que el alcance
local SHAFT_HALF = Config.Pit.Width * Config.Pit.BlockSize / 2 + 2 -- bajo el hueco del pozo (y sus paredes) el techo sigue en 0

function ParkourGen.difficulty(pit: number): number
	return 1 - 0.82 ^ pit
end

-- 0 en el Pozo 1, 1 en el Pozo 10; sigue subiendo (cada vez menos) en los pozos de después.
function ParkourGen.progress(pit: number): number
	local d1, d10 = ParkourGen.difficulty(1), ParkourGen.difficulty(10)
	return (ParkourGen.difficulty(pit) - d1) / (d10 - d1)
end

-- Distancia horizontal que se alcanza saltando a la carrera para subir `rise` studs (negativo = bajar).
function ParkourGen.reach(rise: number): number
	if rise > P.JumpHeight then
		return 0
	end
	local g = P.Gravity
	local v = math.sqrt(2 * g * P.JumpHeight)
	local t = (v + math.sqrt(v * v - 2 * g * rise)) / g
	return P.WalkSpeed * t
end

function ParkourGen.params(pit: number): Params
	local p = ParkourGen.progress(pit)
	local q = math.min(p, 1.5)
	local riseHi = math.min(1 + 2.5 * q, P.SafeRatio * P.JumpHeight)
	return {
		jumps = math.floor(8 + 16 * p + 0.5),
		gapFrac = math.min(0.45 + 0.35 * p, P.SafeRatio),
		size = math.max(8 - 5 * p, 2.5),
		moveFrac = if pit >= 4 then 0.3 * q else 0,
		vanishFrac = if pit >= 6 then 0.25 * q else 0,
		riseLo = -0.8 * riseHi, -- casi parejo: así el recorrido no se pega al techo ni al fondo
		riseHi = riseHi,
	}
end

type Box = { x: number, y: number, z: number, size: number, ax: number, az: number }

-- Distancia horizontal entre los bordes de dos cuadrados (0 si se tocan).
local function edgeGap(ax: number, az: number, ah: number, bx: number, bz: number, bh: number): number
	local dx = math.max(0, math.abs(ax - bx) - (ah + bh))
	local dz = math.max(0, math.abs(az - bz) - (ah + bh))
	return math.sqrt(dx * dx + dz * dz)
end

-- Hueco en el peor caso (worst = true: lo más lejos que se ponen) o en el mejor (lo más cerca), con el vaivén.
local function gapBetween(a: Box, b: Box, worst: boolean): number
	local best = if worst then -math.huge else math.huge
	local steps = 8
	for i = 0, steps do
		local fa = -1 + 2 * i / steps
		for j = 0, steps do
			local fb = -1 + 2 * j / steps
			local g = edgeGap(a.x + a.ax * fa, a.z + a.az * fa, a.size / 2, b.x + b.ax * fb, b.z + b.az * fb, b.size / 2)
			if worst then
				best = math.max(best, g)
			else
				best = math.min(best, g)
			end
		end
	end
	return best
end

local function startBox(): Box
	return { x = 0, y = -P.StartDrop, z = 0, size = P.EndSize, ax = 0, az = 0 }
end

local function boxesOf(course: Course): { Box }
	local boxes = { startBox() }
	for _, p in course.platforms do
		table.insert(boxes, { x = p.x, y = p.y, z = p.z, size = p.size, ax = p.ax, az = p.az })
	end
	local f = course.finish
	table.insert(boxes, { x = f.x, y = f.y, z = f.z, size = P.EndSize, ax = 0, az = 0 })
	return boxes
end

-- A cuántos studs bajo el inicio cuenta la caída en este recorrido.
function ParkourGen.killDepthOf(course: Course): number
	return course.killDepth or P.KillDepth
end

-- Suma de los huecos entre plataformas seguidas: lo mínimo que hay que recorrer en horizontal.
function ParkourGen.pathLength(course: Course): number
	local boxes = boxesOf(course)
	local total = 0
	for i = 1, #boxes - 1 do
		total += gapBetween(boxes[i], boxes[i + 1], false)
	end
	return total
end

-- La caja b se puede alcanzar desde a sin riesgo (peor caso dentro del margen seguro).
local function safeJump(a: Box, b: Box): boolean
	local rise = b.y - a.y
	if rise > P.SafeRatio * P.JumpHeight then
		return false
	end
	return gapBetween(a, b, true) <= P.SafeRatio * ParkourGen.reach(rise) + 1e-6
end

-- Desde a no se puede llegar a b ni en el mejor caso (para que nadie se salte una plataforma).
local function unreachable(a: Box, b: Box): boolean
	return gapBetween(a, b, false) > ParkourGen.reach(b.y - a.y) + SKIP_MARGIN
end

local function inside(b: Box): boolean
	return math.abs(b.x) + math.abs(b.ax) + b.size / 2 <= P.HalfWidthX + 1e-6
end

function ParkourGen.validate(course: Course): (boolean, { string })
	local errs = {}
	local boxes = boxesOf(course)
	for i = 1, #boxes - 1 do
		if not safeJump(boxes[i], boxes[i + 1]) then
			table.insert(errs, string.format("salto %d→%d muy largo o muy alto", i - 1, i))
		end
		if gapBetween(boxes[i], boxes[i + 1], false) < MIN_GAP - 1e-6 then
			table.insert(errs, string.format("plataformas %d y %d se tocan", i - 1, i))
		end
	end
	for i = 1, #boxes do
		for j = i + 2, #boxes do
			if not unreachable(boxes[i], boxes[j]) then
				table.insert(errs, string.format("desde %d se llega a %d sin pasar por las de en medio", i - 1, j - 1))
			end
		end
		if not inside(boxes[i]) then
			table.insert(errs, string.format("la plataforma %d se sale de la caverna", i - 1))
		end
		-- con bóveda (course.roof), lejos del hueco del pozo el techo está más arriba
		local b = boxes[i]
		local underShaft = math.abs(b.x) - b.size / 2 < SHAFT_HALF and math.abs(b.z) - b.size / 2 < SHAFT_HALF
		local topMax = if course.roof and not underShaft then TOP_MAX + course.roof else TOP_MAX
		if b.y > topMax + 1e-6 then
			table.insert(errs, string.format("la plataforma %d queda pegada al techo", i - 1))
		end
	end
	if not (course.minTime > 0) then
		table.insert(errs, "minTime debe ser mayor que 0")
	end
	return #errs == 0, errs
end

local function round2(n: number): number
	return math.floor(n * 100 + 0.5) / 100
end

-- Pone b en la dirección (dx, dz) desde a, con el hueco del peor caso lo más cerca posible de `target`.
local function placeAlong(a: Box, b: Box, dx: number, dz: number, target: number)
	local lo, hi = 0, 200
	for _ = 1, 40 do
		local mid = (lo + hi) / 2
		b.x, b.z = a.x + dx * mid, a.z + dz * mid
		if gapBetween(a, b, true) < target then
			lo = mid
		else
			hi = mid
		end
	end
	b.x, b.z = a.x + dx * lo, a.z + dz * lo
end

function ParkourGen.generate(pit: number, seed: number): Course
	local params = ParkourGen.params(pit)
	local rng = Random.new(seed)
	local placed: { Box } = { startBox() }
	local platforms: { Platform } = {}
	local heading = 0 -- radianes desde +Z; positivo gira hacia +X

	local function nextBox(size: number, kind: Kind, period: number): Box
		local prev = placed[#placed]
		local lo, hi = params.riseLo, params.riseHi
		local rise = rng:NextNumber(lo, hi)
		rise = math.clamp(prev.y + rise, TOP_MIN, TOP_MAX) - prev.y
		for attempt = 1, 25 do
			local h = heading
			if attempt < 25 then
				h = math.clamp(heading + rng:NextNumber(-0.6, 0.6), -1, 1)
				if prev.x > P.HalfWidthX - 12 then
					h = math.min(h, -0.3)
				elseif prev.x < -(P.HalfWidthX - 12) then
					h = math.max(h, 0.3)
				end
			else
				h = 0 -- último intento: derecho hacia +Z, que siempre sirve
			end
			local dx, dz = math.sin(h), math.cos(h)
			local b: Box = { x = 0, y = prev.y + rise, z = 0, size = size, ax = 0, az = 0 }
			if kind == "Moving" then
				local amp = 0.35 * size + 1
				if math.abs(dx) < 0.707 then
					b.ax = amp
				else
					b.az = amp
				end
			end
			local target = math.max(params.gapFrac * ParkourGen.reach(rise), MIN_GAP)
			target = math.min(target, P.SafeRatio * ParkourGen.reach(rise) - 0.1) -- margen para el redondeo
			placeAlong(prev, b, dx, dz, target)
			local ok = inside(b) and gapBetween(prev, b, false) >= MIN_GAP - 1e-6 and safeJump(prev, b)
			if ok then
				for k = 1, #placed - 1 do
					if not unreachable(placed[k], b) then
						ok = false
						break
					end
				end
			end
			if ok then
				heading = h
				return b
			end
		end
		error("ParkourGen: no se pudo poner la plataforma del pozo " .. pit)
	end

	for _ = 1, params.jumps do
		local kind: Kind = "Static"
		local roll = rng:NextNumber()
		if roll < params.moveFrac then
			kind = "Moving"
		elseif roll < params.moveFrac + params.vanishFrac then
			kind = "Vanishing"
		end
		local period = 3 + rng:NextNumber() * 2
		local size = params.size
		local b = nextBox(size, kind, period)
		b.x, b.y, b.z = round2(b.x), round2(b.y), round2(b.z)
		b.ax, b.az = round2(b.ax), round2(b.az)
		table.insert(placed, b)
		table.insert(platforms, {
			x = b.x,
			y = b.y,
			z = b.z,
			size = round2(size),
			kind = kind,
			ax = b.ax,
			az = b.az,
			period = if kind == "Moving" then round2(period) else 0,
		})
	end
	local fin = nextBox(P.EndSize, "Static", 0)
	fin.x, fin.y, fin.z = round2(fin.x), round2(fin.y), round2(fin.z)

	local course: Course = {
		pit = pit,
		seed = seed,
		handTuned = false,
		minTime = 0,
		platforms = platforms,
		finish = { x = fin.x, y = fin.y, z = fin.z },
	}
	course.minTime = round2(math.max(0.9 * ParkourGen.pathLength(course) / P.WalkSpeed, 0.5))
	return course
end

return ParkourGen
