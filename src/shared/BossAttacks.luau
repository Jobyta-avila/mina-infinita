--!strict
-- Ataques de un jefe: dónde cae cada uno y si alcanza a un punto. Puro: el servidor lo usa para juzgar y el cliente
-- para dibujar la misma zona. Los ángulos son math.atan2(x, z), en radianes.

local BossConfig = require(script.Parent.BossConfig)

export type Circle = { x: number, z: number, r: number }
export type Attack = {
	kind: BossConfig.AttackKind,
	circles: { Circle }, -- Punch y Rain
	angle: number, -- Wave: donde empieza la primera rebanada marcada
}

local BossAttacks = {}

local RAIN_TRIES = 300
local RING = 27 -- anillo de reserva de la lluvia

-- Ancho de una rebanada (las marcadas y las libres miden lo mismo).
function BossAttacks.wedgeWidth(spec: BossConfig.Spec): number
	return math.pi / spec.waveWedges
end

local function rain(spec: BossConfig.Spec, pos: Vector3, rng: Random): { Circle }
	local r = spec.rainRadius
	local apart = 2 * r + spec.rainGap
	local circles = { { x = pos.X, z = pos.Z, r = r } }
	local near, far = spec.bodyRadius + r, spec.arenaRadius - r
	for _ = 1, RAIN_TRIES do
		if #circles >= spec.rainCount then
			return circles
		end
		local a, d = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(near, far)
		local x, z = math.sin(a) * d, math.cos(a) * d
		local free = true
		for _, c in circles do
			if (c.x - x) ^ 2 + (c.z - z) ^ 2 < apart * apart then
				free = false
				break
			end
		end
		if free then
			table.insert(circles, { x = x, z = z, r = r })
		end
	end
	if #circles >= spec.rainCount then
		return circles
	end
	-- no cupieron al azar: los demás, repartidos en un anillo desde la dirección del jugador
	circles = { circles[1] }
	local from = math.atan2(pos.X, pos.Z)
	for i = 1, spec.rainCount - 1 do
		local a = from + i * 2 * math.pi / spec.rainCount
		table.insert(circles, { x = math.sin(a) * RING, z = math.cos(a) * RING, r = r })
	end
	return circles
end

function BossAttacks.make(spec: BossConfig.Spec, kind: BossConfig.AttackKind, pos: Vector3, rng: Random): Attack
	if kind == "Punch" then
		return { kind = kind, circles = { { x = pos.X, z = pos.Z, r = spec.punchRadius } }, angle = 0 }
	elseif kind == "Rain" then
		return { kind = kind, circles = rain(spec, pos, rng), angle = 0 }
	end
	-- el jugador queda dentro de una marcada, no pegado al borde
	local inside = rng:NextNumber(0.2, 0.8) * BossAttacks.wedgeWidth(spec)
	return { kind = kind, circles = {}, angle = math.atan2(pos.X, pos.Z) - inside }
end

-- ¿Alcanza a quien está en pos? La altura no cuenta: no se esquiva saltando.
function BossAttacks.hits(spec: BossConfig.Spec, attack: Attack, pos: Vector3): boolean
	if attack.kind ~= "Wave" then
		for _, c in attack.circles do
			local r = c.r - spec.edgeMargin
			if (pos.X - c.x) ^ 2 + (pos.Z - c.z) ^ 2 < r * r then
				return true
			end
		end
		return false
	end
	local width = BossAttacks.wedgeWidth(spec)
	local d = (math.atan2(pos.X, pos.Z) - attack.angle) % (2 * width)
	if d >= width then
		return false
	end
	local r = math.sqrt(pos.X ^ 2 + pos.Z ^ 2)
	return r * math.sin(d) > spec.edgeMargin and r * math.sin(width - d) > spec.edgeMargin
end

return BossAttacks
