--!strict
-- Recompensa diaria (ver "Diseño técnico - Recompensa diaria"): racha de 7 días que paga Cristales.
-- Pura: el servidor la usa para reclamar y el cliente para saber si hay premio, los dos con el reloj del servidor.

local DailyReward = {}

DailyReward.Rewards = { 5, 5, 10, 10, 15, 15, 40 } -- Cristales del día 1 al 7 de la racha
DailyReward.DaySeconds = 86400

-- Días desde 1970 (UTC): el día cambia a medianoche UTC para todos.
function DailyReward.dayOf(t: number): number
	return math.floor(t / DailyReward.DaySeconds)
end

-- Día de la racha que toca reclamar hoy, o nil si ya se reclamó. lastDay = 0 es "nunca".
function DailyReward.nextDay(lastDay: number, streak: number, today: number): number?
	if lastDay >= today then
		return nil
	end
	if lastDay == today - 1 and streak >= 1 then
		return streak % #DailyReward.Rewards + 1
	end
	return 1
end

function DailyReward.reward(day: number): number
	return DailyReward.Rewards[day] or 0
end

return DailyReward
