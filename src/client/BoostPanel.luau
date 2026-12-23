--!strict
-- Potenciadores (ver "Diseño técnico - Potenciadores"): abre la ventana "Elige una ayuda" cuando el servidor la ofrece,
-- manda lo elegido y la cierra. El dibujo está en BoostView.luau; el servidor (BoostService) decide y guarda.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local BoostView = require(script.Parent.BoostView)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)

local player = Players.LocalPlayer
local CHOSEN_SOUND_ID = "rbxassetid://9125672731" -- el de las mejoras
local ANSWER_TIMEOUT = 4 -- si el servidor no contesta, los botones vuelven a servir
local STEP = 0.1

local BoostPanel = {}

-- Recién abierta no responde: un toque de picar que ya venía no elige nada.
function BoostPanel.accepts(openedAt: number, now: number): boolean
	return now - openedAt >= Config.Boosts.Guard
end

function BoostPanel.start()
	local ChooseBoost = Remotes.get("ChooseBoost")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Ayudas"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- por delante del botón de saltar del teléfono; los avisos van en 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local sound = Instance.new("Sound")
	sound.Name = "AyudaElegida"
	sound.SoundId = CHOSEN_SOUND_ID
	sound.Volume = 0.6
	sound.Parent = SoundService

	local view: any = nil
	local index = 0 -- la elección que muestra la ventana
	local openedAt = 0
	local builtFor = Vector2.zero
	local done = false -- ya elegida: la ventana solo termina su animación
	local auto: number? = nil -- elección que el servidor acaba de ofrecer y aún no se abre
	local autoAt = 0

	-- Elección pendiente en el pozo donde está el jugador (0 = ninguna).
	local function offered(): number
		local value = player:GetAttribute("BoostOffer")
		return if player:GetAttribute("InPit") == true and typeof(value) == "number" then value else 0
	end

	local function closeMenu()
		local old = view
		view = nil
		if not old then
			return
		end
		HudView.setCovered(nil)
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		old:close(function()
			if not view then
				gui.Enabled = false
			end
		end)
	end

	local function later()
		if view and not view.waiting and not done and BoostPanel.accepts(openedAt, os.clock()) then
			ChooseBoost:FireServer("Despues", index)
			closeMenu()
		end
	end

	local function pick(id: string)
		if not view or view.waiting or done or not BoostPanel.accepts(openedAt, os.clock()) then
			return
		end
		local owner = view
		owner:setWaiting(id)
		ChooseBoost:FireServer(id, index)
		task.delay(ANSWER_TIMEOUT, function()
			if view == owner and owner.waiting then
				owner:setWaiting(nil)
			end
		end)
	end

	local function build()
		builtFor = gui.AbsoluteSize
		local pit = player:GetAttribute("Pit") or Config.Boosts.FromPit
		local ore = Formulas.oreForLayer(pit, Config.Boosts.Layers[index])
		view = BoostView.new(gui, {
			index = index,
			chosen = Boosts.parse(player:GetAttribute("Boosts")),
			ore = VetaArt.oreSprite(ore),
			accent = VetaArt.accent(pit),
		}, { pick = pick, later = later })
	end

	local function usingGamepad(): boolean
		return HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") ~= nil
	end

	local function open()
		if view or offered() == 0 then
			return
		end
		auto = nil
		done = false
		index = offered()
		openedAt = os.clock()
		gui.Enabled = true
		HudView.setCovered("Ayudas", closeMenu)
		build()
		view:open()
		-- El foco entra cuando los botones ya responden: antes, la A de picar los apretaría.
		task.delay(Config.Boosts.Guard, function()
			if view and usingGamepad() then
				view:focus()
			end
		end)
	end
	BoostView.onOpen = open

	Remotes.get("Notify").OnClientEvent:Connect(function(code: any, detail: any)
		if code == "BoostOffered" and typeof(detail) == "number" then
			auto, autoAt = detail, os.clock()
		elseif code == "BoostChosen" and typeof(detail) == "string" then
			sound:Play()
			local owner = view
			if owner then
				done = true
				owner:setWaiting(nil)
				task.delay(owner:picked(detail), function()
					if view == owner then
						closeMenu()
					end
				end)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(STEP)
			local now = offered()
			if view then
				-- Salió del pozo, murió o la elección ya no es esta: se cierra; lo pendiente sigue en su botón.
				if not done and not view.waiting and now ~= index or player:GetAttribute("InPit") ~= true then
					closeMenu()
				end
			elseif auto then
				if now == auto and HudView.covered() == nil then
					open()
				elseif now ~= auto and os.clock() - autoAt > 2 then
					auto = nil
				end
			end
		end
	end)

	player.CharacterRemoving:Connect(closeMenu)

	-- Al girar el teléfono o cambiar el tamaño de la ventana, se rehace.
	local function rebuild()
		if view and not view.waiting and not done then
			local focused = GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(gui)
			view:destroy()
			build()
			if focused then
				view:focus()
			end
		end
	end
	HudScreen.onChange(rebuild)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.AbsoluteSize ~= builtFor then
			rebuild()
		end
	end)

	UserInputService.InputBegan:Connect(function(input)
		if view and input.KeyCode == Enum.KeyCode.ButtonB then
			later()
		end
	end)
end

return BoostPanel
