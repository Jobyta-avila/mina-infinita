--!strict
-- Pantalla del jugador: dinero, mochila, capa, botón de teletransporte y avisos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CosmeticConfig = require(Shared.CosmeticConfig)
local Celebrations = require(Shared.Celebrations)
local Formulas = require(Shared.Formulas)
local DailyReward = require(Shared.DailyReward)
local PitLayout = require(Shared.PitLayout)
local Remotes = require(Shared.Remotes)
local ChestEffects = require(script.Parent.ChestEffects)
local CelebrationEffects = require(script.Parent.CelebrationEffects)
local FloatingText = require(script.Parent.FloatingText)
local TravelMenu = require(script.Parent.TravelMenu)
local MusicPlayer = require(script.Parent.MusicPlayer)
local MiningController = require(script.Parent.MiningController)
local UiStyle = require(Shared.UiStyle)
local SideMenu = require(script.Parent.SideMenu)
local Leaderboard = require(script.Parent.Leaderboard)

local player = Players.LocalPlayer

local NOTICES: { [string]: string } = {
	BackpackFull = "Mochila llena",
	VeinClaimed = "¡Veta sobrecargada! +%d",
	VeinExpired = "La veta se apagó",
	FinishUpper = "Termina las capas de arriba primero",
	BottomReached = "Fondo alcanzado",
	Cooldown = "Espera unos segundos para teletransportarte",
	NotEnoughMoney = "No tienes suficiente dinero",
	NeedPrestiges = "Necesitas %d prestigios para abrir este portal",
	MaxLevel = "Nivel máximo",
	ChestOpened = "¡%s! Daño %s",
	AlreadyClaimed = "Ya abriste este cofre en esta ronda",
	AlreadyHaveTier = "Ya tienes este pico",
	TooFar = "Acércate al cofre",
	TierTooLow = "Tu pico no puede extraer este mineral. Necesitas Tier %d",
	Sold = "Vendiste por %s",
	PitLocked = "Ese pozo está bloqueado",
	PortalFound = "Encontraste el portal %s", -- Formulas.toPit: "a la Cámara Áurea", "al Núcleo Volcánico"
	PortalUnlocked = "¡Desbloqueaste %s!", -- Formulas.pitWithArticle
	NoSlot = "Todos los pozos están ocupados, prueba en un momento",
	Busy = "Espera a que termine el viaje",
	Prestiged = "¡Prestigio! +%d Cristales",
	PerkBought = "Mejora permanente comprada",
	MonumentDone = "¡Monumento terminado! (Pozo %d)",
	NothingToDeposit = "No llevas minerales de esta receta",
	LampBought = "Lámpara de minero comprada",
	AlreadyOwned = "Ya tienes la lámpara",
	TestModeOn = "Modo prueba activado: no se guarda nada",
	TestModeOff = "Modo prueba desactivado: todo volvió a como estaba",
	NotOn = "El modo prueba está apagado",
	AlreadyOn = "El modo prueba ya está activado",
	Loading = "Espera a que cargue tu progreso",
	DailyClaimed = "Ya reclamaste el premio de hoy. ¡Vuelve mañana!",
	SaveFirstFailed = "No se pudo guardar tu progreso; el modo prueba sigue apagado",
	NotReady = "Llega a la Caverna Cristalina para prestigiar",
	NotAtSpawn = "Vuelve al spawn para prestigiar",
	NeedBottom = "Llega al fondo del Pozo %d para prestigiar",
	StartBought = "¡Ahora empiezas en el Pozo %d!",
	CosmeticBought = "¡Compraste %s!",
	CosmeticUnlocked = "¡Desbloqueaste %s! Póntela en el stand de skins",
	NotReached = "Primero llega a ese pozo jugando",
	NotEnoughCrystals = "No tienes suficientes Cristales",
	UnknownPerk = "Esa mejora no existe",
	LoadFailed = "No se pudo cargar tu progreso. Esta partida no se guardará.",
	ParkourFirst = "Primero vence el parkour de esta sala",
	ParkourLocked = "El atajo se abre al vencer el parkour",
	ParkourInvalid = "Ese intento no cuenta",
}

-- Segundos que dura cada aviso (por defecto 2).
local NOTICE_SECONDS: { [string]: number } = { LoadFailed = 6, ParkourDone = 4 }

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
	label.TextScaled = true
	UiStyle.outline(label, 2)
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

	-- Ícono cuadrado a la izquierda de la cápsula; el texto empieza justo después.
	local function withIcon(panel: ImageLabel, label: TextLabel, icon: GuiObject)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0.02, 0.5)
		icon.Size = UDim2.fromScale(0.86, 0.86)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.ZIndex = 2
		icon.Parent = panel
		local pad = label:FindFirstChildOfClass("UIPadding")
		local function fit()
			if pad then
				pad.PaddingLeft = UDim.new(0, icon.AbsoluteSize.X + 4)
			end
		end
		panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
	end
	local function iconImage(id: string): ImageLabel
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Image = id
		icon.ScaleType = Enum.ScaleType.Fit
		return icon
	end

	local moneyPanel, money = hudPanel("Dinero", stats, 1, 0.19)
	money.TextColor3 = Color3.fromRGB(255, 220, 90)
	withIcon(moneyPanel, money, iconImage(UiStyle.Icons.Coin))
	-- Cristales: ícono (o 💎) a la izquierda y la cantidad a la derecha.
	local crystalPanel, crystals = hudPanel("Cristales", stats, 2, 0.15)
	crystals.TextColor3 = Color3.fromRGB(200, 150, 255)
	withIcon(crystalPanel, crystals, UiStyle.crystalIcon())
	local backpackPanel, backpack = hudPanel("Mochila", stats, 3, 0.29)
	local layerPanel, layerLabel = hudPanel("Capa", stats, 4, 0.29)
	withIcon(backpackPanel, backpack, iconImage(UiStyle.Icons.Backpack))
	withIcon(layerPanel, layerLabel, iconImage(UiStyle.Icons.Pin))

	-- Barra de mochila bajo el texto: el relleno crece con lo que llevas.
	backpack.Size = UDim2.fromScale(1, 0.58)
	local barBg = UiStyle.image("BarBg")
	barBg.Name = "Barra"
	barBg.AnchorPoint = Vector2.new(1, 1)
	barBg.Position = UDim2.fromScale(0.94, 0.86)
	barBg.Size = UDim2.fromScale(0.68, 0.26) -- a la derecha del ícono de la mochila
	barBg.Parent = backpackPanel
	local barFill = UiStyle.image("BarFill")
	barFill.Name = "Relleno"
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.Visible = false
	barFill.Parent = barBg

	-- Botón que abre el menú de teletransporte (a la derecha, por encima del botón de saltar en móvil).
	-- Botón lateral cuadrado con portal; el texto va debajo.
	local openTravel = UiStyle.sideButton(UiStyle.Icons.SideTravel, "Teletransportar", 68)
	openTravel.Name = "Teletransportar"
	openTravel.AnchorPoint = Vector2.new(1, 0.5)
	openTravel.Position = UDim2.new(1, -36, 0.5, 0)
	openTravel.Parent = gui
	SideMenu.add(openTravel, 1)
	TravelMenu.start(openTravel)
	MusicPlayer.start(gui)
	MiningController.mountAutoButton(gui)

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
	noticeText.Font = UiStyle.Font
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
	local function showNotice(text: string, seconds: number?)
		noticeToken += 1
		local token = noticeToken
		noticeText.Text = text
		notice.Visible = true
		task.delay(seconds or 2, function()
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

	-- El aviso de carga fallida puede llegar antes de que el cliente escuche: también sale al ver SaveDisabled. Solo una vez.
	local loadFailedShown = false
	local function showLoadFailed()
		if not loadFailedShown then
			loadFailedShown = true
			showNotice(NOTICES.LoadFailed, NOTICE_SECONDS.LoadFailed)
		end
	end

	Remotes.get("Notify").OnClientEvent:Connect(function(code: string, amount: number?, extra: any?)
		if code == "LoadFailed" then
			showLoadFailed()
			return
		end
		-- Los momentos grandes (prestigio, pozo, portal, monumento) se celebran además del aviso.
		local style = Celebrations.styleFor(code, amount, extra)
		if style then
			task.spawn(CelebrationEffects.play, style)
		end
		if code == "Sold" and typeof(amount) == "number" and amount > 0 then
			sellSound:Play()
			FloatingText.screen(moneyPanel, "+" .. Formulas.formatMoney(amount), Color3.fromRGB(255, 220, 90))
		elseif code == "Teleported" then
			teleportSound:Play()
		end
		if code == "ParkourDone" and typeof(amount) == "number" then
			local info = if typeof(extra) == "table" then extra else {}
			local text = "¡Parkour vencido! " .. Leaderboard.formatValue("Parkour", amount)
			if info.first == true then
				text ..= " · Atajo abierto"
			elseif info.best == true then
				text ..= " · ¡Nuevo récord personal!"
			end
			showNotice(text, NOTICE_SECONDS.ParkourDone)
			return
		end
		if code == "PitRegenerated" and typeof(amount) == "number" then
			showNotice(string.format("¡El Pozo %d está como nuevo!", amount))
			return
		end
		if code == "DailyReward" and typeof(amount) == "number" then
			showNotice(string.format("¡Día %d de la racha: +%d Cristales!", amount, DailyReward.reward(amount)))
			return
		end
		if code == "ChestOpened" then
			local def = if typeof(amount) == "number" then Config.Tiers[amount] else nil
			if def then
				showNotice(string.format(NOTICES.ChestOpened, def.name, Formulas.formatMult(def.powerMult)))
			end
			if typeof(extra) == "Instance" and extra:IsA("BasePart") then
				ChestEffects.play(extra)
			end
			return
		end
		if code == "TierTooLow" and typeof(amount) == "number" then
			local def = Config.Tiers[amount]
			local chestPit = Formulas.chestPitFor(amount)
			if def and chestPit then
				showNotice(string.format("Necesitas el %s: búscalo en el cofre del fondo del Pozo %d", def.name, chestPit))
				return
			end
		end
		if code == "CosmeticBought" or code == "CosmeticUnlocked" then
			-- El servidor manda el id de la pieza; el aviso lleva su nombre.
			local id: any = amount
			local item = if typeof(id) == "string" then CosmeticConfig.byId[id] else nil
			if item then
				showNotice(string.format(NOTICES[code], item.name))
			end
			return
		end
		local template = NOTICES[code]
		if template then
			if code == "PortalFound" or code == "PortalUnlocked" then
				local def = if typeof(amount) == "number" then Config.Pits[amount] else nil
				if def then
					local name = if code == "PortalFound" then Formulas.toPit(amount :: number) else Formulas.pitWithArticle(amount :: number)
					showNotice(string.format(template, name))
				end
			else
				if code == "Sold" and amount then
					showNotice(string.format(template, Formulas.formatMoney(amount)))
				else
					showNotice(if amount then string.format(template, amount) else template, NOTICE_SECONDS[code])
				end
			end
		end
	end)

	local function refreshStats()
		money.Text = Formulas.formatMoney(player:GetAttribute("Money") or 0)
		crystals.Text = tostring(player:GetAttribute("Crystals") or 0)
		if player:GetAttribute("SaveDisabled") == true then
			showLoadFailed()
		end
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
					if rawLayer > Config.Pit.Layers then
						layerLabel.Text = string.format("Pozo %d · Sala del fondo", pit)
					else
						local ore = Formulas.oreForLayer(pit, rawLayer)
						layerLabel.Text = string.format("Pozo %d · Capa %d · %s", pit, rawLayer, if ore then ore.name else "")
					end
				end
			end
		else
			layerLabel.Text = "Spawn"
		end
	end)
end

return Hud
