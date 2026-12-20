--!strict
-- Un intento de parkour: máquina de estados pura alimentada con muestras de posición (las toma Main cada 0.1 s).
-- Decide inicio, caída, llegada, trampa y salida. No toca el mundo: el servicio le da las cajas actuales con boxOf.
-- Índices de caja: 0 = inicio, 1..#platforms = plataformas, #platforms + 1 = meta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ParkourGen = require(Shared:WaitForChild("ParkourGen"))

local P = Config.Parkour

-- center: centro de la cara superior; size: tamaño de la pieza.
export type Box = { center: Vector3, size: Vector3 }
-- Lost: cayó al abismo sin un intento en marcha (después de la meta, de una trampa o al bajar a la meta por el portal):
-- se lo devuelve al inicio igual, pero no cuenta como caída.
export type Event = "Started" | "Fell" | "Lost" | "Finished" | "Invalid" | "Cancelled"
export type Phase = "Ready" | "Running"

export type Run = {
	course: ParkourGen.Course,
	origin: Vector3,
	boxOf: (index: number) -> Box,
	phase: Phase,
	falls: number,
	nextGate: number, -- la caja que toca pisar (1 = primera plataforma)
	startT: number,
	wasOnStart: boolean,
	lastPos: Vector3?,
	lastT: number,
	skipJump: boolean, -- la muestra siguiente viene de un teletransporte del servidor
	fallen: boolean, -- ya contó esta caída; espera a que el servidor lo devuelva
	walked: number, -- studs horizontales recorridos en este intento (para la velocidad media)
}

-- La velocidad media de un intento no puede pasar WalkSpeed por esto.
local MAX_SPEED_RATIO = 1.25

local ParkourRun = {}

local EDGE = 1 -- margen horizontal para contar "parado sobre"
local ABOVE = 6 -- hasta cuántos studs sobre la cara superior

local function standingOn(box: Box, pos: Vector3): boolean
	local d = pos - box.center
	return math.abs(d.X) <= box.size.X / 2 + EDGE
		and math.abs(d.Z) <= box.size.Z / 2 + EDGE
		and d.Y >= 0
		and d.Y <= ABOVE
end

function ParkourRun.new(course: ParkourGen.Course, origin: Vector3, boxOf: (index: number) -> Box): Run
	return {
		course = course,
		origin = origin,
		boxOf = boxOf,
		phase = "Ready",
		falls = 0,
		nextGate = 1,
		startT = 0,
		wasOnStart = false,
		lastPos = nil,
		lastT = 0,
		skipJump = false,
		fallen = false,
		walked = 0,
	}
end

function ParkourRun.reset(run: Run)
	run.phase = "Ready"
	run.falls = 0
	run.nextGate = 1
	run.startT = 0
	run.wasOnStart = false
	run.lastPos = nil
	run.skipJump = false
	run.fallen = false
	run.walked = 0
end

-- El servidor lo devolvió al inicio: la muestra siguiente no cuenta como teletransporte.
function ParkourRun.respawned(run: Run, t: number)
	run.skipJump = true
	run.lastT = t
	run.nextGate = 1
	run.fallen = false
end

local function finish(run: Run, ev: Event, value: number?): (Event?, number?)
	ParkourRun.reset(run)
	return ev, value
end

function ParkourRun.sample(run: Run, pos: Vector3, t: number): (Event?, number?)
	local last, lastT = run.lastPos, run.lastT
	local jumped = not run.skipJump and last ~= nil
	run.lastPos, run.lastT, run.skipJump = pos, t, false

	local killY = run.origin.Y - P.StartDrop - ParkourGen.killDepthOf(run.course)
	local onStart = standingOn(run.boxOf(0), pos)

	if run.phase == "Ready" then
		if pos.Y < killY then
			if run.fallen then
				return nil, nil -- sigue cayendo hasta que el servidor lo devuelva
			end
			run.fallen = true
			run.wasOnStart = false
			return "Lost", nil
		end
		run.fallen = false
		if run.wasOnStart and not onStart and pos.Y >= killY and pos.Y < run.origin.Y then
			run.phase = "Running"
			run.startT = t
			run.nextGate = 1
			run.falls = 0
			run.wasOnStart = false
			run.walked = 0
			return "Started", nil
		end
		run.wasOnStart = onStart
		return nil, nil
	end

	-- Running
	if pos.Y > run.origin.Y + (run.course.roof or 0) then -- subió por el pozo (con bóveda, por encima de ella)
		return finish(run, "Cancelled")
	end
	if jumped and last then
		local dt = math.max(t - lastT, 0)
		local flat = Vector3.new(pos.X - last.X, 0, pos.Z - last.Z).Magnitude
		if flat > P.WalkSpeed * dt * 1.5 + 4 then
			return finish(run, "Invalid")
		end
		run.walked += flat
	end
	if pos.Y < killY then
		if run.fallen then
			return nil, nil -- sigue cayendo hasta que el servidor lo devuelva: no cuenta dos veces
		end
		run.fallen = true
		run.falls += 1
		run.nextGate = 1
		return "Fell", nil
	end
	run.fallen = false

	local goal = #run.course.platforms + 1
	for i = run.nextGate, goal do
		if standingOn(run.boxOf(i), pos) then
			if i > run.nextGate then
				return finish(run, "Invalid") -- se saltó una plataforma (o llegó a la meta sin pasarlas todas)
			end
			if i == goal then
				local ms = math.floor((t - run.startT) * 1000 + 0.5)
				if ms < run.course.minTime * 1000 then
					return finish(run, "Invalid")
				end
				-- Velocidad media: un truco de velocidad pasa el chequeo de teletransporte muestra a muestra, pero no este.
				-- El margen deja lugar a las plataformas que lo llevan y a una muestra con lag.
				if run.walked > P.WalkSpeed * MAX_SPEED_RATIO * (t - run.startT) + 8 then
					return finish(run, "Invalid")
				end
				return finish(run, "Finished", ms)
			end
			run.nextGate = i + 1
			break
		end
	end
	return nil, nil
end

return ParkourRun
