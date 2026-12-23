--!strict
-- Aviso de emblema ganado (ver "Diseño técnico - Emblemas" en el vault): tarjeta pequeña que sube desde abajo, al centro,
-- sobre la mochila: ahí no tapa la ubicación, el tutorial ni los controles del teléfono. Uno a la vez; espera si hay un menú abierto.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementConfig = require(Shared.AchievementConfig)
local AchievementQueue = require(Shared.AchievementQueue)
local Remotes = require(Shared.Remotes)
local ToastTurn = require(Shared.ToastTurn)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

local C = VetaArt.Color
local LEFT = Enum.TextXAlignment.Left
local SHOW_SECONDS = 3.6
local READ_SECONDS = 2.5 -- si un menú lo tapa antes de esto, vuelve a salir al cerrarlo (el Diario se abre solo tras la primera venta)
local GAP_SECONDS = 0.35 -- entre un aviso y el siguiente
local OPEN = TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local SPARK = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CHIME = "rbxassetid://8807960350" -- el mismo de los momentos pequeños (Celebrations)
local SPARKS: { [string]: number } = { Comun = 6, PocoComun = 10 }

local TURN = "Emblema"

local AchievementToast = {}

-- La medalla: la imagen del emblema de Roblox o, mientras no exista, un dibujo del juego dentro de un aro.
local function medal(parent: Instance, a: AchievementConfig.Achievement, size: number, color: Color3): Frame
	local box = VetaWindow.frame(parent, "Medalla", 0, 0, size, size, 4)
	if a.badgeId > 0 then
		local image = Instance.new("ImageLabel")
		image.Name = "Imagen"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = string.format("rbxthumb://type=BadgeIcon&id=%d&w=150&h=150", a.badgeId)
		image.ZIndex = 4
		image.Parent = box
		return box
	end
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = C.Dark
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = box
	local ring = Instance.new("UIStroke")
	ring.Thickness = size * 0.07
	ring.Color = color
	ring.Parent = box
	local pad = size * 0.14
	VetaArt.icon(box, a.icon, pad, pad, size - 2 * pad, 5)
	return box
end

-- Dibuja la tarjeta en medidas de diseño, con su sitio final ya puesto.
function AchievementToast.build(gui: ScreenGui, metrics: HudScreen.Metrics, item: AchievementQueue.Item): Frame
	local m = metrics.compact
	local color = AchievementConfig.RarityColor[item.rarity]
	local w, h, disc = if m then 268 else 430, if m then 58 else 100, if m then 58 else 100
	local s = metrics.scale

	local root = VetaWindow.frame(gui, "Emblema", 0, 0, w, h, 1)
	root.AnchorPoint = Vector2.new(0.5, 1)
	-- Encima de la barra de objetos de Roblox (mide lo mismo en px en cualquier pantalla) y, en computadora, también de la
	-- mochila (HudView). En el teléfono de pie, además, por encima del control de mover y del botón de saltar.
	local bottom = if metrics.stacked then 210 * s elseif m then 78 elseif metrics.tenFoot then 130 + 128 * s else 72 + 90 * s
	root.Position = UDim2.new(0.5, disc * 0.2 * s, 1, -bottom)
	local scale = Instance.new("UIScale")
	scale.Scale = s
	scale.Parent = root

	VetaWindow.stretch(root, "Tarjeta" .. (if m then "M" else ""), 0, 0, w, h, 4, 2)
	local a = AchievementConfig.byId[item.id]
	local box = medal(root, a, disc, color)
	box.Position = UDim2.fromOffset(-disc * 0.4, (h - disc) / 2)

	local x = disc * 0.6 + (if m then 9 else 16)
	local width = w - x - (if m then 10 else 18)
	VetaWindow.write(root, item.top, x, h * 0.23, width, if m then 11 else 17, color, LEFT)
	VetaWindow.write(root, item.title, x, h * 0.5, width, if m then 16 else 26, C.Cream, LEFT)
	VetaWindow.write(root, item.detail, x, h * 0.77, width, if m then 11 else 17, C.Muted, LEFT)
	return root
end

-- Esquirlas del color de la rareza que saltan desde la medalla.
local function sparks(root: Frame, item: AchievementQueue.Item)
	if VetaArt.reducedMotion() then
		return
	end
	local box = root:FindFirstChild("Medalla") :: Frame
	local size = box.Size.X.Offset
	local center = box.Position + UDim2.fromOffset(size / 2, size / 2)
	local n = SPARKS[item.rarity] or 6
	for i = 1, n do
		local chip = VetaArt.sprite(root, "Esquirla", 0, 0, 3)
		local angle = (i + math.random() * 0.6) / n * 2 * math.pi
		local far = size * (0.75 + math.random() * 0.35)
		chip.AnchorPoint = Vector2.new(0.5, 0.5)
		chip.Position = center
		chip.Size = UDim2.fromOffset(size * 0.14, size * 0.22)
		chip.ImageColor3 = AchievementConfig.RarityColor[item.rarity]
		chip.Rotation = math.deg(angle) + 90
		VetaArt.tween(chip, "fly", SPARK, {
			Position = center + UDim2.fromOffset(math.cos(angle) * far, math.sin(angle) * far),
			ImageTransparency = 1,
		})
		Debris:AddItem(chip, SPARK.Time + 0.1)
	end
end

local function chime(item: AchievementQueue.Item)
	local sound = Instance.new("Sound")
	sound.Name = "Emblema"
	sound.SoundId = CHIME
	sound.Volume = 0.5
	sound.PlaybackSpeed = if item.rarity == "Comun" then 1.15 else 1.3
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 6)
end

function AchievementToast.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Emblemas"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1 -- encima del HUD, debajo de los menús
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local queue: { AchievementQueue.Item } = {}
	local busy = false
	local current: { root: Frame, item: AchievementQueue.Item }? = nil

	-- Devuelve si alcanzó a leerse.
	local function show(item: AchievementQueue.Item, again: boolean): boolean
		local root = AchievementToast.build(gui, HudScreen.current(), item)
		current = { root = root, item = item }
		local rest = root.Position
		if not VetaArt.reducedMotion() then
			root.Position = rest + UDim2.fromOffset(0, root.AbsoluteSize.Y + 120)
			VetaArt.tween(root, "slide", OPEN, { Position = rest })
		end
		if not again then
			chime(item)
		end
		task.delay(0.22, function()
			if root.Parent then
				sparks(root, item)
			end
		end)
		local began = os.clock()
		repeat
			task.wait(0.1)
		until os.clock() - began >= SHOW_SECONDS or HudView.covered() ~= nil
		local read = os.clock() - began >= READ_SECONDS
		local last = (current :: any).root :: Frame -- otra si se redibujó
		current = nil
		if not VetaArt.reducedMotion() then
			VetaArt.tween(last, "slide", CLOSE, { Position = last.Position + UDim2.fromOffset(0, last.AbsoluteSize.Y + 120) })
			task.wait(CLOSE.Time)
		end
		last:Destroy()
		return read
	end

	local function pump()
		if busy then
			return
		end
		busy = true
		local again = false
		while #queue > 0 do
			-- La primera mejora se compra con la tienda abierta: sale al cerrarla. Y espera si hay un banner de reliquia.
			while HudView.covered() ~= nil or not ToastTurn.shared:take(TURN) do
				task.wait(0.2)
			end
			local item = table.remove(queue, 1) :: AchievementQueue.Item
			again = not show(item, again)
			ToastTurn.shared:release(TURN)
			if again then
				table.insert(queue, 1, item)
			end
			task.wait(GAP_SECONDS)
		end
		busy = false
	end

	-- Al girar el teléfono o cambiar el tamaño de la ventana, se redibuja en su sitio.
	HudScreen.onChange(function(metrics)
		local now = current
		if now then
			now.root:Destroy()
			now.root = AchievementToast.build(gui, metrics, now.item)
		end
	end)

	Remotes.get("Achievement").OnClientEvent:Connect(function(ids: any)
		local item = AchievementQueue.item(ids)
		if not item then
			return
		end
		table.insert(queue, item)
		task.spawn(pump)
	end)

	-- Las medallas llegan antes que el primer aviso.
	task.spawn(function()
		local images = {}
		for _, a in AchievementConfig.List do
			if a.badgeId > 0 then
				table.insert(images, string.format("rbxthumb://type=BadgeIcon&id=%d&w=150&h=150", a.badgeId))
			end
		end
		if #images > 0 then
			ContentProvider:PreloadAsync(images)
		end
	end)
end

return AchievementToast
