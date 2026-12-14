--!strict
-- Menú "Teletransportar": una fila para el spawn y una por pozo. El servidor valida el viaje.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)

local player = Players.LocalPlayer

local BUTTON_TEXT = "Teletransportar"

type Row = {
	button: ImageButton,
	dest: TextLabel,
	lock: GuiObject?,
	pit: number?, -- nil = spawn
}

local TravelMenu = {}

function TravelMenu.start(openButton: ImageButton)
	local Travel = Remotes.get("Travel")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuTeletransporte"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = UiStyle.image("ModalWindow")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.6, 0.8)
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(300, 220)
	sizeLimit.MaxSize = Vector2.new(560, 440)
	sizeLimit.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingBottom = UDim.new(0.04, 0)
	pad.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0.02, 0)
	list.Parent = panel
	panel.Parent = gui

	local header = Instance.new("Frame")
	header.Name = "Cabecera"
	header.LayoutOrder = 0
	header.Size = UDim2.fromScale(1, 0.14)
	header.BackgroundTransparency = 1
	header.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.7, 1)
	title.BackgroundTransparency = 1
	title.Text = BUTTON_TEXT
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = UiStyle.TitleFont
	title.Parent = header

	local close = UiStyle.button("Close", "Cerrar")
	close.Name = "Cerrar"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromScale(0.26, 1)
	close.Parent = header

	-- Las filas van en una lista con scroll: caben todos los pozos; la cabecera queda fija.
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Lista"
	scroll.LayoutOrder = 1
	scroll.Size = UDim2.fromScale(1, 0.84)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 6
	scroll.Parent = panel
	local rowList = Instance.new("UIListLayout")
	rowList.SortOrder = Enum.SortOrder.LayoutOrder
	rowList.Padding = UDim.new(0, 6)
	rowList.Parent = scroll

	local lastTravel = -math.huge

	local function remaining(): number
		return Config.TeleportCooldown - (os.clock() - lastTravel)
	end

	local rows: { Row } = {}
	local function makeRow(name: string, order: number, pit: number?): Row
		local button = UiStyle.button("RowUnlocked", "")
		button.Name = name
		button.LayoutOrder = order
		button.Size = UDim2.new(1, -10, 0, 52) -- alto fijo: la escala no sirve con el lienzo automático
		button.Parent = scroll
		local text = button:FindFirstChild("Texto") :: TextLabel
		text.Size = UDim2.fromScale(0.64, 1)
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Font = UiStyle.TitleFont -- nombre del lugar, como un portal

		local dest = Instance.new("TextLabel")
		dest.Name = "Destino"
		dest.AnchorPoint = Vector2.new(1, 0.5)
		dest.Position = UDim2.fromScale(0.97, 0.5)
		dest.Size = UDim2.fromScale(0.3, 0.6)
		dest.BackgroundTransparency = 1
		dest.TextColor3 = Color3.fromRGB(255, 220, 90)
		dest.TextScaled = true
		dest.TextXAlignment = Enum.TextXAlignment.Right
		dest.Font = UiStyle.Font
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 18
		limit.Parent = dest
		dest.Parent = button

		local row: Row = { button = button, dest = dest, lock = nil, pit = pit }
		table.insert(rows, row)
		return row
	end

	local function setLock(row: Row, locked: boolean)
		if locked and not row.lock then
			local icon = UiStyle.lockIcon()
			icon.AnchorPoint = Vector2.new(1, 0.5)
			icon.Position = UDim2.fromScale(0.97, 0.5)
			icon.Size = UDim2.fromScale(0.12, 0.6)
			icon.Parent = row.button
			row.lock = icon
		elseif not locked and row.lock then
			row.lock:Destroy()
			row.lock = nil
		end
	end

	local function closeMenu()
		gui.Enabled = false
	end

	local function rowState(row: Row): string
		local pit = row.pit
		if pit == nil then
			return "Unlocked"
		end
		if not Formulas.pitAvailable(pit) then
			return "Soon"
		end
		if pit > (player:GetAttribute("UnlockedPit") or 1) then
			return "Locked"
		end
		return "Unlocked"
	end

	local function refresh()
		local waiting = remaining() > 0
		for _, row in rows do
			local pit = row.pit
			local state = rowState(row)
			if state == "Unlocked" then
				UiStyle.setKind(row.button, if waiting then "Disabled" else "RowUnlocked")
				setLock(row, false)
				row.dest.Position = UDim2.fromScale(0.97, 0.5)
				if pit == nil then
					row.dest.Text = ""
				else
					local deepest = player:GetAttribute("Deepest_" .. pit) or 1
					row.dest.Text = string.format("Capa %d", math.max(1, deepest))
				end
			elseif state == "Locked" then
				UiStyle.setKind(row.button, "RowLocked")
				setLock(row, true)
				-- Si el portal pide prestigios que todavía no tiene, la fila lo dice (el candado queda a la derecha).
				local need = if pit then Config.Pits[pit].minPrestiges else nil
				local have = player:GetAttribute("Prestiges") or 0
				row.dest.Text = if need and have < need then string.format("Pide %d prestigios", need) else ""
				row.dest.Position = UDim2.fromScale(0.85, 0.5)
			else
				UiStyle.setKind(row.button, "RowSoon")
				setLock(row, true)
				row.dest.Text = "Próximamente"
				row.dest.Position = UDim2.fromScale(0.85, 0.5)
			end
		end
	end

	local spawnRow = makeRow("Spawn", 1, nil)
	UiStyle.setText(spawnRow.button, "Spawn")
	for index, def in Config.Pits do
		local row = makeRow("Pozo" .. index, index + 1, index)
		UiStyle.setText(row.button, string.format("Pozo %d · %s", index, def.name))
	end

	for _, row in rows do
		row.button.Activated:Connect(function()
			if rowState(row) ~= "Unlocked" or remaining() > 0 then
				return
			end
			lastTravel = os.clock()
			Travel:FireServer(if row.pit == nil then "Spawn" else row.pit)
			closeMenu()
			refresh()
		end)
	end

	player.AttributeChanged:Connect(function()
		if gui.Enabled then
			refresh()
		end
	end)

	close.Activated:Connect(closeMenu)
	openButton.Activated:Connect(function()
		refresh()
		gui.Enabled = not gui.Enabled
	end)

	-- Cuenta atrás de la espera, en el botón y en las filas.
	local shown = -1
	RunService.Heartbeat:Connect(function()
		local left = remaining()
		local seconds = if left > 0 then math.ceil(left) else 0
		if seconds == shown then
			return
		end
		shown = seconds
		UiStyle.setText(openButton, if seconds > 0 then string.format("%s (%d)", BUTTON_TEXT, seconds) else BUTTON_TEXT)
		UiStyle.setDimmed(openButton, seconds > 0)
		refresh()
	end)
	refresh()
end

return TravelMenu
