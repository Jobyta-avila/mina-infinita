--!strict
-- Recompensa diaria (ver "Diseño técnico - Recompensa diaria"): botón lateral "Diario" con "!" mientras haya premio
-- y una ventana con los 7 días de la racha. Se abre sola al entrar si hay premio. El servidor decide el reclamo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DailyReward = require(Shared.DailyReward)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local SideMenu = require(script.Parent.SideMenu)

local player = Players.LocalPlayer
local AUTO_OPEN_DELAY = 4 -- segundos tras entrar antes de abrir la ventana sola

local DailyPanel = {}

local function text(parent: Instance, name: string, value: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = UiStyle.Font
	l.TextScaled = true
	l.Text = value
	UiStyle.outline(l, 2)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = l
	l.Parent = parent
	return l
end

-- Día de la racha que toca hoy (nil si ya se reclamó) y el día de hoy, con el reloj del servidor.
local function status(): (number?, number)
	local last = player:GetAttribute("DailyLast")
	local streak = player:GetAttribute("DailyStreak")
	local today = DailyReward.dayOf(workspace:GetServerTimeNow())
	if typeof(last) ~= "number" or typeof(streak) ~= "number" then
		return nil, today -- el perfil todavía no llegó
	end
	return DailyReward.nextDay(last, streak, today), today
end

function DailyPanel.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Diario"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón lateral a la izquierda de Teletransportar (icono provisional de texto hasta que exista el de Figma).
	local open = UiStyle.sideButton("", "Diario", 56)
	open.Name = "Btn_Diario"
	open.AnchorPoint = Vector2.new(1, 0.5)
	-- En la fila de Teletransportar (como Música en la del Álbum), 12 px más arriba para que los textos no choquen.
	open.Position = UDim2.new(1, -124, 0.5, -12)
	open.BackgroundTransparency = 0
	open.BackgroundColor3 = Color3.fromRGB(255, 196, 70)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.22, 0)
	corner.Parent = open
	local stroke = Instance.new("UIStroke")
	stroke.Color = UiStyle.Ink
	stroke.Thickness = 3
	stroke.Parent = open
	local glyph = text(open, "Regalo", "🎁", 40)
	glyph.Size = UDim2.fromScale(1, 0.85)
	local dot = UiStyle.badge()
	dot.Visible = false
	dot.Parent = open
	open.Parent = gui
	SideMenu.add(open, 3)

	-- Ventana.
	local panel = UiStyle.image("ModalWindow")
	panel.Name = "Modal_Diario"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.fromScale(0.62, 0.5)
	panel.Visible = false
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(340, 220)
	limit.MaxSize = Vector2.new(760, 340)
	limit.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.03, 0)
	pad.PaddingRight = UDim.new(0.03, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingBottom = UDim.new(0.05, 0)
	pad.Parent = panel
	panel.Parent = gui

	local heading = text(panel, "Titulo", "Recompensa diaria", 28)
	heading.Font = UiStyle.TitleFont
	heading.Size = UDim2.fromScale(0.8, 0.16)
	heading.Position = UDim2.fromScale(0.1, 0)
	local close = UiStyle.button("Close", "X")
	close.Name = "Cerrar"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromScale(0.1, 0.16)
	local closeRatio = Instance.new("UIAspectRatioConstraint")
	closeRatio.Parent = close
	close.Parent = panel

	-- Los 7 días en fila.
	local row = Instance.new("Frame")
	row.Name = "Dias"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0, 0.22)
	row.Size = UDim2.fromScale(1, 0.42)
	row.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0.01, 0)
	layout.Parent = row
	local tiles: { ImageLabel } = {}
	for day = 1, #DailyReward.Rewards do
		local tile = UiStyle.image("Disabled")
		tile.Name = "Dia" .. day
		tile.LayoutOrder = day
		tile.Size = UDim2.fromScale(0.13, 1)
		local caption = text(tile, "Texto", string.format("Día %d\n+%d 💎", day, DailyReward.reward(day)), 22)
		caption.Size = UDim2.fromScale(0.9, 0.8)
		caption.Position = UDim2.fromScale(0.05, 0.1)
		tile.Parent = row
		tiles[day] = tile
	end

	local claim = UiStyle.button("Primary", "Reclamar")
	claim.Name = "Reclamar"
	claim.AnchorPoint = Vector2.new(0.5, 1)
	claim.Position = UDim2.fromScale(0.5, 1)
	claim.Size = UDim2.fromScale(0.4, 0.24)
	claim.Parent = panel

	local function refresh()
		local nextDay = status()
		dot.Visible = nextDay ~= nil
		local streak = player:GetAttribute("DailyStreak")
		local claimedUpTo = if nextDay then nextDay - 1 elseif typeof(streak) == "number" then streak else 0
		for day, tile in tiles do
			UiStyle.setKind(tile, if day == nextDay then "Primary" elseif day <= claimedUpTo then "Bought" else "Disabled")
		end
		if nextDay then
			UiStyle.setText(claim, string.format("Reclamar +%d 💎", DailyReward.reward(nextDay)))
			UiStyle.setKind(claim, "Primary")
		else
			UiStyle.setText(claim, "Vuelve mañana")
			UiStyle.setKind(claim, "Disabled")
		end
	end

	local function show(visible: boolean)
		if visible then
			refresh()
		end
		panel.Visible = visible
	end

	open.Activated:Connect(function()
		show(not panel.Visible)
	end)
	close.Activated:Connect(function()
		show(false)
	end)
	claim.Activated:Connect(function()
		if status() then
			Remotes.get("ClaimDaily"):FireServer()
		end
	end)
	player:GetAttributeChangedSignal("DailyLast"):Connect(refresh)
	player:GetAttributeChangedSignal("DailyStreak"):Connect(refresh)
	refresh()

	-- El día puede cambiar con el jugador conectado: se revisa cada minuto. Al entrar, si hay premio, se abre sola.
	task.spawn(function()
		task.wait(AUTO_OPEN_DELAY)
		if status() then
			show(true)
		end
		while true do
			task.wait(60)
			refresh()
		end
	end)
end

return DailyPanel
