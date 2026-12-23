local Shared = game:GetService("ReplicatedStorage").Shared
local BossConfig = require(Shared.BossConfig)
local BossRun = require(game:GetService("ServerScriptService").Server.BossRun)

local S = BossConfig.Brumito
local DT = 0.05
local FAR = Vector3.new(0, 3, -1000)

-- Avanza la pelea y devuelve los eventos con su hora. pos(ev, attack) decide dónde está el jugador en cada paso.
local function sim(run, from: number, seconds: number, pos: ((attack: any) -> Vector3)?, stop: string?)
	local events, t = {}, from
	local attack = nil
	while t < from + seconds do
		t += DT
		local p = if pos then pos(attack) else FAR
		for _, e in BossRun.step(run, t, p) do
			if e.kind == "Warn" then
				attack = e.attack
			end
			table.insert(events, { t = t, e = e })
			if e.kind == stop then
				return events, t
			end
		end
	end
	return events, t
end

local function kinds(events): string
	local out = {}
	for _, x in events do
		table.insert(out, x.e.kind)
	end
	return table.concat(out, " ")
end

-- Siempre dentro del ataque: centro del primer círculo o de la primera rebanada.
local function eat(attack: any): Vector3
	if not attack then
		return Vector3.new(0, 3, -30)
	elseif attack.kind == "Wave" then
		local a = attack.angle + math.rad(30)
		return Vector3.new(math.sin(a) * 25, 3, math.cos(a) * 25)
	end
	return Vector3.new(attack.circles[1].x, 3, attack.circles[1].z)
end

-- Siempre fuera.
local function dodge(attack: any): Vector3
	if attack and attack.kind == "Wave" then
		local a = attack.angle + math.rad(90)
		return Vector3.new(math.sin(a) * 25, 3, math.cos(a) * 25)
	end
	-- el puñetazo y la lluvia caen donde estaba: se aparta al otro lado
	if attack and attack.circles[1].z < 0 then
		return Vector3.new(0, 3, 1000)
	end
	return FAR
end

-- Da n golpes al núcleo; devuelve los eventos y la hora.
local function strike(run, t: number, n: number)
	local all = {}
	for _ = 1, n do
		t += 0.5
		for _, e in BossRun.hitCore(run, t, true) do
			table.insert(all, { t = t, e = e })
		end
	end
	return all, t
end

return {
	phaseOneFlow = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		local ev, at = sim(run, 0, 60, dodge, "Tired")
		t.eq(kinds(ev), "Wake PhaseStart Warn Strike Warn Strike Warn Strike Warn Strike Tired")
		local rest = sim(run, at, 60, dodge, "Tired")
		t.eq(kinds(rest), "Blink Recover Warn Strike Warn Strike Warn Strike Warn Strike Tired")
		t.near(rest[1].t - at, 25, 0.11)
		t.near(rest[2].t - rest[1].t, 2, 0.11)
	end,
	newAttackFirst = function(t)
		for seed = 1, 30 do
			for phase, want in { [2] = "Rain", [3] = "Wave" } do
				local run = BossRun.new(S, Random.new(seed), 0, phase)
				local ev = sim(run, 0, 120, dodge)
				local list = {}
				for _, x in ev do
					if x.e.kind == "Warn" then
						table.insert(list, x.e.attack.kind)
					end
				end
				t.eq(list[1], want)
				for i = 3, #list do
					t.eq(list[i] == list[i - 1] and list[i] == list[i - 2], false, "tres iguales")
				end
			end
		end
	end,
	strikeJudgedLate = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		local ev, at = sim(run, 0, 10, eat, "Warn")
		local warn = ev[#ev].e
		local inside = eat(warn.attack)
		BossRun.step(run, warn.untilT, inside)
		t.truthy(warn.untilT > at)
		t.eq(#BossRun.step(run, warn.untilT + 0.05, inside), 0, "todavía no pega")
		local out = BossRun.step(run, warn.untilT + 0.11, FAR)
		t.eq(out[1].kind, "Strike")
		t.eq(out[1].hurt, false)
		t.eq(out[1].hearts, 3)
	end,
	shield = function(t)
		-- con avisos de 0.2 s y sin pausa, los golpes caen a menos de 1.5 s
		local fast = table.clone(S) :: any
		fast.warnSeconds = { Punch = 0.2, Rain = 0.2, Wave = 0.2 }
		fast.pauseSeconds = 0.1
		local run = BossRun.new(fast, Random.new(1), 0)
		local ev = sim(run, 0, 60, eat, "Tired")
		local last, count = nil, 0
		for _, x in ev do
			if x.e.kind == "Strike" and x.e.hurt then
				count += 1
				if last then
					t.truthy(x.t - last >= 1.5 - 1e-6, "dos daños seguidos")
				end
				last = x.t
			end
		end
		t.truthy(count >= 1)
		t.truthy(count < 4, "el escudo no paró ninguno")
	end,
	threeHitsRetryPhase = function(t)
		local run = BossRun.new(S, Random.new(1), 0, 2)
		local ev, at = sim(run, 0, 60, eat, "Retry")
		local retry = ev[#ev].e
		t.eq(retry.phase, 2)
		t.eq(retry.hearts, 3)
		t.eq(retry.hits, 0)
		local nxt = sim(run, at, 20, dodge, "Warn")
		t.truthy(nxt[#nxt].t - at >= 2, "calma de 2 s")
		t.eq(nxt[#nxt].e.phase, 2)
	end,
	hitsSurviveRecover = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		local _, at = sim(run, 0, 60, dodge, "Tired")
		local _, at2 = strike(run, at, 5)
		local ev = sim(run, at2, 90, dodge, "Tired")
		t.eq(ev[#ev].e.kind, "Tired")
		t.eq(ev[#ev].e.hits, 5)
	end,
	coreHitRules = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		t.eq(#BossRun.hitCore(run, 0.1, true), 0, "despertando")
		local _, at = sim(run, 0, 60, dodge, "Tired")
		t.eq(#BossRun.hitCore(run, at + 0.1, false), 0, "desde el suelo")
		t.eq(BossRun.hitCore(run, at + 0.2, true)[1].kind, "CoreHit")
		t.eq(#BossRun.hitCore(run, at + 0.6, true), 0, "muy pronto")
		t.eq(#BossRun.hitCore(run, at + 0.66, true), 1)
		local _, blink = sim(run, at + 0.7, 40, dodge, "Blink")
		t.eq(#BossRun.hitCore(run, blink + 0.1, true), 1, "parpadeando todavía cuenta")
	end,
	phaseDoneRefillsHearts = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		local hurts = 0
		local ev, at = sim(run, 0, 60, function(attack)
			return if hurts < 2 then eat(attack) else dodge(attack)
		end, "Strike")
		hurts = 1
		ev, at = sim(run, at, 60, eat, "Strike")
		t.eq(ev[#ev].e.hearts, 1)
		_, at = sim(run, at, 60, dodge, "Tired")
		local hits, at2 = strike(run, at, 8)
		t.eq(hits[#hits].e.kind, "PhaseDone")
		local nxt = sim(run, at2, 10, dodge, "PhaseStart")
		t.eq(nxt[#nxt].e.phase, 2)
		t.eq(nxt[#nxt].e.hearts, 3)
		t.eq(nxt[#nxt].e.hits, 0)
		t.truthy(nxt[#nxt].t - at2 >= 2 - 1e-6)
	end,
	win = function(t)
		local run = BossRun.new(S, Random.new(1), 0, 3)
		local _, at = sim(run, 0, 60, dodge, "Tired")
		local hits, at2 = strike(run, at, 14)
		local wins = 0
		for _, x in hits do
			if x.e.kind == "Won" then
				wins += 1
				t.near(x.e.ms, x.t * 1000, 1)
			end
		end
		t.eq(wins, 1)
		t.eq(#sim(run, at2, 30, dodge), 0)
		t.eq(#BossRun.hitCore(run, at2 + 31, true), 0)
	end,
	hugeStep = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		local _, at = sim(run, 0, 60, eat, "Warn")
		local strikes = 0
		for _, e in BossRun.step(run, at + 60, eat(run.attack)) do
			if e.kind == "Strike" then
				strikes += 1
			end
		end
		t.eq(strikes, 1)
		local ev = sim(run, at + 60, 60, dodge, "Tired")
		t.eq(ev[#ev].e.kind, "Tired")
	end,
	cancelStops = function(t)
		local run = BossRun.new(S, Random.new(1), 0)
		local _, at = sim(run, 0, 60, dodge, "Tired")
		BossRun.cancel(run)
		t.eq(#sim(run, at, 60, dodge), 0)
		t.eq(#BossRun.hitCore(run, at + 1, true), 0)
	end,
}
