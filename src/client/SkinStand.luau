--!strict
-- Panel del stand de skins: pestañas Cascos y Mochilas, una fila por pieza con su vista 3D girando y un botón.
-- Solo muestra y pide: el servidor decide qué tiene cada jugador (atributo Cosmetics) y qué lleva puesto.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticConfig = require(Shared.CosmeticConfig)
local Cosmetics = require(Shared.Cosmetics)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)

local player = Players.LocalPlayer

local STAND_TAG = "SkinStand"
local CLOSE_DISTANCE = 16
local SPIN_SPEED = math.rad(45) -- grados por segundo
local TEXT_COLOR = Color3.new(1, 1, 1)
local TABS = {
	{ slot = "Hat", text = "Cascos" },
	{ slot = "Back", text = "Mochilas" },
	{ slot = "Pet", text = "Mascotas" },
}

type Row = {
	item: CosmeticConfig.Item,
	frame: ImageLabel,
	button: ImageButton,
	lock: GuiObject,
	model: Model?,
	center: Vector3,
	distance: number,
	camera: Camera,
}

-- Lo que el jugador tiene, según el atributo Cosmetics (lista JSON de ids).
local function ownedSet(): { [string]: boolean }
	local set = {}
	local raw = player:GetAttribute("Cosmetics")
	if typeof(raw) == "string" then
		local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and typeof(list) == "table" then
			for _, id in list do
				if typeof(id) == "string" then
					set[id] = true
				end
			end
		end
	end
	return set
end

-- Copia anclada de la pieza para la vista 3D: las partes sueltas en un Model, sin soldaduras ni Attachments.
local function previewModel(id: string): Model?
	local folder = ReplicatedStorage:FindFirstChild("Cosmetics")
	local template = folder and folder:FindFirstChild(id)
	if not template then
		return nil
	end
	local copy = template:Clone()
	local model = Instance.new("Model")
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	for _, child in copy:GetChildren() do
		if child:IsA("BasePart") then
			child.Parent = model
		end
	end
	copy:Destroy()
	return model
end

-- Precio que Roblox le cobra a este jugador por cada pase (con precios administrados cambia según la región).
local livePrices: { [string]: number } = {}

local SkinStand = {}

function SkinStand.start()
	local EquipCosmetic = Remotes.get("EquipCosmetic")

	local gui = Instance.new("ScreenGui")
	gui.Name = "StandSkins"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = UiStyle.image("ModalWindow")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.55, 0.8)
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(300, 240)
	sizeLimit.MaxSize = Vector2.new(600, 480)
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
	header.Size = UDim2.fromScale(1, 0.12)
	header.BackgroundTransparency = 1
	header.Parent = panel
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.7, 1)
	title.BackgroundTransparency = 1
	title.Text = "Stand de skins"
	title.TextColor3 = TEXT_COLOR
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

	local tabs = Instance.new("Frame")
	tabs.Name = "Pestañas"
	tabs.LayoutOrder = 1
	tabs.Size = UDim2.fromScale(1, 0.11)
	tabs.BackgroundTransparency = 1
	tabs.Parent = panel
	local tabsList = Instance.new("UIListLayout")
	tabsList.FillDirection = Enum.FillDirection.Horizontal
	tabsList.SortOrder = Enum.SortOrder.LayoutOrder
	tabsList.Padding = UDim.new(0.02, 0)
	tabsList.Parent = tabs

	local pages: { [string]: ScrollingFrame } = {}
	local tabButtons: { [string]: ImageButton } = {}
	for index, tab in TABS do
		local button = UiStyle.button("Tab", tab.text)
		button.Name = "Tab" .. tab.text
		button.LayoutOrder = index
		button.Size = UDim2.fromScale(0.3, 1)
		button.Parent = tabs
		tabButtons[tab.slot] = button
		local f = Instance.new("ScrollingFrame")
		f.Name = tab.text
		f.LayoutOrder = 2
		f.Size = UDim2.fromScale(1, 0.7)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.ScrollBarThickness = 4
		f.CanvasSize = UDim2.new()
		f.AutomaticCanvasSize = Enum.AutomaticSize.Y
		f.ScrollingDirection = Enum.ScrollingDirection.Y
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 6)
		l.Parent = f
		f.Visible = false
		f.Parent = panel
		pages[tab.slot] = f
	end

	local rows: { Row } = {}
	for index, item in CosmeticConfig.items do
		local frame = UiStyle.image("RowUnlocked")
		frame.Name = item.id
		frame.LayoutOrder = index
		frame.Size = UDim2.new(1, 0, 0, 72)
		frame.Parent = pages[item.slot]

		local view = Instance.new("ViewportFrame")
		view.Name = "Vista"
		view.Position = UDim2.new(0, 8, 0.5, 0)
		view.AnchorPoint = Vector2.new(0, 0.5)
		view.Size = UDim2.fromOffset(62, 62)
		view.BackgroundTransparency = 1
		view.Ambient = Color3.fromRGB(170, 170, 170)
		view.LightColor = Color3.fromRGB(255, 255, 255)
		view.LightDirection = Vector3.new(-1, -1, -1)
		view.Parent = frame
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		camera.Parent = view
		view.CurrentCamera = camera
		local model = previewModel(item.id)
		local center, distance = Vector3.zero, 4
		if model then
			model.Parent = view
			local cf, size = model:GetBoundingBox()
			center = cf.Position
			distance = size.Magnitude * 1.9
		end

		local name = Instance.new("TextLabel")
		name.Name = "Nombre"
		name.Position = UDim2.new(0, 80, 0, 4)
		name.Size = UDim2.new(0.6, -80, 1, -8)
		name.BackgroundTransparency = 1
		name.Text = item.name
		name.TextColor3 = TEXT_COLOR
		name.TextSize = 15
		name.TextWrapped = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Font = UiStyle.Font
		name.Parent = frame

		local button = UiStyle.button("Primary", "Equipar")
		button.Name = "Boton"
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -8, 0.5, 0)
		button.Size = UDim2.new(0.36, 0, 0, 42)
		button.Parent = frame

		local lock = UiStyle.lockIcon()
		lock.AnchorPoint = Vector2.new(1, 0.5)
		lock.Position = UDim2.new(0.64, -12, 0.5, 0)
		lock.Size = UDim2.fromOffset(26, 26)
		lock.Visible = false
		lock.Parent = frame

		local row: Row = {
			item = item, frame = frame, button = button, lock = lock, model = model,
			center = center, distance = distance, camera = camera,
		}
		table.insert(rows, row)

		button.Activated:Connect(function()
			local owned = ownedSet()
			local attr = "Equipped" .. item.slot
			if owned[item.id] then
				local worn = player:GetAttribute(attr) == item.id
				EquipCosmetic:FireServer(item.slot, if worn then "" else item.id)
			elseif item.unlock == "Pass" and item.gamePassId > 0 then
				MarketplaceService:PromptGamePassPurchase(player, item.gamePassId)
			end
		end)
	end

	local function refresh()
		local owned = ownedSet()
		for _, row in rows do
			local item = row.item
			local attr = "Equipped" .. item.slot
			local has = owned[item.id] == true
			local locked = not has and item.unlock ~= "Pass"
			row.lock.Visible = locked
			UiStyle.setKind(row.frame, if locked then "RowLocked" else "RowUnlocked")
			if has and player:GetAttribute(attr) == item.id then
				UiStyle.setText(row.button, "Equipado")
				UiStyle.setKind(row.button, "Bought")
			elseif has then
				UiStyle.setText(row.button, "Equipar")
				UiStyle.setKind(row.button, "Primary")
			elseif item.unlock == "Pass" and item.gamePassId > 0 then
				UiStyle.setText(row.button, Cosmetics.priceText(item, livePrices[item.id]))
				UiStyle.setKind(row.button, "Primary")
			elseif item.unlock == "Pass" then
				UiStyle.setText(row.button, "Próximamente")
				UiStyle.setKind(row.button, "Disabled")
			else
				UiStyle.setText(row.button, Cosmetics.lockText(item.id) or "Bloqueada")
				UiStyle.setKind(row.button, "Disabled")
			end
		end
	end

	local function showTab(slot: string)
		for s, page in pages do
			page.Visible = s == slot
			UiStyle.setKind(tabButtons[s], if s == slot then "TabActive" else "Tab")
		end
	end
	for slot, button in tabButtons do
		button.Activated:Connect(function()
			showTab(slot)
		end)
	end

	local openedAt: BasePart? = nil
	local function closePanel()
		openedAt = nil
		gui.Enabled = false
	end
	close.Activated:Connect(closePanel)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local stand = prompt.Parent
		if stand and stand:IsA("BasePart") and CollectionService:HasTag(stand, STAND_TAG) then
			openedAt = stand
			showTab("Hat")
			refresh()
			gui.Enabled = true
		end
	end)

	-- Pide a Roblox el precio de cada pase para este jugador. Si falla, el botón muestra el de la config y se vuelve
	-- a intentar la próxima vez que se abre el stand.
	local loadingPrices = false
	local function loadPrices()
		if loadingPrices then
			return
		end
		loadingPrices = true
		for _, item in CosmeticConfig.items do
			if item.unlock == "Pass" and item.gamePassId > 0 and livePrices[item.id] == nil then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.gamePassId, Enum.InfoType.GamePass)
				end)
				if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
					livePrices[item.id] = info.PriceInRobux
				end
			end
		end
		loadingPrices = false
		if gui.Enabled then
			refresh()
		end
	end
	task.spawn(loadPrices)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Parent and CollectionService:HasTag(prompt.Parent, STAND_TAG) then
			task.spawn(loadPrices)
		end
	end)

	player.AttributeChanged:Connect(function(attr)
		if gui.Enabled and (attr == "Cosmetics" or attr == "EquippedHat" or attr == "EquippedBack" or attr == "EquippedPet") then
			refresh()
		end
	end)

	-- Las piezas giran mientras el panel está abierto; se cierra solo al alejarse del stand.
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		if not openedAt then
			return
		end
		angle += dt * SPIN_SPEED
		for _, row in rows do
			local offset = CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(-18), 0, 0)
			row.camera.CFrame = CFrame.new(row.center) * offset * CFrame.new(0, 0, row.distance)
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - openedAt.Position).Magnitude > CLOSE_DISTANCE then
			closePanel()
		end
	end)
end

return SkinStand
