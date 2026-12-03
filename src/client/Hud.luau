--!strict
-- Pantalla del jugador: dinero, mochila, capa, botón de teletransporte y avisos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitLayout = require(Shared.PitLayout)
local Remotes = require(Shared.Remotes)
local TravelMenu = require(script.Parent.TravelMenu)
local UiStyle = require(Shared.UiStyle)

local player = Players.LocalPlayer

local NOTICES: { [string]: string } = {
	BackpackFull = "Mochila llena",
	BottomReached = "Fondo alcanzado",
	Cooldown = "Espera unos segundos para teletransportarte",
	NotEnoughMoney = "No tienes suficiente dinero",
	MaxLevel = "Nivel máximo",
	AlreadyOwned = "Ya tienes ese pico",
	TierTooLow = "Tu pico no puede extraer este mineral. Necesitas Tier %d",
	Sold = "Vendiste por %s",
	PitLocked = "Ese pozo está bloqueado",
	PortalFound = "Encontraste el portal a la %s",
	PortalUnlocked = "¡Desbloqueaste la %s!",
	NoSlot = "Todos los pozos están ocupados, prueba en un momento",
}

-- Sonido al vender ("ching").
local SELL_SOUND_ID = "rbxassetid://8807960350"
-- Sonido al teletransportarse ("Roblox_UI_Whoosh_02", sonido oficial de Roblox, 0.5 s).
local TELEPORT_SOUND_ID = "rbxassetid://15675028888"

local Hud = {}

local function maxText(parent: Instance, size: number)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = parent
end

-- Panel con imagen y un texto encima. Devuelve el panel y el texto.
local function hudPanel(name: string, parent: Instance, order: number, width: number): (ImageLabel, TextLabel)
	local panel = UiStyle.image("PanelHUD")
	panel.Name = name
	panel.LayoutOrder = order
	panel.Size = UDim2.fromScale(width, 1)
	panel.Parent = parent
	local label = Instance.new("TextLabel")
	label.Name = "Texto"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	maxText(label, 26)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = label
	label.Parent = panel
	return panel, label
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	-- CoreUISafeInsets: la pantalla empieza debajo de la barra de Roblox (menú y chat).
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Barra de estado (arriba al centro, horizontal).
	local stats = Instance.new("Frame")
	stats.Name = "Estado"
	stats.AnchorPoint = Vector2.new(0.5, 0)
	stats.Position = UDim2.fromScale(0.5, 0.01)
	stats.Size = UDim2.fromScale(0.6, 0.1)
	stats.BackgroundTransparency = 1
	local statsList = Instance.new("UIListLayout")
	statsList.FillDirection = Enum.FillDirection.Horizontal
	statsList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	statsList.SortOrder = Enum.SortOrder.LayoutOrder
	statsList.Padding = UDim.new(0.02, 0)
	statsList.Parent = stats
	local statsSize = Instance.new("UISizeConstraint")
	statsSize.MinSize = Vector2.new(360, 48)
	statsSize.MaxSize = Vector2.new(720, 68)
	statsSize.Parent = stats
	stats.Parent = gui

	local _, money = hudPanel("Dinero", stats, 1, 0.24)
	money.TextColor3 = Color3.fromRGB(255, 220, 90)
	local backpackPanel, backpack = hudPanel("Mochila", stats, 2, 0.36)
	local _, layerLabel = hudPanel("Capa", stats, 3, 0.36)

	-- Barra de mochila bajo el texto: el relleno crece con lo que llevas.
	backpack.Size = UDim2.fromScale(1, 0.58)
	local barBg = UiStyle.image("BarBg")
	barBg.Name = "Barra"
	barBg.AnchorPoint = Vector2.new(0.5, 1)
	barBg.Position = UDim2.fromScale(0.5, 0.92)
	barBg.Size = UDim2.fromScale(0.86, 0.3)
	barBg.Parent = backpackPanel
	local barFill = UiStyle.image("BarFill")
	barFill.Name = "Relleno"
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.Visible = false
	barFill.Parent = barBg

	-- Botón que abre el menú de teletransporte (a la derecha, por encima del botón de saltar en móvil).
	local openTravel = UiStyle.button("Primary", "Teletransportar")
	openTravel.Name = "Teletransportar"
	openTravel.AnchorPoint = Vector2.new(1, 0.5)
	openTravel.Position = UDim2.fromScale(0.99, 0.4)
	openTravel.Size = UDim2.fromScale(0.2, 0.1)
	local travelSize = Instance.new("UISizeConstraint")
	travelSize.MinSize = Vector2.new(130, 40)
	travelSize.MaxSize = Vector2.new(260, 56)
	travelSize.Parent = openTravel
	openTravel.Parent = gui
	TravelMenu.start(openTravel)

	-- Aviso central.
	local notice = UiStyle.image("BannerWarning")
	notice.Name = "Aviso"
	notice.AnchorPoint = Vector2.new(0.5, 0)
	notice.Position = UDim2.fromScale(0.5, 0.11)
	notice.Size = UDim2.fromScale(0.45, 0.07)
	notice.Visible = false
	local noticeSize = Instance.new("UISizeConstraint")
	noticeSize.MinSize = Vector2.new(220, 30)
	noticeSize.MaxSize = Vector2.new(520, 56)
	noticeSize.Parent = notice
	local noticeText = Instance.new("TextLabel")
	noticeText.Name = "Texto"
	noticeText.Size = UDim2.fromScale(1, 1)
	noticeText.BackgroundTransparency = 1
	noticeText.TextColor3 = Color3.new(1, 1, 1)
	noticeText.TextScaled = true
	noticeText.Font = Enum.Font.GothamBold
	maxText(noticeText, 24)
	local noticePad = Instance.new("UIPadding")
	noticePad.PaddingLeft = UDim.new(0.05, 0)
	noticePad.PaddingRight = UDim.new(0.05, 0)
	noticePad.PaddingTop = UDim.new(0.12, 0)
	noticePad.PaddingBottom = UDim.new(0.12, 0)
	noticePad.Parent = noticeText
	noticeText.Parent = notice
	notice.Parent = gui

	local noticeToken = 0
	local function showNotice(text: string)
		noticeToken += 1
		local token = noticeToken
		noticeText.Text = text
		notice.Visible = true
		task.delay(2, function()
			if token == noticeToken then
				notice.Visible = false
			end
		end)
	end

	-- Sonido de venta: de interfaz (no en 3D), cargado desde el principio.
	local sellSound = Instance.new("Sound")
	sellSound.Name = "Venta"
	sellSound.SoundId = SELL_SOUND_ID
	sellSound.Volume = 0.7
	sellSound.Parent = SoundService
	local teleportSound = Instance.new("Sound")
	teleportSound.Name = "Teletransporte"
	teleportSound.SoundId = TELEPORT_SOUND_ID
	teleportSound.Volume = 0.6
	teleportSound.Parent = SoundService

	Remotes.get("Notify").OnClientEvent:Connect(function(code: string, amount: number?)
		if code == "Sold" and typeof(amount) == "number" and amount > 0 then
			sellSound:Play()
		elseif code == "Teleported" then
			teleportSound:Play()
		end
		local template = NOTICES[code]
		if template then
			if code == "PortalFound" or code == "PortalUnlocked" then
				local def = if typeof(amount) == "number" then Config.Pits[amount] else nil
				if def then
					showNotice(string.format(template, def.name))
				end
			else
				if code == "Sold" and amount then
					showNotice(string.format(template, Formulas.formatMoney(amount)))
				else
					showNotice(if amount then string.format(template, amount) else template)
				end
			end
		end
	end)

	local function refreshStats()
		money.Text = Formulas.formatMoney(player:GetAttribute("Money") or 0)
		local used = player:GetAttribute("BackpackUsed") or 0
		local capacity = player:GetAttribute("BackpackCapacity") or 0
		backpack.Text = string.format("Mochila: %d / %d", used, capacity)
		local isFull = used >= capacity and capacity > 0
		backpack.TextColor3 = if isFull then Color3.fromRGB(255, 90, 90) else Color3.new(1, 1, 1)
		UiStyle.setKind(backpackPanel, if isFull then "PanelHUDAlert" else "PanelHUD")
		UiStyle.setKind(barFill, if isFull then "BarFillFull" else "BarFill")
		local ratio = if capacity > 0 then math.clamp(used / capacity, 0, 1) else 0
		barFill.Size = UDim2.fromScale(ratio, 1)
		barFill.Visible = used > 0
	end
	player.AttributeChanged:Connect(refreshStats)
	refreshStats()

	RunService.Heartbeat:Connect(function()
		-- Capa actual
		if player:GetAttribute("InPit") then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local rawLayer = PitLayout.layerAtY(root.Position.Y - 3.5)
				local pit = player:GetAttribute("Pit") or 1
				if rawLayer < 1 then
					layerLabel.Text = string.format("Pozo %d · Superficie", pit)
				else
					local layer = math.min(rawLayer, Config.Pit.Layers)
					local ore = Formulas.oreForLayer(pit, layer)
					layerLabel.Text = string.format("Pozo %d · Capa %d · %s", pit, layer, if ore then ore.name else "")
				end
			end
		else
			layerLabel.Text = "Spawn"
		end
	end)
end

return Hud
