--!strict
-- Jefes del fondo del pozo: los números de cada pelea. Ver "Diseño técnico - Jefe del Pozo 5 (Brumito)" en el vault.
-- Medidas en studs y segundos; las posiciones son relativas al centro del suelo de la arena.

export type AttackKind = "Punch" | "Rain" | "Wave"

export type Phase = {
	attacks: number, -- ataques antes de cansarse
	kinds: { AttackKind }, -- el último es el nuevo de la fase: siempre sale primero
	platforms: number,
	platformSize: number, -- diámetro: son redondas
	moving: { number }, -- cuáles van y vienen
	hits: number, -- golpes al núcleo para pasar
}

export type Spec = {
	id: string,
	name: string,
	hearts: number,
	wakeSeconds: number,
	pauseSeconds: number, -- entre un ataque y el aviso siguiente
	shieldSeconds: number, -- protección después de un golpe
	retrySeconds: number, -- calma al repetir la fase
	tiredSeconds: number,
	blinkSeconds: number, -- lo que parpadean las plataformas antes de hundirse
	staggerSeconds: number, -- sacudida entre fases
	arenaRadius: number,
	ledgeHeight: number, -- la repisa de llegada, sobre el suelo de la arena
	sideSize: number, -- ancho de la repisa y del balcón
	bodyRadius: number,
	bodyHeight: number,
	coreRadius: number, -- del centro al núcleo
	coreHeight: number,
	edgeMargin: number, -- en el borde de un ataque gana el jugador
	lagGrace: number, -- el golpe se juzga un poco después de la marca
	hitInterval: number, -- entre golpes al núcleo, igual para todos
	hitTolerance: number,
	warnSeconds: { [string]: number },
	punchRadius: number,
	rainCount: number,
	rainRadius: number,
	rainGap: number, -- espacio libre entre los bordes de dos círculos
	waveWedges: number, -- rebanadas marcadas, alternadas con otras tantas libres
	climbRadius: number, -- del centro a las plataformas
	climbTop: number, -- altura de la última
	climbStep: number, -- grados entre una y otra
	movingAmp: number,
	movingPeriod: number,
	phases: { Phase },
}

local BossConfig = {}

BossConfig.Brumito = {
	id = "Brumito",
	name = "Brumito",
	hearts = 3,
	wakeSeconds = 2,
	pauseSeconds = 1,
	shieldSeconds = 1.5,
	retrySeconds = 2,
	tiredSeconds = 25,
	blinkSeconds = 2,
	staggerSeconds = 2,
	arenaRadius = 40,
	ledgeHeight = 24,
	sideSize = 24, -- como la boca del pozo
	bodyRadius = 8,
	bodyHeight = 28,
	coreRadius = 9,
	coreHeight = 16,
	edgeMargin = 1,
	lagGrace = 0.1,
	hitInterval = 0.5,
	hitTolerance = 0.05,
	warnSeconds = { Punch = 1.4, Rain = 1.6, Wave = 1.8 },
	punchRadius = 9,
	rainCount = 6,
	rainRadius = 5,
	rainGap = 6,
	waveWedges = 3,
	climbRadius = 17,
	climbTop = 13,
	climbStep = 35,
	movingAmp = 2,
	movingPeriod = 3,
	phases = {
		{ attacks = 4, kinds = { "Punch" }, platforms = 5, platformSize = 8, moving = {}, hits = 8 },
		{ attacks = 5, kinds = { "Punch", "Rain" }, platforms = 6, platformSize = 7, moving = {}, hits = 10 },
		{ attacks = 6, kinds = { "Punch", "Rain", "Wave" }, platforms = 7, platformSize = 6, moving = { 3, 5 }, hits = 12 },
	},
} :: Spec

local BY_PIT: { [number]: Spec } = { [5] = BossConfig.Brumito }

-- Jefe del fondo de ese pozo (nil: tiene parkour). Acepta cualquier valor.
function BossConfig.forPit(pit: any): Spec?
	return if typeof(pit) == "number" then BY_PIT[pit] else nil
end

-- Métrica del mejor tiempo del fondo de un pozo (milisegundos, menos es mejor).
function BossConfig.timeMetric(pit: number): string
	return (if BY_PIT[pit] then "Boss_P" else "Parkour_P") .. pit
end

return BossConfig
