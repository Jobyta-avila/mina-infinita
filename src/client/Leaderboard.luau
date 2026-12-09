--!strict
-- Tablero de leaderboards del spawn: un SurfaceGui sobre la pantalla del marco "Leaderboards", con 4 pestañas y el
-- top 10 que el servidor publica como JSON en los atributos Top_<métrica> del marco. Pasa solo a la siguiente
-- pestaña cada RotateSeconds; tocar una pestaña reinicia la cuenta.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local UiStyle = require(Shared.UiStyle)

local LB = Config.Leaderboard
local PIXELS_PER_STUD = 50
-- La pantalla oscura dentro del marco, en fracciones de la cara frontal (medido con una captura).
local SCREEN_POS = Vector2.new(0.17, 0.11)
local SCREEN_SIZE = Vector2.new(0.67, 0.73)

local Leaderboard = {}

-- Valor de una fila: la profundidad como "Pozo X · Capa Y"; el resto abreviado ("1.23K").
function Leaderboard.formatValue(metric: string, value: number): string
	if metric == "MaxDepthScore" then
		if value <= 0 then
			return "—"
		end
		local layers = Config.Pit.Layers
		return string.format("Pozo %d · Capa %d", (value - 1) // layers + 1, (value - 1) % layers + 1)
	end
	return Formulas.formatCount(value)
end

local function label(parent: Instance, name: string, text: string, align: Enum.TextXAlignment, maxSize: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.TextXAlignment = align
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = text
	UiStyle.outline(l, 1.5)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = l
	l.Parent = parent
	return l
end

function Leaderboard.start()
	local board = workspace:WaitForChild("Spawn"):WaitForChild("Leaderboards") :: BasePart
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Leaderboard"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.ResetOnSpawn = false

	local screen = Instance.new("Frame")
	screen.Name = "Pantalla"
	screen.Position = UDim2.fromScale(SCREEN_POS.X, SCREEN_POS.Y)
	screen.Size = UDim2.fromScale(SCREEN_SIZE.X, SCREEN_SIZE.Y)
	screen.BackgroundColor3 = Color3.fromRGB(18, 22, 38)
	screen.BorderSizePixel = 0
	screen.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.03, 0)
	pad.PaddingRight = UDim.new(0.03, 0)
	pad.PaddingTop = UDim.new(0.025, 0)
	pad.PaddingBottom = UDim.new(0.02, 0)
	pad.Parent = screen

	-- Pestañas arriba.
	local tabs = Instance.new("Frame")
	tabs.Name = "Pestañas"
	tabs.BackgroundTransparency = 1
	tabs.Size = UDim2.fromScale(1, 0.15)
	tabs.Parent = screen
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.Padding = UDim.new(0.012, 0)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabs

	-- Lista debajo: 10 filas o un mensaje.
	local list = Instance.new("Frame")
	list.Name = "Lista"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromScale(0, 0.18)
	list.Size = UDim2.fromScale(1, 0.82)
	list.Parent = screen
	local message = label(list, "Mensaje", "Cargando…", Enum.TextXAlignment.Center, 30)
	message.Size = UDim2.fromScale(1, 0.15)
	message.Position = UDim2.fromScale(0, 0.4)

	local rows = {}
	for i = 1, LB.Top do
		local row = Instance.new("Frame")
		row.Name = "Fila" .. i
		row.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(30, 35, 56) else Color3.fromRGB(24, 28, 46)
		row.BorderSizePixel = 0
		row.Position = UDim2.fromScale(0, (i - 1) / LB.Top)
		row.Size = UDim2.fromScale(1, 1 / LB.Top - 0.008)
		row.Parent = list
		local rank = label(row, "Puesto", "#" .. i, Enum.TextXAlignment.Left, 30)
		rank.Position = UDim2.fromScale(0.02, 0.05)
		rank.Size = UDim2.fromScale(0.1, 0.9)
		local name = label(row, "Nombre", "", Enum.TextXAlignment.Left, 30)
		name.Position = UDim2.fromScale(0.13, 0.05)
		name.Size = UDim2.fromScale(0.5, 0.9)
		local value = label(row, "Valor", "", Enum.TextXAlignment.Right, 30)
		value.Position = UDim2.fromScale(0.64, 0.05)
		value.Size = UDim2.fromScale(0.34, 0.9)
		rows[i] = { frame = row, name = name, value = value }
	end

	local current = 1
	local idle = 0
	local buttons: { ImageButton } = {}

	local function render()
		local metric = LB.Tabs[current].metric
		for i, button in buttons do
			UiStyle.setKind(button, if i == current then "TabActive" else "Tab")
		end
		local raw = board:GetAttribute("Top_" .. metric)
		local entries: { any }? = nil
		local text = "Cargando…"
		if raw == "error" then
			text = "Sin conexión"
		elseif typeof(raw) == "string" then
			local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
			if ok and typeof(data) == "table" then
				entries = data
				text = "Todavía nadie"
			end
		end
		local shown = entries and #entries or 0
		message.Visible = shown == 0
		message.Text = text
		for i, row in rows do
			local entry = entries and entries[i]
			row.frame.Visible = entry ~= nil
			if entry then
				row.name.Text = tostring(entry.name)
				row.value.Text = Leaderboard.formatValue(metric, tonumber(entry.value) or 0)
			end
		end
	end

	for i, tab in LB.Tabs do
		local button = UiStyle.button("Tab", tab.title)
		button.Name = "Tab" .. tab.metric
		button.LayoutOrder = i
		button.Size = UDim2.fromScale(0.235, 1)
		-- Texto más grande que el de los botones normales: el tablero se lee de lejos.
		local text = button:FindFirstChild("Texto")
		if text then
			local limit = text:FindFirstChildOfClass("UITextSizeConstraint")
			local pad = text:FindFirstChildOfClass("UIPadding")
			if limit then
				limit.MaxTextSize = 28
			end
			if pad then
				pad.PaddingLeft = UDim.new(0.03, 0)
				pad.PaddingRight = UDim.new(0.03, 0)
			end
		end
		button.Parent = tabs
		button.Activated:Connect(function()
			current = i
			idle = 0
			render()
		end)
		buttons[i] = button
	end

	for _, tab in LB.Tabs do
		board:GetAttributeChangedSignal("Top_" .. tab.metric):Connect(render)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- El Adornee va después de entrar a PlayerGui: asignado antes, el SurfaceGui no se dibuja (probado en Play).
	gui.Adornee = board
	render()

	task.spawn(function()
		while true do
			task.wait(1)
			idle += 1
			if idle >= LB.RotateSeconds then
				idle = 0
				current = current % #LB.Tabs + 1
				render()
			end
		end
	end)
end

return Leaderboard
