--!strict
-- Qué pulsación está picando. Solo cuenta el dedo (o clic) que empezó a picar:
-- el joystick, el salto u otro dedo no mueven la mira ni detienen el pico.

local MiningInput = {}

export type Tracker = {
	active: any?, -- InputObject que pica (en táctil dura todo el toque)
	holding: boolean,
	pointer: Vector2?, -- posición del toque; nil = usar el ratón
}

local TOUCH = Enum.UserInputType.Touch
local MOUSE = Enum.UserInputType.MouseButton1

local function isPress(input: any): boolean
	return input.UserInputType == MOUSE or input.UserInputType == TOUCH
end

-- El ratón puede entregar otro InputObject al soltar, así que se compara por tipo; un toque, por objeto.
local function isActive(tracker: Tracker, input: any): boolean
	local active = tracker.active
	if active == nil then
		return false
	end
	if input.UserInputType == MOUSE then
		return active.UserInputType == MOUSE
	end
	return input == active
end

-- Una pulsación que ya terminó o se canceló sin avisar no debe bloquear la siguiente.
local function isFinished(input: any): boolean
	local inputState = input.UserInputState
	return inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel
end

function MiningInput.new(): Tracker
	return { active = nil, holding = false, pointer = nil }
end

function MiningInput.began(tracker: Tracker, input: any, processed: boolean)
	if processed or not isPress(input) then
		return
	end
	if tracker.active ~= nil and not isFinished(tracker.active) then
		return
	end
	tracker.active = input
	tracker.holding = true
	tracker.pointer = if input.UserInputType == TOUCH then Vector2.new(input.Position.X, input.Position.Y) else nil
end

function MiningInput.changed(tracker: Tracker, input: any)
	if input.UserInputType == TOUCH and isActive(tracker, input) then
		tracker.pointer = Vector2.new(input.Position.X, input.Position.Y)
	end
end

function MiningInput.ended(tracker: Tracker, input: any)
	if isActive(tracker, input) then
		tracker.active = nil
		tracker.holding = false
		tracker.pointer = nil
	end
end

return MiningInput
