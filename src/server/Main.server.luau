--!strict
-- Punto de entrada del servidor.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Las pruebas corren antes de conectar los eventos de jugadores.
if RunService:IsStudio() then
	local tests = ServerStorage:FindFirstChild("Tests")
	local runner = tests and tests:FindFirstChild("RunAll")
	if runner and runner:IsA("ModuleScript") then
		(require(runner) :: any).run()
	end
end

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local PlayerState = require(script.Parent.PlayerState)
local Kit = require(script.Parent.Kit)
local PitService = require(script.Parent.PitService)
local ParkourService = require(script.Parent.ParkourService)
local ParkourRun = require(script.Parent.ParkourRun)
local BossService = require(script.Parent.BossService)
local PitLayout = require(ReplicatedStorage.Shared.PitLayout)
local MiningService = require(script.Parent.MiningService)
local SpecialBlocks = require(script.Parent.SpecialBlocks)
local Excavation = require(script.Parent.Excavation)
local Rescue = require(script.Parent.MoleRescue)
local ShopService = require(script.Parent.ShopService)
local FeedbackService = require(script.Parent.FeedbackService)
local AchievementService = require(script.Parent.AchievementService)
local Prompts = require(script.Parent.Prompts)
local BenchService = require(script.Parent.BenchService)
local TravelService = require(script.Parent.TravelService)
local PortalService = require(script.Parent.PortalService)
local ChestService = require(script.Parent.ChestService)
local PrestigeService = require(script.Parent.PrestigeService)
local DailyService = require(script.Parent.DailyService)
local SaveService = require(script.Parent.SaveService)
local AdminService = require(script.Parent.AdminService)
local RelicService = require(script.Parent.RelicService)
local TitleService = require(script.Parent.TitleService)
local VeinService = require(script.Parent.VeinService)
local BoostService = require(script.Parent.BoostService)
local MineEventService = require(script.Parent.MineEventService)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local MineEvents = require(ReplicatedStorage.Shared.MineEvents)
local BossConfig = require(ReplicatedStorage.Shared.BossConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local RelicConfig = require(ReplicatedStorage.Shared.RelicConfig)
local MuseumConfig = require(ReplicatedStorage.Shared.MuseumConfig)
local MuseumService = require(script.Parent.MuseumService)
local MuseumStation = require(script.Parent.MuseumStation)
local StandSigns = require(script.Parent.StandSigns)
local CosmeticService = require(script.Parent.CosmeticService)
local ExpressService = require(script.Parent.ExpressService)
local PassService = require(script.Parent.PassService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local CosmeticConfig = require(ReplicatedStorage.Shared.CosmeticConfig)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local PassConfig = require(ReplicatedStorage.Shared.PassConfig)
local MarketplaceService = game:GetService("MarketplaceService")
local BadgeService = game:GetService("BadgeService")
local Analytics = require(script.Parent.Analytics)
local TxShop = Enum.AnalyticsEconomyTransactionType.Shop
local TxGameplay = Enum.AnalyticsEconomyTransactionType.Gameplay

for _, name in { "HitBlock", "Travel", "BuyUpgrade", "BuyLamp", "ToggleLamp", "Notify", "Prestige", "BuyPerk", "RelicFound", "MythicAnnounce", "EquipTitle", "DepositMuseum", "EquipCosmetic", "OreMined", "ToggleMusic", "Landing", "Achievement", "BuildRelic", "SellBag", "PassOffer" } do
	Remotes.get(name)
end

local Notify = Remotes.get("Notify")
local RelicFound = Remotes.get("RelicFound")
local MythicAnnounce = Remotes.get("MythicAnnounce")
local OreMined = Remotes.get("OreMined")
local AchievementRemote = Remotes.get("Achievement")
local relicRng = Random.new()

local models = ServerStorage:FindFirstChild("Modelos")
local chestModel = models and models:FindFirstChild("Prop_Chest")
if chestModel and chestModel:IsA("Model") and not ReplicatedStorage:FindFirstChild("BuriedArt") then
	local art = chestModel:Clone()
	art.Name = "BuriedArt"
	art.Parent = ReplicatedStorage
end

-- Premio de Excavation ya sumado al estado: se registra y se avisa al jugador.
local function announce(player: Player, state: PlayerState.State, pay: Excavation.Pay?, pos: Vector3?)
	Analytics.quickPaid(player, state, pay)
	if pay and (pay.completed > 0 or pay.chest) then
		Notify:FireClient(player,"QuickReward",pay,pos)
	end
end

-- Entrega a Roblox los emblemas ganados que falten, sin frenar nada. En Studio no: ahí Roblox no los da de verdad.
local function deliverAchievements(player: Player, state: PlayerState.State)
	if RunService:IsStudio() then
		return
	end
	task.spawn(AchievementService.deliver, state, function(badgeId: number): boolean
		if player.Parent ~= Players then
			return false -- se fue: se reintenta la próxima vez que entre
		end
		-- Da false (o error) si ya lo tenía: entonces también cuenta como entregado.
		local ok, given = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, badgeId)
		return (ok and given) or BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
end

-- El jugador acaba de lograr algo que da emblema. Se puede llamar siempre: solo la primera vez hace algo.
local function achieve(player: Player, state: PlayerState.State, id: string)
	if AchievementService.earn(state, id) then
		Analytics.achievement(player, state, id, false)
		AchievementRemote:FireClient(player, { id })
		deliverAchievements(player, state)
	end
end

-- Lo que sigue a vender la mochila, en el puesto o, con el pase, desde el pozo (express).
local function afterSale(player: Player, state: PlayerState.State, earned: number, express: boolean)
	Analytics.sold(player, state, earned, express)
	if earned > 0 then
		announce(player, state, Excavation.action(state, "sold"), nil)
		achieve(player, state, "Inicio_Venta")
	end
	PlayerState.publish(player, state)
	Notify:FireClient(player, "Sold", earned)
end

-- Una Veta Sobrecargada se agotó sin romperse: aviso solo a su dueño.
VeinService.onExpired = function(userId: number)
	local owner = Players:GetPlayerByUserId(userId)
	if owner then
		Notify:FireClient(owner, "VeinExpired")
		local state = PlayerState.get(owner)
		if state then
			Analytics.vein(owner, state, "Agotada")
		end
	end
end

-- Eventos en la mina: lo que lleva el jugador, para su letrero.
local function publishMineEvent(player: Player, state: PlayerState.State)
	player:SetAttribute("MineEvent", MineEvents.encode(MineEventService.progress(state)))
end

-- Golpe pedido por el cliente: el servidor valida distancia, dueño y ritmo.
Remotes.get("HitBlock").OnServerEvent:Connect(function(player: Player, block: any)
	local state = PlayerState.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not state or not root or not root:IsA("BasePart") then
		return
	end
	if typeof(block) ~= "Instance" or not block:IsA("BasePart") then
		return
	end
	if (block.Position - root.Position).Magnitude > Config.Reach then
		return
	end
	local layer = block:GetAttribute("Layer")
	-- Se leen antes: applyHit destruye el bloque al romperlo.
	local oreId, position = block:GetAttribute("Ore"), block.Position
	local buried = block:GetAttribute("Buried") == true
	local marked = block:GetAttribute("MoleRock") == true
	local moleBefore = state.moleProgress
	local report: SpecialBlocks.Report = {hits={}}
	local result, portalOpened, veinUnits = MiningService.applyHit(state, block, os.clock(), report)
	if result == "Rejected" then
		return
	elseif result == "TooDeep" then
		Notify:FireClient(player, "FinishUpper")
		return
	end
	local prize: MineEventService.Prize? = report.event
	if prize then
		publishMineEvent(player, state)
		if prize.money > 0 then
			Analytics.moneyIn(player, state, prize.money, TxGameplay, "Geoda")
		end
	end
	if result == "Broken" then
		Analytics.specialPaid(player, state, report) -- antes de Excavation, que suma lo suyo al saldo
		announce(player, state, Excavation.mined(state,position,oreId,buried,1+#report.hits,report.kind~=nil), position)
		if Rescue.mined(state,position,marked,1+#report.hits) then
			Notify:FireClient(player,"MoleFreed",state.equippedPet=="Pet_Mole",position)
		end
	elseif result == "Hit" then
		Excavation.reveal(state,position)
	end
	PlayerState.publish(player, state)
	Analytics.hitBlock(player, state, result == "Broken")
	-- Solo si el mineral entró en la mochila: el cliente muestra "+1 <mineral>".
	if result == "Broken" then
		OreMined:FireClient(player, oreId, position, math.max(veinUnits, if prize then prize.units else 1) + #report.hits, report.wave, if report.kind then report else nil)
		Analytics.afterBreak(player, state, report.kind ~= nil, moleBefore)
		achieve(player, state, "Inicio_Mineral")
	end
	if report.offer then
		Notify:FireClient(player, "BoostOffered", report.offer)
	end
	-- Veta Sobrecargada rota a tiempo: aviso con las unidades que entraron.
	if veinUnits > 0 then
		Notify:FireClient(player, "VeinClaimed", veinUnits)
		Analytics.vein(player, state, "Rota")
	end
	-- Cualquier bloque roto tira reliquia en el pozo donde está el jugador (el azar es del servidor).
	if (result == "Broken" or result == "BrokenNoOre") and state.pit then
		for _ = 1, 1 + #report.hits do
			local relicId, newTitles = RelicService.onBlockBroken(state, state.pit, relicRng:NextNumber())
			if relicId then
				Analytics.relicFound(player, state, relicId)
				if player.Parent then
					RelicFound:FireClient(player, relicId, newTitles)
				end
				local relic = RelicConfig.byId[relicId]
				if relic and relic.rarity == "Mitica" then
					MythicAnnounce:FireAllClients(player.DisplayName, relicId)
				end
				TitleService.apply(player, state) -- RelicCount y la lista de reliquias cambian siempre
			end
		end
		-- Fragmentos: después de la suerte, que puede cambiar cuáles faltan.
		local gained, canBuild = RelicService.addBlocks(state, state.pit, 1 + #report.hits)
		PlayerState.publishFragments(player, state)
		if prize then
			gained += prize.fragments
			canBuild = canBuild or prize.canBuild
			if prize.kind == "Geodas" then
				Notify:FireClient(player, "Geode", prize.money, position)
			end
		end
		if gained > 0 then
			Notify:FireClient(player, "Fragment", gained, position)
		end
		if canBuild then
			Notify:FireClient(player, "RelicReady", state.pit)
		end
	end
	if result == "BrokenNoOre" then
		local def = Config.Pits[state.pit]
		Notify:FireClient(player, "TierTooLow", if def then def.minTier else nil)
	end
	if (result == "Broken" or result == "BrokenNoOre") and layer == Config.Pit.Layers then
		local def = Config.Pits[state.pit]
		if def and def.portalTo then
			-- Solo cuando el portal se crea de verdad, no en cada bloque de la capa.
			if portalOpened then
				Notify:FireClient(player, "PortalFound", def.portalTo)
			end
		else
			Notify:FireClient(player, "BottomReached")
		end
	end
	-- Avisa al intentar picar con la mochila llena y también en el golpe que la llena.
	local backpack = state.backpack
	if result == "BackpackFull" or (result == "Broken" and backpack.used >= backpack.capacity) then
		Notify:FireClient(player, "BackpackFull")
	end
end)

-- Ayuda elegida en la ventana de potenciadores, o "Despues" al cerrarla sin elegir.
Remotes.get("ChooseBoost").OnServerEvent:Connect(function(player: Player, id: any, index: any)
	local state = PlayerState.get(player)
	local pit = state and state.pit
	if not state or not pit then
		return
	end
	if id == "Despues" then
		if BoostService.later(state, index) then
			Analytics.boostLater(player, state, pit, index)
		end
		return
	end
	if not BoostService.choose(state, id, index) then
		return
	end
	Analytics.boost(player, state, id, pit, index)
	PlayerState.publish(player, state)
	Notify:FireClient(player, "BoostChosen", id, Boosts.level(state.boosts[pit], id))
	if state.boostOffer[pit] then
		Notify:FireClient(player, "BoostOffered", state.boostOffer[pit])
	end
end)

-- Compra de mejoras pedida desde el menú del cliente. Con `max == true` compra todos los niveles que alcance el dinero;
-- cualquier otro valor compra un solo nivel.
Remotes.get("BuyUpgrade").OnServerEvent:Connect(function(player: Player, stat: any, max: any)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local ok, reason
	local moneyBefore = state.money
	if max == true then
		ok, reason = ShopService.buyUpgradeMax(state, stat)
	else
		ok, reason = ShopService.buyUpgrade(state, stat)
	end
	if ok then
		Analytics.moneyOut(player, state, moneyBefore - state.money, TxShop, "Mejora_" .. tostring(stat))
		Analytics.onboard(player, state, Analytics.Step.FirstUpgrade)
		announce(player, state, Excavation.action(state,"upgrade"),nil)
		PlayerState.publish(player, state)
		Notify:FireClient(player, "Upgraded", stat)
		achieve(player, state, "Inicio_Mejora")
	else
		Notify:FireClient(player, reason)
	end
end)

-- Compra de la lámpara de minero desde el menú de mejoras: una vez por ronda, va a la mano izquierda.
Remotes.get("BuyLamp").OnServerEvent:Connect(function(player: Player)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local moneyBefore = state.money
	local ok, reason = ShopService.buyLamp(state)
	if ok then
		Analytics.moneyOut(player, state, moneyBefore - state.money, TxShop, "Lampara")
		PlayerState.publish(player, state)
		if player.Character then
			Kit.attachLamp(player.Character)
		end
		Notify:FireClient(player, "LampBought")
	else
		Notify:FireClient(player, reason)
	end
end)

-- Casilla de la lámpara: la saca (true) o la guarda (false). Sin aviso: el cambio se ve en la mano.
Remotes.get("ToggleLamp").OnServerEvent:Connect(function(player: Player, on: any)
	local state = PlayerState.get(player)
	if not state or not ShopService.toggleLamp(state, on) then
		return
	end
	PlayerState.publish(player, state)
	local character = player.Character
	if character then
		if state.lampOn then
			Kit.attachLamp(character)
		else
			Kit.removeLamp(character)
		end
	end
end)

-- Stand de skins: pone en el personaje lo que lleva puesto (si lo tiene).
local function applyCosmetics(player: Player, state: PlayerState.State)
	if player.Character then
		CosmeticService.apply(player.Character, CosmeticService.worn(state))
	end
end

-- Avisa por cada pieza que el jugador tiene ahora y no tenía en `before`.
local function notifyNewCosmetics(player: Player, before: { [string]: boolean }, state: PlayerState.State)
	for _, id in Cosmetics.newlyOwned(before, CosmeticService.owned(state)) do
		Notify:FireClient(player, "CosmeticUnlocked", id)
	end
end

-- Prestigio pedido desde el panel del altar: el servidor decide si se puede y cuántos Cristales da.
Remotes.get("Prestige").OnServerEvent:Connect(function(player: Player)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local ownedBefore = CosmeticService.owned(state)
	local moneyBefore, pitBefore = state.money, state.unlockedPit
	local gained, reason = PrestigeService.prestige(state)
	if gained then
		Analytics.prestiged(player, state, moneyBefore, pitBefore, gained)
		notifyNewCosmetics(player, ownedBefore, state) -- la mochila de explorador, al primer prestigio
		Kit.swap(player, state.tier)
		if player.Character then
			Kit.removeLamp(player.Character) -- la lámpara es de la ronda
		end
		PlayerState.publish(player, state)
		Notify:FireClient(player, "Prestiged", gained)
	elseif reason == "NeedBottom" then
		Notify:FireClient(player, reason, state.unlockedPit)
	else
		Notify:FireClient(player, reason)
	end
end)

-- Compra de una mejora permanente con Cristales, o del desbloqueo siguiente ("StartPit").
Remotes.get("BuyPerk").OnServerEvent:Connect(function(player: Player, perk: any)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local crystalsBefore = state.crystals
	if perk == "StartPit" then
		local bought, why = PrestigeService.buyStart(state)
		if bought then
			Analytics.crystalsOut(player, state, crystalsBefore - state.crystals, TxShop, "Inicio_Pozo" .. state.startPit)
			PlayerState.publish(player, state)
			Notify:FireClient(player, "StartBought", state.startPit)
		else
			Notify:FireClient(player, why)
		end
		return
	end
	local ok, reason = PrestigeService.buyPerk(state, perk)
	if ok then
		Analytics.crystalsOut(player, state, crystalsBefore - state.crystals, TxShop, "Perk_" .. tostring(perk))
		PlayerState.publish(player, state)
		Notify:FireClient(player, "PerkBought", perk)
	else
		Notify:FireClient(player, reason)
	end
end)

-- Regenerar un pozo desde el menú de Mejoras. Una vez cada 0.5 s por jugador. Quien está dentro vuelve a la capa 1.
local lastRegen: { [Player]: number } = {}
Remotes.get("RegenPit").OnServerEvent:Connect(function(player: Player, pit: any)
	local state = PlayerState.get(player)
	local now = os.clock()
	if not state or now - (lastRegen[player] or -math.huge) < 0.5 then
		return
	end
	lastRegen[player] = now
	local ok, result = TravelService.regenerate(state, pit)
	if not ok then
		Notify:FireClient(player, result)
		return
	end
	Analytics.moneyOut(player, state, result, TxGameplay, "Regenerar_Pozo" .. tostring(pit))
	if state.pit == pit then
		TravelService.toPit(player, state, pit, 1)
	end
	PlayerState.publish(player, state)
	Notify:FireClient(player, "PitRegenerated", pit)
end)
Players.PlayerRemoving:Connect(function(player: Player)
	lastRegen[player] = nil
end)

-- Recompensa diaria: el día lo decide el reloj del servidor. El cliente recibe el día de la racha reclamado.
Remotes.get("ClaimDaily").OnServerEvent:Connect(function(player: Player)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local crystalsBefore = state.crystals
	local ok, result = DailyService.claim(state, os.time())
	if ok then
		Analytics.crystalsIn(player, state, state.crystals - crystalsBefore, Enum.AnalyticsEconomyTransactionType.TimedReward, "Diaria_Dia" .. tostring(result))
		PlayerState.publish(player, state)
		Notify:FireClient(player, "DailyReward", result)
	else
		Notify:FireClient(player, result)
	end
end)

-- Equipar o quitar ("") un título ganado, desde el álbum. Una vez cada 0.5 s por jugador.
local lastEquip: { [Player]: number } = {}
Remotes.get("EquipTitle").OnServerEvent:Connect(function(player: Player, titleId: any)
	local state = PlayerState.get(player)
	local now = os.clock()
	if not state or now - (lastEquip[player] or -math.huge) < 0.5 then
		return
	end
	lastEquip[player] = now
	if TitleService.equip(state, titleId) then
		TitleService.apply(player, state)
	end
end)

-- Armar una reliquia con fragmentos, desde el Álbum. La reliquia llega al cliente como atributo (Relics); el evento
-- lleva los títulos que complete. El tercer dato dice que se armó: no es un hallazgo.
Remotes.get("BuildRelic").OnServerEvent:Connect(function(player: Player, relicId: any)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local ok, newTitles = RelicService.build(state, relicId)
	if not ok then
		return
	end
	Analytics.relicFound(player, state, relicId, true)
	PlayerState.publishFragments(player, state)
	TitleService.apply(player, state)
	RelicFound:FireClient(player, relicId, newTitles, true)
end)

-- Depositar en un monumento todo lo compatible de la mochila. Una vez cada 0.5 s por jugador.
local lastDeposit: { [Player]: number } = {}
Remotes.get("DepositMuseum").OnServerEvent:Connect(function(player: Player, monId: any)
	local state = PlayerState.get(player)
	local now = os.clock()
	if not state or now - (lastDeposit[player] or -math.huge) < 0.5 then
		return
	end
	lastDeposit[player] = now
	local moved, done = MuseumService.deposit(state, monId)
	if not moved then
		return
	end
	if not next(moved) then
		Notify:FireClient(player, "NothingToDeposit")
		return
	end
	local units = 0
	for _, n in moved do
		units += n
	end
	Analytics.museumDeposit(player, state, monId, units, done)
	PlayerState.publish(player, state)
	MuseumService.apply(player, state)
	if done then
		Notify:FireClient(player, "MonumentDone", MuseumConfig.byId[monId].pit)
	end
end)

-- Equipar o quitar ("") una pieza del stand. Una vez cada 0.5 s por jugador.
local lastCosmetic: { [Player]: number } = {}
Remotes.get("EquipCosmetic").OnServerEvent:Connect(function(player: Player, slot: any, id: any)
	local state = PlayerState.get(player)
	local now = os.clock()
	if not state or not (state.saveEnabled or state.loadFailed) or now - (lastCosmetic[player] or -math.huge) < 0.5 then
		return
	end
	lastCosmetic[player] = now
	if CosmeticService.equip(state, slot, id) then
		Analytics.cosmeticEquipped(player, state, slot, id)
		applyCosmetics(player, state)
		PlayerState.publish(player, state)
	end
end)

-- Compra de un pase del stand: se anota, se equipa y se avisa.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
	local state = PlayerState.get(player)
	if not purchased or not state then
		return
	end
	local id = CosmeticService.grantPass(state, passId)
	if id then
		CosmeticService.equip(state, CosmeticConfig.byId[id].slot, id)
		applyCosmetics(player, state)
		PlayerState.publish(player, state)
		Notify:FireClient(player, "CosmeticBought", id)
		return
	end
	local pass = PassService.confirm(state, passId, function(id: number): boolean
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	if pass and PlayerState.get(player) == state then
		Analytics.passOffer(player, state, "bought")
		PlayerState.publish(player, state)
		Notify:FireClient(player, "PassBought", PassConfig[pass].name)
	end
end)

-- Botón "Vender" del pozo (pase Venta Express). El cliente solo pide: aquí se decide si se puede y cuánto se cobra.
Remotes.get("SellBag").OnServerEvent:Connect(function(player: Player)
	local state = PlayerState.get(player)
	local earned = if state then ExpressService.sell(state, os.clock()) else nil
	if state and earned then
		afterSale(player, state, earned, true)
	end
end)

-- El cliente avisa que vio la oferta del pase o abrió la compra: cada cosa cuenta una vez por sesión.
local offerSent: { [Player]: { [string]: boolean } } = {}
Remotes.get("PassOffer").OnServerEvent:Connect(function(player: Player, action: any)
	local state = PlayerState.get(player)
	if not state or (action ~= "shown" and action ~= "open") then
		return
	end
	local sent = offerSent[player] or {}
	offerSent[player] = sent
	if not sent[action] then
		sent[action] = true
		Analytics.passOffer(player, state, action)
	end
end)

-- Botón "Música": apaga o prende música y ambiente; se recuerda entre partidas.
local lastMusic: { [Player]: number } = {}
Remotes.get("ToggleMusic").OnServerEvent:Connect(function(player: Player)
	local state = PlayerState.get(player)
	local now = os.clock()
	if not state or now - (lastMusic[player] or -math.huge) < 0.5 then
		return
	end
	lastMusic[player] = now
	state.musicMuted = not state.musicMuted
	state.permDirty = true
	PlayerState.publish(player, state)
end)

-- Pedir opinión: el cliente avisa que vio la tarjeta o qué botón tocó. La ventana la pone Roblox.
local feedbackSent: { [Player]: { [string]: boolean } } = {}
Remotes.get("Feedback").OnServerEvent:Connect(function(player: Player, action: any)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	local sent = feedbackSent[player] or {}
	feedbackSent[player] = sent
	if FeedbackService.record(state, sent, action) then
		Analytics.feedback(player, state, action)
		PlayerState.publish(player, state)
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	feedbackSent[player] = nil
	offerSent[player] = nil
	lastEquip[player] = nil
	lastMusic[player] = nil
	lastDeposit[player] = nil
	lastCosmetic[player] = nil
end)

-- Teletransporte del HUD: "Spawn" o un número de pozo, con espera entre usos.
Remotes.get("Travel").OnServerEvent:Connect(function(player: Player, dest: any)
	local state = PlayerState.get(player)
	if not state then
		return
	end
	if dest ~= "Spawn" and not TravelService.canEnter(state, dest) then
		Notify:FireClient(player, "PitLocked") -- antes de la espera: un pedido malo no la gasta
		return
	end
	local now = os.clock()
	if not TravelService.canTravel(state, now) then
		Notify:FireClient(player, "Cooldown")
		return
	end
	state.lastTravel = now
	local result = if dest == "Spawn"
		then TravelService.toSpawn(player, state)
		else TravelService.toDeepest(player, state, dest :: number)
	if result == "NoSlot" then
		Notify:FireClient(player, "NoSlot")
	elseif result == "Ok" then
		Notify:FireClient(player, "Teleported")
		if dest ~= "Spawn" then
			Analytics.enteredMine(player, state)
			achieve(player, state, "Inicio_Mina")
		end
		if dest ~= "Spawn" and not Formulas.canExtract(state.tier, dest :: number) then
			Notify:FireClient(player, "TierTooLow", Config.Pits[dest :: number].minTier)
		end
	end
end)

ParkourService.start() -- mueve las plataformas móviles de los espacios armados

BenchService.start()
Prompts.setup({
	BenchSeat = BenchService.sit,
	MineEntrance = function(player: Player)
		local state = PlayerState.get(player)
		if not state then
			return
		end
		local result = TravelService.enterMine(player, state)
		if result == "NoSlot" then
			Notify:FireClient(player, "NoSlot")
		elseif result == "Ok" then
			Notify:FireClient(player, "Teleported")
			Analytics.enteredMine(player, state)
			achieve(player, state, "Inicio_Mina")
		end
	end,
	Portal = function(player: Player, portal: BasePart)
		local state = PlayerState.get(player)
		if not state then
			return
		end
		-- Doble toque o lag: el segundo toque no pasa mientras el viaje sigue en curso.
		if state.travelling then
			return
		end
		local ownedBefore = CosmeticService.owned(state)
		local result = PortalService.use(state, portal)
		if result == "Unlocked" then
			notifyNewCosmetics(player, ownedBefore, state) -- la corona, al abrir el Pozo 10
			Analytics.portalUnlocked(player, state, state.unlockedPit)
		end
		if result == "NeedPrestiges" then
			local to = portal:GetAttribute("PortalTo") :: number
			Notify:FireClient(player, "NeedPrestiges", Config.Pits[to].minPrestiges)
			return
		elseif result == "ParkourFirst" or result == "BossFirst" then
			Notify:FireClient(player, result)
			return
		elseif result == "Rejected" then
			return
		end
		local to = portal:GetAttribute("PortalTo") :: number
		-- Antes del viaje: si no hay lugar en el otro pozo, el portal ya quedó abierto y el pico también es suyo.
		local pick = ChestService.collectAtPortal(state, to - 1)
		if pick then
			PlayerState.publish(player, state)
			Kit.swap(player, pick)
			if state.slot and state.pit == to - 1 then
				PitService.markChestOpen(state.slot)
			end
		end
		local travel = TravelService.toPlatform(player, state, to)
		if travel == "NoSlot" then
			Notify:FireClient(player, "NoSlot")
		elseif travel == "Ok" then
			Notify:FireClient(player, "Teleported")
			if result == "Unlocked" then
				Notify:FireClient(player, "PortalUnlocked", to)
			end
			if not Formulas.canExtract(state.tier, to) then
				Notify:FireClient(player, "TierTooLow", Config.Pits[to].minTier)
			end
		end
		if pick then
			Notify:FireClient(player, "PickFromPortal", pick)
		end
	end,
	TreasureChest = function(player: Player, part: BasePart)
		local state = PlayerState.get(player)
		local root = if player.Character then player.Character:FindFirstChild("HumanoidRootPart") else nil
		if not state or not root or not root:IsA("BasePart") then
			return
		end
		local ok, reason = ChestService.claim(state, part, root.Position)
		if ok then
			Analytics.chestOpened(player, state, state.pit or 0, state.tier)
			PlayerState.publish(player, state)
			Kit.swap(player, state.tier)
			PitService.markChestOpen(state.slot :: number)
			Notify:FireClient(player, "ChestOpened", state.tier, part)
		elseif reason ~= nil and reason ~= "Rejected" then
			Notify:FireClient(player, reason)
		end
	end,
	ParkourShortcut = function(player: Player, part: BasePart)
		local state = PlayerState.get(player)
		local character = player.Character
		if not state or not character or state.travelling then
			return
		end
		local target, why = ParkourService.shortcutTarget(state, part)
		if target then
			local run = ParkourService.runFor(state.slot :: number)
			if run then
				ParkourRun.reset(run) -- el atajo no es un intento
			end
			character:PivotTo(CFrame.new(target))
		elseif why == "Locked" then
			Notify:FireClient(player, if BossConfig.forPit(state.pit) then "BossLocked" else "ParkourLocked")
		end
	end,
	ParkourRestart = function(player: Player, part: BasePart)
		local state = PlayerState.get(player)
		local character = player.Character
		local slot = state and state.slot
		if not state or not slot or not character or state.travelling then
			return
		end
		if part:GetAttribute("Owner") ~= state.userId or ParkourService.pitOf(slot) ~= state.pit then
			return
		end
		local run = ParkourService.runFor(slot)
		if run then
			ParkourRun.reset(run)
		end
		character:PivotTo(PitLayout.startFacing(slot, state.pit :: number))
	end,
	PrestigeAltar = function() end, -- el panel se abre en el cliente
	SkinStand = function() end, -- el panel se abre en el cliente
	MuseumWorkshop = function() end, -- el taller se abre en el cliente
	SellPoint = function(player: Player)
		local state = PlayerState.get(player)
		if state then
			afterSale(player, state, ShopService.sell(state), false)
		end
	end,
})

-- Parkour: cada SampleSeconds mira dónde está cada jugador dentro de su caverna y alimenta su intento.
-- El intento vive con el espacio armado (ParkourService.runFor): si el espacio se rearma, el viejo desaparece.
local parkourSeen: { [Player]: ParkourRun.Run } = {} -- intento que se le tomó la última vez

local function sampleParkour(player: Player, now: number)
	local state = PlayerState.get(player)
	local slot = state and state.slot
	local run = slot and ParkourService.runFor(slot)
	local pit = state and state.pit
	-- Salió del pozo o cambió de pozo a mitad de un intento: no cuenta y no se avisa.
	local previous = parkourSeen[player]
	if previous and (previous ~= run or pit == nil or (slot and ParkourService.pitOf(slot) ~= pit)) then
		if previous.phase == "Running" then
			ParkourRun.reset(previous)
		end
		parkourSeen[player] = nil
	end
	if not state or not slot or not run or not pit or ParkourService.pitOf(slot) ~= pit or state.travelling then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	parkourSeen[player] = run
	local event, value = ParkourRun.sample(run, root.Position, now)
	if event == "Started" then
		Notify:FireClient(player, "ParkourStarted", pit)
	elseif event == "Fell" then
		character:PivotTo(CFrame.new(PitLayout.startStand(slot)))
		ParkourRun.respawned(run, now)
		Analytics.parkourFall(player, state, pit)
	elseif event == "Lost" then
		character:PivotTo(CFrame.new(PitLayout.startStand(slot)))
		ParkourRun.respawned(run, now)
	elseif event == "Finished" and value then
		local first, best = ParkourService.record(state, pit, value)
		if first == nil then
			Notify:FireClient(player, "ParkourInvalid") -- todavía carga el guardado: no se puede anotar
			return
		end
		Notify:FireClient(player, "ParkourDone", value, { first = first, best = best, bestMs = state.parkour[pit] })
		Analytics.parkourDone(player, state, pit, value, first)
		PlayerState.publish(player, state)
	elseif event == "Invalid" then
		Notify:FireClient(player, "ParkourInvalid")
	end
	-- La plataforma que acaba de pisar, si es de las que desaparecen, se va.
	local course = ParkourService.courseOf(slot)
	local index = run.nextGate - 1
	if run.phase == "Running" and course and index >= 1 and course.platforms[index] and course.platforms[index].kind == "Vanishing" then
		ParkourService.touchVanishing(slot, index)
	end
end

task.spawn(function()
	while true do
		task.wait(Config.Parkour.SampleSeconds)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local ok, err = pcall(sampleParkour, player, now)
			if not ok then
				warn("Parkour: " .. tostring(err))
			end
		end
	end
end)

-- Eventos en la mina: todos a la vez, cada quien en su pozo.
-- En la caverna del fondo (parkour, jefe, cofre) y mientras elige una ayuda no se le interrumpe.
local function eventHold(player: Player, state: PlayerState.State, pit: number): boolean
	local offer = state.boostOffer[pit]
	if state.travelling or (offer and state.boostLater[pit] ~= offer) or not state.slot or not PitService.topOpenLayer(state.slot) then
		return true
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return not root or not root:IsA("BasePart") or PitLayout.layerAtY(root.Position.Y - 3.5) > Config.Pit.Layers
end

task.spawn(function()
	while true do
		task.wait(0.25)
		local t = MineEvents.now()
		local quiet = MineEvents.at(t) == nil
		for _, player in Players:GetPlayers() do
			local state = PlayerState.get(player)
			if not state then
				continue
			end
			local ok, err = pcall(function()
				local hold = not quiet and state.pit ~= nil and eventHold(player, state, state.pit)
				local ended = MineEventService.step(state, t, hold)
				if ended then
					Analytics.mineEvent(player, state, ended)
				end
				player:SetAttribute("MineEventHold", hold)
				publishMineEvent(player, state)
			end)
			if not ok then
				warn("Evento de la mina: " .. tostring(err))
			end
		end
	end
end)

-- Embudo "Llegada": dos veces por segundo mira dónde están los jugadores nuevos, hasta su primera venta.
local function mineEntrance(): Vector3?
	for _, part in CollectionService:GetTagged("MineEntrance") do
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
			return part.Position
		end
	end
	return nil
end

task.spawn(function()
	local reach = Prompts.distanceFor("MineEntrance")
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local state = PlayerState.get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if state and root and root:IsA("BasePart") and Analytics.arrivalPending(player) then
				Analytics.sampleArrival(player, state, root.Position, mineEntrance(), reach)
			end
		end
	end
end)

-- Jefes: lo que se gana al vencerlos. El tiempo abre el cofre, el portal y el atajo (PlayerState.passed).
local BOSS_PET: { [number]: string } = { [5] = "Pet_MiniBrumito" }

BossService.init({
	woke = Analytics.bossStart,
	retry = Analytics.bossRetry,
	won = function(player: Player, state: PlayerState.State, pit: number, ms: number)
		local ownedBefore = CosmeticService.owned(state)
		local first, best = ParkourService.record(state, pit, ms)
		if first == nil then
			return -- no pasa: sin guardado cargado no despierta
		end
		Notify:FireClient(player, "BossDone", ms, { first = first, best = best, bestMs = state.boss[pit] })
		Analytics.bossDone(player, state, pit, ms, first)
		local pet = BOSS_PET[pit]
		local isNew = pet ~= nil and not ownedBefore[pet]
		local worn = isNew and CosmeticService.wearNewPet(state, pet)
		PlayerState.publish(player, state)
		if isNew then
			task.delay(4, function() -- después del aviso de la victoria
				if player.Parent then
					Notify:FireClient(player, if worn then "PetJoined" else "CosmeticUnlocked", pet)
				end
			end)
		end
	end,
})

-- Las caídas del parkour se mandan juntas cada 30 s.
task.spawn(function()
	while true do
		task.wait(30)
		Analytics.flushFalls()
	end
end)

-- El almacén real se crea una sola vez; en Studio sin acceso a la API falla y nadie guarda.
local okStore, permStore = pcall(DataStoreService.GetDataStore, DataStoreService, Config.Save.StoreName)
local store: any = if okStore then permStore else nil

-- Guardados en curso (salida, autoguardado y cierre): el cierre del servidor espera a que lleguen a cero.
-- Si llega un guardado para un jugador que ya está guardando, SaveService lo junta con el que corre;
-- ese guardado en curso sigue contado aquí, así que el cierre también espera a la repetición.
local savesInFlight = 0

-- Otro servidor tomó el perfil (bloqueo de sesión): aquí ya no se guarda, así que el jugador sale.
local function kickIfLost(state: PlayerState.State)
	if state.sessionLost then
		local player = Players:GetPlayerByUserId(state.userId)
		if player then
			player:Kick("Tu partida se abrió en otro servidor. Vuelve a entrar.")
		end
	end
end

-- Guarda si hay cambios; si no, solo renueva la marca de sesión. Con release la suelta (el jugador
-- se va). En modo prueba nunca se escriben datos: solo se renueva o se suelta la marca.
local function trackedSave(state: PlayerState.State, release: boolean?): boolean
	savesInFlight += 1
	local ok, saved
	if state.testMode or not (release or SaveService.pending(state)) then
		ok, saved = pcall(SaveService.touch, store, state, release)
	else
		ok, saved = pcall(SaveService.save, store, state, nil, release)
	end
	-- Se resta justo después del pcall, antes de mirar el resultado: aunque save lance un error,
	-- el contador siempre baja y BindToClose no se queda esperando hasta el límite.
	savesInFlight -= 1
	kickIfLost(state)
	return ok and saved == true
end

-- Pone en el jugador el pico de su tier y la lámpara si la lleva en la mano.
local function refreshKit(player: Player, state: PlayerState.State)
	Kit.swap(player, state.tier)
	local character = player.Character
	if character then
		if state.hasLamp and state.lampOn then
			Kit.attachLamp(character)
		else
			Kit.removeLamp(character)
		end
	end
end

-- Menú de admin (modo prueba): el remote solo existe en Studio, así que no hay nada que usar en el juego publicado.
if RunService:IsStudio() then

	Remotes.get("Admin").OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		local state = PlayerState.get(player)
		if not state then
			return
		end
		if action == "Toggle" then
			local turningOn = not state.testMode
			-- Lo real sin guardar se guarda antes: si se cierra Play con el modo prendido, no se pierde.
			-- Si ese guardado falla, no se prende: los cambios reales quedarían solo en la copia.
			if turningOn and store and state.saveEnabled and SaveService.pending(state) and not state.travelling then
				if not trackedSave(state) then
					Notify:FireClient(player, "SaveFirstFailed")
					return
				end
			end
			local ok, reason
			local ownedBefore = CosmeticService.owned(state)
			if turningOn then
				ok, reason = AdminService.enable(state)
			else
				ok, reason = AdminService.disable(state)
			end
			if not ok then
				Notify:FireClient(player, reason)
				return
			end
			-- Al spawn y sin pozo armado: el próximo se arma con las profundidades nuevas.
			TravelService.toSpawn(player, state)
			if state.slot then
				PitService.clear(state.slot)
			end
			refreshKit(player, state)
			TitleService.apply(player, state) -- al apagar vuelven las reliquias y el título de antes
			applyCosmetics(player, state) -- al apagar vuelve lo puesto de antes
			PlayerState.publish(player, state)
			Notify:FireClient(player, if turningOn then "TestModeOn" else "TestModeOff")
			if turningOn then
				notifyNewCosmetics(player, ownedBefore, state)
			end
		elseif action == "NextDay" or action == "Crystals" then
			local ok, reason = if action == "NextDay" then AdminService.nextDay(state) else AdminService.addCrystals(state)
			if ok then
				PlayerState.publish(player, state)
			else
				Notify:FireClient(player, reason)
			end
		elseif action == "Money" then
			local ok, reason = AdminService.addMoney(state)
			if ok then
				PlayerState.publish(player, state)
			else
				Notify:FireClient(player, reason)
			end
		elseif action == "Boss" then
			if not state.testMode then
				Notify:FireClient(player, "NotOn")
				return
			end
			if arg ~= 1 and arg ~= 2 and arg ~= 3 then
				return
			end
			local result = BossService.test(player, state, 5, arg)
			if result ~= "Ok" then
				Notify:FireClient(player, result)
			end
		elseif action == "Bottom" then
			if not state.testMode then
				Notify:FireClient(player, "NotOn")
				return
			end
			if not table.find(AdminService.playablePits(), arg) then
				return
			end
			local now = os.clock()
			if not TravelService.canTravel(state, now) then
				Notify:FireClient(player, "Cooldown")
				return
			end
			state.lastTravel = now
			local result = TravelService.toRoom(player, state, arg :: number)
			if result == "NoSlot" or result == "Busy" then
				Notify:FireClient(player, result)
			end
		end
	end)
end

local function onCharacterAdded(player: Player, character: Model)
	local state = PlayerState.get(player)
	Kit.give(player, if state then state.tier else 1)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		-- Morir cuenta como salir: el pozo queda como estaba.
		humanoid.Died:Connect(function()
			local state = PlayerState.get(player)
			if state then
				TravelService.leavePit(player, state)
			end
		end)
	end
	if state then
		task.spawn(function()
			character:WaitForChild("Head", 10)
			if character.Parent and PlayerState.get(player) == state then
				TitleService.apply(player, state)
				applyCosmetics(player, state)
			end
		end)
	end
	if state and state.hasLamp and state.lampOn then
		-- La mano llega con el resto del cuerpo; R15 trae LeftHand y R6 Left Arm.
		local waited = 0
		while not (character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")) and waited < 10 do
			waited += task.wait(0.1)
		end
		if character.Parent and state.hasLamp and state.lampOn then
			Kit.attachLamp(character)
		end
	end
end

local function onPlayerAdded(player: Player)
	local state = PlayerState.new(player.UserId)
	state.slot = PitService.allocateSlot(player.UserId)
	if state.slot == nil then
		-- Se le asigna uno al entrar a la mina cuando otro jugador libere el suyo.
		warn("No quedan espacios de pozo libres para " .. player.Name)
	end
	PlayerState.register(player, state)
	PlayerState.publish(player, state)

	-- La carga corre en su propio hilo para no frenar el resto de la entrada.
	task.spawn(function()
		local loaded = false
		if store then
			loaded = SaveService.loadInto(store, state)
		else
			state.loadFailed = true
			state.saveEnabled = false
		end
		if PlayerState.get(player) ~= state then
			-- Se fue mientras cargaba: la carga tomó la marca de sesión y nadie más la soltaría.
			if loaded then
				trackedSave(state, true)
			end
			return
		end
		if not loaded then
			Notify:FireClient(player, "LoadFailed")
		elseif state.tier > 1 or state.hasLamp then
			-- El pico y la lámpara de la ronda guardada (o del pozo de inicio), si el personaje salió antes de cargar.
			refreshKit(player, state)
		end
		PlayerState.publish(player, state)
		TitleService.apply(player, state)
		MuseumService.apply(player, state)
		Analytics.join(player, state)

		-- Emblemas: el de entrar y los que la partida guardada ya demuestra, en un solo aviso. Sin partida cargada, ninguno.
		local achieved = AchievementService.catchUp(state)
		for _, id in achieved do
			Analytics.achievement(player, state, id, id ~= "Inicio_Entrar")
		end
		if #achieved > 0 then
			AchievementRemote:FireClient(player, achieved)
		end
		deliverAchievements(player, state)

		-- Pases del stand: la primera consulta no avisa (ya los tenía). Si Roblox no responde, se reintenta
		-- cada 30 s hasta 3 veces; lo que aparezca entonces sí se avisa.
		local function query(passId: number): boolean
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end
		local function checkAll(): boolean
			-- Primero el de vender y se publica enseguida: las skins pueden tardar y su dueño espera el botón.
			local passes = PassService.check(state, query)
			if PlayerState.get(player) == state then
				PlayerState.publish(player, state)
			end
			return CosmeticService.checkPasses(state, query) and passes
		end
		local passesOk = checkAll()
		if PlayerState.get(player) ~= state then
			return
		end
		applyCosmetics(player, state)
		PlayerState.publish(player, state)
		for _ = 1, 3 do
			if passesOk then
				break
			end
			task.wait(30)
			if PlayerState.get(player) ~= state then
				return
			end
			local before = CosmeticService.owned(state)
			passesOk = checkAll()
			notifyNewCosmetics(player, before, state)
			applyCosmetics(player, state)
			PlayerState.publish(player, state)
		end
	end)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	-- La ropa y los accesorios del avatar llegan después: se vuelve a ocultar lo que tapa una pieza.
	player.CharacterAppearanceLoaded:Connect(function()
		local current = PlayerState.get(player)
		if current then
			applyCosmetics(player, current)
		end
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

-- Leaderboards globales: una OrderedDataStore por métrica. En Studio sin acceso a la API no hay tablas.
local lbStores: { [string]: any } = {}
for _, metric in Config.Leaderboard.Metrics do
	local ok, ordered = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "LB_" .. metric)
	if ok then
		lbStores[metric] = ordered
	end
end
-- Un tablero de tiempos por pozo (menos es mejor).
for pit in Config.Pits do
	local metric = LeaderboardService.parkourMetric(pit)
	local ok, ordered = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "LB_" .. metric)
	if ok then
		lbStores[metric] = ordered
	end
end
local lbLast: { [Player]: { [string]: number } } = {} -- lo último subido de cada jugador

-- Cuenta en savesInFlight: al cerrar el servidor, BindToClose espera también estas subidas.
local function pushLeaderboard(player: Player, state: PlayerState.State)
	local last = lbLast[player] or {}
	lbLast[player] = last
	savesInFlight += 1
	pcall(LeaderboardService.push, lbStores, state, last)
	savesInFlight -= 1
end

local function onPlayerRemoving(player: Player)
	local state = PlayerState.get(player)
	local event = if state then MineEventService.leave(state) else nil
	if state and event then
		Analytics.mineEvent(player, state, event)
	end
	if state and state.slot then
		PitService.freeSlot(state.slot)
	end
	if state then
		task.spawn(function()
			pushLeaderboard(player, state)
			lbLast[player] = nil
		end)
	end
	-- Siempre: guarda lo que falte y suelta la marca de sesión para que otro servidor lo cargue enseguida.
	if state and store then
		trackedSave(state, true)
	end
	PlayerState.remove(player)
	Analytics.forget(player)
	parkourSeen[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

-- Autoguardado: guarda a quien tenga cambios sin guardar (de lo permanente o de la ronda) y, a los
-- demás, les renueva la marca de sesión para que no se dé por abandonada.
task.spawn(function()
	while true do
		task.wait(Config.Save.AutosaveSeconds)
		if store then
			for _, player in Players:GetPlayers() do
				local state = PlayerState.get(player)
				if state then
					task.spawn(trackedSave, state)
				end
			end
		end
	end
end)

-- Al cerrar el servidor: guarda a todos y suelta sus marcas, en paralelo, y espera también los guardados ya en curso.
game:BindToClose(function()
	if not store then
		return
	end
	for _, player in Players:GetPlayers() do
		local state = PlayerState.get(player)
		if state then
			task.spawn(trackedSave, state, true) -- guarda y suelta la marca de sesión
			task.spawn(pushLeaderboard, player, state)
		end
	end
	local deadline = os.clock() + 25 -- BindToClose da unos 30 s
	while savesInFlight > 0 and os.clock() < deadline do
		task.wait()
	end
end)

-- Leaderboards: sube las métricas de cada jugador cada PushSeconds (y al salir, arriba).
task.spawn(function()
	while true do
		task.wait(Config.Leaderboard.PushSeconds)
		for _, player in Players:GetPlayers() do
			local state = PlayerState.get(player)
			if state then
				task.spawn(pushLeaderboard, player, state)
			end
		end
	end
end)

-- Leaderboards: lee el top de cada pestaña al arrancar y cada FetchSeconds, y lo publica en el marco del spawn
-- como JSON [{ name, value }] en Top_<métrica> ("error" si no se pudo leer).
local lbNames: { [number]: string } = {}
local function nameOf(userId: number): string
	local cached = lbNames[userId]
	if cached then
		return cached
	end
	local online = Players:GetPlayerByUserId(userId)
	local ok, name = pcall(function()
		return if online then online.Name else Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and typeof(name) == "string" then
		lbNames[userId] = name
		return name
	end
	return "Jugador"
end

task.spawn(function()
	local spawnFolder = workspace:WaitForChild("Spawn", 30)
	local board = spawnFolder and spawnFolder:WaitForChild("Leaderboards", 30)
	if not board then
		warn("No está el marco Spawn.Leaderboards: no se publica el top")
		return
	end
	-- Los carteles del spawn (Entrada a la mina, Skins, Mejoras, Leaderboards, Vender) usan la letra de títulos.
	UiStyle.titleSigns(spawnFolder :: Instance)
	-- El puesto del Taller del Museo (mesa, cartel y plataforma) alrededor de la caja que abre el taller.
	for _, box in game:GetService("CollectionService"):GetTagged("MuseumWorkshop") do
		if box:IsA("BasePart") and box:IsDescendantOf(spawnFolder :: Instance) then
			MuseumStation.build(box, game:GetService("ServerStorage"):FindFirstChild("KitTaller"))
		end
	end
	-- Título sobre el cartel de Vender, Mejoras y Skins, con un aviso flotante arriba.
	for tag, spec in StandSigns.Specs do
		for _, stand in game:GetService("CollectionService"):GetTagged(tag) do
			if stand:IsA("BasePart") and stand:IsDescendantOf(spawnFolder :: Instance) then
				StandSigns.apply(stand, spec)
			end
		end
	end
	-- El cartel de arriba ya no dice "Próximamente".
	local sign = board:FindFirstChildWhichIsA("BillboardGui")
	local signText = sign and sign:FindFirstChildWhichIsA("TextLabel")
	if signText then
		signText.Text = "Leaderboards"
	end
	local function publishTop(metric: string, ascending: boolean)
		local ordered = lbStores[metric]
		local top = if ordered then LeaderboardService.fetchTop(ordered, Config.Leaderboard.Top, ascending) else nil
		if top then
			local rows = {}
			for _, entry in top do
				table.insert(rows, { name = nameOf(entry.userId), value = entry.value })
			end
			board:SetAttribute("Top_" .. metric, HttpService:JSONEncode(rows))
		else
			board:SetAttribute("Top_" .. metric, "error")
		end
	end
	-- Parkour: un pozo cada ParkourFetchSeconds, en ronda, para no pasar el límite de lecturas.
	task.spawn(function()
		local pits = {}
		for pit in Config.Pits do
			table.insert(pits, pit)
		end
		table.sort(pits)
		local i = 0
		while true do
			i = i % #pits + 1
			publishTop(LeaderboardService.parkourMetric(pits[i]), true)
			task.wait(Config.Leaderboard.ParkourFetchSeconds)
		end
	end)
	while true do
		for _, tab in Config.Leaderboard.Tabs do
			if tab.metric ~= "Parkour" then
				publishTop(tab.metric, false)
			end
		end
		task.wait(Config.Leaderboard.FetchSeconds)
	end
end)
