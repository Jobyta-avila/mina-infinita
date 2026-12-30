--!strict
-- Celebración de un rescate (ver "Diseño técnico - Rescate del topo" en el vault). Espera su turno, lleva el reloj, suena y
-- limpia todo al cerrar. Solo presenta: el rescate, el premio y el guardado los hace el servidor, que manda "MoleFreed".
-- Para otro rescate: una entrada en Shared.RescueConfig y RescueCelebration.play("Id", ya la lleva puesta).

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MoleProgress = require(Shared.MoleProgress)
local Remotes = require(Shared.Remotes)
local RescueConfig = require(Shared.RescueConfig)
local RescueShow = require(Shared.RescueShow)
local ToastTurn = require(Shared.ToastTurn)
local HudView = require(script.Parent.HudView)
local RescueView = require(script.Parent.RescueView)
local VetaArt = require(script.Parent.VetaArt)

type Item = { id: string, worn: boolean }

local player = Players.LocalPlayer
local TURN = "Rescate"
local MAX_STEP = 0.1 -- un tirón del juego no se come la secuencia
local HUSH = TweenInfo.new(0.35)

local RescueCelebration = {}

local gui: ScreenGui
local queue: { Item } = {}
local pumping = false

-- La celebración que está en pantalla.
local view: any = nil
local item: Item? = nil
local clock = 0
local connections: { RBXScriptConnection } = {}
local sounds: { Sound } = {}
local nextCue = 1
local goFrom = 0 -- desde cuándo responde "¡Vamos!"
local focused = false
local closing = false -- la anterior todavía se está encogiendo

local function hush()
	for _, sound in sounds do
		local out = TweenService:Create(sound, HUSH, { Volume = 0 })
		out.Completed:Once(function()
			sound:Destroy()
		end)
		out:Play()
	end
	table.clear(sounds)
end

local function close()
	local old = view
	if not old then
		return
	end
	view, item = nil, nil
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	hush()
	HudView.setCovered(nil)
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	closing = true
	old:close(function()
		closing = false
		gui.Enabled = false
		ToastTurn.shared:release(TURN)
	end)
end

local function finish()
	if clock >= goFrom then
		close()
	end
end

-- Al último instante; los sonidos que faltaban ya no salen.
local function toEnd()
	clock = RescueShow.End
	goFrom = clock + RescueShow.GoGuard
	nextCue = math.huge
	view.still = true
end

local function skip()
	if view and clock >= RescueShow.SkipFrom and clock < RescueShow.End then
		toEnd()
	end
end

local function build()
	local now = item :: Item
	local still = view ~= nil and view.still
	if view then
		view:destroy()
	end
	view = RescueView.new(gui, RescueConfig[now.id], now.worn, { skip = skip, close = finish })
	view.still = still
	view:render(clock)
	if focused and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		view:focus()
	end
end

local function step(dt: number)
	clock += math.min(dt, MAX_STEP)
	local cues = RescueConfig[(item :: Item).id].sounds
	while nextCue <= #cues and clock >= cues[nextCue].at do
		local cue = cues[nextCue]
		nextCue += 1
		local sound = Instance.new("Sound")
		sound.Name = "Rescate"
		sound.SoundId = cue.id
		sound.Volume = cue.volume
		sound.Parent = SoundService
		sound:Play()
		table.insert(sounds, sound)
	end
	if not focused and clock >= math.max(goFrom, RescueShow.End) then
		focused = true
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			view:focus()
		end
	end
	if clock >= RescueShow.End + RescueShow.AutoClose then
		close()
	elseif not VetaArt.reducedMotion() then
		view:render(clock)
	end
end

local function open(new: Item)
	item, clock, nextCue, focused = new, 0, 1, false
	goFrom = RescueShow.T.go[1] + RescueShow.GoGuard
	gui.Enabled = true
	HudView.setCovered(TURN, close)
	build()
	if VetaArt.reducedMotion() then
		-- Directo al final, con la melodía de logro y sin nada que se mueva.
		nextCue = #RescueConfig[new.id].sounds
		clock = RescueShow.End
		goFrom = clock + RescueShow.GoGuard
		view.still = true
		view:render(clock)
	end
	table.insert(connections, RunService.RenderStepped:Connect(step))
	table.insert(connections, player.CharacterRemoving:Connect(close))
	table.insert(connections, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			skip()
			finish()
		end
	end))
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		build() -- giró el teléfono o cambió la ventana: se rehace en el mismo instante
	end))
end

-- Celebra el rescate `id`. `worn`: el premio ya va puesto. Si hay algo en pantalla, espera.
function RescueCelebration.play(id: string, worn: boolean)
	assert(RescueConfig[id], "No hay rescate " .. id)
	table.insert(queue, { id = id, worn = worn })
	if pumping then
		return
	end
	pumping = true
	task.spawn(function()
		while #queue > 0 do
			while view or closing or HudView.covered() ~= nil or not ToastTurn.shared:take(TURN) do
				task.wait(0.1)
			end
			open(table.remove(queue, 1) :: Item)
		end
		pumping = false
	end)
end

function RescueCelebration.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Rescate"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- por delante del botón de saltar del teléfono; los avisos van en 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	Remotes.get("Notify").OnClientEvent:Connect(function(code: any, worn: any)
		if code == "MoleFreed" then
			RescueCelebration.play("Mole", worn == true)
		end
	end)

	-- La lámina y los sonidos se cargan al empezar el rescate; quien ya tiene al topo no los descarga.
	local loaded = false
	local function preload()
		local progress = player:GetAttribute("MoleProgress")
		if loaded or typeof(progress) ~= "number" or progress < MoleProgress.Start or progress >= MoleProgress.Done then
			return
		end
		loaded = true
		task.spawn(function()
			local assets: { any } = { VetaArt.Sheets.Rescate }
			for _, cue in RescueConfig.Mole.sounds do
				local sound = Instance.new("Sound")
				sound.SoundId = cue.id
				table.insert(assets, sound)
			end
			ContentProvider:PreloadAsync(assets)
		end)
	end
	player:GetAttributeChangedSignal("MoleProgress"):Connect(preload)
	preload()
end

return RescueCelebration
