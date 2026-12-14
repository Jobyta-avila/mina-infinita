--!strict
-- Álbum de reliquias: botón con libro (y "!" si hay algo sin ver), pestañas Pozo 1–10 (+ Leyenda con las 40),
-- 4 tarjetas por pozo y el título del pozo con su botón de equipar. Solo muestra; el servidor decide.
-- Lee los atributos del jugador: Relics (ids con coma), RelicCount y Title (id equipado).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RelicConfig = require(Shared.RelicConfig)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local SideMenu = require(script.Parent.SideMenu)

local player = Players.LocalPlayer
local TOTAL = #RelicConfig.Relics
local LEGEND = 11 -- pestaña de la Leyenda
local PER_PAGE = 5 -- pestañas de pozo por página

local RelicAlbum = {}

local unseen: { [number]: boolean } = {}
local refreshButton: () -> () = function() end
local refreshAll: () -> () = function() end

local function text(parent: Instance, name: string, value: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = UiStyle.Font
	l.TextScaled = true
	l.Text = value
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = l
	l.Parent = parent
	return l
end

-- Hallazgo nuevo en `pit`: prende el "!" hasta que se abra esa pestaña.
function RelicAlbum.markUnseen(pit: number)
	unseen[pit] = true
	refreshButton()
	refreshAll()
end

local function card(parent: Instance, order: number): (ImageLabel, () -> ())
	local box = UiStyle.image("RowLocked")
	box.Name = "Tarjeta" .. order
	box.LayoutOrder = order
	box.Parent = parent
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icono"
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.fromScale(0.5, 0.06)
	icon.Size = UDim2.fromScale(0.8, 0.42)
	icon.Parent = box
	local silhouette = text(box, "Silueta", "◆", 60)
	silhouette.AnchorPoint = Vector2.new(0.5, 0)
	silhouette.Position = UDim2.fromScale(0.5, 0.08)
	silhouette.Size = UDim2.fromScale(0.8, 0.38)
	local lock = UiStyle.lockIcon()
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.Position = UDim2.fromScale(0.5, 0.27)
	lock.Size = UDim2.fromScale(0.3, 0.18)
	lock.Parent = box
	local name = text(box, "Nombre", "", 18)
	name.Position = UDim2.fromScale(0.05, 0.5)
	name.Size = UDim2.fromScale(0.9, 0.12)
	local rarity = text(box, "Rareza", "", 14)
	rarity.Position = UDim2.fromScale(0.05, 0.62)
	rarity.Size = UDim2.fromScale(0.9, 0.08)
	local lore = text(box, "Historia", "", 13)
	lore.Font = Enum.Font.Gotham
	lore.TextWrapped = true
	lore.TextColor3 = Color3.fromRGB(200, 205, 220)
	lore.Position = UDim2.fromScale(0.06, 0.71)
	lore.Size = UDim2.fromScale(0.88, 0.26)
	return box, function() end
end

function RelicAlbum.start()
	local EquipTitle = Remotes.get("EquipTitle")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Album"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón del HUD, sobre el de teletransportar.
	-- Botón lateral cuadrado (libro), sobre el de teletransportar; insignia "!" si hay algo sin ver.
	local open = UiStyle.sideButton(UiStyle.CollectionIcon, "Álbum", 68)
	open.Name = "Btn_Collection"
	open.AnchorPoint = Vector2.new(1, 0.5)
	open.Position = UDim2.new(1, -36, 0.3, 0)
	local dot = UiStyle.badge()
	dot.Visible = false
	dot.Parent = open
	open.Parent = gui
	SideMenu.add(open, 2)

	-- Ventana.
	local panel = UiStyle.image("ModalWindow")
	panel.Name = "Modal_Collection"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.fromScale(0.7, 0.82)
	panel.Visible = false
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(340, 300)
	limit.MaxSize = Vector2.new(820, 560)
	limit.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.03, 0)
	pad.PaddingRight = UDim.new(0.03, 0)
	pad.PaddingTop = UDim.new(0.03, 0)
	pad.PaddingBottom = UDim.new(0.03, 0)
	pad.Parent = panel
	panel.Parent = gui

	local heading = text(panel, "Titulo", "Álbum de Reliquias", 26)
	heading.Font = UiStyle.TitleFont
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Size = UDim2.fromScale(0.6, 0.09)
	local counter = text(panel, "Contador", "0 / " .. TOTAL, 22)
	counter.TextColor3 = Color3.fromRGB(255, 220, 90)
	counter.AnchorPoint = Vector2.new(1, 0)
	counter.Position = UDim2.fromScale(0.88, 0)
	counter.Size = UDim2.fromScale(0.22, 0.09)
	local close = UiStyle.button("Close", "X")
	close.Name = "Cerrar"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromScale(0.09, 0.09)
	local closeRatio = Instance.new("UIAspectRatioConstraint")
	closeRatio.Parent = close
	close.Parent = panel

	-- Pestañas por páginas de PER_PAGE, con flechas a los lados (caben más pozos en el futuro).
	local arrows: { [number]: ImageButton } = {}
	for side, label in { "<", ">" } do
		local a = UiStyle.button("Tab", label)
		a.Name = if side == 1 then "Anterior" else "Siguiente"
		a.AnchorPoint = Vector2.new(if side == 1 then 0 else 1, 0)
		a.Position = UDim2.fromScale(if side == 1 then 0 else 1, 0.11)
		a.Size = UDim2.fromScale(0.08, 0.09)
		local mark = UiStyle.badge()
		mark.Size = UDim2.fromScale(0.5, 0.5)
		mark.Visible = false
		mark.Parent = a
		a.Parent = panel
		arrows[side] = a
	end
	local tabs = Instance.new("Frame")
	tabs.Name = "Pestanas"
	tabs.Position = UDim2.fromScale(0.09, 0.11)
	tabs.Size = UDim2.fromScale(0.82, 0.09)
	tabs.BackgroundTransparency = 1
	local tabList = Instance.new("UIListLayout")
	tabList.FillDirection = Enum.FillDirection.Horizontal
	tabList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabList.SortOrder = Enum.SortOrder.LayoutOrder
	tabList.Padding = UDim.new(0, 6)
	tabList.Parent = tabs
	tabs.Parent = panel

	local tabButtons: { [number]: ImageButton } = {}
	for i = 1, LEGEND do
		local b = UiStyle.button("Tab", if i == LEGEND then "Leyenda" else "Pozo " .. i)
		b.Name = "Tab" .. i
		b.LayoutOrder = i
		b.Size = UDim2.new(1 / PER_PAGE, -6, 1, -6)
		local mark = text(b, "Aviso", "!", 16)
		mark.TextColor3 = Color3.fromRGB(248, 113, 113)
		mark.AnchorPoint = Vector2.new(1, 0)
		mark.Position = UDim2.fromScale(1, 0)
		mark.Size = UDim2.fromScale(0.2, 0.6)
		mark.Visible = false
		b.Parent = tabs
		tabButtons[i] = b
	end

	-- Tarjetas.
	local grid = Instance.new("Frame")
	grid.Name = "Tarjetas"
	grid.Position = UDim2.fromScale(0, 0.22)
	grid.Size = UDim2.fromScale(1, 0.6)
	grid.BackgroundTransparency = 1
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0.25, -8, 1, 0)
	gridLayout.CellPadding = UDim2.fromOffset(8, 0)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	grid.Parent = panel
	local cards = {}
	for i = 1, 4 do
		cards[i] = (card(grid, i))
	end
	local legendText = text(panel, "LeyendaTexto", "Las 40 reliquias del subsuelo, completas.", 22)
	legendText.Position = UDim2.fromScale(0, 0.22)
	legendText.Size = UDim2.fromScale(1, 0.6)
	legendText.TextColor3 = UiStyle.TitleColor.Leyenda
	legendText.Visible = false

	-- Pie: título del pozo y botón de 3 estados.
	local footer = UiStyle.image("RowUnlocked")
	footer.Name = "Pie"
	footer.Position = UDim2.fromScale(0, 0.85)
	footer.Size = UDim2.fromScale(1, 0.15)
	footer.Parent = panel
	local titleLabel = text(footer, "Titulo", "", 22)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Position = UDim2.fromScale(0.04, 0.15)
	titleLabel.Size = UDim2.fromScale(0.55, 0.7)
	local equip = UiStyle.button("Primary", "Equipar Título")
	equip.Name = "Equipar"
	equip.AnchorPoint = Vector2.new(1, 0.5)
	equip.Position = UDim2.fromScale(0.97, 0.5)
	equip.Size = UDim2.fromScale(0.36, 0.72)
	equip.Parent = footer

	local current = 1
	local page = 1
	local follow = true -- al elegir pestaña, la página salta a la suya; las flechas lo apagan

	-- Pestañas visibles en orden (la Leyenda solo con las 40).
	local function visibleTabs(n: number): { number }
		local list = {}
		for i = 1, LEGEND do
			if i ~= LEGEND or n >= TOTAL then
				table.insert(list, i)
			end
		end
		return list
	end

	local function titleIdFor(tab: number): string
		return if tab == LEGEND then "Title_Legend" else string.format("Title_P%02d", tab)
	end

	local function render()
		local owned = UiStyle.parseRelics(player:GetAttribute("Relics"))
		local count = player:GetAttribute("RelicCount")
		local n = if typeof(count) == "number" then count else 0
		counter.Text = n .. " / " .. TOTAL
		if current == LEGEND and n < TOTAL then
			current = 1
		end
		local shown = visibleTabs(n)
		local pages = math.max(1, math.ceil(#shown / PER_PAGE))
		if follow then
			page = math.ceil((table.find(shown, current) or 1) / PER_PAGE)
		end
		page = math.clamp(page, 1, pages)
		local onPage: { [number]: number } = {}
		for pos, i in shown do
			onPage[i] = math.ceil(pos / PER_PAGE)
		end
		local unseenBefore, unseenAfter = false, false
		for i, b in tabButtons do
			b.Visible = onPage[i] == page
			UiStyle.setKind(b, if i == current then "TabActive" else "Tab")
			local mark = b:FindFirstChild("Aviso")
			if mark and mark:IsA("GuiObject") then
				mark.Visible = unseen[i] == true
			end
			if unseen[i] and onPage[i] then
				unseenBefore = unseenBefore or onPage[i] < page
				unseenAfter = unseenAfter or onPage[i] > page
			end
		end
		for side, a in arrows do
			local can = if side == 1 then page > 1 else page < pages
			a.Visible = pages > 1
			UiStyle.setKind(a, if can then "TabActive" else "Disabled")
			local mark = a:FindFirstChild("Aviso")
			if mark and mark:IsA("GuiObject") then
				mark.Visible = if side == 1 then unseenBefore else unseenAfter
			end
		end

		local list = if current == LEGEND then {} else RelicConfig.ofPit(current)
		grid.Visible = current ~= LEGEND
		legendText.Visible = current == LEGEND
		local complete = current == LEGEND or #list > 0
		for i, box in cards do
			local relic = list[i]
			local found = relic ~= nil and owned[relic.id] == true
			complete = complete and found
			UiStyle.setKind(box, if found then "RowUnlocked" else "RowLocked")
			local icon = box:FindFirstChild("Icono") :: ImageLabel
			local silhouette = box:FindFirstChild("Silueta") :: TextLabel
			local lock = box:FindFirstChild("Candado") :: GuiObject
			local name = box:FindFirstChild("Nombre") :: TextLabel
			local rarity = box:FindFirstChild("Rareza") :: TextLabel
			local lore = box:FindFirstChild("Historia") :: TextLabel
			local hasIcon = relic ~= nil and relic.icon ~= ""
			icon.Image = if hasIcon then relic.icon else ""
			icon.Visible = hasIcon
			icon.ImageColor3 = if found then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			silhouette.Visible = not hasIcon
			silhouette.TextColor3 = if found and relic then UiStyle.RarityColor[relic.rarity] else Color3.fromRGB(15, 17, 25)
			lock.Visible = not found
			if found and relic then
				name.Text = relic.name
				rarity.Text = UiStyle.RarityName[relic.rarity]
				rarity.TextColor3 = UiStyle.RarityColor[relic.rarity]
				lore.Text = relic.lore
			else
				name.Text = "???"
				rarity.Text = "Pozo " .. current
				rarity.TextColor3 = Color3.fromRGB(148, 163, 184)
				lore.Text = ""
			end
		end

		local id = titleIdFor(current)
		local title = RelicConfig.titleById[id]
		titleLabel.Text = if title then "Título: [" .. title.name .. "]" else ""
		titleLabel.TextColor3 = if title then UiStyle.TitleColor[title.style] else Color3.new(1, 1, 1)
		if player:GetAttribute("Title") == id then
			UiStyle.setKind(equip, "Bought")
			UiStyle.setText(equip, "Equipado actualmente")
		elseif complete then
			UiStyle.setKind(equip, "Primary")
			UiStyle.setText(equip, "Equipar Título")
		else
			UiStyle.setKind(equip, "Disabled")
			UiStyle.setText(equip, "Requiere 4/4 Reliquias")
		end
	end

	refreshButton = function()
		dot.Visible = next(unseen) ~= nil
	end
	refreshAll = function()
		if panel.Visible then
			render()
		end
	end

	local function select(tab: number)
		current = tab
		follow = true
		unseen[tab] = nil
		refreshButton()
		render()
	end

	for i, b in tabButtons do
		b.Activated:Connect(function()
			select(i)
		end)
	end
	for side, a in arrows do
		a.Activated:Connect(function()
			follow = false
			page += if side == 1 then -1 else 1
			render()
		end)
	end
	equip.Activated:Connect(function()
		local id = titleIdFor(current)
		-- Pulsar sobre el equipado lo quita.
		EquipTitle:FireServer(if player:GetAttribute("Title") == id then "" else id)
	end)
	open.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			select(current)
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	for _, attr in { "Relics", "RelicCount", "Title" } do
		player:GetAttributeChangedSignal(attr):Connect(refreshAll)
	end
end

return RelicAlbum
