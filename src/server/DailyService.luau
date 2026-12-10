--!strict
-- Reclamo de la recompensa diaria. Sin remotes (eso es de Main).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DailyReward = require(Shared.DailyReward)
local PlayerState = require(script.Parent.PlayerState)

local DailyService = {}

-- Reclama el premio de hoy con `now` en segundos Unix. Devuelve (true, día de la racha) o (false, motivo).
function DailyService.claim(state: PlayerState.State, now: number): (boolean, any)
	-- Mientras carga el guardado no se reclama: la carga pisaría la racha y los Cristales.
	if not (state.saveEnabled or state.loadFailed) then
		return false, "Loading"
	end
	local today = DailyReward.dayOf(now)
	local day = DailyReward.nextDay(state.dailyLast, state.dailyStreak, today)
	if not day then
		return false, "DailyClaimed"
	end
	state.dailyLast = today
	state.dailyStreak = day
	state.crystals += DailyReward.reward(day)
	state.permDirty = true
	return true, day
end

return DailyService
