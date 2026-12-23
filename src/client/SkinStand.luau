--!strict
-- Stand de skins: secciones Cascos, Mochilas y Mascotas, un probador con el personaje del jugador y un solo botón que
-- equipa, quita o compra la pieza elegida. Solo muestra y pide: el servidor decide qué tiene cada jugador (atributo
-- Cosmetics) y qué lleva puesto (EquippedHat, EquippedBack, EquippedPet).
-- El dibujo está en SkinView.luau; aquí quedan las reglas de siempre y los pedidos.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticConfig = require(Shared.CosmeticConfig)
local Cosmetics = require(Shared.Cosmetics)
local Remotes = require(Shared.Remotes)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local SkinView = require(script.Parent.SkinView)

local player = Players.LocalPlayer

local STAND_TAG = "SkinStand"
local CLOSE_DISTANCE = 16
local ANSWER_TIMEOUT = 5 -- si lo puesto no cambia, el botón deja de esperar
local BUY_TIMEOUT = 15 -- por si Roblox no avisa que cerró su ventana de compra
local TABS = {
	{ slot = "Hat", name = "Cascos", icon = "Acc_Hat_ClassicMiner" },
	{ slot = "Back", name = "Mochilas", icon = "Acc_Backpack_Explorer" },
	{ slot = "Pet", name = "Mascotas", icon = "Pet_Mole" },
}
-- Piezas con nombre femenino: "Puesta", "Tuya".
local FEMININE = {
	Acc_Hat_CrystalCrown = true,
	Acc_Backpack_Explorer = true,
	Acc_Backpack_CrystalBasket = true,
	Acc_Backpack_CosmicCore = true,
}
local SOURCE = {
	Prestige = "Se gana con tu primer prestigio",
	Pit10 = "Se gana al llegar al Pozo 10",
	Boss5 = "Se gana al vencer a Brumito",
	Pass = "Pase de Roblox",
	Free = "Gratis",
}

export type Status = {
	cosmetics: any, -- atributo Cosmetics: lista JSON de ids
	worn: { [string]: any }, -- atributos Equipped…, por ranura
	tab: string,
	selected: { [string]: string }, -- la última pieza elegida en cada sección
	prices: { [string]: number }, -- precio de Roblox para este jugador, por id
}

local SkinStand = {}

local function ownedSet(raw: any): { [string]: boolean }
	local set = {}
	if typeof(raw) == "string" then
		local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and typeof(list) == "table" then
			for _, id in list do
				if typeof(id) == "string" and CosmeticConfig.byId[id] then
					set[id] = true
				end
			end
		end
	end
	return set
end

function SkinStand.read(s: Status): SkinView.Data
	local owned = ownedSet(s.cosmetics)
	local slot = if table.find(CosmeticConfig.Slots, s.tab :: any) then s.tab else "Hat"

	local function stateOf(item: CosmeticConfig.Item): SkinView.State
		if owned[item.id] then
			return if s.worn[item.slot] == item.id then "on" else "own"
		elseif item.unlock == "Pass" then
			return if item.gamePassId > 0 then "pass" else "soon"
		end
		return "lock"
	end
	local function tagOf(item: CosmeticConfig.Item, state: SkinView.State): string
		local fem = FEMININE[item.id]
		if state == "on" then
			return if fem then "Puesta" else "Puesto"
		elseif state == "own" then
			return if fem then "Tuya" else "Tuyo"
		elseif state == "pass" then
			return Cosmetics.priceText(item, s.prices[item.id])
		elseif state == "soon" then
			return "Próximamente"
		elseif item.unlock == "Boss5" then
			return "Vence a Brumito" -- el texto entero va en el botón
		end
		return Cosmetics.lockText(item.id) or "Bloqueada"
	end

	local tabs: { SkinView.Tab } = {}
	local cards: { SkinView.Card } = {}
	local count = 0
	for _, t in TABS do
		local found, total = 0, 0
		for _, item in CosmeticConfig.items do
			if item.slot == t.slot then
				total += 1
				if owned[item.id] then
					found += 1
				end
				if t.slot == slot then
					local state = stateOf(item)
					table.insert(cards, { id = item.id, name = item.name, state = state, tag = tagOf(item, state) })
				end
			end
		end
		count += found
		table.insert(tabs, { slot = t.slot, name = t.name, icon = t.icon, found = found, total = total })
	end

	-- La elegida: la última de esta sección, si no la puesta y si no la primera.
	local item = CosmeticConfig.byId[s.selected[slot] or ""]
	if not item or item.slot ~= slot then
		item = CosmeticConfig.byId[if typeof(s.worn[slot]) == "string" then s.worn[slot] else ""]
	end
	if not item or item.slot ~= slot then
		item = CosmeticConfig.byId[cards[1].id]
	end
	local state = stateOf(item)
	local fem = FEMININE[item.id]
	local it = if fem then "la" else "lo"
	local action, detail
	if state == "on" then
		action, detail = if fem then "Equipada" else "Equipado", "Pulsa para quitar" .. it
	elseif state == "own" then
		action, detail = "Equipar", ""
	elseif state == "pass" then
		action, detail = "Comprar por " .. Cosmetics.priceText(item, s.prices[item.id]), "Roblox te pide confirmar"
	elseif state == "soon" then
		action, detail = "Próximamente", ""
	else
		action, detail = if fem then "Bloqueada" else "Bloqueado", Cosmetics.lockText(item.id) or ""
	end

	-- Lo que se ve en el probador: lo que lleva puesto, con la elegida en su ranura.
	local look = { Hat = "", Back = "", Pet = "" }
	for _, name in CosmeticConfig.Slots do
		local id = s.worn[name]
		if typeof(id) == "string" and owned[id] then
			(look :: any)[name] = id
		end
	end
	(look :: any)[slot] = item.id

	return {
		count = count,
		total = #CosmeticConfig.items,
		tab = slot,
		tabs = tabs,
		cards = cards,
		selected = {
			id = item.id,
			name = item.name,
			state = state,
			badge = if state ~= "on" then "Probando" elseif fem then "La llevas puesta" else "Lo llevas puesto",
			source = if owned[item.id]
				then (if fem then "Ya es tuya" else "Ya es tuyo")
				elseif item.unlock == "Free" and Cosmetics.lockText(item.id) then "Se gana jugando"
				else SOURCE[item.unlock],
			note = if slot == "Hat" then "Tapa tu pelo mientras " .. it .. " llevas" else "",
			action = action,
			detail = detail,
		},
		look = look,
	}
end

function SkinStand.start()
	local EquipCosmetic = Remotes.get("EquipCosmetic")

	local gui = Instance.new("ScreenGui")
	gui.Name = "StandSkins"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Precio que Roblox le cobra a este jugador por cada pase (con precios administrados cambia según la región).
	local livePrices: { [string]: number } = {}
	local current = "Hat"
	local selected: { [string]: string } = {}
	local view: any = nil
	local builtFor = Vector2.zero
	local openedAt: BasePart? = nil
	local asked = 0

	local function read(): SkinView.Data
		return SkinStand.read({
			cosmetics = player:GetAttribute("Cosmetics"),
			worn = {
				Hat = player:GetAttribute("EquippedHat"),
				Back = player:GetAttribute("EquippedBack"),
				Pet = player:GetAttribute("EquippedPet"),
			},
			tab = current,
			selected = selected,
			prices = livePrices,
		})
	end

	local function refresh()
		if not view then
			return
		end
		local data = read()
		local now = data.selected
		if view.waiting and (now.id ~= view.askedId or now.state ~= view.askedState) then
			view:setWaiting(nil)
			if now.state == "on" then
				view:wore(view.askedState == "pass")
			end
		end
		view:render(data)
	end

	local function stopWaiting()
		asked += 1
		if view and view.waiting then
			view:setWaiting(nil)
			refresh()
		end
	end

	local function closeMenu()
		local old = view
		view = nil
		openedAt = nil
		if not old then
			return
		end
		HudView.setCovered(nil)
		local focused = GuiService.SelectedObject
		if focused and focused:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		old:close(function()
			if not view then
				gui.Enabled = false
			end
		end)
	end

	local function pickTab(slot: string)
		if not view or view.waiting or slot == current then
			return
		end
		current = slot
		view:render(read())
		view:switched()
	end

	local function pick(id: string)
		if not view or view.waiting then
			return
		end
		selected[current] = id
		view:render(read())
		view:picked(id)
	end

	-- El único botón: equipa, quita o abre la compra de Roblox.
	local function main()
		if not view or view.waiting then
			return
		end
		local now = read().selected
		if now.state == "lock" or now.state == "soon" then
			view:refuse("main", false)
			return
		end
		local item = CosmeticConfig.byId[now.id]
		local buying = now.state == "pass"
		selected[current] = now.id -- al quitarla, sigue elegida
		asked += 1
		local mine = asked
		view.askedId, view.askedState = now.id, now.state
		view.waitText = if buying then "Abriendo compra…" elseif now.state == "on" then "Quitando…" else "Equipando…"
		view:setWaiting("main")
		view:render(read())
		if buying then
			MarketplaceService:PromptGamePassPurchase(player, item.gamePassId)
		else
			EquipCosmetic:FireServer(item.slot, if now.state == "on" then "" else item.id)
		end
		task.delay(if buying then BUY_TIMEOUT else ANSWER_TIMEOUT, function()
			if mine == asked then
				stopWaiting()
			end
		end)
	end

	-- Compra cancelada: el botón vuelve al momento. Si se compró, espera a que el servidor entregue la pieza.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, _, purchased)
		if who == player and not purchased then
			stopWaiting()
		end
	end)

	local function build()
		builtFor = gui.AbsoluteSize
		local data = read()
		view = SkinView.new(gui, data, { tab = pickTab, pick = pick, main = main, close = closeMenu })
		view:render(data)
	end

	-- Pide a Roblox el precio de cada pase para este jugador. Si falla, se muestra el de la config y se vuelve a
	-- intentar la próxima vez que se abre el stand.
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
		refresh()
	end
	task.spawn(loadPrices)

	local function open(stand: BasePart)
		if view then
			return
		end
		openedAt = stand
		current = "Hat"
		table.clear(selected)
		gui.Enabled = true
		HudView.setCovered("Skins", closeMenu)
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus()
		end
		task.spawn(loadPrices)
	end

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local stand = prompt.Parent
		if stand and stand:IsA("BasePart") and CollectionService:HasTag(stand, STAND_TAG) then
			open(stand)
		end
	end)

	-- Piezas y lo puesto llegan como atributos; se redibuja una vez por tanda.
	local queued = false
	player.AttributeChanged:Connect(function(name)
		if queued or not (name == "Cosmetics" or name == "EquippedHat" or name == "EquippedBack" or name == "EquippedPet") then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			refresh()
		end)
	end)

	-- Al girar el teléfono o cambiar el tamaño de la ventana, el menú se rehace.
	local function rebuild()
		if view and not view.waiting then
			local focused = GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(gui)
			view:destroy()
			build()
			if focused then
				view:focus()
			end
		end
	end
	HudScreen.onChange(rebuild)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.AbsoluteSize ~= builtFor then
			rebuild()
		end
	end)

	UserInputService.InputBegan:Connect(function(input)
		if view and input.KeyCode == Enum.KeyCode.ButtonB then
			closeMenu()
		end
	end)

	-- Se cierra solo al alejarse del stand.
	RunService.Heartbeat:Connect(function()
		local stand = openedAt
		if not stand then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - stand.Position).Magnitude > CLOSE_DISTANCE then
			closeMenu()
		end
	end)
end

return SkinStand
