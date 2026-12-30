--!strict
-- Pantalla del jugador: dinero, mochila, capa, botón de teletransporte y avisos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local CosmeticConfig = require(Shared.CosmeticConfig)
local Celebrations = require(Shared.Celebrations)
local Formulas = require(Shared.Formulas)
local DailyReward = require(Shared.DailyReward)
local PitLayout = require(Shared.PitLayout)
local Remotes = require(Shared.Remotes)
local BoostView = require(script.Parent.BoostView)
local ChestAnim = require(script.Parent.ChestAnim)
local CelebrationEffects = require(script.Parent.CelebrationEffects)
local RescueCelebration = require(script.Parent.RescueCelebration)
local FloatingText = require(script.Parent.FloatingText)
local TravelMenu = require(script.Parent.TravelMenu)
local MusicPlayer = require(script.Parent.MusicPlayer)
local MiningController = require(script.Parent.MiningController)
local SideMenu = require(script.Parent.SideMenu)
local AccessButton = require(script.Parent.AccessButton)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local SellBagButton = require(script.Parent.SellBagButton)
local VetaArt = require(script.Parent.VetaArt)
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
	PickFromPortal = "Te llevas el %s del cofre · Daño %s",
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
	BossFirst = "Primero vence a Brumito",
	BossLocked = "El atajo se abre al vencer a Brumito",
	PetJoined = "¡%s ahora te acompaña!",
	RelicReady = "Ya puedes armar una reliquia",
	PassBought = "¡%s lista!",
}

-- Segundos que dura cada aviso (por defecto 2).
local NOTICE_SECONDS: { [string]: number } = { LoadFailed = 6, PassBought = 3.5, ParkourDone = 4, BossDone = 4, RelicReady = 3.5 }

-- Sonido al vender ("ching").
local SELL_SOUND_ID = "rbxassetid://8807960350"
-- Sonido al teletransportarse ("Roblox_UI_Whoosh_02", sonido oficial de Roblox, 0.5 s).
local TELEPORT_SOUND_ID = "rbxassetid://15675028888"

local CHAT_WIDTH = 483 -- px del chat de Roblox con WidthScale 1, con su margen

local Hud = {}

-- Avisos que van en rojo: algo quedó bloqueado o se puede perder.
local ALERTS: { [string]: boolean } = { BackpackFull = true, LoadFailed = true, SaveFirstFailed = true }
-- Dibujo de cada aviso (por defecto, la lámpara).
local NOTICE_ICON: { [string]: string } = {
	BackpackFull = "ico_backpack",
	NothingToDeposit = "ico_backpack",
	Sold = "ico_money",
	PassBought = "ico_money",
	NotEnoughMoney = "ico_money",
	MaxLevel = "ico_money",
	Cooldown = "ico_portal",
	Busy = "ico_portal",
	NoSlot = "ico_portal",
	PitLocked = "ico_portal",
	PortalFound = "ico_portal",
	PortalUnlocked = "ico_portal",
	NeedPrestiges = "ico_portal",
	StartBought = "ico_portal",
	ChestOpened = "ico_pick",
	PickFromPortal = "ico_pick",
	AlreadyHaveTier = "ico_pick",
	TierTooLow = "ico_pick",
	FinishUpper = "ico_pick",
	BottomReached = "ico_pick",
	VeinClaimed = "ico_pick",
	VeinExpired = "ico_pick",
	PitRegenerated = "ico_pick",
	Prestiged = "ico_crystal",
	PerkBought = "ico_crystal",
	NotEnoughCrystals = "ico_crystal",
	NotReady = "ico_crystal",
	NotAtSpawn = "ico_crystal",
	NeedBottom = "ico_crystal",
	DailyReward = "ico_daily",
	DailyClaimed = "ico_daily",
	BoostChosen = "ico_pick",
	RelicReady = "ico_fragmento",
}

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	-- CoreUISafeInsets: la pantalla empieza debajo de la barra de Roblox (menú y chat).
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	gui.DisplayOrder = -1 -- las ventanas (mejoras, álbum, viajes…) se abren por encima
	-- Los avisos van aparte y por encima de las ventanas: si no, en teléfono quedarían tapados.
	local noticeGui = Instance.new("ScreenGui")
	noticeGui.Name = "HudAvisos"
	noticeGui.ResetOnSpawn = false
	noticeGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	noticeGui.DisplayOrder = 4
	noticeGui.Parent = gui.Parent

	-- Botón que abre el menú de teletransporte; SideMenu lo coloca con los demás accesos.
	local openTravel = AccessButton.new("Teletransportar", "ico_portal", "Teletransportar", "Viajar")
	SideMenu.add(openTravel, 1)
	TravelMenu.start(openTravel)
	MusicPlayer.start()
	MiningController.mountAutoButton()

	-- La vista se arma de nuevo si cambia la pantalla (girar el teléfono, agrandar la ventana).
	local view: any = nil
	local drawNotice: (string, string, boolean) -> ()
	local hideNotice: () -> ()
	local noticePanel: Frame? = nil

	local noticeToken = 0
	local function showNotice(text: string, seconds: number?, code: string?)
		noticeToken += 1
		local token = noticeToken
		local key = code or ""
		drawNotice(text, NOTICE_ICON[key] or "ico_lantern", ALERTS[key] == true)
		task.delay(seconds or 2, function()
			if token == noticeToken then
				hideNotice()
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
			showNotice(NOTICES.LoadFailed, NOTICE_SECONDS.LoadFailed, "LoadFailed")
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
			view:flyCoins()
			FloatingText.screen(view.money, "+" .. Formulas.formatMoney(amount), Color3.fromRGB(255, 220, 90))
		elseif code == "Teleported" then
			teleportSound:Play()
		end
		if (code == "ParkourDone" or code == "BossDone") and typeof(amount) == "number" then
			local info = if typeof(extra) == "table" then extra else {}
			local text = (if code == "BossDone" then "¡Venciste a Brumito! " else "¡Parkour vencido! ") .. Leaderboard.formatValue("Parkour", amount)
			if info.first == true then
				text ..= " · Atajo abierto"
			elseif info.best == true then
				text ..= " · ¡Nuevo récord personal!"
			end
			showNotice(text, NOTICE_SECONDS.ParkourDone)
			return
		end
		if code == "PitRegenerated" and typeof(amount) == "number" then
			showNotice(string.format("¡El Pozo %d está como nuevo!", amount), nil, code)
			return
		end
		if code == "DailyReward" and typeof(amount) == "number" then
			showNotice(string.format("¡Día %d de la racha: +%d Cristales!", amount, DailyReward.reward(amount)), nil, code)
			return
		end
		if code == "BoostChosen" then
			-- "Pico afilado I: +10 % de daño". El servidor manda el id y el nivel.
			local boost = Boosts.byId[amount :: any]
			if boost and typeof(extra) == "number" then
				showNotice(string.format("%s %s: %s", boost.name, BoostView.roman(extra), Boosts.describe(boost.id, extra)[1]), 3, code)
			end
			return
		end
		if code == "ChestOpened" then
			local def = if typeof(amount) == "number" then Config.Tiers[amount] else nil
			if def then
				showNotice(string.format(NOTICES.ChestOpened, def.name, Formulas.formatMult(def.powerMult)), nil, code)
			end
			if typeof(extra) == "Instance" and extra:IsA("BasePart") then
				ChestAnim.playReward(extra)
			end
			return
		end
		if code == "PickFromPortal" then
			local def = if typeof(amount) == "number" then Config.Tiers[amount] else nil
			if def then
				local text = string.format(NOTICES.PickFromPortal, def.name, Formulas.formatMult(def.powerMult))
				-- Después del aviso de pozo desbloqueado, para que no lo tape.
				task.delay(2.2, showNotice, text, 3.5, code)
			end
			return
		end
		if code == "TierTooLow" and typeof(amount) == "number" then
			local def = Config.Tiers[amount]
			local chestPit = Formulas.chestPitFor(amount)
			if def and chestPit then
				showNotice(string.format("Necesitas el %s: búscalo en el cofre del fondo del Pozo %d", def.name, chestPit), nil, code)
				return
			end
		end
		if code == "CosmeticBought" or code == "CosmeticUnlocked" or code == "PetJoined" then
			-- El servidor manda el id de la pieza; el aviso lleva su nombre.
			local id: any = amount
			local item = if typeof(id) == "string" then CosmeticConfig.byId[id] else nil
			if item and not RescueCelebration.forPet(id) then -- esa mascota se presenta en su ventana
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
					showNotice(string.format(template, name), nil, code)
				end
			else
				if code == "Sold" and amount then
					showNotice(string.format(template, Formulas.formatMoney(amount)), nil, code)
				else
					showNotice(if amount then string.format(template, amount) else template, NOTICE_SECONDS[code], code)
				end
			end
		end
	end)

	-- Dónde está el jugador: spawn, superficie (0), capa 1-30 o sala del fondo (más de 30).
	local lastLayer = 0
	local function readPlace(): HudView.Place
		if not player:GetAttribute("InPit") then
			return { pit = nil, layer = 0 }
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			lastLayer = math.clamp(PitLayout.layerAtY(root.Position.Y - 3.5), 0, Config.Pit.Layers + 1)
		end
		return { pit = player:GetAttribute("Pit") or 1, layer = lastLayer }
	end

	local shown: HudView.Place = readPlace()
	local function refreshPlace()
		local place = readPlace()
		if place.pit ~= shown.pit then
			SideMenu.setAccent(VetaArt.accent(place.pit))
		end
		shown = place
		view.setPlace(place)
	end

	local function refreshStats()
		view.setMoney(player:GetAttribute("Money") or 0)
		view.setCrystals(player:GetAttribute("Crystals") or 0)
		view.setBag(player:GetAttribute("BackpackUsed") or 0, player:GetAttribute("BackpackCapacity") or 0)
		if player:GetAttribute("SaveDisabled") == true then
			showLoadFailed()
		end
	end

	-- En computadora, el dinero y el medidor van a la izquierda: el chat baja a la esquina de abajo
	-- y el medidor se ajusta al alto que queda libre.
	local chat = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	local metrics = HudScreen.current()
	local function fitChat()
		if metrics.compact then
			return
		end
		local bottom = gui.AbsoluteSize.Y
		if chat and chat.Enabled and chat.AbsoluteSize.Y > 0 then -- mide 0 mientras nadie lo ha abierto
			bottom = math.min(bottom, chat.AbsolutePosition.Y)
		end
		view:fitShaft(bottom, metrics.scale)
	end

	HudScreen.onChange(function(new)
		metrics = new
		if view then
			view:destroy()
		end
		if noticePanel then
			noticePanel:Destroy()
		end
		view = HudView.new(gui, new)
		SellBagButton.mount(view.root, view.bag, new)
		drawNotice, hideNotice, noticePanel = HudView.notice(noticeGui, new)
		if chat then
			chat.VerticalAlignment = if new.compact then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
			-- En ventanas angostas se estrecha para no meterse debajo de la mochila.
			local free = workspace.CurrentCamera.ViewportSize.X / 2 - HudView.BagWidth / 2 * new.scale - 24
			chat.WidthScale = if new.compact then 1 else math.clamp(free / CHAT_WIDTH, 0.5, 1)
		end
		refreshStats()
		view.setPlace(readPlace())
		fitChat()
	end)
	SideMenu.setAccent(VetaArt.accent(shown.pit))
	if chat then
		chat:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitChat)
		chat:GetPropertyChangedSignal("AbsolutePosition"):Connect(fitChat)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitChat)
	player.AttributeChanged:Connect(refreshStats)

	RunService.Heartbeat:Connect(function()
		local place = readPlace()
		if place.pit ~= shown.pit or place.layer ~= shown.layer then
			refreshPlace()
		end
	end)
end

return Hud
