--!strict
-- Mini tutorial (ver "Diseño técnico - Mini tutorial"): línea con flechas hacia el objetivo, flecha que rebota
-- encima (o a un lado de la pantalla, hacia donde hay que girar, si el objetivo no se ve), manita sobre el bloque más
-- cercano, botón Teletransportar que pulsa y un aviso corto arriba.
-- El paso lo decide shared/Tutorial con los atributos del jugador; no se guarda nada.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local Remotes = require(Shared.Remotes)
local Tutorial = require(Shared.Tutorial)
local UiStyle = require(Shared.UiStyle)
local SideMenu = require(script.Parent.SideMenu)
local HudScreen = require(script.Parent.HudScreen)

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 205, 80)
local REACH = 30 -- radio para buscar el bloque de la manita (al llegar al pozo el más cercano está a ~18)

local TEXT: { [string]: string } = {
	Mine = "Entra a la mina",
	Descend = "Baja al pozo",
	Dig = "Toca los bloques para minar",
	Return = "¡Mochila llena! Vuelve al Spawn",
	Sell = "Vende tus minerales",
	Upgrade = "Compra tu primera mejora",
	Back = "¡Vuelve a la mina!",
	Prestige = "¡Ya puedes hacer prestigio!",
}
local TAG: { [string]: string } = {
	Mine = "MineEntrance",
	Sell = "SellPoint",
	Upgrade = "UpgradeStand",
	Back = "MineEntrance",
	Prestige = "PrestigeAltar",
}

local TutorialView = {}

local function icon(name: string): string
	local id = (UiStyle.Icons :: any)[name]
	return if typeof(id) == "string" then id else ""
end

-- La primera mejora: hace un momento no tenía ninguna y el servidor avisa que compró. Se apaga al volver al pozo.
local FIRST_WINDOW = 2 -- segundos: antes de cargar la partida todos parecen no tener mejoras
local noUpgradesAt = -math.huge
local firstUpgrade = false

local function readInfo(root: Instance?): Tutorial.Info?
	local money = player:GetAttribute("Money")
	if typeof(money) ~= "number" then
		return nil -- todavía no cargó la partida
	end
	local prestiges = player:GetAttribute("Prestiges")
	local unlocked = player:GetAttribute("UnlockedPit")
	local veteran = (typeof(prestiges) == "number" and prestiges > 0) or (typeof(unlocked) == "number" and unlocked > 1)
	for stat in Config.Upgrades do
		local level = player:GetAttribute("Level_" .. stat)
		if typeof(level) == "number" and level > 0 then
			veteran = true
		end
	end
	local inPit = player:GetAttribute("InPit") == true
	if not veteran then
		noUpgradesAt = os.clock()
	end
	if inPit then
		firstUpgrade = false
	end
	local used = player:GetAttribute("BackpackUsed")
	local capacity = player:GetAttribute("BackpackCapacity")
	return {
		inPit = inPit,
		above = inPit and root ~= nil and root:IsA("BasePart") and PitLayout.onPlatform(root.Position.Y),
		used = if typeof(used) == "number" then used else 0,
		capacity = if typeof(capacity) == "number" then capacity else math.huge,
		money = money,
		veteran = veteran,
		prestiges = if typeof(prestiges) == "number" then prestiges else 0,
		canPrestige = player:GetAttribute("CanPrestige") == true,
		firstUpgrade = firstUpgrade,
	}
end

local function target(step: string): BasePart?
	local tag = TAG[step]
	if not tag then
		return nil
	end
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			return inst
		end
	end
	return nil
end

local function nearestBlock(root: BasePart): BasePart?
	local best, bestDist = nil, math.huge
	for _, part in workspace:GetPartBoundsInRadius(root.Position, REACH) do
		if part:GetAttribute("Ore") ~= nil then
			local d = (part.Position - root.Position).Magnitude
			if d < bestDist then
				best, bestDist = part, d
			end
		end
	end
	return best
end

function TutorialView.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local banner = Instance.new("TextLabel")
	banner.Name = "Aviso"
	banner.BackgroundColor3 = Color3.fromRGB(30, 22, 40)
	banner.BackgroundTransparency = 0.3
	banner.ZIndex = 2 -- encima de la flecha cuando coinciden
	banner.AnchorPoint = Vector2.new(0.5, 0)
	local compact = false
	HudScreen.onChange(function(metrics)
		compact = metrics.compact
		banner.Position = UDim2.new(0.5, 0, 0, metrics.belowNotice) -- bajo la ubicación y los avisos
	end)
	banner.Size = UDim2.fromScale(0.32, 0.065)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = banner
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.1, 0), UDim.new(0.1, 0)
	pad.Parent = banner
	banner.TextScaled = true
	banner.TextColor3 = GOLD
	banner.Visible = false
	UiStyle.outline(banner, 3)
	banner.Parent = gui

	-- Flecha que rebota encima del objetivo y manita sobre el bloque más cercano. Son elementos de pantalla
	-- que siguen su punto en el mundo con la cámara (un BillboardGui no aparecía en las pruebas).
	local arrow = Instance.new("TextLabel")
	arrow.Name = "FlechaTutorial"
	arrow.BackgroundTransparency = 1
	arrow.AnchorPoint = Vector2.new(0.5, 1)
	arrow.Size = UDim2.fromOffset(60, 60)
	arrow.Text = "▼"
	arrow.TextScaled = true
	arrow.TextColor3 = GOLD
	arrow.Visible = false
	UiStyle.outline(arrow, 3)
	arrow.Parent = gui

	local hand = Instance.new("ImageLabel")
	hand.Name = "ManoTutorial"
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.5, 1)
	hand.Size = UDim2.fromOffset(64, 64)
	hand.Image = icon("TutorialHand")
	hand.Visible = false
	hand.Parent = gui
	if hand.Image == "" then -- provisional hasta tener la mano de Figma
		local glyph = Instance.new("TextLabel")
		glyph.BackgroundTransparency = 1
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.Text = "👇"
		glyph.TextScaled = true
		glyph.Parent = hand
	end
	local handBlock: BasePart? = nil

	-- Pone un elemento de pantalla sobre un punto del mundo; lo oculta si queda detrás de la cámara.
	local function pin(element: GuiObject, world: Vector3)
		local camera = workspace.CurrentCamera
		local point, onScreen = camera:WorldToViewportPoint(world)
		element.Visible = onScreen and point.Z > 0
		local inset = gui.AbsolutePosition
		element.Position = UDim2.fromOffset(point.X - inset.X, point.Y - inset.Y)
	end

	-- La flecha: encima del objetivo o, si no cabe a lo ancho de la pantalla, a un lado y apuntando hacia dónde girar.
	-- Queda a media altura y por dentro de los botones laterales; en teléfono, más chica y más al centro (el panel es ancho).
	local turning: Tutorial.Turn? = nil
	local function pointArrow(world: Vector3, p: number)
		local camera = workspace.CurrentCamera
		local view = camera.ViewportSize
		local halfWidth = math.tan(math.rad(camera.FieldOfView) / 2) * view.X / math.max(view.Y, 1)
		turning = Tutorial.turn(camera.CFrame:PointToObjectSpace(world), halfWidth, turning)
		if turning then
			local side = if turning == "Left" then -1 else 1
			arrow.AnchorPoint = Vector2.new(0.5, 0.5)
			arrow.Rotation = -90 * side
			local size = if compact then 56 else 84
			arrow.Size = UDim2.fromOffset(size, size)
			arrow.Position = UDim2.new(0.5 + (if compact then 0.14 else 0.3) * side, p * size / 6 * side, 0.48, 0)
			arrow.Visible = true
		else
			arrow.AnchorPoint = Vector2.new(0.5, 1)
			arrow.Rotation = 0
			arrow.Size = UDim2.fromOffset(60, 60)
			pin(arrow, world)
		end
	end

	-- Línea del personaje al objetivo.
	local beam = Instance.new("Beam")
	beam.Name = "LineaTutorial"
	beam.Enabled = false
	beam.FaceCamera = true
	beam.Width0, beam.Width1 = 1, 1
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(GOLD)
	local chevron = icon("TutorialChevron")
	if chevron ~= "" then
		beam.Texture = chevron
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 2.5
		beam.TextureSpeed = 1.5
		beam.Transparency = NumberSequence.new(0.1)
	else
		beam.Transparency = NumberSequence.new(0.15)
	end
	beam.Parent = workspace.Terrain
	local a0 = Instance.new("Attachment")
	a0.Name = "TutorialDesde"
	a0.Parent = workspace.Terrain
	local a1 = Instance.new("Attachment")
	a1.Name = "TutorialHasta"
	a1.Parent = workspace.Terrain
	beam.Attachment0, beam.Attachment1 = a0, a1

	local current: string? = nil
	local goal: BasePart? = nil
	local pulseButton: GuiObject? = nil
	local pulseScale: UIScale? = nil

	local function clear()
		banner.Visible = false
		arrow.Visible = false
		hand.Visible = false
		handBlock = nil
		beam.Enabled = false
		goal = nil
		turning = nil
		if pulseScale then
			pulseScale:Destroy()
			pulseScale = nil
		end
		pulseButton = nil
	end

	local function show(step: string?)
		clear()
		current = step
		if not step then
			return
		end
		banner.Text = TEXT[step] or ""
		banner.Visible = true
		goal = target(step)
		beam.Enabled = goal ~= nil or step == "Descend"
		if step == "Return" then
			SideMenu.reveal() -- en teléfono, que el botón no quede escondido en el panel
			local button = gui.Parent and gui.Parent:FindFirstChild("Teletransportar", true)
			if button and button:IsA("GuiObject") then
				pulseButton = button
				local scale = Instance.new("UIScale")
				scale.Name = "PulsoTutorial"
				scale.Parent = button
				pulseScale = scale
			end
		end
	end

	Remotes.get("Notify").OnClientEvent:Connect(function(code: any)
		if code == "Upgraded" and os.clock() - noUpgradesAt < FIRST_WINDOW then
			firstUpgrade = true
		end
	end)

	local lastCheck = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if now - lastCheck > 0.3 then
			lastCheck = now
			local info = readInfo(root)
			local step = if info then Tutorial.step(info) else nil
			if step ~= current then
				show(step)
			end
			if current == "Dig" and root and root:IsA("BasePart") then
				handBlock = nearestBlock(root)
			end
		end
		local p = UiStyle.pulse(now, 1)
		if goal and goal.Parent then
			-- El altar lleva la corona flotando encima: su altura real viene en el atributo "AlturaFlecha".
			local custom = goal:GetAttribute("AlturaFlecha")
			local top = if typeof(custom) == "number" then custom else goal.Size.Y / 2
			pointArrow(goal.Position + Vector3.new(0, top + 1 + p * 1.2, 0), p)
			a1.WorldPosition = goal.Position - Vector3.new(0, goal.Size.Y / 2 - 0.4, 0)
			if root and root:IsA("BasePart") then
				-- vive en el terreno (no en el personaje) para no destruirse al reaparecer
				a0.WorldPosition = root.Position - Vector3.new(0, 2.4, 0)
			end
		end
		if current == "Descend" and root and root:IsA("BasePart") then
			local mouth = PitLayout.mouthNear(root.Position)
			pointArrow(mouth + Vector3.new(0, 1 + p * 1.2, 0), p)
			a0.WorldPosition = root.Position - Vector3.new(0, 2.4, 0)
			a1.WorldPosition = mouth
		end
		local block = handBlock
		if block and block.Parent then
			pin(hand, block.Position + Vector3.new(0, block.Size.Y / 2 + 0.3 + p * 0.6, 0))
		else
			hand.Visible = false
		end
		if pulseScale and pulseButton then
			pulseScale.Scale = 1 + 0.15 * p
		end
	end)
end

return TutorialView
