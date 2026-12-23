--!strict
-- Accesos del HUD: coloca los botones hexagonales de los demás scripts a la derecha de la pantalla.
-- En computadora y consola forman un panal fijo. En teléfono y tableta van más pequeños, en un cajón
-- con una pestaña-flecha que lo esconde y lo vuelve a sacar.

local Players = game:GetService("Players")

local AccessButton = require(script.Parent.AccessButton)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local UiStyle = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UiStyle"))

local SideMenu = {}

-- Medidas de diseño (ver HudScreen).
local CLUSTER_W, CLUSTER_H = 259, 462
-- Lugar de cada botón del panal según su orden: Teletransportar grande; los demás, alrededor.
local SPOTS: { Vector2 } = {
	Vector2.new(0, 66),
	Vector2.new(155, 0),
	Vector2.new(155, 132),
	Vector2.new(23, 218),
	Vector2.new(155, 264),
	Vector2.new(23, 350),
}
local COLUMNS = 3
local PITCH_X, PITCH_Y = 64, 70
local TAB_W, TAB_H = 26, 56
local TAB_GAP = 8
local EDGE = 8
local SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local CELL_W, CELL_H = AccessButton.sizeOf("M")
local GRID_W = (COLUMNS - 1) * PITCH_X + CELL_W

type Entry = { button: ImageButton, order: number }
type Ui = {
	scale: UIScale,
	root: Frame,
	cluster: Frame,
	drawer: Frame,
	grid: Frame,
	tab: TextButton,
	tabBadge: ImageLabel,
}

local entries: { Entry } = {}
local ui: Ui? = nil
local metrics = HudScreen.current()
local isOpen = true
local slideToken = 0
local accent = VetaArt.accent(nil)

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
	current.tab.Text = if isOpen then ">" else "<"
	current.tabBadge.Visible = metrics.compact and not isOpen and anyBadge()
end

local function drawerTop(): number
	return if metrics.stacked then metrics.belowNotice / metrics.scale else 60
end

local function positionFor(open: boolean): UDim2
	local shift = if open then 0 else GRID_W + TAB_GAP
	return UDim2.new(1, -EDGE + shift, 0, drawerTop())
end

local function build(): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuLateral"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = -1 -- como el HUD: las ventanas se abren por encima
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local root = Instance.new("Frame")
	root.Name = "Accesos"
	root.BackgroundTransparency = 1
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local cluster = Instance.new("Frame")
	cluster.Name = "Panal"
	cluster.BackgroundTransparency = 1
	cluster.AnchorPoint = Vector2.new(1, 0.5)
	cluster.Size = UDim2.fromOffset(CLUSTER_W, CLUSTER_H)
	cluster.Parent = root

	local drawer = Instance.new("Frame")
	drawer.Name = "Cajon"
	drawer.BackgroundTransparency = 1
	drawer.AnchorPoint = Vector2.new(1, 0)
	drawer.Parent = root
	local grid = Instance.new("Frame")
	grid.Name = "Botones"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(TAB_W + TAB_GAP, 0)
	grid.Size = UDim2.new(0, GRID_W, 1, 0)
	grid.Parent = drawer

	local tab = Instance.new("TextButton")
	tab.Name = "Flecha"
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.fromScale(0, 0.5)
	tab.Size = UDim2.fromOffset(TAB_W, TAB_H)
	tab.BackgroundColor3 = VetaArt.Color.Stone
	tab.BorderSizePixel = 0
	tab.Font = UiStyle.Font
	tab.TextColor3 = VetaArt.Color.Cream
	tab.TextSize = 22
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = tab
	local stroke = Instance.new("UIStroke")
	stroke.Color = VetaArt.Color.Ink
	stroke.Thickness = 2.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = tab
	local tabBadge = VetaArt.icon(tab, "Aviso1", 14, -9, 20, 3)
	tabBadge.Visible = false
	tab.Parent = drawer
	tab.Activated:Connect(function()
		SideMenu.setOpen(not isOpen)
	end)

	return { scale = scale, root = root, cluster = cluster, drawer = drawer, grid = grid, tab = tab, tabBadge = tabBadge }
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

-- Coloca todos los botones. Los que no se ven (Auto sin comprar) no dejan hueco en el cajón.
local function arrange()
	local current = getUi()
	local scale = metrics.scale
	current.scale.Scale = scale
	current.root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	current.cluster.Visible = not metrics.compact
	current.drawer.Visible = metrics.compact

	if not metrics.compact then
		local margin = if metrics.tenFoot then 50 else 16
		current.cluster.Position = UDim2.new(1, -margin, 0.44, 0)
		for _, entry in entries do
			local button = entry.button
			AccessButton.setSize(button, if entry.order == 1 then "G" else "N")
			local spot = SPOTS[entry.order] or Vector2.zero
			button.Position = UDim2.fromOffset(spot.X, spot.Y)
			button.Parent = current.cluster
		end
		return
	end

	local visible: { Entry } = {}
	for _, entry in entries do
		AccessButton.setSize(entry.button, "M")
		entry.button.Parent = current.grid
		if entry.button.Visible then
			table.insert(visible, entry)
		end
	end
	table.sort(visible, function(a, b)
		return a.order < b.order
	end)
	local rows = math.max(1, math.ceil(#visible / COLUMNS))
	for i, entry in visible do
		local row = (i - 1) // COLUMNS
		local inRow = math.min(COLUMNS, #visible - row * COLUMNS)
		-- La fila incompleta va centrada, como un panal.
		local left = (COLUMNS - inRow) * PITCH_X / 2
		entry.button.Position = UDim2.fromOffset(left + ((i - 1) % COLUMNS) * PITCH_X, row * PITCH_Y)
	end
	current.drawer.Size = UDim2.fromOffset(TAB_W + TAB_GAP + GRID_W, math.max((rows - 1) * PITCH_Y + CELL_H, TAB_H))
	slideToken += 1
	VetaArt.tween(current.drawer, "slide", TweenInfo.new(0), { Position = positionFor(isOpen) })
	current.grid.Visible = isOpen
	refreshTab()
end

-- Abre o cierra el cajón deslizándolo hacia la derecha (solo tiene efecto en modo teléfono).
function SideMenu.setOpen(open: boolean)
	isOpen = open
	local current = getUi()
	slideToken += 1
	local token = slideToken
	if open then
		current.grid.Visible = true
	end
	VetaArt.tween(current.drawer, "slide", SLIDE, { Position = positionFor(open) })
	if not open then
		task.delay(SLIDE.Time, function()
			-- Escondido del todo: que no asome por el borde de la pantalla.
			if token == slideToken and not isOpen then
				current.grid.Visible = false
			end
		end)
	end
	refreshTab()
end

-- Saca el cajón si está escondido (por ejemplo, cuando el tutorial señala un botón).
function SideMenu.reveal()
	if metrics.compact and not isOpen then
		SideMenu.setOpen(true)
	end
end

-- Durante la pelea contra un jefe el cajón se pliega solo; al acabar vuelve a como estaba.
local folded = false
function SideMenu.setFolded(on: boolean)
	if on and metrics.compact and isOpen then
		folded = true
		SideMenu.setOpen(false)
	elseif not on and folded then
		folded = false
		SideMenu.setOpen(true)
	end
end

-- Color de las vetas del pozo en que está el jugador.
function SideMenu.setAccent(color: Color3)
	accent = color
	for _, entry in entries do
		AccessButton.setAccent(entry.button, color)
	end
end

-- Registra un botón hecho con AccessButton. order: 1 Teletransportar, 2 Álbum, 3 Diario, 4 Música, 5 Auto, 6 Opinar.
function SideMenu.add(button: ImageButton, order: number)
	table.insert(entries, { button = button, order = order })
	AccessButton.setAccent(button, accent)
	-- El "!" de la flecha sigue al del botón.
	local badge = button:FindFirstChild("Aviso")
	if badge and badge:IsA("GuiObject") then
		badge:GetPropertyChangedSignal("Visible"):Connect(refreshTab)
	end
	button:GetPropertyChangedSignal("Visible"):Connect(arrange)
	arrange()
end

HudScreen.onChange(function(new)
	metrics = new
	arrange()
end)

return SideMenu
