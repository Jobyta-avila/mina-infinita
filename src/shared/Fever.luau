--!strict
-- El servidor mantiene estos tiempos con os.clock. Solo se replica el vencimiento traducido.
local cfg = require(script.Parent.Config).Fever
local Fever = {}
export type Chain = { pit: number, count: number, deadline: number, paused: number? }

-- `bonus`: lo que suma Racha fiera a los tramos del combo (el frenesí no cambia).
function Fever.speed(count: number, bonus: number?): number
	if count >= cfg.Goal then return cfg.FrenzySpeed end
	if count >= cfg.Second then return cfg.SecondSpeed + (bonus or 0) end
	if count >= cfg.First then return cfg.FirstSpeed + (bonus or 0) end
	return 1
end

function Fever.active(c: Chain?, pit: number?, now: number): Chain?
	if not c or c.pit ~= pit or (not c.paused and now >= c.deadline) then return nil end
	return c
end

-- `full` deja el reloj en pausa; `frenzy` es la duración del frenesí (por defecto cfg.Duration).
-- Solo un golpe aceptado reanuda el reloj. El frenesí no se alarga con cada golpe.
function Fever.hit(old: Chain?, pit: number, now: number, broken: boolean, full: boolean, frenzy: number?): (Chain?, boolean)
	local c = Fever.active(old, pit, now)
	if not c then
		if not broken then return nil, false end
		c = { pit = pit, count = 0, deadline = now }
	end
	if c.paused then
		c.deadline = now + c.paused
		c.paused = nil
	end
	local wave = false
	if c.count < cfg.Goal then
		if broken then
			c.count += 1
			wave = c.count == cfg.Wave
		end
		c.deadline = now + (if c.count == cfg.Goal then frenzy or cfg.Duration else cfg.Window)
	end
	if full then c.paused = c.deadline - now end
	return c, wave
end

return Fever
