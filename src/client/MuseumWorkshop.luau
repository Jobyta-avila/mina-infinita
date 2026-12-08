--!strict
-- Taller del Museo: lista de los 10 monumentos con vista previa, 3 barras por receta (depositado / pedido
-- y cuánto llevas en la mochila) y el botón "Depositar materiales compatibles".

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Museum = require(Shared.Museum)
local MuseumConfig = require(Shared.MuseumConfig)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local MuseumHall = require(script.Parent.MuseumHall)

local player = Players.LocalPlayer
local CLOSE_DISTANCE = 16

local oreNames: { [string]: string } = {}
for _, pit in Config.Pits do
	for _, ore in pit.ores do
		oreNames[ore.id] = ore.name
	end
end

local function bag(): { [string]: number }
	local raw = player:GetAttribute("Bag")
	if typeof(raw) ~= "string" then
		return {}
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and typeof(data) == "table" then data else {}
end

type Row = { mon: MuseumConfig.Monument, fills: { Frame }, labels: { TextLabel }, button: ImageButton, status: TextLabel }

local MuseumWorkshop = {}

function MuseumWorkshop.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TallerMuseo"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	local window = UiStyle.image("ModalWindow")
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.62, 0.78)
	window.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(820, 640)
	limit.Parent = window

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0.04, 0.02)
	title.Size = UDim2.fromScale(0.8, 0.08)
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = "Taller del Museo"
	title.Parent = window

	local close = UiStyle.button("Close", "X")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(0.97, 0.02)
	close.Size = UDim2.fromScale(0.07, 0.08)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = close
	close.Parent = window

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.03, 0.12)
	list.Size = UDim2.fromScale(0.94, 0.85)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 6
	list.Parent = window
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local models = ReplicatedStorage:WaitForChild("MuseoModelos")
	local rows: { Row } = {}
	for _, mon in MuseumConfig.Monuments do
		local row = Instance.new("Frame")
		row.LayoutOrder = mon.pit
		row.Size = UDim2.new(1, -10, 0, 120)
		row.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
		row.BackgroundTransparency = 0.2
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = row
		row.Parent = list

		local view = Instance.new("ViewportFrame")
		view.BackgroundTransparency = 1
		view.Position = UDim2.fromOffset(6, 6)
		view.Size = UDim2.fromOffset(108, 108)
		view.Parent = row
		local template = models:FindFirstChild(mon.model)
		if template and template:IsA("BasePart") then
			local m = template:Clone()
			m.CFrame = CFrame.Angles(0, math.rad(-30), 0)
			m.Parent = view
			local cam = Instance.new("Camera")
			local r = math.max(m.Size.X, m.Size.Y, m.Size.Z)
			cam.CFrame = CFrame.lookAt(Vector3.new(0, r * 0.2, -r * 1.6), Vector3.zero)
			cam.Parent = view
			view.CurrentCamera = cam
		end

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.new(0, 124, 0, 4)
		name.Size = UDim2.new(1, -330, 0, 26)
		name.Font = Enum.Font.GothamBlack
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = Color3.new(1, 1, 1)
		name.Text = string.format("%s · Pozo %d", mon.name, mon.pit)
		name.Parent = row

		local fills, labels = {}, {}
		for i = 1, 3 do
			local barBg = Instance.new("Frame")
			barBg.Position = UDim2.new(0, 124, 0, 6 + i * 26)
			barBg.Size = UDim2.new(1, -330, 0, 20)
			barBg.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
			barBg.Parent = row
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = barBg
			local fill = Instance.new("Frame")
			fill.BackgroundColor3 = Config.Pits[mon.pit].ores[i].color
			fill.BorderSizePixel = 0
			fill.Parent = barBg
			local fc = c:Clone()
			fc.Parent = fill
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.3
			label.ZIndex = 2
			label.Parent = barBg
			table.insert(fills, fill)
			table.insert(labels, label)
		end

		local button = UiStyle.button("Primary", "Depositar materiales compatibles")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -8, 0.5, 0)
		button.Size = UDim2.fromOffset(190, 56)
		button.Parent = row
		local status = Instance.new("TextLabel")
		status.BackgroundTransparency = 1
		status.AnchorPoint = Vector2.new(1, 0.5)
		status.Position = button.Position
		status.Size = button.Size
		status.Font = Enum.Font.GothamBlack
		status.TextScaled = true
		status.TextColor3 = Color3.fromRGB(255, 205, 80)
		status.Text = "¡Exhibido!"
		status.Parent = row
		button.Activated:Connect(function()
			Remotes.get("DepositMuseum"):FireServer(mon.id)
		end)
		table.insert(rows, { mon = mon, fills = fills, labels = labels, button = button, status = status })
	end

	local function refresh()
		local data = MuseumHall.read()
		local have = bag()
		for _, row in rows do
			local p = data[row.mon.id] or {}
			for i, ing in row.mon.recipe do
				local n = p[ing.ore] or 0
				row.fills[i].Size = UDim2.fromScale(n / ing.amount, 1)
				local carry = have[ing.ore] or 0
				row.labels[i].Text = string.format("%s %d/%d", oreNames[ing.ore] or ing.ore, n, ing.amount)
					.. if carry > 0 and n < ing.amount then string.format("  (+%d en mochila)", carry) else ""
			end
			local done = Museum.isDone(p, row.mon)
			row.button.Visible = not done
			row.status.Visible = done
		end
	end
	player:GetAttributeChangedSignal("Museum"):Connect(refresh)
	player:GetAttributeChangedSignal("Bag"):Connect(refresh)

	local openedAt: BasePart? = nil
	local function closeMenu()
		openedAt = nil
		gui.Enabled = false
	end
	close.Activated:Connect(closeMenu)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local part = prompt.Parent
		if part and part:IsA("BasePart") and CollectionService:HasTag(part, "MuseumWorkshop") then
			openedAt = part
			refresh()
			gui.Enabled = true
		end
	end)
	RunService.Heartbeat:Connect(function()
		local at = openedAt
		if not at then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - at.Position).Magnitude > CLOSE_DISTANCE then
			closeMenu()
		end
	end)
end

return MuseumWorkshop
