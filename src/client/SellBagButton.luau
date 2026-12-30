--!strict
-- Botón "Vender" del pozo (pase Venta Express): vende la mochila con el pase; sin él, con la mochila llena, lo ofrece.
-- Qué se muestra lo decide shared/SellButton; si se puede vender y cuánto se cobra, el servidor.
-- El dibujo aprobado está en assets/ui/propuestas-venta.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Cosmetics)
local PassConfig = require(Shared.PassConfig)
local Remotes = require(Shared.Remotes)
local SellButton = require(Shared.SellButton)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

local SellBagButton = {}

local player = Players.LocalPlayer
local PASS = PassConfig.VentaExpress
local GLOW_OUT = 16 -- lo que sobresale el brillo alrededor del botón
local PULSE = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local BUY_TIMEOUT = 30 -- por si Roblox nunca avisa que se cerró la compra
local BAG_GAP = 14

local livePrice: number? = nil -- lo que Roblox le cobra a este jugador
local askedPrice = false
local buying = 0 -- compra abierta (0 = ninguna)
local purchases = 0
local seen = false -- ya se avisó que vio la oferta
local sellNow: (() -> ())? = nil -- el botón de la pantalla actual

local function num(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function readMode(): SellButton.Mode
	return SellButton.mode({
		inPit = player:GetAttribute("InPit") == true,
		owned = player:GetAttribute("VentaExpress") == true,
		hasSold = player:GetAttribute("HasSold") == true,
		forSale = PASS.gamePassId > 0,
		checked = player:GetAttribute("PassesChecked") == true,
		used = num("BackpackUsed"),
		capacity = num("BackpackCapacity"),
	})
end

-- Una vez por sesión y solo cuando hace falta. Si falla, queda el precio de lista.
local function loadPrice()
	if askedPrice then
		return
	end
	askedPrice = true
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, PASS.gamePassId, Enum.InfoType.GamePass)
		if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
			livePrice = info.PriceInRobux
		end
	end)
end

local function buy()
	if buying ~= 0 then
		return
	end
	purchases += 1
	local mine = purchases
	buying = mine
	Remotes.get("PassOffer"):FireServer("open")
	MarketplaceService:PromptGamePassPurchase(player, PASS.gamePassId)
	task.delay(BUY_TIMEOUT, function()
		if buying == mine then
			buying = 0
		end
	end)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, passId)
	if who == player and passId == PASS.gamePassId then
		buying = 0
	end
end)

-- V y la cruceta solo venden: nunca abren la compra.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if (input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.DPadUp) and sellNow then
		sellNow()
	end
end)

-- `root` es la raíz del HUD en medidas de diseño; `bag`, la mochila (en computadora el botón va a su derecha).
function SellBagButton.mount(root: Frame, bag: Frame, metrics: HudScreen.Metrics)
	local m = metrics.compact
	local q = if m then "M" else ""
	local depth = if m then 4 else 6

	local function make(name: string, offer: boolean): VetaWindow.Button
		local w, h = SellButton.size(m, offer)
		local made = VetaWindow.makeButton(root, name, { 0, 0, w, h - depth }, m)
		made.button.Visible = false
		-- El HUD ordena las capas de todo junto, no por grupos: la cara va por encima de su base.
		for _, part in made.face:GetDescendants() do
			if part:IsA("GuiObject") then
				part.ZIndex += 3
			end
		end
		return made
	end
	local sell, offer = make("VenderMochila", false), make("OfertaVentaExpress", true)

	local sellW, sellH = SellButton.size(m, false)
	local glow = VetaWindow.stretch(sell.button, "Brillo" .. q, 0, 0, sellW, sellH, GLOW_OUT, 1)
	glow.Visible = false
	local pulse: Tween? = nil
	if not VetaArt.reducedMotion() then
		pulse = TweenService:Create(glow, PULSE, { ImageTransparency = 0.55 })
	end
	local offerSince: number? = nil -- desde cuándo se ve la oferta
	local key = VetaArt.sprite(sell.button, "TeclaV", sellW - 14, -12, 12)

	local function place()
		if m then
			local size = (root.Parent :: ScreenGui).AbsoluteSize
			for _, made in { sell, offer } do
				local at = SellButton.touchPlace(size, metrics.scale, made.w)
				made.button.AnchorPoint = Vector2.new(0, 1)
				made.button.Position = UDim2.new(0.5, at.x, 1, -at.up)
			end
		else
			for _, made in { sell, offer } do
				made.button.AnchorPoint = Vector2.new(0, 1)
				made.button.Position = bag.Position + UDim2.fromOffset(HudView.BagWidth / 2 + BAG_GAP, -1)
			end
		end
	end
	place()

	local function refresh()
		local mode: SellButton.Mode = if HudView.covered() ~= nil or not root.Visible then "hidden" else readMode()
		local selling = mode == "sell" or mode == "full" or mode == "empty"
		sell.button.Visible = selling
		offerSince = if mode ~= "offer" then nil else offerSince or os.clock()
		local glowing = mode == "full"
		if glowing ~= glow.Visible then
			glow.Visible = glowing
			if pulse and glowing then
				glow.ImageTransparency = 0
				pulse:Play()
			elseif pulse then
				pulse:Cancel()
			end
		end
		offer.button.Visible = mode == "offer"
		if selling then
			local empty = mode == "empty"
			VetaWindow.setButton(sell, if empty then "Gris" else "Oro", {
				{ text = "Vender", size = if m then 18 else 25, icon = if empty then nil else "ico_money" },
			})
			local input = UserInputService.PreferredInput
			key.Visible = not m and input ~= Enum.PreferredInput.Touch
			VetaArt.setSprite(key, if input == Enum.PreferredInput.Gamepad then "TeclaCruz" else "TeclaV")
		elseif mode == "offer" then
			loadPrice()
			VetaWindow.setButton(offer, "Max", {
				{ text = "Vender aquí", size = if m then 15 else 20 },
				{ text = Cosmetics.priceText(PASS, livePrice), size = if m then 13 else 17, color = VetaWindow.GoldText },
			})
			if not seen then
				seen = true
				Remotes.get("PassOffer"):FireServer("shown")
			end
		end
	end

	local function trySell()
		refresh()
		if sell.button.Visible and sell.kind ~= "Gris" then
			Remotes.get("SellBag"):FireServer()
		end
	end
	sellNow = trySell
	sell.button.Activated:Connect(trySell)
	offer.button.Activated:Connect(function()
		if SellButton.canBuy(offerSince, os.clock()) then
			buy()
		end
	end)

	-- Se mira varias veces por segundo, como las ayudas y el combo: los menús no avisan cuando tapan el HUD.
	local elapsed = 1
	local connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.1 then
			elapsed = 0
			refresh()
		end
	end)
	local resized = (root.Parent :: ScreenGui):GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	root.Destroying:Once(function()
		connection:Disconnect()
		resized:Disconnect()
		if pulse then
			pulse:Cancel()
		end
		if sellNow == trySell then
			sellNow = nil
		end
	end)
	refresh()
end

return SellBagButton
