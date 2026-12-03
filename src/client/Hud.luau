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

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function maxText(parent: Instance, size: number)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = parent
end

local function textLabel(name: string, parent: Instance, order: number, width: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = order
	label.Size = UDim2.fromScale(width, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	maxText(label, 26)
	label.Parent = parent
	return label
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
	stats.Size = UDim2.fromScale(0.5, 0.07)
	stats.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	stats.BackgroundTransparency = 0.35
	corner(stats, 10)
	local statsPad = Instance.new("UIPadding")
	statsPad.PaddingLeft = UDim.new(0.02, 0)
	statsPad.PaddingRight = UDim.new(0.02, 0)
	statsPad.PaddingTop = UDim.new(0.12, 0)
	statsPad.PaddingBottom = UDim.new(0.12, 0)
	statsPad.Parent = stats
	local statsList = Instance.new("UIListLayout")
	statsList.FillDirection = Enum.FillDirection.Horizontal
	statsList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	statsList.SortOrder = Enum.SortOrder.LayoutOrder
	statsList.Padding = UDim.new(0.02, 0)
	statsList.Parent = stats
	local statsSize = Instance.new("UISizeConstraint")
	statsSize.MinSize = Vector2.new(320, 32)
	statsSize.MaxSize = Vector2.new(640, 52)
	statsSize.Parent = stats
	stats.Parent = gui

	local money = textLabel("Dinero", stats, 1, 0.24)
	money.TextColor3 = Color3.fromRGB(255, 220, 90)
	local backpack = textLabel("Mochila", stats, 2, 0.36)
	local layerLabel = textLabel("Capa", stats, 3, 0.36)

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
	local notice = Instance.new("TextLabel")
	notice.Name = "Aviso"
	notice.AnchorPoint = Vector2.new(0.5, 0)
	notice.Position = UDim2.fromScale(0.5, 0.11)
	notice.Size = UDim2.fromScale(0.45, 0.07)
	notice.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	notice.BackgroundTransparency = 0.25
	notice.TextColor3 = Color3.new(1, 1, 1)
	notice.TextScaled = true
	notice.Font = Enum.Font.GothamBold
	notice.Visible = false
	corner(notice, 8)
	local noticeSize = Instance.new("UISizeConstraint")
	noticeSize.MinSize = Vector2.new(220, 30)
	noticeSize.MaxSize = Vector2.new(520, 56)
	noticeSize.Parent = notice
	notice.Parent = gui

	local noticeToken = 0
	local function showNotice(text: string)
		noticeToken += 1
		local token = noticeToken
		notice.Text = text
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
		backpack.TextColor3 = if used >= capacity and capacity > 0 then Color3.fromRGB(255, 90, 90) else Color3.new(1, 1, 1)
	end
	player.AttributeChanged:Connect(refreshStats)
	refreshStats()

	RunService.Heartbeat:Connect(function()
		-- Capa actual
		if player:GetAttribute("InPit") then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local layer = math.clamp(PitLayout.layerAtY(root.Position.Y - 3.5), 1, Config.Pit.Layers)
				local pit = player:GetAttribute("Pit") or 1
				local ore = Formulas.oreForLayer(pit, layer)
				layerLabel.Text = string.format("Pozo %d · Capa %d · %s", pit, layer, if ore then ore.name else "")
			end
		else
			layerLabel.Text = "Spawn"
		end
	end)
end

return Hud
