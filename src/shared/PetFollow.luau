--!strict
-- Hacia dónde va la mascota (ver "Diseño técnico - Mascotas"). Pura: el cliente la llama cada frame.

local PetFollow = {}

PetFollow.Offset = Vector3.new(2.2, 1.3, 1.8) -- a la derecha, arriba y detrás del HumanoidRootPart
PetFollow.Bob = 0.25 -- studs de vaivén arriba y abajo
PetFollow.BobSpeed = 2.2 -- radianes por segundo
PetFollow.Smooth = 8 -- qué tan rápido alcanza el punto (más = más pegada)
PetFollow.SnapDistance = 30 -- más lejos que esto (un viaje) aparece de golpe

-- Punto y orientación ideales: junto al hombro, mirando hacia donde mira el jugador.
function PetFollow.target(root: CFrame, t: number): CFrame
	local offset = PetFollow.Offset + Vector3.new(0, PetFollow.Bob * math.sin(t * PetFollow.BobSpeed), 0)
	local position = root:PointToWorldSpace(offset)
	local look = Vector3.new(root.LookVector.X, 0, root.LookVector.Z)
	if look.Magnitude < 1e-3 then
		look = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(position, position + look.Unit)
end

-- Un paso de `dt` segundos desde `current` hacia `target`, suave e independiente de los FPS.
function PetFollow.step(current: CFrame, target: CFrame, dt: number): CFrame
	if (current.Position - target.Position).Magnitude > PetFollow.SnapDistance then
		return target
	end
	return current:Lerp(target, 1 - math.exp(-PetFollow.Smooth * dt))
end

return PetFollow
