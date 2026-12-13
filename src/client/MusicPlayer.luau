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
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local SideMenu = require(script.Parent.SideMenu)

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

-- Cruza a otra canción de la lista de la zona actual, distinta de la última.
local function nextSong()
	local zone = music.zone or 0
	local track = Soundscape.nextTrack(Soundscape.playlistFor(zone), music.lastId, rng)
	music.lastId = track.id
	fadeOut(music.current)
	local player = fadeIn(track, false)
	music.current = player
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

-- Icono provisional (nota sobre fondo) hasta que exista el de Figma en UiStyle.Icons.SideMusic.
local function setIcon(button: ImageButton, muted: boolean)
	local icons = UiStyle.Icons :: any
	if icons.SideMusic then
		button.Image = if muted then icons.SideMusicOff else icons.SideMusic
		return
	end
	local slash = button:FindFirstChild("Tachado") :: Frame?
	if slash then
		slash.Visible = muted
	end
	UiStyle.setDimmed(button, muted)
	button.BackgroundColor3 = if muted then Color3.fromRGB(120, 130, 145) else Color3.fromRGB(110, 200, 255)
end

local function makeButton(gui: ScreenGui): ImageButton
	local button = UiStyle.sideButton("", "Música", 56)
	button.Name = "Musica"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -124, 0.3, 0) -- a la izquierda del Álbum
	if not (UiStyle.Icons :: any).SideMusic then
		button.BackgroundTransparency = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.22, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = UiStyle.Ink
		stroke.Thickness = 3
		stroke.Parent = button
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Nota"
		glyph.BackgroundTransparency = 1
		glyph.Size = UDim2.fromScale(1, 0.85)
		glyph.TextScaled = true
		glyph.TextColor3 = Color3.new(1, 1, 1)
		glyph.Text = "♪"
		UiStyle.outline(glyph, 2)
		glyph.Parent = button
		local slash = Instance.new("Frame")
		slash.Name = "Tachado"
		slash.AnchorPoint = Vector2.new(0.5, 0.5)
		slash.Position = UDim2.fromScale(0.5, 0.45)
		slash.Size = UDim2.fromScale(0.95, 0.1)
		slash.Rotation = -45
		slash.BackgroundColor3 = Color3.fromRGB(230, 60, 60)
		slash.BorderSizePixel = 0
		slash.Visible = false
		slash.Parent = button
	end
	button.Parent = gui
	SideMenu.add(button, 4)
	return button
end

function MusicPlayer.start(gui: ScreenGui)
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
	local button = makeButton(gui)
	button.Activated:Connect(function()
		toggle:FireServer()
	end)

	local function applyMute()
		local muted = player:GetAttribute("MusicMuted") == true
		TweenService:Create(fader, TweenInfo.new(MUTE_FADE), { Volume = if muted then 0 else 1 }):Play()
		setIcon(button, muted)
	end
	player:GetAttributeChangedSignal("MusicMuted"):Connect(applyMute)
	player:GetAttributeChangedSignal("Pit"):Connect(function()
		refresh(player)
	end)
	applyMute()
	refresh(player)
end

return MusicPlayer
