--!strict
-- Panel del altar de prestigio: pestaña "Prestigio" y pestaña "Mejoras permanentes".
-- Solo muestra datos y pide acciones; el servidor decide el umbral, los Cristales y las compras.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)

local player = Players.LocalPlayer

local CLOSE_DISTANCE = 16
local ALTAR_TAG = "PrestigeAltar"
local LIGHT_NAME = "Brillo"
local CONFIRM_TEXT = "¿Seguro? Pulsa otra vez"
local NOT_READY_TEXT = "Llega a la Caverna Cristalina para prestigiar"
local BACKPACK_WARNING = "Lo que lleves en la mochila se pierde: véndelo antes"
local RESETS = "• Dinero\n• Mejoras del pico y Tier\n• Pozos desbloqueados"
local KEEPS = "• Cristales\n• Mejoras permanentes\n• Prestigios hechos"

local TEXT_COLOR = Color3.new(1, 1, 1)

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(name: string, order: number, height: number, size: number, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.LayoutOrder = order
	l.Size = UDim2.new(1, 0, 0, height)
	l.BackgroundTransparency = 1
	l.TextColor3 = TEXT_COLOR
	l.TextSize = size
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = UiStyle.Font
	l.Parent = parent
	return l
end

local function trim(value: number): string
	return string.format("%g", math.round(value * 100) / 100)
end

-- Efecto actual de una mejora, tal como lo ve el jugador.
local function effectText(perk: string, level: number): string
	local effect = Formulas.perkEffect(perk, level)
	if perk == "Fuerza" then
		return "Poder ×" .. trim(effect)
	elseif perk == "Tasador" then
		return "Venta ×" .. trim(effect)
	elseif perk == "Mochila" then
		return "Mochila ×" .. trim(effect)
	elseif perk == "Reliquias" then
		return "Reliquias ×" .. trim(effect)
	elseif perk == "Auto" then
		return if effect > 0 then "Botón Auto activo" else "Pica solo con el botón Auto"
	end
	return "+" .. Formulas.formatMoney(effect) .. " al empezar"
end

local PrestigePanel = {}

-- Enciende el PointLight "Brillo" de cada altar cuando se puede prestigiar.
local function updateAltars()
	local can = player:GetAttribute("CanPrestige") == true
	for _, altar in CollectionService:GetTagged(ALTAR_TAG) do
		local light = altar:FindFirstChild(LIGHT_NAME)
		if light and light:IsA("PointLight") then
			light.Enabled = can
		end
	end
end

function PrestigePanel.start()
	local Prestige = Remotes.get("Prestige")
	local BuyPerk = Remotes.get("BuyPerk")

	local gui = Instance.new("ScreenGui")
	gui.Name = "PanelPrestigio"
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
	title.Text = "Altar de prestigio"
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

	-- Pestañas.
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
	local tabPrestige = UiStyle.button("TabActive", "Prestigio")
	tabPrestige.Name = "TabPrestigio"
	tabPrestige.LayoutOrder = 1
	tabPrestige.Size = UDim2.fromScale(0.3, 1)
	tabPrestige.Parent = tabs
	local tabPerks = UiStyle.button("Tab", "Mejoras permanentes")
	tabPerks.Name = "TabMejoras"
	tabPerks.LayoutOrder = 2
	tabPerks.Size = UDim2.fromScale(0.5, 1)
	tabPerks.Parent = tabs

	local function page(name: string): ScrollingFrame
		local f = Instance.new("ScrollingFrame")
		f.Name = name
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
		return f
	end

	-- Pestaña Prestigio.
	local prestigePage = page("Prestigio")
	local gain = label("Ganancia", 1, 30, 22, prestigePage)
	gain.TextColor3 = Color3.fromRGB(200, 150, 255)
	local breakdown = label("Desglose", 2, 36, 15, prestigePage)

	local columns = Instance.new("Frame")
	columns.Name = "Listas"
	columns.LayoutOrder = 3
	columns.Size = UDim2.new(1, 0, 0, 92)
	columns.BackgroundTransparency = 1
	columns.Parent = prestigePage
	local function column(name: string, title: string, body: string, x: number)
		local f = Instance.new("Frame")
		f.Name = name
		f.Position = UDim2.fromScale(x, 0)
		f.Size = UDim2.fromScale(0.48, 1)
		f.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
		corner(f, 8)
		local inner = Instance.new("UIPadding")
		inner.PaddingLeft = UDim.new(0, 8)
		inner.PaddingTop = UDim.new(0, 4)
		inner.Parent = f
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 0, 20)
		t.BackgroundTransparency = 1
		t.Text = title
		t.TextColor3 = Color3.fromRGB(255, 220, 90)
		t.TextSize = 15
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Font = UiStyle.Font
		t.Parent = f
		local b = Instance.new("TextLabel")
		b.Position = UDim2.fromOffset(0, 22)
		b.Size = UDim2.new(1, 0, 1, -26)
		b.BackgroundTransparency = 1
		b.Text = body
		b.TextColor3 = TEXT_COLOR
		b.TextSize = 13
		b.TextWrapped = true
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextYAlignment = Enum.TextYAlignment.Top
		b.Font = Enum.Font.Gotham
		b.Parent = f
		f.Parent = columns
	end
	column("Reinicia", "Se reinicia", RESETS, 0)
	column("Conserva", "Se conserva", KEEPS, 0.52)

	local warning = label("AvisoMochila", 4, 34, 14, prestigePage)
	warning.Text = BACKPACK_WARNING
	warning.TextColor3 = Color3.fromRGB(255, 120, 120)

	local prestigeButton = UiStyle.button("Prestige", "Prestigiar")
	prestigeButton.Name = "Prestigiar"
	prestigeButton.LayoutOrder = 5
	prestigeButton.Size = UDim2.new(0.7, 0, 0, 44)
	prestigeButton.Parent = prestigePage
	local notReady = label("NoListo", 6, 44, 16, prestigePage)
	notReady.Text = NOT_READY_TEXT
	notReady.TextColor3 = Color3.fromRGB(255, 200, 120)

	-- Pestaña Mejoras permanentes.
	local perksPage = page("Mejoras")
	local balance = label("Saldo", 1, 24, 18, perksPage)
	balance.TextColor3 = Color3.fromRGB(200, 150, 255)

	local perkIds: { string } = {}
	for id in Config.Prestige.Perks do
		table.insert(perkIds, id)
	end
	table.sort(perkIds, function(a, b)
		return Config.Prestige.Perks[a].order < Config.Prestige.Perks[b].order
	end)

	local perkRows: { [string]: { info: TextLabel, buy: ImageButton } } = {}
	for index, id in perkIds do
		local row = Instance.new("Frame")
		row.Name = id
		row.LayoutOrder = index + 1
		row.Size = UDim2.new(1, 0, 0, 62)
		row.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
		corner(row, 8)
		row.Parent = perksPage
		local info = Instance.new("TextLabel")
		info.Name = "Info"
		info.Position = UDim2.new(0, 8, 0, 4)
		info.Size = UDim2.new(0.6, -8, 1, -8)
		info.BackgroundTransparency = 1
		info.TextColor3 = TEXT_COLOR
		info.TextSize = 13
		info.TextWrapped = true
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.Font = UiStyle.Font
		info.Parent = row
		local buy = UiStyle.button("Primary", "Comprar")
		buy.Name = "Comprar"
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.new(1, -8, 0.5, 0)
		buy.Size = UDim2.new(0.34, 0, 0, 40)
		buy.Parent = row
		buy.Activated:Connect(function()
			BuyPerk:FireServer(id)
		end)
		perkRows[id] = { info = info, buy = buy }
	end

	-- Desbloqueos "Empieza en el Pozo N": se compran en orden y solo después de llegar jugando a ese pozo.
	local startTitle = label("Desbloqueos", #perkIds + 2, 28, 16, perksPage)
	startTitle.Text = "Empieza más hondo"
	startTitle.TextColor3 = Color3.fromRGB(200, 150, 255)
	local startRows: { [number]: { row: ImageLabel, info: TextLabel, buy: ImageButton, lock: GuiObject } } = {}
	local startPits: { number } = {}
	for pit = 2, #Config.Pits do
		if Formulas.pitAvailable(pit) and Formulas.unlockCost(pit) then
			table.insert(startPits, pit)
		end
	end
	for index, pit in startPits do
		local def = Config.Pits[pit]
		local row = UiStyle.image("RowUnlocked")
		row.Name = "Empieza_" .. pit
		row.LayoutOrder = #perkIds + 2 + index
		row.Size = UDim2.new(1, 0, 0, 62)
		row.Parent = perksPage
		local info = Instance.new("TextLabel")
		info.Name = "Info"
		info.Position = UDim2.new(0, 10, 0, 4)
		info.Size = UDim2.new(0.62, -10, 1, -8)
		info.BackgroundTransparency = 1
		info.TextColor3 = TEXT_COLOR
		info.TextSize = 13
		info.TextWrapped = true
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.Font = UiStyle.Font
		info.Text = string.format("Empieza en el Pozo %d · %s\nTrae el %s · %d 💎", pit, def.name,
			Config.Tiers[def.minTier].name, Formulas.unlockCost(pit) :: number)
		info.Parent = row
		local buy = UiStyle.button("Primary", "Comprar")
		buy.Name = "Comprar"
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.new(1, -8, 0.5, 0)
		buy.Size = UDim2.new(0.34, 0, 0, 40)
		buy.Parent = row
		buy.Activated:Connect(function()
			BuyPerk:FireServer("StartPit")
		end)
		local lock = UiStyle.lockIcon()
		lock.AnchorPoint = Vector2.new(1, 0.5)
		lock.Position = UDim2.new(1, -20, 0.5, 0)
		lock.Size = UDim2.fromOffset(30, 30)
		lock.Parent = row
		startRows[pit] = { row = row, info = info, buy = buy, lock = lock }
	end

	-- Estado del botón de confirmación.
	local confirmToken = 0
	local confirming = false
	local confirmStartedAt = 0
	local function resetConfirm()
		confirmToken += 1
		confirming = false
		UiStyle.setText(prestigeButton, "Prestigiar")
	end
	prestigeButton.Activated:Connect(function()
		if player:GetAttribute("CanPrestige") ~= true then
			return
		end
		if confirming then
			-- Un doble clic rápido no confirma: el segundo toque tiene que ser a propósito.
			if os.clock() - confirmStartedAt < Config.Prestige.ConfirmMinSeconds then
				return
			end
			resetConfirm()
			Prestige:FireServer()
			return
		end
		confirming = true
		confirmStartedAt = os.clock()
		confirmToken += 1
		local token = confirmToken
		UiStyle.setText(prestigeButton, CONFIRM_TEXT)
		task.delay(Config.Prestige.ConfirmSeconds, function()
			if token == confirmToken then
				resetConfirm()
			end
		end)
	end)

	local function refresh()
		local can = player:GetAttribute("CanPrestige") == true
		local onPrestige = player:GetAttribute("CrystalsOnPrestige") or 0
		gain.Text = string.format("Recibirás %d Cristales", onPrestige)
		-- Los Cristales dependen solo del pozo más hondo abierto en la ronda (Config.Pits[n].crystals).
		local unlockedPit = player:GetAttribute("UnlockedPit") or 1
		breakdown.Text = string.format("por llegar al Pozo %d", unlockedPit)
		warning.Visible = (player:GetAttribute("BackpackUsed") or 0) > 0
		prestigeButton.Visible = can
		notReady.Visible = not can
		notReady.Text = if unlockedPit < Config.Prestige.MinPit
			then NOT_READY_TEXT
			else string.format("Llega al fondo del Pozo %d o abre uno nuevo para prestigiar", unlockedPit)
		if not can and confirming then
			resetConfirm()
		end

		local crystals = player:GetAttribute("Crystals") or 0
		balance.Text = string.format("Cristales: %d", crystals)
		for _, id in perkIds do
			local def = Config.Prestige.Perks[id]
			local level = player:GetAttribute("Perk_" .. id) or 0
			local row = perkRows[id]
			local head = string.format("%s  Nv %d/%d\n%s", def.name, level, def.max, effectText(id, level))
			if level >= def.max then
				row.info.Text = head
				UiStyle.setText(row.buy, "Máximo")
				UiStyle.setKind(row.buy, "Disabled")
			else
				local cost = Formulas.perkCost(id, level)
				row.info.Text = string.format("%s\nCosto: %d Cristales", head, cost)
				UiStyle.setText(row.buy, "Comprar")
				UiStyle.setKind(row.buy, if crystals >= cost then "Primary" else "Disabled")
			end
		end

		local startPit = player:GetAttribute("StartPit") or 1
		local bestPit = player:GetAttribute("BestPit") or 1
		for pit, row in startRows do
			local nextOne = pit == startPit + 1
			row.buy.Visible = pit <= startPit or nextOne
			row.lock.Visible = not row.buy.Visible
			UiStyle.setKind(row.row, if row.lock.Visible then "RowLocked" else "RowUnlocked")
			if pit <= startPit then
				UiStyle.setText(row.buy, "Comprado")
				UiStyle.setKind(row.buy, "Bought")
			elseif bestPit < pit then
				UiStyle.setText(row.buy, string.format("Llega al Pozo %d", pit))
				UiStyle.setKind(row.buy, "Disabled")
			else
				local cost = Formulas.unlockCost(pit) :: number
				UiStyle.setText(row.buy, string.format("Comprar %d 💎", cost))
				UiStyle.setKind(row.buy, if crystals >= cost then "Primary" else "Disabled")
			end
		end
	end

	local function showTab(which: string)
		prestigePage.Visible = which == "Prestigio"
		perksPage.Visible = which == "Mejoras"
		UiStyle.setKind(tabPrestige, if which == "Prestigio" then "TabActive" else "Tab")
		UiStyle.setKind(tabPerks, if which == "Mejoras" then "TabActive" else "Tab")
	end
	tabPrestige.Activated:Connect(function()
		showTab("Prestigio")
	end)
	tabPerks.Activated:Connect(function()
		showTab("Mejoras")
	end)

	local openedAt: BasePart? = nil
	local function open(altar: BasePart)
		openedAt = altar
		resetConfirm()
		showTab("Prestigio")
		refresh()
		gui.Enabled = true
	end
	local function closePanel()
		openedAt = nil
		resetConfirm()
		gui.Enabled = false
	end
	close.Activated:Connect(closePanel)

	player.AttributeChanged:Connect(function()
		updateAltars()
		if gui.Enabled then
			refresh()
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local altar = prompt.Parent
		if altar and altar:IsA("BasePart") and CollectionService:HasTag(altar, ALTAR_TAG) then
			open(altar)
		end
	end)

	-- Altar encendido en el cliente.
	CollectionService:GetInstanceAddedSignal(ALTAR_TAG):Connect(function()
		task.defer(updateAltars)
	end)
	updateAltars()

	-- Se cierra solo al alejarse del altar.
	RunService.Heartbeat:Connect(function()
		if not openedAt then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - openedAt.Position).Magnitude > CLOSE_DISTANCE then
			closePanel()
		end
	end)
end

return PrestigePanel
