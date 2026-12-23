--!strict
-- Plataformas para trepar a un jefe cansado: una espiral que termina frente al núcleo. Puro.
-- yaw: hacia dónde mira el jefe (math.atan2(x, z)); ahí queda la última.

local BossConfig = require(script.Parent.BossConfig)

export type Step = {
	x: number,
	y: number, -- cara de arriba
	z: number,
	size: number,
	moving: boolean, -- va y viene movingAmp studs desde el centro hacia afuera
	angle: number,
}

local BossClimb = {}

local EDGE = 1 -- margen para contar "parado sobre"
local ABOVE = 8 -- hasta cuántos studs sobre la cara de arriba (parado o saltando)

function BossClimb.steps(spec: BossConfig.Spec, phase: number, yaw: number): { Step }
	local p = spec.phases[phase]
	local steps: { Step } = {}
	for i = 1, p.platforms do
		local angle = yaw - math.rad((p.platforms - i) * spec.climbStep)
		table.insert(steps, {
			x = math.sin(angle) * spec.climbRadius,
			y = spec.climbTop * i / p.platforms,
			z = math.cos(angle) * spec.climbRadius,
			size = p.platformSize,
			moving = table.find(p.moving, i) ~= nil,
			angle = angle,
		})
	end
	return steps
end

function BossClimb.onFinal(spec: BossConfig.Spec, phase: number, yaw: number, pos: Vector3): boolean
	local steps = BossClimb.steps(spec, phase, yaw)
	local last = steps[#steps]
	local reach = last.size / 2 + EDGE
	local dy = pos.Y - last.y
	return (pos.X - last.x) ^ 2 + (pos.Z - last.z) ^ 2 <= reach * reach and dy >= 0 and dy <= ABOVE
end

return BossClimb
