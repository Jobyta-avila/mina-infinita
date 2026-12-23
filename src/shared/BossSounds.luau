--!strict
-- Qué suena en cada momento de la pelea contra Brumito. Lógica pura: lo reproduce BossAudio en el cliente.
-- Todo es de Pro Sound Effects (biblioteca de Roblox, licenciada para cualquier juego). Los volúmenes igualan el pico
-- medido de cada audio y start salta su silencio inicial.

local BossConfig = require(script.Parent.BossConfig)

-- Dónde se oye: Boss, en su cuerpo; Mark, en la marca del ataque; Core, en el núcleo; Ear, sin lugar (avisos).
export type Place = "Boss" | "Mark" | "Core" | "Ear"
export type Cue = { id: string, volume: number, speed: number, start: number, at: number, place: Place }

local BossSounds = {}

local function cue(id: string, place: Place, volume: number, speed: number?, start: number?, at: number?): Cue
	return { id = "rbxassetid://" .. id, place = place, volume = volume, speed = speed or 1, start = start or 0, at = at or 0 }
end

-- La voz es de un niño que juega a ser monstruo, más grave: grande pero tierno.
local WAKE = {
	cue("9114858588", "Boss", 0.45, 0.9, 0.36), -- Ice Crackle Large Block Cracks 3: se despega el hielo
	cue("9113787807", "Boss", 1.6, 0.72, 0, 0.7), -- Child Vocals 6
}
-- Un tintineo igual para todos los avisos y, encima, el sonido propio de cada ataque.
local ALERT = cue("9114619050", "Ear", 1.3, 1.25, 0.15) -- Glass Tinks 2
local WARN = {
	Punch = { ALERT, cue("9125369023", "Boss", 2.2, 0.72, 0), cue("9120727699", "Boss", 0.6, 1, 0.23, 0.75) }, -- voz de esfuerzo; Whoosh Giant 7
	Rain = { ALERT, cue("9119447936", "Boss", 3, 1, 0.47) }, -- Sparkle Bell Tree 1
	Wave = { ALERT, cue("9119628515", "Boss", 0.7, 0.85, 0.28) }, -- Steam Whoosh Phased 1: toma aire
} :: { [string]: { Cue } }
local IMPACT = {
	Punch = { cue("9114857058", "Mark", 0.9, 0.8, 0.4), cue("9113437833", "Mark", 0.9, 0.9, 0.95) }, -- Ice Chunk Drop 5; Big Thuds 6
	Rain = { cue("9125610574", "Mark", 0.6, 1, 0.48), cue("9114863352", "Mark", 0.9, 0.9, 0.1) }, -- Ice Break Small Pieces; Ice Cubes Fall 1
	Wave = { cue("9120723767", "Boss", 0.9, 1.15, 0.75), cue("9114858583", "Boss", 0.4, 1.2, 0.45) }, -- Whoosh Giant 2; Ice Crackle 1
} :: { [string]: { Cue } }
local HURT = { cue("9113479990", "Ear", 1, 0.9, 0.36), cue("9118587493", "Ear", 0.9, 0.7) } -- Body Fall Snow 3; Rock Drop On Concrete 1
local TIRED = {
	cue("9113861808", "Boss", 5, 0.85, 0.43, 0.3), -- Comic Snoring 5: un resoplido de sueño
	cue("9125611419", "Boss", 0.35, 1, 0.23, 0.2), -- Ice Freeze: suben las plataformas
}
-- Se van a hundir: cuatro tintineos, uno cada medio segundo.
local BLINK = {
	cue("9114619050", "Ear", 0.9, 0.9, 0.15, 0),
	cue("9114619050", "Ear", 0.9, 0.9, 0.15, 0.5),
	cue("9114619050", "Ear", 0.9, 0.9, 0.15, 1),
	cue("9114619050", "Ear", 0.9, 0.9, 0.15, 1.5),
}
local RECOVER = { cue("9113787775", "Boss", 1.6, 0.75, 0, 0.3) } -- Child Vocals 4
local CORE = { -- Ice Hammer Hitting Large Chunks 3, 10 y 5
	cue("9114864974", "Core", 0.8),
	cue("9114865628", "Core", 1),
	cue("9114865191", "Core", 1.1),
}
local PHASE_DONE = {
	cue("9114858583", "Boss", 0.55, 0.9, 0.45), -- Ice Crackle 1
	cue("9113787894", "Boss", 1.7, 0.72, 0.15, 0.1), -- Child Vocals 8
	cue("9119448154", "Ear", 2.5, 1.1, 1.83, 0.3), -- Sparkle Bell Tree 2
}
local RETRY = { cue("9119198140", "Ear", 4, 1, 0.1) } -- Slide Whistle 4, de agudo a grave
local WON = {
	cue("9114858588", "Boss", 0.5, 1, 0.36), -- Ice Crackle 3
	cue("9119447936", "Ear", 3, 1, 0.47, 0.2), -- Sparkle Bell Tree 1
	cue("9113785260", "Boss", 1, 0.75, 0, 0.6), -- Child Laughs 2: vencido, se ríe
}

-- Dormido ronca bajito, en bucle.
BossSounds.Snore = cue("9113862581", "Boss", 5, 0.8) -- Comic Snoring Male Steady Pace 2

local BY_KIND: { [string]: { Cue } } =
	{ Wake = WAKE, Tired = TIRED, Blink = BLINK, Recover = RECOVER, PhaseDone = PHASE_DONE, Retry = RETRY, Won = WON }

-- El tono sube de 0.9 a 1.8 a lo largo de la fase: se oye cuánto falta.
local function coreHit(spec: BossConfig.Spec, phase: number, hits: number): { Cue }
	local tone = table.clone(ALERT)
	tone.place, tone.volume = "Core", 0.9
	tone.speed = 0.9 + 0.9 * hits / spec.phases[phase].hits
	return { CORE[(hits - 1) % #CORE + 1], tone }
end

function BossSounds.forEvent(spec: BossConfig.Spec, e: any): { Cue }
	if e.kind == "Warn" then
		return WARN[e.attack.kind] or {}
	elseif e.kind == "Strike" then
		return if e.hurt then HURT else {}
	elseif e.kind == "CoreHit" then
		return coreHit(spec, e.phase, e.hits)
	end
	return BY_KIND[e.kind] or {}
end

-- Lo que suena cuando la marca se llena, haya o no golpe.
function BossSounds.impact(kind: string): { Cue }
	return IMPACT[kind] or {}
end

-- Todos los audios, para cargarlos antes de la pelea.
function BossSounds.all(): { string }
	local seen, list = {}, {}
	local function add(cues: { Cue })
		for _, c in cues do
			if not seen[c.id] then
				seen[c.id] = true
				table.insert(list, c.id)
			end
		end
	end
	for _, group in { WARN, IMPACT, BY_KIND } do
		for _, cues in group do
			add(cues)
		end
	end
	add(HURT)
	add(CORE)
	add({ BossSounds.Snore })
	return list
end

return BossSounds
