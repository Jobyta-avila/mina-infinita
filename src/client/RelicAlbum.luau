--!strict
-- Álbum de reliquias: botón con libro (y "!" si hay algo sin ver), pestañas Pozo 1–10 y Leyenda, 4 vitrinas por pozo
-- y el título del pozo con su botón de equipar. Solo muestra; el servidor decide.
-- La reliquia que falta se arma aquí con fragmentos del pozo (se ganan picando).
-- Lee los atributos del jugador: Relics (ids con coma), RelicCount, Title (id equipado), Fragments ("1:14,3:2") y Prestiges.
-- El dibujo está en AlbumView.luau; aquí quedan las reglas de siempre y el pedido al servidor.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local AlbumView = require(script.Parent.AlbumView)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)

local player = Players.LocalPlayer
local TOTAL = #RelicConfig.Relics
local LEGEND = 11 -- pestaña de la Leyenda
local PITS = 10
local ANSWER_TIMEOUT = 5 -- si el servidor no contesta, el botón deja de esperar
local PIT_NAMES = {
	"Mina Superficial",
	"Caverna Cristalina",
	"Cámara Áurea",
	"Núcleo Volcánico",
	"Glaciar Abisal",
	"Ruinas Preciosas",
	"Fosa Radiactiva",
	"Abismo del Vacío",
	"Fragua Solar",
	"Dimensión Cósmica",
}

export type Status = {
	relics: any, -- atributo Relics
	count: any, -- atributo RelicCount
	title: any, -- atributo Title (id equipado)
	fragments: any, -- atributo Fragments
	prestiges: any, -- atributo Prestiges
	tab: number,
	unseen: { [number]: boolean },
}

local RelicAlbum = {}

local unseen: { [number]: boolean } = {}
local refreshButton: () -> () = function() end
local refreshAll: () -> () = function() end

local function titleIdFor(tab: number): string
	return if tab == LEGEND then "Title_Legend" else string.format("Title_P%02d", tab)
end

-- Fragmentos de ese pozo en "1:14,3:2"; 0 si no está o el dato es raro.
local function fragmentsOf(list: any, pit: number): number
	if typeof(list) ~= "string" then
		return 0
	end
	for _, part in string.split(list, ",") do
		local pair = string.split(part, ":")
		if tonumber(pair[1]) == pit then
			return math.max(0, tonumber(pair[2]) or 0)
		end
	end
	return 0
end

-- Qué muestra la vitrina: "Hallada", "Armar" (alcanza), "Falta" (el avance) o "Prestigio" (la mítica, sin prestigios).
local function cardState(owned: { [string]: boolean }, id: string, have: number, prestiges: number): AlbumView.CardState
	if owned[id] then
		return "Hallada"
	elseif not Relics.canBuild(owned, id, math.huge, prestiges) then
		return "Prestigio"
	end
	return if Relics.canBuild(owned, id, Relics.pointsFor(have), prestiges) then "Armar" else "Falta"
end

-- Lo mismo que decidía la ventana anterior: un pozo da su título con sus 4 reliquias; la Leyenda, con las 40.
function RelicAlbum.read(s: Status): AlbumView.Data
	local owned = UiStyle.parseRelics(s.relics)
	local count = if typeof(s.count) == "number" then s.count else 0
	local tabs: { AlbumView.Tab } = {}
	for pit = 1, PITS do
		local n = 0
		for _, relic in RelicConfig.ofPit(pit) do
			if owned[relic.id] then
				n += 1
			end
		end
		table.insert(tabs, { pit = pit, found = n, total = 4, complete = n >= 4, locked = false, unseen = s.unseen[pit] == true })
	end
	local legendDone = count >= TOTAL
	table.insert(tabs, { pit = LEGEND, found = count, total = TOTAL, complete = legendDone, locked = not legendDone, unseen = s.unseen[LEGEND] == true })

	local tab = math.clamp(s.tab, 1, LEGEND)
	local cards: { AlbumView.Card } = {}
	local have = fragmentsOf(s.fragments, tab)
	local prestiges = if typeof(s.prestiges) == "number" then s.prestiges else 0
	if tab ~= LEGEND then
		for _, relic in RelicConfig.ofPit(tab) do
			table.insert(cards, {
				id = relic.id,
				name = relic.name,
				rarity = relic.rarity,
				lore = relic.lore,
				found = owned[relic.id] == true,
				state = cardState(owned, relic.id, have, prestiges),
				cost = Relics.cost(relic.id) or 0,
				have = have,
			})
		end
	end
	local function info(pit: number): AlbumView.TitleInfo?
		local id = titleIdFor(pit)
		local title = RelicConfig.titleById[id]
		if not title then
			return nil
		end
		return { id = id, name = title.name, style = title.style, earned = tabs[pit].complete, equipped = s.title == id }
	end
	local pitTitles: { AlbumView.TitleInfo } = {}
	for pit = 1, PITS do
		local t = info(pit)
		if t then
			table.insert(pitTitles, t)
		end
	end
	return {
		count = count,
		total = TOTAL,
		tab = tab,
		tabs = tabs,
		cards = cards,
		pitName = if tab == LEGEND then "Las 40 reliquias del subsuelo" else string.format("Pozo %d · %s", tab, PIT_NAMES[tab] or ""),
		fragments = if tab == LEGEND or tabs[tab].complete then nil else have,
		title = info(tab),
		pitTitles = pitTitles,
	}
end

-- Hallazgo nuevo en `pit`, o ya se puede armar algo ahí: prende el "!" hasta que se abra esa pestaña.
function RelicAlbum.markUnseen(pit: number)
	unseen[pit] = true
	refreshButton()
	refreshAll()
end

function RelicAlbum.start()
	local SideMenu = require(script.Parent.SideMenu) -- aquí: al cargarse arma el panel del jugador (las pruebas leen RelicAlbum.read en el servidor)
	local AccessButton = require(script.Parent.AccessButton)
	local EquipTitle = Remotes.get("EquipTitle")
	local BuildRelic = Remotes.get("BuildRelic")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Album"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón del HUD (libro); insignia "!" si hay algo sin ver. SideMenu lo coloca.
	local openButton = AccessButton.new("Btn_Collection", "ico_album", "Álbum")
	local dot = AccessButton.badge(openButton)
	SideMenu.add(openButton, 2)

	local current = 1
	local view: any = nil
	local builtFor = Vector2.zero
	local asked = 0
	local seen: { [string]: boolean } = {} -- reliquias ya mostradas en la ventana abierta

	local function read(): AlbumView.Data
		return RelicAlbum.read({
			relics = player:GetAttribute("Relics"),
			count = player:GetAttribute("RelicCount"),
			title = player:GetAttribute("Title"),
			fragments = player:GetAttribute("Fragments"),
			prestiges = player:GetAttribute("Prestiges"),
			tab = current,
			unseen = unseen,
		})
	end

	refreshButton = function()
		dot.Visible = next(unseen) ~= nil
	end

	local function remember(data: AlbumView.Data)
		for _, card in data.cards do
			if card.found then
				seen[card.id] = true
			end
		end
	end

	refreshAll = function()
		if not view then
			return
		end
		local data = read()
		if data.title and view.waiting == "equip" and data.title.equipped ~= view.equippedBefore then
			view:setWaiting(nil)
			view:equipped()
		elseif view.building and UiStyle.parseRelics(player:GetAttribute("Relics"))[view.building] then
			view.building = nil
			view:setWaiting(nil)
		end
		view:render(data)
		-- Con la ventana abierta en ese pozo, una reliquia nueva cae sobre su vitrina.
		for slot, card in data.cards do
			if card.found and not seen[card.id] then
				view:reveal(slot)
			end
		end
		remember(data)
	end

	local function closeMenu()
		local old = view
		view = nil
		if not old then
			return
		end
		HudView.setCovered(nil)
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		old:close(function()
			if not view then
				gui.Enabled = false
			end
		end)
	end

	local function pick(pit: number)
		if not view then
			return
		end
		local changed = current ~= pit
		current = pit
		unseen[pit] = nil
		refreshButton()
		if changed then
			local data = read()
			view:render(data)
			remember(data)
			view:switched()
		else
			refreshAll()
		end
	end

	local function equip()
		if not view or view.waiting then
			return
		end
		local data = read()
		local title = data.title
		if not title then
			return
		end
		if not title.earned and not title.equipped then
			view:refuse("equip", false)
			return
		end
		asked += 1
		local mine, owner = asked, view
		view.equippedBefore = title.equipped
		view:setWaiting("equip")
		view:render(data)
		-- Pulsar sobre el equipado lo quita.
		EquipTitle:FireServer(if title.equipped then "" else title.id)
		task.delay(ANSWER_TIMEOUT, function()
			if mine == asked and view == owner and view.waiting == "equip" then
				view:setWaiting(nil)
				refreshAll()
			end
		end)
	end

	-- Arma con fragmentos la reliquia de esa vitrina; al llegar, cae sobre su peana como una hallada.
	local function assemble(slot: number)
		if not view or view.waiting then
			return
		end
		local card = read().cards[slot]
		if not card or card.found then
			return
		end
		local button = "armar" .. slot
		if card.state ~= "Armar" then
			view:refuse(button, false)
			return
		end
		asked += 1
		local mine, owner = asked, view
		view.building = card.id
		view:setWaiting(button)
		BuildRelic:FireServer(card.id)
		task.delay(ANSWER_TIMEOUT, function()
			if mine == asked and view == owner and view.waiting == button then
				view.building = nil
				view:setWaiting(nil)
				refreshAll()
			end
		end)
	end

	local function showCard(slot: number)
		if not view then
			return
		end
		local card = read().cards[slot]
		if card and card.found then
			view:showLore(card.name, card.lore)
		end
	end

	local function build()
		builtFor = gui.AbsoluteSize
		local data = read()
		view = AlbumView.new(gui, data, { tab = pick, equip = equip, card = showCard, build = assemble, close = closeMenu })
		view:render(data)
		remember(data)
	end

	local function open()
		if view then
			return
		end
		-- Si hay hallazgos sin ver, se abre en el primero; si no, donde se quedó.
		for pit = 1, LEGEND do
			if unseen[pit] then
				current = pit
				break
			end
		end
		unseen[current] = nil
		refreshButton()
		table.clear(seen)
		gui.Enabled = true
		HudView.setCovered("Album", closeMenu)
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus()
		end
		task.defer(function()
			if view then
				view:switched()
			end
		end)
	end

	openButton.Activated:Connect(function()
		if view then
			closeMenu()
		else
			open()
		end
	end)

	-- Todo llega como atributos; se redibuja una vez por tanda.
	local WATCHED = { Relics = true, RelicCount = true, Title = true, Fragments = true, Prestiges = true }
	local queued = false
	player.AttributeChanged:Connect(function(name)
		if queued or not WATCHED[name] then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			refreshAll()
		end)
	end)

	-- Al girar el teléfono o cambiar el tamaño de la ventana, el menú se rehace.
	local function rebuild()
		if view and not view.waiting then
			local focused = GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(gui)
			view:destroy()
			build()
			view:switched()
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

	-- Al alcanzar el costo de algo que falta, el "!" lleva a esa pestaña (el aviso con texto es del HUD).
	Remotes.get("Notify").OnClientEvent:Connect(function(code: any, pit: any)
		if code == "RelicReady" and typeof(pit) == "number" then
			RelicAlbum.markUnseen(pit)
		end
	end)

	refreshButton()
end

return RelicAlbum
