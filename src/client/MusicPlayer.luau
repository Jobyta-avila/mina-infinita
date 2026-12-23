--!strict
-- Música y ambiente con la Audio API: cada AudioPlayer va por un Wire al AudioFader "Musica", y el fader
-- a la salida del dispositivo. La música es una lista por zona (spawn o mina): cada canción suena una
-- vez y al terminar entra otra al azar; al cambiar de zona se cruza en FADE segundos. El ambiente del
-- bioma va en bucle. El botón apaga todo bajando el fader, así un cruce a medias no vuelve a sonar.
-- Los efectos van aparte y no se tocan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Soundscape = require(ReplicatedStorage.Shared.Soundscape)
local SideMenu = require(script.Parent.SideMenu)
local AccessButton = require(script.Parent.AccessButton)

local FADE = 2
local MUTE_FADE = 0.4
local LOAD_TIMEOUT = 10 -- si una canción no carga en este tiempo, se pasa a otra

local MusicPlayer = {}

local fader: AudioFader
local rng = Random.new()

local music: { current: AudioPlayer?, zone: number?, lastId: string? } = {}
local ambience: { current: AudioPlayer?, id: string? } = {}

-- Baja un reproductor a 0 y lo borra (con su wire) al terminar.
local function fadeOut(player: AudioPlayer?)
	if not player then
		return
	end
	local out = TweenService:Create(player, TweenInfo.new(FADE), { Volume = 0 })
	out.Completed:Once(function()
		player:Destroy()
	end)
	out:Play()
end

-- Crea un reproductor cableado al fader y lo sube desde 0 hasta el volumen de la pista.
local function fadeIn(track: Soundscape.Track, looping: boolean): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = track.id
	player.Looping = looping
	player.Volume = 0
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = fader
	wire.Parent = player
	player.Parent = fader
	player:Play()
	-- Play() antes de que cargue puede no arrancar: se reintenta al quedar listo.
	player:GetPropertyChangedSignal("IsReady"):Connect(function()
		if player.IsReady and not player.IsPlaying and player.Parent then
			player:Play()
		end
	end)
	TweenService:Create(player, TweenInfo.new(FADE), { Volume = track.volume }):Play()
	return player
end

local fighting = false -- durante la pelea del jefe suena su música

-- Cruza a otra canción de la lista de la zona actual, distinta de la última.
local boosted = false
function MusicPlayer.frenzy(on: boolean)
	boosted = on
	local current = music.current
	if current then current.PlaybackSpeed = if on then 1.08 else 1 end
end

local function nextSong()
	if fighting then
		return
	end
	local zone = music.zone or 0
	local track = Soundscape.nextTrack(Soundscape.playlistFor(zone), music.lastId, rng)
	music.lastId = track.id
	fadeOut(music.current)
	local player = fadeIn(track, false)
	music.current = player
	player.PlaybackSpeed = if boosted then 1.08 else 1
	player.Ended:Connect(function()
		if music.current == player then
			nextSong()
		end
	end)
	task.delay(LOAD_TIMEOUT, function()
		if music.current == player and not player.IsReady then
			nextSong()
		end
	end)
end

-- Entra la música del jefe en bucle; al terminar vuelve la lista de la zona.
function MusicPlayer.fight(on: boolean)
	if fighting == on or not fader then
		return
	end
	fighting = on
	if on then
		fadeOut(music.current)
		music.current = fadeIn(Soundscape.Fight, true)
	else
		nextSong()
	end
end

local function refresh(player: Player)
	local pit = player:GetAttribute("Pit")
	local index = if typeof(pit) == "number" then pit else 0
	-- Zona: 0 = spawn, 1 = mina (todos los pozos comparten lista y la canción sigue entre pozos).
	local zone = if index == 0 then 0 else 1
	if music.zone ~= zone then
		music.zone = zone
		nextSong()
	end
	local amb = Soundscape.ambienceFor(index)
	local ambId = if amb then amb.id else nil
	if ambience.id ~= ambId then
		ambience.id = ambId
		fadeOut(ambience.current)
		ambience.current = if amb then fadeIn(amb, true) else nil
	end
end

function MusicPlayer.start()
	local player = Players.LocalPlayer
	fader = Instance.new("AudioFader")
	fader.Name = "Musica"
	fader.Volume = if player:GetAttribute("MusicMuted") == true then 0 else 1
	fader.Parent = SoundService
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "SalidaMusica"
	output.Parent = SoundService
	local toOutput = Instance.new("Wire")
	toOutput.SourceInstance = fader
	toOutput.TargetInstance = output
	toOutput.Parent = fader

	local toggle = Remotes.get("ToggleMusic")
	local button = AccessButton.new("Musica", "ico_music", "Música")
	SideMenu.add(button, 4)
	button.Activated:Connect(function()
		toggle:FireServer()
	end)

	local function applyMute()
		local muted = player:GetAttribute("MusicMuted") == true
		TweenService:Create(fader, TweenInfo.new(MUTE_FADE), { Volume = if muted then 0 else 1 }):Play()
		AccessButton.setOff(button, muted)
	end
	player:GetAttributeChangedSignal("MusicMuted"):Connect(applyMute)
	player:GetAttributeChangedSignal("Pit"):Connect(function()
		refresh(player)
	end)
	applyMute()
	refresh(player)
end

return MusicPlayer
