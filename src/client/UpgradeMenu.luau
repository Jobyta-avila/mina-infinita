--!strict
-- Menú del stand de mejoras. Solo muestra precios; la compra la valida el servidor.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)

local player = Players.LocalPlayer

local STATS = {
	{ id = "Power", name = "Poder" },
	{ id = "Speed", name = "Velocidad" },
	{ id = "Value", name = "Valor" },
	{ id = "Capacity", name = "Capacidad" },
}

local CLOSE_DISTANCE = 16

-- Sonido de forja al comprar una mejora ("Metal Impact Sledge Hammer Hits On 5 Ft I-Beam 14", Pro Sound Effects).
local UPGRADE_SOUND_ID = "rbxassetid://9125672731"

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local UpgradeMenu = {}

function UpgradeMenu.start()
	local BuyUpgrade = Remotes.get("BuyUpgrade")
	local BuyLamp = Remotes.get("BuyLamp")
	local RegenPit = Remotes.get("RegenPit")

	-- Suena solo cuando el servidor confirma la compra.
	local upgradeSound = Instance.new("Sound")
	upgradeSound.Name = "Mejora"
	upgradeSound.SoundId = UPGRADE_SOUND_ID
	upgradeSound.Volume = 0.6
	upgradeSound.Parent = SoundService
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string)
		if code == "Upgraded" or code == "LampBought" then
			upgradeSound:Play()
		end
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuMejoras"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = UiStyle.image("ModalWindow")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.5, 0.8)
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(300, 220)
	sizeLimit.MaxSize = Vector2.new(640, 500) -- más ancho por el botón Max
	sizeLimit.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingBottom = UDim.new(0.04, 0)
	pad.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0.015, 0)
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
	title.Text = "Mejoras"
	title.TextColor3 = Color3.new(1, 1, 1)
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

	type Row = { info: TextLabel, buy: ImageButton, max: ImageButton? }

	-- Fila con texto a la izquierda y botón de compra a la derecha; con `onMax`, además un botón Max más angosto.
	local function makeRow(name: string, order: number, onBuy: () -> (), onMax: (() -> ())?): Row
		local row = Instance.new("Frame")
		row.Name = name
		row.LayoutOrder = order
		row.Size = UDim2.fromScale(1, 0.105) -- 7 filas + cabecera caben en el panel
		row.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
		corner(row, 8)
		row.Parent = panel

		local info = Instance.new("TextLabel")
		info.Name = "Info"
		info.Position = UDim2.fromScale(0.03, 0.1)
		info.Size = UDim2.fromScale(if onMax then 0.5 else 0.62, 0.8)
		info.BackgroundTransparency = 1
		info.TextColor3 = Color3.new(1, 1, 1)
		info.TextScaled = true
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.Font = UiStyle.Font
		local infoLimit = Instance.new("UITextSizeConstraint")
		infoLimit.MaxTextSize = 20
		infoLimit.Parent = info
		info.Parent = row

		local buy = UiStyle.button("Primary", "")
		buy.Name = "Comprar"
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.fromScale(if onMax then 0.79 else 0.97, 0.5)
		buy.Size = UDim2.fromScale(if onMax then 0.26 else 0.3, 0.8)
		buy.Parent = row
		buy.Activated:Connect(onBuy)

		local max: ImageButton? = nil
		if onMax then
			local m = UiStyle.button("Max", "Max")
			m.Name = "Max"
			m.AnchorPoint = Vector2.new(1, 0.5)
			m.Position = UDim2.fromScale(0.97, 0.5)
			m.Size = UDim2.fromScale(0.17, 0.8)
			m.Parent = row
			m.Activated:Connect(onMax)
			max = m
		end
		return { info = info, buy = buy, max = max }
	end

	local rows: { [string]: Row } = {}
	for index, stat in STATS do
		rows[stat.id] = makeRow(stat.id, index, function()
			BuyUpgrade:FireServer(stat.id)
		end, function()
			BuyUpgrade:FireServer(stat.id, true) -- compra max: el servidor recalcula con el dinero real
		end)
	end
	local tierRow = makeRow("Tier", #STATS + 1, function() end)
	tierRow.buy.Visible = false
	local lampRow = makeRow("Lampara", #STATS + 2, function()
		if not player:GetAttribute("HasLamp") then
			BuyLamp:FireServer()
		end
	end)
	-- Regenerar un pozo ya picado (para volver a sacar sus minerales). "Pozo N" va pasando por los desbloqueados.
	local regenPit = 1
	local refreshRegen: () -> () = function() end
	local regenRow = makeRow("Regenerar", #STATS + 3, function()
		RegenPit:FireServer(regenPit)
	end, function()
		local unlocked = player:GetAttribute("UnlockedPit") or 1
		regenPit = if regenPit >= unlocked then 1 else regenPit + 1
		refreshRegen()
	end)
	refreshRegen = function()
		local unlocked = player:GetAttribute("UnlockedPit") or 1
		regenPit = math.clamp(regenPit, 1, unlocked)
		local cost = Formulas.regenCost(regenPit) or 0
		local money = player:GetAttribute("Money") or 0
		regenRow.info.Text = "Regenerar pozo  ·  Vuelve a llenarlo de minerales"
		UiStyle.setText(regenRow.buy, "Regenerar " .. Formulas.formatMoney(cost))
		UiStyle.setKind(regenRow.buy, if money >= cost then "Primary" else "Disabled")
		local selector = regenRow.max :: ImageButton
		UiStyle.setText(selector, "Pozo " .. regenPit)
		UiStyle.setKind(selector, "Tab")
	end

	local function refresh()
		local money = player:GetAttribute("Money") or 0
		for _, stat in STATS do
			local level = player:GetAttribute("Level_" .. stat.id) or 0
			local current = Formulas.statValue(stat.id, level)
			local nextValue = Formulas.statValue(stat.id, level + 1)
			local row = rows[stat.id]
			if stat.id == "Power" then
				-- El Poder se muestra con el multiplicador del pico, la mejora permanente Fuerza y el ritmo (igual que el servidor).
				local mult = Formulas.tierPowerMult(player:GetAttribute("Tier") or 1)
					* Formulas.perkEffect("Fuerza", player:GetAttribute("Perk_Fuerza") or 0)
					* Config.MiningSpeed
				current *= mult
				nextValue *= mult
			elseif stat.id == "Value" then
				-- El Valor se muestra con Ojo de tasador.
				local mult = Formulas.perkEffect("Tasador", player:GetAttribute("Perk_Tasador") or 0)
				current *= mult
				nextValue *= mult
			elseif stat.id == "Capacity" then
				-- La Capacidad se muestra con la Mochila de cristal (redondeada como en el servidor).
				local mult = Formulas.perkEffect("Mochila", player:GetAttribute("Perk_Mochila") or 0)
				current = math.floor(current * mult + 1e-9)
				nextValue = math.floor(nextValue * mult + 1e-9)
			end
			if nextValue == current then
				row.info.Text = string.format("%s  Nv %d  ·  %s", stat.name, level, Formulas.formatStat(stat.id, current))
				UiStyle.setText(row.buy, "Máximo")
				UiStyle.setKind(row.buy, "Disabled")
				if row.max then
					row.max.Visible = false
				end
			else
				local cost = Formulas.upgradeCost(level)
				row.info.Text = string.format(
					"%s  Nv %d  ·  %s → %s",
					stat.name,
					level,
					Formulas.formatStat(stat.id, current),
					Formulas.formatStat(stat.id, nextValue)
				)
				UiStyle.setText(row.buy, "Comprar " .. Formulas.formatMoney(cost))
				UiStyle.setKind(row.buy, if money >= cost then "Primary" else "Disabled")
				local maxButton = row.max
				if maxButton then
					local n = Formulas.maxAffordable(stat.id, level, money)
					maxButton.Visible = true
					UiStyle.setText(maxButton, if n > 0 then "Max ×" .. n else "Max")
					UiStyle.setKind(maxButton, if n > 0 then "Max" else "Disabled")
				end
			end
		end
		-- Fila informativa: el pico se gana en el cofre del fondo, ya no se compra.
		local tier = player:GetAttribute("Tier") or 1
		local tierDef = Config.Tiers[tier]
		local text = string.format("%s  ·  Poder %s", tierDef.name, Formulas.formatMult(tierDef.powerMult))
		local chestPit = Formulas.chestPitFor(tier + 1)
		if chestPit then
			text ..= string.format("  ·  Siguiente pico: cofre del fondo del Pozo %d", chestPit)
		end
		tierRow.info.Text = text
		-- Lámpara de minero: compra única por ronda.
		lampRow.info.Text = "Lámpara de minero  ·  Ilumina las profundidades de la mina"
		if player:GetAttribute("HasLamp") then
			UiStyle.setText(lampRow.buy, "Comprada")
			UiStyle.setKind(lampRow.buy, "Bought")
		else
			UiStyle.setText(lampRow.buy, "Comprar " .. Formulas.formatMoney(Config.Lamp.Price))
			UiStyle.setKind(lampRow.buy, if money >= Config.Lamp.Price then "Primary" else "Disabled")
		end
		refreshRegen()
	end
	player.AttributeChanged:Connect(function()
		if gui.Enabled then
			refresh()
		end
	end)

	local openedAt: BasePart? = nil
	local function open(stand: BasePart)
		openedAt = stand
		refresh()
		gui.Enabled = true
	end
	local function closeMenu()
		openedAt = nil
		gui.Enabled = false
	end
	close.Activated:Connect(closeMenu)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local stand = prompt.Parent
		if stand and stand:IsA("BasePart") and CollectionService:HasTag(stand, "UpgradeStand") then
			open(stand)
		end
	end)

	-- Se cierra solo al alejarse del stand.
	RunService.Heartbeat:Connect(function()
		if not openedAt then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - openedAt.Position).Magnitude > CLOSE_DISTANCE then
			closeMenu()
		end
	end)
end

return UpgradeMenu
