--!strict
-- El esqueleto de Brumito: dónde queda cada pieza en cada momento de una animación. Solo dibujo: nada de esto decide golpes.
-- Los movimientos se hicieron en Blender (tools/brumito-anims.json → BrumitoClips). Studs; frente +Z; origen en el suelo.

local BrumitoClips = require(script.Parent.BrumitoClips)

export type Pose = { number }

local BrumitoRig = {}

BrumitoRig.Clips = BrumitoClips
BrumitoRig.AttackClip = { Punch = "Golpe", Rain = "Lluvia", Wave = "Ola" }
-- Qué sigue al terminar cada animación que no se repite.
BrumitoRig.After = {
	Despertar = "Reposo", Golpe = "Reposo", Lluvia = "Reposo", Ola = "Reposo", Recuperar = "Reposo", Sacudida = "Reposo",
	Cansarse = "Cansado", GolpeNucleo = "Cansado", Vencido = "Dormido",
} :: { [string]: string }

local CORE = Vector3.new(0, 16, 9)
local HINGE = 3.1 * math.sqrt(0.5) -- bisagras de la protección, en diagonal alrededor del núcleo

-- Articulaciones con el jefe en reposo.
BrumitoRig.Joints = {
	Raiz = Vector3.zero,
	Torso = Vector3.new(0, 4, 0),
	Cabeza = Vector3.new(0, 18, 0),
	Nucleo = CORE,
	Pierna_D = Vector3.new(-4.4, 4.4, 0),
	Pierna_I = Vector3.new(4.4, 4.4, 0),
	Brazo_D = Vector3.new(-8, 15, 0),
	Brazo_I = Vector3.new(8, 15, 0),
	Mano_D = Vector3.new(-10.6, 8.6, 0.7),
	Mano_I = Vector3.new(10.6, 8.6, 0.7),
	Proteccion_1 = CORE + Vector3.new(HINGE, HINGE, 0.8),
	Proteccion_2 = CORE + Vector3.new(-HINGE, HINGE, 0.8),
	Proteccion_3 = CORE + Vector3.new(-HINGE, -HINGE, 0.8),
	Proteccion_4 = CORE + Vector3.new(HINGE, -HINGE, 0.8),
} :: { [string]: Vector3 }

-- Expresión → piezas de la cara que se ven.
BrumitoRig.Faces = {
	despierto = { "Ojos_Abiertos", "Boca_Sonrisa" },
	medio = { "Ojos_Abiertos", "Parpados", "Boca_Sonrisa" },
	dormido = { "Ojos_Cerrados", "Boca_Sonrisa" },
	cansado = { "Ojos_Cerrados", "Boca_Bostezo" },
	sorpresa = { "Ojos_Abiertos", "Boca_O" },
	esfuerzo = { "Ojos_Abiertos", "Boca_O" },
	golpe = { "Ojos_Golpe", "Boca_O" },
	feliz = { "Ojos_Felices", "Boca_Feliz" },
} :: { [string]: { string } }

-- La pieza que no es un hueso es parte de la cara.
function BrumitoRig.boneOf(part: string): string
	return if BrumitoRig.Joints[part] then part else "Cabeza"
end

function BrumitoRig.length(name: string): number
	local keys = BrumitoClips[name].keys
	return keys[#keys].t
end

-- Pendiente de la curva en una clave: plana en los extremos y nunca tan inclinada que se pase de la clave siguiente.
local function slope(keys: { BrumitoClips.Key }, k: number, i: number): number
	local before, here, after = keys[k - 1], keys[k], keys[k + 1]
	if not before or not after then
		return 0
	end
	local a = (here.pose[i] - before.pose[i]) / (here.t - before.t)
	local b = (after.pose[i] - here.pose[i]) / (after.t - here.t)
	return if a * b <= 0 then 0 else 2 * a * b / (a + b)
end

-- Los 28 canales de una animación en el segundo t (las que repiten dan la vuelta; las demás se quedan al final).
function BrumitoRig.sample(name: string, t: number): Pose
	local clip = BrumitoClips[name]
	local keys = clip.keys
	local last = keys[#keys].t
	t = if clip.loop then t % last else math.clamp(t, 0, last)
	local k = 1
	while k < #keys - 1 and t >= keys[k + 1].t do
		k += 1
	end
	local a, b = keys[k], keys[k + 1]
	local h = b.t - a.t
	local s = math.clamp((t - a.t) / h, 0, 1)
	local s2, s3 = s * s, s * s * s
	local out = table.create(#a.pose, 0)
	for i, from in a.pose do
		local to = b.pose[i]
		if from == to then
			out[i] = from
		else
			out[i] = (2 * s3 - 3 * s2 + 1) * from + (s3 - 2 * s2 + s) * h * slope(keys, k, i) + (3 * s2 - 2 * s3) * to + (s3 - s2) * h * slope(keys, k + 1, i)
		end
	end
	return out
end

function BrumitoRig.mix(a: Pose, b: Pose, f: number): Pose
	local out = table.create(#a, 0)
	for i, v in a do
		out[i] = v + (b[i] - v) * f
	end
	return out
end

function BrumitoRig.face(name: string, t: number): string
	local clip = BrumitoClips[name]
	if clip.loop then
		t %= BrumitoRig.length(name)
	end
	local face = clip.faces[1].face
	for _, f in clip.faces do
		if t >= f.t then
			face = f.face
		end
	end
	return face
end

-- Giro de Blender (X, luego Y, luego Z; arriba +Z, frente -Y) en ejes de Roblox. mirror: -1 para el lado derecho.
local function turn(p: Pose, i: number, mirror: number): CFrame
	return CFrame.Angles(0, math.rad(p[i + 2] * mirror), 0) * CFrame.Angles(0, 0, -math.rad(p[i + 1] * mirror)) * CFrame.Angles(math.rad(p[i]), 0, 0)
end

local function shift(p: Pose, i: number): CFrame
	return CFrame.new(p[i], p[i + 2], -p[i + 1])
end

-- Posición de cada hueso respecto al centro del suelo de la arena, mirando a +Z.
function BrumitoRig.solve(p: Pose): { [string]: CFrame }
	local J = BrumitoRig.Joints
	local out: { [string]: CFrame } = {}
	local function place(bone: string, parent: string?, basis: CFrame)
		local origin = if parent then out[parent] * CFrame.new(J[bone] - J[parent]) else CFrame.new(J[bone])
		out[bone] = origin * basis
	end
	place("Raiz", nil, shift(p, 4) * turn(p, 1, 1))
	place("Pierna_D", "Raiz", CFrame.identity)
	place("Pierna_I", "Raiz", CFrame.identity)
	place("Torso", "Raiz", shift(p, 10) * turn(p, 7, 1))
	place("Cabeza", "Torso", turn(p, 13, 1))
	place("Nucleo", "Torso", CFrame.identity)
	place("Brazo_D", "Torso", turn(p, 16, -1))
	place("Brazo_I", "Torso", turn(p, 19, 1))
	place("Mano_D", "Brazo_D", turn(p, 22, -1))
	place("Mano_I", "Brazo_I", turn(p, 25, 1))
	local open = math.rad(p[28])
	for q = 1, 4 do
		local a = math.pi / 4 + (q - 1) * math.pi / 2
		place("Proteccion_" .. q, "Nucleo", CFrame.fromAxisAngle(Vector3.new(-math.sin(a), math.cos(a), 0), open))
	end
	return out
end

return BrumitoRig
