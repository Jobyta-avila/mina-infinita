--!strict
-- Poses del cofre al abrirse, según los segundos desde que empezó. Solo números: ChestAnim las aplica.

local LID = require(script.Parent.Config).Room.LidOpenDegrees

local ChestTiming = {}

-- lid: grados. scale: del cofre entero. lift: studs. shake: 0 a 1. gem: brillo de la gema, 0 a 1.
-- prize: subida del premio, 0 a 1. fade: 0 a 1, cuánto se desvaneció el pico (o el cofre enterrado sin movimiento).
export type Pose = {
	lid: number,
	scale: Vector3,
	lift: number,
	shake: number,
	gem: number,
	prize: number,
	fade: number,
	done: boolean,
}

ChestTiming.RewardTime = 2.5
ChestTiming.RewardOpenAt = 0.65 -- la tapa salta: destello y sonido
ChestTiming.BuriedTime = 1.5
ChestTiming.BuriedOpenAt = 0.25
ChestTiming.CoinsAt = 0.4
ChestTiming.CoinsTime = 0.7

local function span(t: number, from: number, to: number): number
	return math.clamp((t - from) / (to - from), 0, 1)
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

-- Llega a 1 pasándose un poco (rebote de la tapa).
local function back(x: number): number
	if x <= 0 then
		return 0
	end
	local y = x - 1
	return 1 + 2.7 * y ^ 3 + 1.7 * y ^ 2
end

local function squash(amount: number): Vector3
	return Vector3.new(1 + amount / 2, 1 - amount, 1 + amount / 2)
end

-- Cofre del pico: tiembla, se aplasta, se abre y sube el pico.
function ChestTiming.reward(t: number, reduced: boolean): Pose
	local pose: Pose = {
		lid = 0,
		scale = Vector3.one,
		lift = 0,
		shake = 0,
		gem = span(t, 0, 0.5),
		prize = 1 - (1 - span(t, 0.9, 2.1)) ^ 3,
		fade = span(t, 2.1, ChestTiming.RewardTime),
		done = t >= ChestTiming.RewardTime,
	}
	if reduced then
		pose.lid = LID * smooth(span(t, 0.2, 0.9))
		return pose
	end
	pose.lid = LID * back(span(t, ChestTiming.RewardOpenAt, 1.1))
	pose.shake = if t < 0.5 then span(t, 0, 0.5) ^ 2 else 0
	if t < ChestTiming.RewardOpenAt then
		pose.scale = squash(0.14 * smooth(span(t, 0.5, ChestTiming.RewardOpenAt)))
	else
		pose.scale = squash(0.14 * (1 - back(span(t, ChestTiming.RewardOpenAt, 0.95))))
	end
	return pose
end

local HOP, REST = 2.4, 1 -- studs sobre la roca: lo más alto del brinco y donde se queda

-- Cofre enterrado: brinca, cae abriéndose y se encoge.
function ChestTiming.buried(t: number, reduced: boolean): Pose
	local pose: Pose = {
		lid = 0,
		scale = Vector3.one,
		lift = 0,
		shake = 0,
		gem = 1,
		prize = span(t, ChestTiming.CoinsAt, ChestTiming.CoinsAt + ChestTiming.CoinsTime),
		fade = 0,
		done = t >= ChestTiming.BuriedTime,
	}
	if reduced then
		pose.lid = LID * smooth(span(t, 0.1, 0.6))
		pose.fade = span(t, 1.1, ChestTiming.BuriedTime)
		return pose
	end
	pose.lid = LID * back(span(t, ChestTiming.BuriedOpenAt, 0.6))
	local up = 1 - (1 - span(t, 0, 0.2)) ^ 2
	local down = span(t, 0.2, 0.34) ^ 2
	pose.lift = HOP * up - (HOP - REST) * down
	if t < 0.34 then
		pose.scale = squash(-0.16 * math.sin(math.pi * span(t, 0, 0.34)))
	else
		pose.scale = squash(0.18 * math.sin(math.pi * span(t, 0.34, 0.55)))
	end
	local shrink = span(t, 1.1, ChestTiming.BuriedTime)
	pose.scale *= math.max(1 - shrink ^ 3, 0.02)
	return pose
end

return ChestTiming
