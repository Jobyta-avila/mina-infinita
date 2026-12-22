--!strict
-- Pedir opinión (ver "Diseño técnico - Pedir opinión" en el vault): tarjeta que sale una sola vez tras comprar una
-- mejora, y botón fijo "Opinar" del menú lateral. Los dos abren la ventana de opinión de Roblox.
-- El momento lo decide shared/FeedbackAsk; el servidor guarda que ya se pidió.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackAsk = require(Shared.FeedbackAsk)
local Remotes = require(Shared.Remotes)
local AccessButton = require(script.Parent.AccessButton)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

local player = Players.LocalPlayer
local C = VetaArt.Color
local CHECK_SECONDS = 0.5
local OPEN = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local LINES = { "Tu opinión nos ayuda a mejorarla.", "Si te gusta, deja tu 👍", "en la página del juego." }

local FeedbackCard = {}

-- Dibuja la tarjeta en medidas de diseño. `later` y `open`: qué hace cada botón.
function FeedbackCard.build(gui: ScreenGui, metrics: HudScreen.Metrics, open: () -> (), later: () -> ()): (Frame, UIScale)
	local m = metrics.compact
	local q = if m then "M" else ""
	local w, h = if m then 292 else 480, if m then 156 else 252
	local s = metrics.scale

	local root = VetaWindow.frame(gui, "Tarjeta", 0, 0, w, h, 1)
	root.Active = true -- los toques no atraviesan la tarjeta
	-- La escala no mueve la esquina: la posición va en píxeles de pantalla.
	if metrics.stacked then
		root.AnchorPoint = Vector2.new(0.5, 0)
		root.Position = UDim2.new(0.5, 0, 0, metrics.belowNotice + 160 * s) -- bajo los botones del menú lateral
	elseif m then
		root.Position = UDim2.fromOffset(18 * s, 74 * s)
	else
		local margin = if metrics.tenFoot then 34 else 0
		root.Position = UDim2.fromOffset((34 + margin) * s, (242 + margin) * s)
	end
	local scale = Instance.new("UIScale")
	scale.Scale = s
	scale.Parent = root

	VetaWindow.makeCrystals(root, w - (if m then 26 else 50), if m then 8 else 12, if m then 0.6 else 1.1, C.Money, 1)
	VetaWindow.stretch(root, "Tarjeta" .. q, 0, 0, w, h, 4, 2)
	if m then
		VetaWindow.stretch(root, "HuecoM", 8, 40, w - 16, 58, 0, 3)
		VetaArt.icon(root, "ico_opinar", 4, -20, 62, 4)
		VetaWindow.write(root, "¿Qué te parece la mina?", 70, 22, w - 82, 16.5, C.Cream, Enum.TextXAlignment.Left)
	else
		VetaWindow.stretch(root, "Hueco", 16, 68, w - 32, 92, 0, 3)
		VetaArt.icon(root, "ico_opinar", 8, -32, 106, 4)
		VetaWindow.write(root, "¿Qué te parece la mina?", 122, 38, w - 142, 27, C.Cream, Enum.TextXAlignment.Left)
	end
	for i, line in LINES do
		local y = if m then 52 + (i - 1) * 17 else 89 + (i - 1) * 26
		VetaWindow.write(root, line, 20, y, w - 40, if m then 13 else 20, if i == 1 then C.Muted else C.Cream)
	end

	local y, bh = if m then 105 else 174, if m then 38 else 54
	local x, gap, first = if m then 10 else 18, if m then 10 else 16, if m then 152 else 254
	local yes = VetaWindow.makeButton(root, "Opinar", { x, y, first, bh }, m)
	VetaWindow.setButton(yes, "Oro", { { text = "Opinar", size = if m then 19 else 28 } })
	yes.button.Activated:Connect(open)
	local no = VetaWindow.makeButton(root, "AhoraNo", { x + first + gap, y, w - 2 * x - first - gap, bh }, m)
	VetaWindow.setButton(no, "Piedra", { { text = "Ahora no", size = if m then 15 else 22 } })
	no.button.Activated:Connect(later)
	return root, scale
end

function FeedbackCard.start()
	local SideMenu = require(script.Parent.SideMenu) -- aquí: al cargarse arma el panel del jugador
	local remote = Remotes.get("Feedback")
	local joined = os.clock()

	local gui = Instance.new("ScreenGui")
	gui.Name = "Opinion"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1 -- encima del HUD, debajo de los menús
	gui.Parent = player:WaitForChild("PlayerGui")

	-- La ventana de Roblox: decide sola si el jugador puede opinar (edad, una vez al día). No funciona en Studio.
	local prompting = false
	local function prompt()
		if prompting then
			return
		end
		prompting = true
		task.spawn(function()
			local ok, err = pcall(function()
				(SocialService :: any):PromptFeedbackSubmissionAsync({ FeedbackType = (Enum :: any).FeedbackType.Feedback })
			end)
			prompting = false
			if not ok then
				warn("Opinar: " .. tostring(err))
			end
		end)
	end

	local button = AccessButton.new("Btn_Opinar", "ico_opinar", "Opinar")
	SideMenu.add(button, 6)
	button.Activated:Connect(function()
		remote:FireServer("menu")
		prompt()
	end)

	local card: Frame? = nil
	local cardScale: UIScale? = nil
	local shown = false -- en esta partida ya salió

	local function close()
		local old, scale = card, cardScale
		if not old or not scale then
			return
		end
		card, cardScale = nil, nil
		HudScreen.leftBusy = false
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(old) then
			GuiService.SelectedObject = nil
		end
		old.Interactable = false
		VetaArt.tween(scale, "open", CLOSE, { Scale = scale.Scale * 0.9 })
		task.delay(CLOSE.Time, old.Destroy, old)
	end

	local function build(): UIScale
		local root, scale = FeedbackCard.build(gui, HudScreen.current(), function()
			if card then
				close()
				remote:FireServer("open")
				prompt()
			end
		end, function()
			if card then
				close()
				remote:FireServer("later")
			end
		end)
		card, cardScale = root, scale
		return scale
	end

	local function show()
		shown = true
		HudScreen.leftBusy = true
		local scale = build()
		local goal = scale.Scale
		if not VetaArt.reducedMotion() then
			scale.Scale = goal * 0.9
			VetaArt.tween(scale, "open", OPEN, { Scale = goal })
		end
		remote:FireServer("shown")
		local mine = os.clock()
		task.spawn(function()
			-- Se quita sola: por tiempo, al entrar a un pozo o al abrir otro menú.
			repeat
				task.wait(0.1)
			until not card
				or os.clock() - mine >= FeedbackAsk.Visible
				or player:GetAttribute("InPit") == true
				or HudView.covered() ~= nil
			close()
		end)
	end

	-- Al girar el teléfono o cambiar el tamaño de la ventana, se redibuja.
	HudScreen.onChange(function()
		local old = card
		if old then
			old:Destroy()
			build()
		end
	end)

	local upgraded = false
	Remotes.get("Notify").OnClientEvent:Connect(function(code: any)
		if code == "Upgraded" then
			upgraded = true
		end
	end)

	task.spawn(function()
		local since: number? = nil
		while not shown do
			task.wait(CHECK_SECONDS)
			local asked = player:GetAttribute("FeedbackAsked")
			if player:GetAttribute("SaveDisabled") == true or typeof(asked) ~= "boolean" then
				asked = nil -- sin guardado saldría en cada partida
			end
			local now = os.clock()
			local ready = FeedbackAsk.ready({
				asked = asked :: boolean?,
				upgraded = upgraded,
				played = now - joined,
				inPit = player:GetAttribute("InPit") == true,
				covered = HudView.covered() ~= nil,
			})
			if not ready then
				since = nil
			elseif not since then
				since = now
			elseif now - since >= FeedbackAsk.Breather then
				show()
			end
		end
	end)
end

return FeedbackCard
