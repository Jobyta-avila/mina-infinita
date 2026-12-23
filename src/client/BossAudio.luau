--!strict
-- Reproduce los sonidos de la pelea del jefe (BossSounds) solo para este jugador. Cada audio tiene sus propias voces,
-- cargadas desde que se llega a la sala: si una voz cambiara de audio, Roblox soltaría el anterior y volvería a sonar
-- tarde. Al salir se borran todas, y también se olvida lo que estaba por sonar.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local BossSounds = require(ReplicatedStorage:WaitForChild("Shared").BossSounds)

local PER_SOUND = 2 -- veces que un mismo audio puede sonar encimado
local NEAR, FAR = 50, 220 -- toda la arena (radio 40) se oye fuerte; la distancia casi solo da dirección

local BossAudio = {}

type Voice = { at: Attachment, sound: Sound }
type Bank = { voices: { Voice }, turn: number }
local banks: { [string]: Bank } = {}
local session = 0 -- al cambiar, lo que estaba por sonar ya no suena
local snore: Sound? = nil

local function newVoice(id: string): Voice
	local at = Instance.new("Attachment")
	at.Name = "VozJefe"
	at.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.RollOffMinDistance = NEAR
	sound.RollOffMaxDistance = FAR
	sound.Parent = at
	return { at = at, sound = sound }
end

local function load()
	local sounds: { any } = {}
	for _, id in BossSounds.all() do
		local bank: Bank = { voices = {}, turn = 0 }
		for i = 1, PER_SOUND do
			bank.voices[i] = newVoice(id)
			table.insert(sounds, bank.voices[i].sound)
		end
		banks[id] = bank
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(sounds)
		end)
	end)
end

local function start(cue: BossSounds.Cue, position: Vector3): Sound?
	local bank = banks[cue.id]
	if not bank then
		return nil
	end
	bank.turn = bank.turn % #bank.voices + 1
	local voice = bank.voices[bank.turn]
	local sound = voice.sound
	voice.at.WorldPosition = position
	-- fuera de una pieza o un punto del mundo, un Sound se oye parejo por los dos lados
	sound.Parent = if cue.place == "Ear" then SoundService else voice.at
	sound.Volume = cue.volume
	sound.PlaybackSpeed = cue.speed
	sound:Stop() -- si aún sonaba, que empiece de nuevo
	sound:Play()
	sound.TimePosition = cue.start
	return sound
end

-- elapsed: segundos que ya pasaron desde el momento del evento, para no llegar tarde al golpe.
function BossAudio.play(cues: { BossSounds.Cue }, position: Vector3, elapsed: number?)
	local mine = session
	for _, cue in cues do
		local wait = cue.at - (elapsed or 0)
		if wait <= 0 then
			start(cue, position)
		else
			task.delay(wait, function()
				if session == mine then
					start(cue, position)
				end
			end)
		end
	end
end

-- Llegó a la sala: carga todo y Brumito ronca hasta que despierte.
function BossAudio.enter(position: Vector3)
	load()
	snore = start(BossSounds.Snore, position)
	if snore then
		snore.Looped = true
	end
end

function BossAudio.wake()
	if snore then
		snore:Stop()
		snore = nil
	end
end

-- Olvida lo que estaba por sonar (los tintineos de las plataformas, si la fase ya terminó).
function BossAudio.forget()
	session += 1
end

function BossAudio.stop()
	BossAudio.forget()
	snore = nil
	for _, bank in banks do
		for _, voice in bank.voices do
			voice.sound:Destroy()
			voice.at:Destroy()
		end
	end
	table.clear(banks)
end

return BossAudio
