--!strict
-- Matemática del portal en espiral (ver "Diseño técnico - Portal en espiral"): giro del disco,
-- puntos de emisión que orbitan y cuándo suena el whoosh. Pura, para poder probarla.

local PortalFx = {}

PortalFx.SpinPeriod = 4 -- segundos por vuelta del disco
PortalFx.OrbitPeriod = 1.6 -- segundos por vuelta de los puntos que sueltan chispas
PortalFx.TripWindow = 5 -- segundos entre usar el portal y el aviso del viaje para que suene el whoosh

-- Ángulo del disco (radianes, de 0 a 2π) a los t segundos.
function PortalFx.spinAngle(t: number): number
	return (t / PortalFx.SpinPeriod * 2 * math.pi) % (2 * math.pi)
end

-- Posición (relativa al centro, en el plano del suelo) del punto de emisión i de n a los t segundos.
-- Gira en sentido contrario al disco para que la espiral se note más.
function PortalFx.orbit(t: number, i: number, n: number, radius: number): Vector3
	local a = (i - 1) / n * 2 * math.pi - t / PortalFx.OrbitPeriod * 2 * math.pi
	return Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
end

-- ¿El viaje que llega en `now` es el del portal usado en `usedAt`?
function PortalFx.wasPortalTrip(usedAt: number?, now: number): boolean
	return usedAt ~= nil and now >= usedAt and now - usedAt <= PortalFx.TripWindow
end

return PortalFx
