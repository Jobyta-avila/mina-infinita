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

local function formatStat(stat: string, value: number): string
	if stat == "Speed" then
		return string.format("%.1f/s", value)
	elseif stat == "Value" then
		return string.format("x%.1f", value)
	end
	return tostring(value)
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local UpgradeMenu = {}

function UpgradeMenu.start()
	local BuyUpgrade = Remotes.get("BuyUpgrade")
	local BuyTier = Remotes.get("BuyTier")

	-- Suena solo cuando el servidor confirma la compra.
	local upgradeSound = Instance.new("Sound")
	upgradeSound.Name = "Mejora"
	upgradeSound.SoundId = UPGRADE_SOUND_ID
	upgradeSound.Volume = 0.6
	upgradeSound.Parent = SoundService
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string)
		if code == "Upgraded" then
			upgradeSound:Play()
		end
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuMejoras"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.5, 0.72)
	panel.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
	panel.BackgroundTransparency = 0.05
	corner(panel, 12)
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(300, 220)
	sizeLimit.MaxSize = Vector2.new(560, 440)
	sizeLimit.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingBottom = UDim.new(0.04, 0)
	pad.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0.02, 0)
	list.Parent = panel
	panel.Parent = gui

	local header = Instance.new("Frame")
	header.Name = "Cabecera"
	header.LayoutOrder = 0
	header.Size = UDim2.fromScale(1, 0.14)
	header.BackgroundTransparency = 1
	header.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.7, 1)
	title.BackgroundTransparency = 1
	title.Text = "Mejoras"
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBlack
	title.Parent = header

	local close = Instance.new("TextButton")
	close.Name = "Cerrar"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromScale(0.26, 1)
	close.BackgroundColor3 = Color3.fromRGB(120, 50, 50)
	close.TextColor3 = Color3.new(1, 1, 1)
	close.TextScaled = true
	close.Font = Enum.Font.GothamBold
	close.Text = "Cerrar"
	local closeLimit = Instance.new("UITextSizeConstraint")
	closeLimit.MaxTextSize = 22
	closeLimit.Parent = close
	corner(close, 8)
	close.Parent = header

	-- Fila con texto a la izquierda y botón de compra a la derecha.
	local function makeRow(name: string, order: number, onBuy: () -> ()): { info: TextLabel, buy: TextButton }
		local row = Instance.new("Frame")
		row.Name = name
		row.LayoutOrder = order
		row.Size = UDim2.fromScale(1, 0.13)
		row.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
		corner(row, 8)
		row.Parent = panel

		local info = Instance.new("TextLabel")
		info.Name = "Info"
		info.Position = UDim2.fromScale(0.03, 0.1)
		info.Size = UDim2.fromScale(0.62, 0.8)
		info.BackgroundTransparency = 1
		info.TextColor3 = Color3.new(1, 1, 1)
		info.TextScaled = true
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.Font = Enum.Font.GothamBold
		local infoLimit = Instance.new("UITextSizeConstraint")
		infoLimit.MaxTextSize = 20
		infoLimit.Parent = info
		info.Parent = row

		local buy = Instance.new("TextButton")
		buy.Name = "Comprar"
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.fromScale(0.97, 0.5)
		buy.Size = UDim2.fromScale(0.3, 0.8)
		buy.BackgroundColor3 = Color3.fromRGB(60, 150, 80)
		buy.TextColor3 = Color3.new(1, 1, 1)
		buy.TextScaled = true
		buy.Font = Enum.Font.GothamBold
		local buyLimit = Instance.new("UITextSizeConstraint")
		buyLimit.MaxTextSize = 20
		buyLimit.Parent = buy
		corner(buy, 8)
		buy.Parent = row
		buy.Activated:Connect(onBuy)
		return { info = info, buy = buy }
	end

	local rows: { [string]: { info: TextLabel, buy: TextButton } } = {}
	for index, stat in STATS do
		rows[stat.id] = makeRow(stat.id, index, function()
			BuyUpgrade:FireServer(stat.id)
		end)
	end
	local TIER_ID = 2
	local tierDef = Config.Tiers[TIER_ID]
	local tierRow = makeRow("Tier", #STATS + 1, function()
		BuyTier:FireServer(TIER_ID)
	end)

	local function refresh()
		local money = player:GetAttribute("Money") or 0
		for _, stat in STATS do
			local level = player:GetAttribute("Level_" .. stat.id) or 0
			local current = Formulas.statValue(stat.id, level)
			local nextValue = Formulas.statValue(stat.id, level + 1)
			local row = rows[stat.id]
			if stat.id == "Power" then
				-- El Poder se muestra con el multiplicador del pico.
				local mult = Formulas.tierPowerMult(player:GetAttribute("Tier") or 1)
				current *= mult
				nextValue *= mult
			end
			if nextValue == current then
				row.info.Text = string.format("%s  Nv %d  ·  %s", stat.name, level, formatStat(stat.id, current))
				row.buy.Text = "Máximo"
				row.buy.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
			else
				local cost = Formulas.upgradeCost(level)
				row.info.Text = string.format(
					"%s  Nv %d  ·  %s → %s",
					stat.name,
					level,
					formatStat(stat.id, current),
					formatStat(stat.id, nextValue)
				)
				row.buy.Text = "Comprar " .. Formulas.formatMoney(cost)
				row.buy.BackgroundColor3 = if money >= cost then Color3.fromRGB(60, 150, 80) else Color3.fromRGB(90, 90, 90)
			end
		end
		tierRow.info.Text = string.format("%s (Tier %d)  ·  Poder ×%d", tierDef.name, TIER_ID, tierDef.powerMult)
		if (player:GetAttribute("Tier") or 1) >= TIER_ID then
			tierRow.buy.Text = "Comprado"
			tierRow.buy.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		else
			tierRow.buy.Text = "Comprar " .. Formulas.formatMoney(tierDef.price)
			tierRow.buy.BackgroundColor3 = if money >= tierDef.price
				then Color3.fromRGB(60, 150, 80)
				else Color3.fromRGB(90, 90, 90)
		end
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
