--!strict
-- Menú de admin (solo Studio): prende y apaga el modo prueba, lleva a la sala del fondo y da dinero.
-- El servidor decide todo; este panel solo pide y muestra el atributo TestMode.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local HudScreen = require(script.Parent.HudScreen)

local player = Players.LocalPlayer

local TEXT_COLOR = Color3.fromRGB(240, 240, 240)
local ROW_HEIGHT = 40

local AdminPanel = {}

local function label(text: string, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(0.45, 0, 1, 0)
	l.Text = text
	l.TextColor3 = TEXT_COLOR
	l.TextSize = 20
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = UiStyle.Font
	l.Parent = parent
	return l
end

-- 100000 → "100 000".
local function thousands(n: number): string
	local digits = string.format("%d", n)
	local out = ""
	while #digits > 3 do
		out = " " .. string.sub(digits, -3) .. out
		digits = string.sub(digits, 1, -4)
	end
	return digits .. out
end

local function row(order: number, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	f.Parent = parent
	return f
end

function AdminPanel.start()
	local Admin = Remotes.get("Admin")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuAdmin"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- debajo de los botones de Roblox de arriba a la izquierda
	gui.DisplayOrder = 10
	gui.Parent = player:WaitForChild("PlayerGui")

	local open = UiStyle.sideButton(UiStyle.Icons.SideAdmin, "Admin", 48)
	open.Name = "Admin"
	open.Parent = gui

	local panel = UiStyle.image("ModalWindow")
	panel.Name = "Panel"
	panel.Size = UDim2.fromOffset(340, 4 * ROW_HEIGHT + 3 * 8 + 2 * 14)
	panel.Visible = false
	-- A la derecha del dinero (computadora) o debajo (teléfono): la esquina es del HUD.
	HudScreen.onChange(function(metrics)
		local at = if metrics.compact then Vector2.new(20, 66 * metrics.scale) else Vector2.new((if metrics.tenFoot then 330 else 280) * metrics.scale, 20)
		open.Position = UDim2.fromOffset(at.X, at.Y)
		panel.Position = UDim2.fromOffset(at.X, at.Y + 66)
	end)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = panel
	panel.Parent = gui

	-- Modo prueba.
	local modeRow = row(1, panel)
	label("Modo prueba", modeRow)
	local toggle = UiStyle.button("Primary", "Encender")
	toggle.Name = "ModoPrueba"
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = UDim2.fromScale(1, 0)
	toggle.Size = UDim2.fromScale(0.5, 1)
	toggle.Parent = modeRow

	-- Ir al fondo de cada pozo jugable.
	local bottomRow = row(2, panel)
	label("Ir al fondo", bottomRow)
	local pits = {}
	for id in Config.Pits do
		if Formulas.pitAvailable(id) then
			table.insert(pits, id)
		end
	end
	local actions: { ImageButton } = {}
	local width = 0.5 / math.max(#pits, 1)
	for index, pit in pits do
		local button = UiStyle.button("Disabled", "Pozo " .. pit)
		button.Name = "Fondo" .. pit
		button.Position = UDim2.fromScale(0.5 + (index - 1) * width, 0)
		button.Size = UDim2.new(width, -4, 1, 0)
		button.Parent = bottomRow
		button.Activated:Connect(function()
			if player:GetAttribute("TestMode") then
				Admin:FireServer("Bottom", pit)
			end
		end)
		table.insert(actions, button)
	end

	-- Dinero.
	local moneyRow = row(3, panel)
	local money = UiStyle.button("Disabled", "Dinero +$" .. thousands(Config.Admin.MoneyStep))
	money.Name = "Dinero"
	money.Size = UDim2.fromScale(0.4, 1)
	money.Parent = moneyRow
	money.Activated:Connect(function()
		if player:GetAttribute("TestMode") then
			Admin:FireServer("Money")
		end
	end)
	table.insert(actions, money)
	local crystals = UiStyle.button("Disabled", "Cristales +" .. Config.Admin.CrystalStep)
	crystals.Name = "Cristales"
	crystals.Position = UDim2.fromScale(0.42, 0)
	crystals.Size = UDim2.fromScale(0.28, 1)
	crystals.Parent = moneyRow
	crystals.Activated:Connect(function()
		if player:GetAttribute("TestMode") then
			Admin:FireServer("Crystals")
		end
	end)
	table.insert(actions, crystals)
	local nextDay = UiStyle.button("Disabled", "Día +1")
	nextDay.Name = "DiaSiguiente"
	nextDay.Position = UDim2.fromScale(0.72, 0)
	nextDay.Size = UDim2.fromScale(0.28, 1)
	nextDay.Parent = moneyRow
	nextDay.Activated:Connect(function()
		if player:GetAttribute("TestMode") then
			Admin:FireServer("NextDay")
		end
	end)
	table.insert(actions, nextDay)

	-- Pelea de prueba contra el jefe, empezando en cualquiera de sus fases.
	local bossRow = row(4, panel)
	label("Jefe", bossRow)
	for phase = 1, 3 do
		local button = UiStyle.button("Disabled", "Fase " .. phase)
		button.Name = "Jefe" .. phase
		button.Position = UDim2.fromScale(0.28 + (phase - 1) * 0.24, 0)
		button.Size = UDim2.new(0.24, -4, 1, 0)
		button.Parent = bossRow
		button.Activated:Connect(function()
			if player:GetAttribute("TestMode") then
				Admin:FireServer("Boss", phase)
				panel.Visible = false
			end
		end)
		table.insert(actions, button)
	end

	-- Aviso fijo junto al botón mientras el modo prueba está prendido, para no olvidarlo.
	local banner = Instance.new("TextLabel")
	banner.Name = "AvisoModoPrueba"
	banner.Position = UDim2.fromOffset(140, 20)
	banner.Size = UDim2.fromOffset(200, 40)
	local bannerPad = Instance.new("UIPadding")
	bannerPad.PaddingLeft = UDim.new(0, 8)
	bannerPad.PaddingRight = UDim.new(0, 8)
	bannerPad.PaddingTop = UDim.new(0, 4)
	bannerPad.PaddingBottom = UDim.new(0, 4)
	bannerPad.Parent = banner
	banner.BackgroundColor3 = Color3.fromRGB(190, 40, 40)
	banner.BorderSizePixel = 0
	banner.Text = "MODO PRUEBA"
	banner.TextColor3 = Color3.new(1, 1, 1)
	banner.TextScaled = true
	banner.Font = UiStyle.Font
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = banner
	banner.Parent = gui

	local function refresh()
		local on = player:GetAttribute("TestMode") == true
		UiStyle.setText(toggle, if on then "Apagar" else "Encender")
		for _, button in actions do
			UiStyle.setKind(button, if on then "Primary" else "Disabled")
		end
		banner.Visible = on
	end
	refresh()
	player:GetAttributeChangedSignal("TestMode"):Connect(refresh)

	open.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	toggle.Activated:Connect(function()
		Admin:FireServer("Toggle")
	end)
end

return AdminPanel
