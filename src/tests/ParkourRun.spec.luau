local ServerScriptService = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local ParkourRun = require(ServerScriptService.Server.ParkourRun)

local P = Config.Parkour
local ORIGIN = Vector3.new(0, 100, 0)
local TOP = -P.StartDrop -- cara superior de todas las piezas del recorrido de prueba
local HEAD = 3 -- la posición que se muestrea es la del torso, unos studs sobre los pies

-- Inicio, dos plataformas fijas y la meta, en línea sobre +Z.
local function course(minTime: number)
	return {
		pit = 1,
		seed = 0,
		handTuned = true,
		minTime = minTime,
		platforms = {
			{ x = 0, y = TOP, z = 20, size = 8, kind = "Static", ax = 0, az = 0, period = 0 },
			{ x = 0, y = TOP, z = 32, size = 8, kind = "Static", ax = 0, az = 0, period = 0 },
		},
		finish = { x = 0, y = TOP, z = 60 },
	}
end

local function newRun(minTime: number)
	local c = course(minTime)
	local function boxOf(i: number)
		if i == 0 then
			return { center = ORIGIN + Vector3.new(0, TOP, 0), size = Vector3.new(P.EndSize, P.Thickness, P.EndSize) }
		elseif i <= #c.platforms then
			local p = c.platforms[i]
			return { center = ORIGIN + Vector3.new(p.x, p.y, p.z), size = Vector3.new(p.size, P.Thickness, p.size) }
		end
		local f = c.finish
		return { center = ORIGIN + Vector3.new(f.x, f.y, f.z), size = Vector3.new(P.EndSize, P.Thickness, P.EndSize) }
	end
	return ParkourRun.new(c :: any, ORIGIN, boxOf)
end

-- Punto a la altura del torso sobre el recorrido (x, z relativos al origen).
local function at(x: number, z: number, dy: number?): Vector3
	return ORIGIN + Vector3.new(x, TOP + HEAD + (dy or 0), z)
end

-- Manda muestras de a una, avanzando de punto a punto en pasos cortos (velocidad de carrera).
-- Devuelve la lista de eventos, el último ms y el tiempo final.
local function walk(run, points: { Vector3 }, dt: number, t0: number?, speed: number?)
	local t = t0 or 0
	local events, ms = {}, nil
	local prev = points[1]
	local step = (speed or P.WalkSpeed) * dt
	local function send(p: Vector3)
		local ev, value = ParkourRun.sample(run, p, t)
		if ev then
			table.insert(events, ev)
			if value then
				ms = value
			end
		end
		t += dt
	end
	send(prev)
	for i = 2, #points do
		local target = points[i]
		local d = (target - prev).Magnitude
		local n = math.max(1, math.ceil(d / step))
		for k = 1, n do
			send(prev:Lerp(target, k / n))
		end
		prev = target
	end
	return events, ms, t
end

local LINE = { at(0, 0), at(0, 20), at(0, 32), at(0, 60) }

local function has(list: { string }, ev: string): boolean
	return table.find(list, ev) ~= nil
end

return {
	["pasar en orden termina con los milisegundos"] = function(t)
		local run = newRun(1)
		local events, ms, tEnd = walk(run, LINE, 0.1)
		t.truthy(has(events, "Started"), table.concat(events, ","))
		t.eq(events[#events], "Finished")
		t.truthy(ms and ms > 1000 and ms <= tEnd * 1000, "ms = " .. tostring(ms))
		t.eq(run.phase, "Ready")
	end,
	["caer vuelve la puerta a 1 y el reloj sigue"] = function(t)
		local run = newRun(1)
		local ev1, _, t1 = walk(run, { at(0, 0), at(0, 20), at(0, 25) }, 0.1)
		t.truthy(has(ev1, "Started"))
		local ev = ParkourRun.sample(run, ORIGIN + Vector3.new(0, TOP - P.KillDepth - 1, 25), t1)
		t.eq(ev, "Fell")
		t.eq(run.falls, 1)
		t.eq(run.phase, "Running")
		ParkourRun.respawned(run, t1 + 0.1)
		local ev2, ms = walk(run, LINE, 0.1, t1 + 0.1)
		t.truthy(not has(ev2, "Started"), "el reloj no se reinicia")
		t.eq(ev2[#ev2], "Finished")
		t.truthy(ms and ms >= (t1 + 0.1) * 1000, "ms incluye la caída: " .. tostring(ms))
	end,
	["saltarse una plataforma es trampa"] = function(t)
		local run = newRun(1)
		-- por el costado de la 1 (en el aire) hasta caer sobre la 2
		local events = walk(run, { at(0, 0), at(10, 10), at(10, 32, 2), at(0, 32) }, 0.1)
		t.truthy(has(events, "Invalid"), table.concat(events, ","))
	end,
	["aparecer lejos de golpe es trampa"] = function(t)
		local run = newRun(1)
		walk(run, { at(0, 0), at(0, 15) }, 0.1)
		t.eq(run.phase, "Running")
		local ev = ParkourRun.sample(run, at(0, 75), 1.0) -- 60 studs en 0.1 s
		t.eq(ev, "Invalid")
		t.eq(run.phase, "Ready")
	end,
	["un tirón de lag no es trampa"] = function(t)
		local run = newRun(1)
		local events, _, t1 = walk(run, { at(0, 0), at(0, 20) }, 0.1)
		t.truthy(has(events, "Started"))
		-- 20 studs en 1 segundo: dentro de 16·1·1.5 + 4
		local ev = ParkourRun.sample(run, at(0, 40, 2), t1 + 1)
		t.truthy(ev ~= "Invalid", "dio " .. tostring(ev))
		local rest = walk(run, { at(0, 40, 2), at(0, 32), at(0, 60) }, 0.1, t1 + 1.1)
		t.truthy(not has(rest, "Invalid"), table.concat(rest, ","))
	end,
	["llegar antes del tiempo mínimo es trampa"] = function(t)
		local run = newRun(100)
		local events = walk(run, LINE, 0.1)
		t.eq(events[#events], "Invalid")
		t.truthy(not has(events, "Finished"))
	end,
	["salir por arriba cancela"] = function(t)
		local run = newRun(1)
		local _, _, t1 = walk(run, { at(0, 0), at(0, 15) }, 0.1)
		t.eq(run.phase, "Running")
		local ev = ParkourRun.sample(run, ORIGIN + Vector3.new(0, 2, 15), t1)
		t.eq(ev, "Cancelled")
		t.eq(run.phase, "Ready")
	end,
	["con bóveda, subir sobre la capa 30 no cancela; pasar la bóveda sí"] = function(t)
		local run = newRun(1)
		run.course.roof = 30
		local _, _, t1 = walk(run, { at(0, 0), at(0, 15) }, 0.1)
		t.eq(run.phase, "Running")
		t.eq(ParkourRun.sample(run, ORIGIN + Vector3.new(0, 10, 16), t1), nil)
		t.eq(run.phase, "Running")
		t.eq(ParkourRun.sample(run, ORIGIN + Vector3.new(0, 31, 16), t1 + 0.1), "Cancelled")
	end,
	["seguir cayendo cuenta una sola caída"] = function(t)
		local run = newRun(1)
		local _, _, t1 = walk(run, { at(0, 0), at(0, 20) }, 0.1)
		local deep = ORIGIN + Vector3.new(0, TOP - P.KillDepth - 1, 20)
		t.eq(ParkourRun.sample(run, deep, t1), "Fell")
		t.eq(ParkourRun.sample(run, deep - Vector3.new(0, 10, 0), t1 + 0.1), nil)
		t.eq(run.falls, 1)
	end,
	-- 2026-12-20: en el Pozo 2, quien caía al abismo sin un intento en marcha (después de llegar a la meta, después de
	-- una trampa o al bajar por el portal a la meta) se quedaba en el fondo: solo se devolvía al inicio con "Fell".
	["caer después de llegar a la meta también lo devuelve, sin contar caída"] = function(t)
		local run = newRun(1)
		local events, _, t1 = walk(run, LINE, 0.1)
		t.eq(events[#events], "Finished")
		local deep = ORIGIN + Vector3.new(0, TOP - P.KillDepth - 1, 50)
		t.eq(ParkourRun.sample(run, deep, t1 + 0.1), "Lost")
		t.eq(ParkourRun.sample(run, deep - Vector3.new(0, 10, 0), t1 + 0.2), nil, "una sola vez hasta que lo devuelvan")
		t.eq(run.falls, 0)
		t.eq(run.phase, "Ready")
		ParkourRun.respawned(run, t1 + 0.3)
		t.eq(ParkourRun.sample(run, deep, t1 + 0.4), "Lost", "si vuelve a caer, se lo devuelve otra vez")
	end,
	["caer después de una trampa también lo devuelve"] = function(t)
		local run = newRun(1)
		local events, _, t1 = walk(run, { at(0, 0), at(10, 10), at(10, 32, 2), at(0, 32) }, 0.1)
		t.truthy(has(events, "Invalid"), table.concat(events, ","))
		t.eq(ParkourRun.sample(run, ORIGIN + Vector3.new(0, TOP - P.KillDepth - 1, 32), t1 + 0.1), "Lost")
	end,
	["volver al inicio después de caer no cuenta como trampa"] = function(t)
		local run = newRun(1)
		local _, _, t1 = walk(run, { at(0, 0), at(0, 20), at(0, 32) }, 0.1)
		ParkourRun.sample(run, ORIGIN + Vector3.new(0, TOP - P.KillDepth - 1, 32), t1)
		ParkourRun.respawned(run, t1 + 0.1)
		local ev = ParkourRun.sample(run, at(0, 0), t1 + 0.2) -- 32 studs en 0.1 s: lo movió el servidor
		t.truthy(ev ~= "Invalid", "dio " .. tostring(ev))
	end,
	["correr más rápido que el personaje es trampa"] = function(t)
		-- Al doble de velocidad cada muestra avanza 3.2 studs: el chequeo de teletransporte no lo ve, y el tiempo
		-- mínimo (solo los tramos en el aire) tampoco.
		local run = newRun(1)
		local events = walk(run, LINE, 0.1, 0, P.WalkSpeed * 2)
		t.eq(events[#events], "Invalid", table.concat(events, ","))
	end,
	["ir un poco más rápido (una plataforma que lo lleva) no es trampa"] = function(t)
		local run = newRun(1)
		local events = walk(run, LINE, 0.1, 0, P.WalkSpeed * 1.15)
		t.eq(events[#events], "Finished", table.concat(events, ","))
	end,
}
