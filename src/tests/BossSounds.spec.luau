local Shared = game:GetService("ReplicatedStorage").Shared
local BossConfig = require(Shared.BossConfig)
local BossSounds = require(Shared.BossSounds)

local SPEC = BossConfig.Brumito
local KINDS = { "Punch", "Rain", "Wave" }

local function event(kind: string, more: { [string]: any }?): any
	local e: { [string]: any } = { kind = kind, phase = 1, hearts = 3, hits = 0 }
	for key, value in more or {} do
		e[key] = value
	end
	return e
end

local function warn(kind: string): { any }
	return BossSounds.forEvent(SPEC, event("Warn", { attack = { kind = kind, circles = {}, angle = 0 } }))
end

return {
	["cada momento de la pelea suena"] = function(t)
		for _, kind in { "Wake", "Tired", "Blink", "Recover", "CoreHit", "PhaseDone", "Retry", "Won" } do
			t.truthy(#BossSounds.forEvent(SPEC, event(kind, { hits = 1 })) > 0, "mudo: " .. kind)
		end
		for _, kind in KINDS do
			t.truthy(#warn(kind) > 0, "aviso mudo: " .. kind)
			t.truthy(#BossSounds.impact(kind) > 0, "golpe mudo: " .. kind)
		end
	end,
	["un ataque esquivado no suena a golpe recibido"] = function(t)
		t.eq(#BossSounds.forEvent(SPEC, event("Strike", { hurt = false })), 0)
		t.truthy(#BossSounds.forEvent(SPEC, event("Strike", { hurt = true })) > 0, "golpe recibido mudo")
	end,
	["cada ataque se reconoce de oído"] = function(t)
		local seen = {}
		for _, kind in KINDS do
			local ids = {}
			for _, cue in warn(kind) do
				table.insert(ids, cue.id)
			end
			local key = table.concat(ids, " ")
			t.truthy(not seen[key], "suena igual que otro: " .. kind)
			seen[key] = true
		end
	end,
	["el aviso suena desde que sale la marca y antes del golpe"] = function(t)
		for _, kind in KINDS do
			local first = math.huge
			for _, cue in warn(kind) do
				first = math.min(first, cue.at)
				t.truthy(cue.at < SPEC.warnSeconds[kind], "tarde: " .. kind)
			end
			t.eq(first, 0, kind)
		end
	end,
	["el núcleo sube de tono con cada golpe y no repite el mismo audio seguido"] = function(t)
		for phase, rules in SPEC.phases do
			local lastId, lastSpeed = nil, 0
			for hits = 1, rules.hits do
				local cues = BossSounds.forEvent(SPEC, event("CoreHit", { phase = phase, hits = hits }))
				local tone = cues[#cues]
				t.truthy(cues[1].id ~= lastId, "repetido en el golpe " .. hits)
				t.truthy(tone.speed > lastSpeed, "no sube en el golpe " .. hits)
				lastId, lastSpeed = cues[1].id, tone.speed
			end
			t.truthy(lastSpeed <= 2, "demasiado agudo")
		end
	end,
	["los audios son válidos y ninguno se pasa de volumen"] = function(t)
		local all = BossSounds.all()
		t.truthy(#all > 0, "sin audios")
		for _, id in all do
			t.truthy(string.match(id, "^rbxassetid://%d+$") ~= nil, "id raro: " .. id)
		end
		local function check(cues: { any })
			t.truthy(#cues <= 6, "demasiados a la vez")
			for _, cue in cues do
				t.truthy(table.find(all, cue.id) ~= nil, "no se precarga: " .. cue.id)
				t.truthy(cue.volume > 0 and cue.volume <= 6, "volumen: " .. cue.id)
				t.truthy(cue.start >= 0 and cue.at >= 0 and cue.speed > 0, "tiempos: " .. cue.id)
			end
		end
		for _, kind in KINDS do
			check(warn(kind))
			check(BossSounds.impact(kind))
		end
		for _, kind in { "Wake", "Tired", "Blink", "Recover", "CoreHit", "PhaseDone", "Retry", "Won" } do
			check(BossSounds.forEvent(SPEC, event(kind, { hits = 1 })))
		end
	end,
	["un evento desconocido no suena"] = function(t)
		t.eq(#BossSounds.forEvent(SPEC, event("Nada")), 0)
	end,
}
