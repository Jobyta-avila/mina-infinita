--!strict
-- Reproduce los clips de PickSwing en el avatar. Las pistas se crean una vez por personaje, no por golpe.
-- Si el avatar no es R15 o el clip no carga, strike devuelve false y se usa el "Slash" de Roblox.

local GuiService = game:GetService("GuiService")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local RunService = game:GetService("RunService")

local PickSwing = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").PickSwing)

local PickAnimator = {}

type Set = { animator: Animator, tracks: { [string]: AnimationTrack } }
local current: Set? = nil
local playing: AnimationTrack? = nil
local ids: { [string]: string } = {}

local function clipId(kind: PickSwing.Kind): string?
	if ids[kind] then
		return ids[kind]
	end
	local id = PickSwing.Clips[kind].id
	if not id and RunService:IsStudio() then
		-- Id temporal: solo vale en esta sesión de Studio.
		local ok, made = pcall(function()
			return KeyframeSequenceProvider:RegisterKeyframeSequence(PickSwing.build(kind))
		end)
		id = if ok then made else nil
	end
	if id then
		ids[kind] = id
	end
	return id
end

local function setFor(character: Model): Set?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not humanoid or not animator or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	if current and current.animator == animator then
		return current
	end
	local tracks = {}
	for _, kind in { "Full", "Short", "Chatter" } :: { PickSwing.Kind } do
		local id = clipId(kind)
		if id then
			local animation = Instance.new("Animation")
			animation.Name = "Pico" .. kind
			animation.AnimationId = id
			local ok, track = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if ok then
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = true
				tracks[kind] = track
			end
		end
	end
	playing = nil
	local made = { animator = animator, tracks = tracks }
	current = made
	return made
end

-- Un golpe: el clip vuelve al impacto. interval son los segundos hasta el golpe siguiente.
function PickAnimator.strike(character: Model, interval: number): boolean
	local set = setFor(character)
	local kind = PickSwing.kind(1 / math.max(interval, 1e-3), GuiService.ReducedMotionEnabled)
	local track = set and set.tracks[kind]
	if not track or track.Length <= 0 then
		PickAnimator.rest()
		return false
	end
	local speed = PickSwing.speed(kind, interval)
	if playing ~= track or not track.IsPlaying then
		if playing then
			playing:Stop(0.08)
		end
		playing = track
		track:Play(0.06, 1, speed)
	else
		if math.abs(track.Speed - speed) > 0.01 then
			track:AdjustSpeed(speed)
		end
		if kind ~= "Chatter" then
			track.TimePosition = 0
		end
	end
	return true
end

-- Se dejó de picar: el brazo vuelve a su postura. Se puede llamar en cada fotograma.
function PickAnimator.rest()
	if playing then
		playing:Stop(0.15)
		playing = nil
	end
end

return PickAnimator
