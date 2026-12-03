--!strict
-- Pantalla del jugador: dinero, mochila, capa, botones de teletransporte y avisos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitLayout = require(Shared.PitLayout)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer

local NOTICES: { [string]: string } = {
	BackpackFull = "Mochila llena",
	BottomReached = "Fondo alcanzado",
	Cooldown = "Espera unos segundos para teletransportarte",
	NotEnoughMoney = "No tienes suficiente dinero",
	MaxLevel = "Nivel máximo",
	AlreadyOwned = "Ya tienes ese pico",
	TierTooLow = "Tu pico no puede extraer este mineral. Necesitas Tier %d",
	Sold = "Vendiste por $%d",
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

local function travelButton(name: string, text: string, parent: Instance, order: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.Size = UDim2.fromScale(1, 0.46)
	button.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
	button.BackgroundTransparency = 0.15
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold
	button.Text = text
	button.AutoButtonColor = true
	maxText(button, 20)
	corner(button, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = button
	button.Parent = parent
	return button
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

	-- Botones de teletransporte (a la derecha, por encima del botón de saltar en móvil).
	local travel = Instance.new("Frame")
	travel.Name = "Teletransporte"
	travel.AnchorPoint = Vector2.new(1, 0.5)
	travel.Position = UDim2.fromScale(0.99, 0.4)
	travel.Size = UDim2.fromScale(0.2, 0.2)
	travel.BackgroundTransparency = 1
	local travelList = Instance.new("UIListLayout")
	travelList.SortOrder = Enum.SortOrder.LayoutOrder
	travelList.Padding = UDim.new(0.08, 0)
	travelList.Parent = travel
	local travelSize = Instance.new("UISizeConstraint")
	travelSize.MinSize = Vector2.new(130, 90)
	travelSize.MaxSize = Vector2.new(260, 130)
	travelSize.Parent = travel
	travel.Parent = gui

	local toSpawn = travelButton("AlSpawn", "Al spawn", travel, 1)
	local toDeepest = travelButton("UltimaProfundidad", "A la última profundidad", travel, 2)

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
				showNotice(if amount then string.format(template, amount) else template)
			end
		end
	end)

	-- Espera entre teletransportes (el servidor también la aplica).
	local Travel = Remotes.get("Travel")
	local lastTravel = -math.huge
	local function onTravel(dest: string | number)
		if os.clock() - lastTravel < Config.TeleportCooldown then
			showNotice(NOTICES.Cooldown)
			return
		end
		lastTravel = os.clock()
		Travel:FireServer(dest)
	end
	toSpawn.Activated:Connect(function()
		onTravel("Spawn")
	end)
	toDeepest.Activated:Connect(function()
		onTravel(1) -- temporal: la Tarea 8 reemplaza estos botones
	end)

	local function refreshStats()
		money.Text = "$" .. tostring(player:GetAttribute("Money") or 0)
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
				local ore = Formulas.oreForLayer(1, layer)
				layerLabel.Text = string.format("Capa %d · %s", layer, if ore then ore.name else "")
			end
		else
			layerLabel.Text = "Spawn"
		end
		-- Cuenta atrás de los botones
		local remaining = Config.TeleportCooldown - (os.clock() - lastTravel)
		local waiting = remaining > 0
		toSpawn.Text = if waiting then string.format("Al spawn (%d)", math.ceil(remaining)) else "Al spawn"
		toDeepest.Text = if waiting
			then string.format("A la última profundidad (%d)", math.ceil(remaining))
			else "A la última profundidad"
		toSpawn.BackgroundTransparency = if waiting then 0.6 else 0.15
		toDeepest.BackgroundTransparency = if waiting then 0.6 else 0.15
	end)
end

return Hud
