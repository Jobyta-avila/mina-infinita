--!strict
-- Menú lateral para teléfono y tableta (o ventanas bajitas): junta los botones laterales en un panel
-- a la derecha, más pequeños, con una pestaña-flecha que lo esconde y lo vuelve a sacar.
-- En computadora no cambia nada: cada botón se queda donde lo puso su script.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))

local SideMenu = {}

local BUTTON = 44 -- lado de cada botón en el panel
local LABEL = 13 -- alto del texto bajo cada botón
local GAP_X = 30 -- hueco entre columnas (los textos van más anchos que el botón)
local GAP_Y = LABEL + 6
local COLUMNS = 2
local TAB_W, TAB_H = 30, 60
local TAB_GAP = 20 -- el texto "Teletransportar" sobresale del botón; que no lo tape la flecha
local EDGE = 8 -- separación del borde derecho
local TOP = 64 -- bajo la barra de monedas y mochila
local COMPACT_HEIGHT = 500 -- pantallas más bajitas que esto usan el panel
local SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local GRID_W = COLUMNS * BUTTON + (COLUMNS - 1) * GAP_X

type Saved = {
	parent: Instance?,
	position: UDim2,
	size: UDim2,
	anchor: Vector2,
	layoutOrder: number,
	labelSize: UDim2?,
}
type Entry = { button: GuiObject, order: number, saved: Saved? }

type Ui = {
	gui: ScreenGui,
	drawer: Frame,
	grid: Frame,
	tab: ImageButton,
	tabText: TextLabel,
	tabBadge: ImageLabel,
}

local entries: { Entry } = {}
local ui: Ui? = nil
local compact = false
local isOpen = true
local slideToken = 0

local function label(button: GuiObject): TextLabel?
	local text = button:FindFirstChild("Texto")
	return if text and text:IsA("TextLabel") then text else nil
end

-- ¿Algún botón escondido tiene su aviso "!" encendido?
local function anyBadge(): boolean
	for _, entry in entries do
		local badge = entry.button:FindFirstChild("Aviso")
		if entry.button.Visible and badge and badge:IsA("GuiObject") and badge.Visible then
			return true
		end
	end
	return false
end

local function refreshTab()
	local current = ui
	if not current then
		return
	end
	current.tabText.Text = if isOpen then ">" else "<"
	current.tabBadge.Visible = compact and not isOpen and anyBadge()
end

local function positionFor(open: boolean): UDim2
	local shift = if open then 0 else GRID_W + TAB_GAP
	return UDim2.new(1, -EDGE + shift, 0, TOP)
end

local function build(): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuLateral"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local drawer = Instance.new("Frame")
	drawer.Name = "Cajon"
	drawer.BackgroundTransparency = 1
	drawer.AnchorPoint = Vector2.new(1, 0)
	drawer.Position = positionFor(true)
	drawer.Size = UDim2.fromOffset(TAB_W + TAB_GAP + GRID_W, TAB_H)
	drawer.Parent = gui

	local grid = Instance.new("Frame")
	grid.Name = "Botones"
	grid.BackgroundTransparency = 1
	grid.AnchorPoint = Vector2.new(1, 0)
	grid.Position = UDim2.fromScale(1, 0)
	grid.Size = UDim2.new(0, GRID_W, 1, 0)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(BUTTON, BUTTON)
	layout.CellPadding = UDim2.fromOffset(GAP_X, GAP_Y)
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.FillDirectionMaxCells = COLUMNS
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = drawer

	-- La pestaña queda centrada en el alto del panel, que crece o encoge según cuántos botones se vean.
	local function fit()
		local height = math.max(layout.AbsoluteContentSize.Y + LABEL, TAB_H)
		drawer.Size = UDim2.fromOffset(TAB_W + TAB_GAP + GRID_W, height)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()

	local tab = UiStyle.button("Tab", ">")
	tab.Name = "Flecha"
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.fromScale(0, 0.5)
	tab.Size = UDim2.fromOffset(TAB_W, TAB_H)
	local tabBadge = UiStyle.badge()
	tabBadge.Visible = false
	tabBadge.Size = UDim2.fromScale(0.6, 0.6)
	tabBadge.SizeConstraint = Enum.SizeConstraint.RelativeXX
	tabBadge.Position = UDim2.fromScale(0.85, 0.05)
	tabBadge.Parent = tab
	tab.Parent = drawer

	local built: Ui = {
		gui = gui,
		drawer = drawer,
		grid = grid,
		tab = tab,
		tabText = label(tab) :: TextLabel,
		tabBadge = tabBadge,
	}
	tab.Activated:Connect(function()
		SideMenu.setOpen(not isOpen)
	end)
	return built
end

local function getUi(): Ui
	local current = ui
	if current then
		return current
	end
	local built = build()
	ui = built
	return built
end

local function toPanel(entry: Entry, grid: Frame)
	local button = entry.button
	local text = label(button)
	if not entry.saved then
		entry.saved = {
			parent = button.Parent,
			position = button.Position,
			size = button.Size,
			anchor = button.AnchorPoint,
			layoutOrder = button.LayoutOrder,
			labelSize = if text then text.Size else nil,
		}
	end
	button.LayoutOrder = entry.order
	if text then
		text.Size = UDim2.new(1.7, 0, 0, LABEL)
	end
	button.Parent = grid
end

local function toDesktop(entry: Entry)
	local saved = entry.saved
	if not saved then
		return
	end
	local button = entry.button
	button.AnchorPoint = saved.anchor
	button.Position = saved.position
	button.Size = saved.size
	button.LayoutOrder = saved.layoutOrder
	local text = label(button)
	if text and saved.labelSize then
		text.Size = saved.labelSize
	end
	if saved.parent and saved.parent.Parent then
		button.Parent = saved.parent
	end
	entry.saved = nil
end

-- Pantalla táctil sin teclado, o ventana bajita (teléfono acostado).
local function shouldBeCompact(): boolean
	local camera = workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else math.huge
	return height < COMPACT_HEIGHT or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

local function applyMode()
	local want = shouldBeCompact()
	if want == compact and ui then
		return
	end
	compact = want
	local current = getUi()
	for _, entry in entries do
		if compact then
			toPanel(entry, current.grid)
		else
			toDesktop(entry)
		end
	end
	current.gui.Enabled = compact
	refreshTab()
end

-- Abre o cierra el panel deslizándolo hacia la derecha (solo tiene efecto en modo teléfono).
function SideMenu.setOpen(open: boolean)
	isOpen = open
	local current = getUi()
	slideToken += 1
	local token = slideToken
	if open then
		current.grid.Visible = true
	end
	local tween = TweenService:Create(current.drawer, SLIDE, { Position = positionFor(open) })
	tween.Completed:Connect(function()
		-- Escondido del todo: que no asome por el borde de la pantalla.
		if token == slideToken and not isOpen then
			current.grid.Visible = false
		end
	end)
	tween:Play()
	refreshTab()
end

-- Saca el panel si está escondido (por ejemplo, cuando el tutorial señala un botón).
function SideMenu.reveal()
	if compact and not isOpen then
		SideMenu.setOpen(true)
	end
end

-- Registra un botón lateral ya colocado en su lugar de computadora. order: posición en el panel.
function SideMenu.add(button: GuiObject, order: number)
	local entry: Entry = { button = button, order = order, saved = nil }
	table.insert(entries, entry)
	-- El "!" de la flecha sigue al del botón.
	local badge = button:FindFirstChild("Aviso")
	if badge and badge:IsA("GuiObject") then
		badge:GetPropertyChangedSignal("Visible"):Connect(refreshTab)
	end
	button:GetPropertyChangedSignal("Visible"):Connect(refreshTab)
	if compact then
		toPanel(entry, getUi().grid)
	end
	applyMode()
end

local watching: RBXScriptConnection? = nil
local function watchCamera()
	if watching then
		watching:Disconnect()
		watching = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		watching = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyMode)
	end
	applyMode()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(applyMode)
UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(applyMode)
task.defer(watchCamera)

return SideMenu
