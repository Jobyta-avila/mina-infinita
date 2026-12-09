--!strict
-- Música y ambiente: según el atributo Pit (0 = spawn) cruza la música en FADE segundos y cambia el
-- ambiente del bioma. Todo suena dentro del grupo "Musica": el botón lo apaga bajando el grupo entero,
-- así un cruce a medias no vuelve a sonar. Los efectos van aparte y no se tocan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Soundscape = require(ReplicatedStorage.Shared.Soundscape)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)

local FADE = 2
local MUTE_FADE = 0.4

local MusicPlayer = {}

type Slot = { current: Sound? }

local group: SoundGroup
local music: Slot = { current = nil }
local ambience: Slot = { current = nil }

-- Cambia lo que suena en una capa: si ya suena esa pista no hace nada; si no, baja la vieja (y la
-- borra al terminar) y sube la nueva desde 0.
local function setTrack(slot: Slot, track: Soundscape.Track?)
	local old = slot.current
	if old and track and old.SoundId == track.id then
		return
	end
	if old then
		slot.current = nil
		local out = TweenService:Create(old, TweenInfo.new(FADE), { Volume = 0 })
		out.Completed:Once(function()
			old:Destroy()
		end)
		out:Play()
	end
	if track then
		local sound = Instance.new("Sound")
		sound.SoundId = track.id
		sound.Looped = true
		sound.Volume = 0
		sound.SoundGroup = group
		sound.Parent = group
		sound:Play()
		TweenService:Create(sound, TweenInfo.new(FADE), { Volume = track.volume }):Play()
		slot.current = sound
	end
end

local function refresh(player: Player)
	local pit = player:GetAttribute("Pit")
	local index = if typeof(pit) == "number" then pit else 0
	setTrack(music, Soundscape.musicFor(index))
	setTrack(ambience, Soundscape.ambienceFor(index))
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
	return button
end

function MusicPlayer.start(gui: ScreenGui)
	local player = Players.LocalPlayer
	group = Instance.new("SoundGroup")
	group.Name = "Musica"
	group.Volume = if player:GetAttribute("MusicMuted") == true then 0 else 1
	group.Parent = SoundService

	local toggle = Remotes.get("ToggleMusic")
	local button = makeButton(gui)
	button.Activated:Connect(function()
		toggle:FireServer()
	end)

	local function applyMute()
		local muted = player:GetAttribute("MusicMuted") == true
		TweenService:Create(group, TweenInfo.new(MUTE_FADE), { Volume = if muted then 0 else 1 }):Play()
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
