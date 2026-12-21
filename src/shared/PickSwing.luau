--!strict
-- Movimientos del pico: tres clips en bucle y cuál toca según los golpes por segundo.
-- Solo presentación: el ritmo real lo marca MiningController y el daño, el servidor.
-- Cada clip empieza en el impacto y termina levantando y bajando el pico, así la anticipación del golpe
-- siguiente va dentro del golpe anterior y el impacto coincide con el bloque.

local PickSwing = {}

export type Kind = "Full" | "Short" | "Chatter"
-- Grados. shoulder/elbow/wrist: X positivo sube el brazo al frente. lean: positivo, el torso se echa atrás.
-- twist: positivo, el hombro derecho va adelante. at: momento de 0 a 1.
type Key = { at: number, shoulder: number, elbow: number, wrist: number, lean: number, twist: number, ease: "in" | "out" | "both" }
type Clip = { length: number, id: string?, keys: { Key } }

local function key(at: number, shoulder: number, elbow: number, wrist: number, lean: number, twist: number, ease: "in" | "out" | "both"): Key
	return { at = at, shoulder = shoulder, elbow = elbow, wrist = wrist, lean = lean, twist = twist, ease = ease }
end

-- "ease" es cómo se llega a esa pose. id: el clip ya subido a Roblox. Si cambias las poses, hay que volver a subirlo:
-- mientras tanto pon id = nil y Studio usará las poses de aquí.
PickSwing.Clips = {
	-- Menos de 4 golpes/s: arco completo por encima del hombro, con rebote al pegar.
	Full = { length = 0.5, id = "rbxassetid://80749190367627", keys = {
		key(0, 38, 6, -62, -13, 14, "in"),
		key(0.14, 54, 16, -48, -9, 10, "out"),
		key(0.3, 60, 22, -40, -6, 6, "both"),
		key(0.72, 142, 26, -8, 7, -14, "both"),
		key(0.8, 146, 28, -6, 8, -15, "out"),
		key(1, 38, 6, -62, -13, 14, "in"),
	} },
	-- De 4 a 9 golpes/s: golpe corto desde el hombro.
	Short = { length = 0.16, id = "rbxassetid://139234259561477", keys = {
		key(0, 40, 8, -58, -9, 9, "in"),
		key(0.55, 98, 34, -18, 0, -5, "out"),
		key(1, 40, 8, -58, -9, 9, "in"),
	} },
	-- Más de 9: picado continuo, solo antebrazo y muñeca, a su propio ritmo.
	Chatter = { length = 0.12, id = "rbxassetid://110626076376961", keys = {
		key(0, 46, 10, -58, -8, 6, "both"),
		key(0.5, 64, 26, -30, -6, 2, "both"),
		key(1, 46, 10, -58, -8, 6, "both"),
	} },
} :: { [Kind]: Clip }

function PickSwing.kind(hitsPerSecond: number, reducedMotion: boolean?): Kind
	if hitsPerSecond > 9 then
		return "Chatter"
	elseif hitsPerSecond >= 4 or reducedMotion then
		return "Short"
	end
	return "Full"
end

-- Velocidad de reproducción para que una vuelta dure lo mismo que un golpe.
-- El picado continuo no sigue cada golpe: a 17 por segundo no se distinguiría.
function PickSwing.speed(kind: Kind, interval: number): number
	if kind == "Chatter" or interval <= 0 then
		return 1
	end
	return PickSwing.Clips[kind].length / interval
end

local function curve(x: number, ease: string): number
	if ease == "in" then
		return x * x
	elseif ease == "out" then
		return 1 - (1 - x) * (1 - x)
	end
	return x * x * (3 - 2 * x)
end

-- Pose en un momento del clip (0 a 1).
function PickSwing.pose(kind: Kind, at: number): Key
	local keys = PickSwing.Clips[kind].keys
	for index = 2, #keys do
		local from, to = keys[index - 1], keys[index]
		if at <= to.at then
			local x = curve(math.clamp((at - from.at) / (to.at - from.at), 0, 1), to.ease)
			local function mix(a: number, b: number): number
				return a + (b - a) * x
			end
			return key(at, mix(from.shoulder, to.shoulder), mix(from.elbow, to.elbow), mix(from.wrist, to.wrist), mix(from.lean, to.lean), mix(from.twist, to.twist), to.ease)
		end
	end
	return keys[#keys]
end

local STEPS = 16

-- El clip para Roblox (R15). Solo mueve el torso, la cabeza y el brazo derecho: las piernas siguen caminando.
function PickSwing.build(kind: Kind): KeyframeSequence
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = "Pico" .. kind
	sequence.Loop = true
	sequence.Priority = Enum.AnimationPriority.Action
	for step = 0, STEPS do
		local at = step / STEPS
		local pose = PickSwing.pose(kind, at)
		local frame = Instance.new("Keyframe")
		frame.Time = at * PickSwing.Clips[kind].length
		local function joint(name: string, parent: Instance, x: number?, y: number?): Pose
			local made = Instance.new("Pose")
			made.Name = name
			made.Weight = if x then 1 else 0
			made.CFrame = CFrame.Angles(0, math.rad(y or 0), 0) * CFrame.Angles(math.rad(x or 0), 0, 0)
			made.EasingStyle = Enum.PoseEasingStyle.Linear
			made.Parent = parent
			return made
		end
		local torso = joint("UpperTorso", joint("LowerTorso", joint("HumanoidRootPart", frame)), pose.lean, pose.twist)
		-- La cabeza compensa el torso: la mirada se queda en el bloque.
		joint("Head", torso, -pose.lean * 0.6, -pose.twist * 0.8)
		joint("RightHand", joint("RightLowerArm", joint("RightUpperArm", torso, pose.shoulder), pose.elbow), pose.wrist)
		frame.Parent = sequence
	end
	return sequence
end

return PickSwing
