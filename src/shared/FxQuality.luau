--!strict
-- Decide si los efectos de picar van en modo ligero, según los FPS reales de este dispositivo.
-- Mira ventanas de un segundo: un tirón suelto no cuenta.

local FxQuality = {}

export type State = { lite: boolean, elapsed: number, frames: number, slow: number, smooth: number }

local SLOW_FPS, SLOW_WINDOWS = 40, 3
local SMOOTH_FPS, SMOOTH_WINDOWS = 52, 10

function FxQuality.new(): State
	return { lite = false, elapsed = 0, frames = 0, slow = 0, smooth = 0 }
end

function FxQuality.step(state: State, dt: number): boolean
	state.elapsed += dt
	state.frames += 1
	if state.elapsed < 1 then
		return state.lite
	end
	local fps = state.frames / state.elapsed
	state.elapsed, state.frames = 0, 0
	state.slow = if fps < SLOW_FPS then state.slow + 1 else 0
	state.smooth = if fps > SMOOTH_FPS then state.smooth + 1 else 0
	if state.slow >= SLOW_WINDOWS then
		state.lite = true
	elseif state.smooth >= SMOOTH_WINDOWS then
		state.lite = false
	end
	return state.lite
end

return FxQuality
