--!strict
-- Una pelea contra un jefe: máquina de estados pura. BossService le da la hora y la posición del jugador (relativa al
-- centro de la arena) y dibuja o mueve el mundo según los eventos que devuelve.
-- Cada paso hace como máximo un cambio de estado: con un tirón del servidor, un ataque pega una sola vez.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossAttacks = require(Shared:WaitForChild("BossAttacks"))
local BossConfig = require(Shared:WaitForChild("BossConfig"))

export type State = "Wake" | "Warn" | "Pause" | "Tired" | "Blink" | "Stagger" | "Retry" | "Won" | "Cancelled"
export type EventKind = "Wake" | "PhaseStart" | "Warn" | "Strike" | "Tired" | "Blink" | "Recover" | "CoreHit" | "PhaseDone" | "Retry" | "Won"
export type Event = {
	kind: EventKind,
	phase: number,
	hearts: number,
	hits: number, -- golpes al núcleo dados en esta fase
	untilT: number?, -- cuándo acaba lo que empieza
	attack: BossAttacks.Attack?,
	hurt: boolean?,
	yaw: number?,
	ms: number?,
}

export type Run = {
	spec: BossConfig.Spec,
	rng: Random,
	state: State,
	phase: number,
	hearts: number,
	hits: number,
	untilT: number,
	announced: boolean, -- ya salió el evento Wake
	attacks: number, -- ataques de esta tanda
	attack: BossAttacks.Attack?,
	recent: { BossConfig.AttackKind }, -- ataques de esta fase, en orden
	shieldUntil: number,
	lastHit: number,
	startT: number,
	yaw: number,
}

local BossRun = {}

function BossRun.new(spec: BossConfig.Spec, rng: Random, now: number, startPhase: number?): Run
	return {
		spec = spec,
		rng = rng,
		state = "Wake",
		phase = startPhase or 1,
		hearts = spec.hearts,
		hits = 0,
		untilT = now + spec.wakeSeconds,
		announced = false,
		attacks = 0,
		attack = nil,
		recent = {},
		shieldUntil = -math.huge,
		lastHit = -math.huge,
		startT = now,
		yaw = 0,
	}
end

local function event(run: Run, kind: EventKind): Event
	return { kind = kind, phase = run.phase, hearts = run.hearts, hits = run.hits }
end

local function enter(run: Run, state: State, untilT: number)
	run.state = state
	run.untilT = untilT
end

-- El nuevo de la fase va primero; después, al azar sin tres iguales seguidos.
local function pickKind(run: Run): BossConfig.AttackKind
	local kinds = run.spec.phases[run.phase].kinds
	local n = #run.recent
	if n == 0 or #kinds == 1 then
		return kinds[#kinds]
	end
	local options = {}
	for _, kind in kinds do
		if not (n >= 2 and run.recent[n] == kind and run.recent[n - 1] == kind) then
			table.insert(options, kind)
		end
	end
	return options[run.rng:NextInteger(1, #options)]
end

function BossRun.step(run: Run, now: number, pos: Vector3): { Event }
	local spec = run.spec
	if run.state == "Won" or run.state == "Cancelled" then
		return {}
	end
	if not run.announced then
		run.announced = true
		local ev = event(run, "Wake")
		ev.untilT = run.untilT
		return { ev }
	end
	if now < run.untilT + (if run.state == "Warn" then spec.lagGrace else 0) then
		return {}
	end

	if run.state == "Wake" or run.state == "Stagger" or run.state == "Retry" then
		if run.state == "Stagger" then
			run.phase += 1
		end
		run.hearts = spec.hearts
		run.hits = 0
		run.attacks = 0
		run.recent = {}
		enter(run, "Pause", now)
		return { event(run, "PhaseStart") }
	elseif run.state == "Pause" then
		if run.attacks < spec.phases[run.phase].attacks then
			local kind = pickKind(run)
			run.attacks += 1
			table.insert(run.recent, kind)
			run.attack = BossAttacks.make(spec, kind, pos, run.rng)
			enter(run, "Warn", now + spec.warnSeconds[kind])
			local ev = event(run, "Warn")
			ev.untilT, ev.attack = run.untilT, run.attack
			return { ev }
		end
		run.yaw = math.atan2(pos.X, pos.Z)
		enter(run, "Tired", now + spec.tiredSeconds)
		local ev = event(run, "Tired")
		ev.untilT, ev.yaw = run.untilT, run.yaw
		return { ev }
	elseif run.state == "Warn" then
		local attack = run.attack :: BossAttacks.Attack
		local hurt = now >= run.shieldUntil and BossAttacks.hits(spec, attack, pos)
		if hurt then
			run.hearts -= 1
			run.shieldUntil = now + spec.shieldSeconds
		end
		run.attack = nil
		local ev = event(run, "Strike")
		ev.hurt, ev.attack = hurt, attack
		if run.hearts > 0 then
			enter(run, "Pause", now + spec.pauseSeconds)
			return { ev }
		end
		run.hearts = spec.hearts
		run.hits = 0
		enter(run, "Retry", now + spec.retrySeconds)
		local retry = event(run, "Retry")
		retry.untilT = run.untilT
		return { ev, retry }
	elseif run.state == "Tired" then
		enter(run, "Blink", now + spec.blinkSeconds)
		local ev = event(run, "Blink")
		ev.untilT = run.untilT
		return { ev }
	end
	-- Blink: se recupera; los golpes dados se conservan
	run.attacks = 0
	enter(run, "Pause", now + spec.pauseSeconds)
	return { event(run, "Recover") }
end

-- Un golpe al núcleo. onFinal: el servidor lo ve sobre la última plataforma. Vacío si no cuenta.
function BossRun.hitCore(run: Run, now: number, onFinal: boolean): { Event }
	local spec = run.spec
	if (run.state ~= "Tired" and run.state ~= "Blink") or not onFinal then
		return {}
	end
	if now - run.lastHit < spec.hitInterval - spec.hitTolerance then
		return {}
	end
	run.lastHit = now
	run.hits += 1
	local hit = event(run, "CoreHit")
	if run.hits < spec.phases[run.phase].hits then
		return { hit }
	end
	if run.phase < #spec.phases then
		enter(run, "Stagger", now + spec.staggerSeconds)
		local done = event(run, "PhaseDone")
		done.untilT = run.untilT
		return { hit, done }
	end
	enter(run, "Won", now)
	local won = event(run, "Won")
	won.ms = math.floor((now - run.startT) * 1000 + 0.5)
	return { hit, won }
end

function BossRun.cancel(run: Run)
	run.state = "Cancelled"
end

return BossRun
