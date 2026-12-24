--!strict
-- Banner de hallazgo: baja desde arriba con un destello giratorio, la rareza en su color, el ícono y
-- "¡Nueva Reliquia Descubierta!". Si se ganó un título, sigue otro banner. Los avisos se encolan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RelicConfig = require(Shared.RelicConfig)
local Remotes = require(Shared.Remotes)
local ToastTurn = require(Shared.ToastTurn)
local UiStyle = require(Shared.UiStyle)

local player = Players.LocalPlayer
local SHOW_SECONDS = 3
local TURN = "Reliquia"
local HIDDEN = UDim2.fromScale(0.5, -0.3)
local SHOWN = UDim2.fromScale(0.5, 0.27)

type Item = { top: string, main: string, color: Color3, icon: string }

local RelicToast = {}

function RelicToast.start(onFound: (pit: number) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hallazgo"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local banner = Instance.new("ImageLabel")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = HIDDEN
	banner.Size = UDim2.fromScale(0.42, 0.14)
	banner.BorderSizePixel = 0
	if UiStyle.RelicBanner ~= "" then
		banner.Image = UiStyle.RelicBanner
		banner.ScaleType = Enum.ScaleType.Slice
		banner.SliceCenter = Rect.new(32, 32, 480, 160)
		banner.SliceScale = 0.5
		banner.BackgroundTransparency = 1
		local c = Instance.new("UICorner") -- redondea el borde de color igual que la imagen
		c.CornerRadius = UDim.new(0, 16)
		c.Parent = banner
	else
		banner.BackgroundColor3 = Color3.fromHex("1E293B")
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 12)
		c.Parent = banner
	end
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(280, 70)
	limit.MaxSize = Vector2.new(560, 110)
	limit.Parent = banner
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = banner
	banner.Parent = gui

	-- Destello detrás del ícono.
	local flare = Instance.new("Frame")
	flare.Name = "Destello"
	flare.AnchorPoint = Vector2.new(0.5, 0.5)
	flare.Position = UDim2.fromScale(0.12, 0.5)
	flare.Size = UDim2.fromScale(0.2, 1.2)
	flare.BackgroundTransparency = 0.55
	flare.ZIndex = 1
	local flareRatio = Instance.new("UIAspectRatioConstraint")
	flareRatio.Parent = flare
	local flareRound = Instance.new("UICorner")
	flareRound.CornerRadius = UDim.new(1, 0)
	flareRound.Parent = flare
	local flareGradient = Instance.new("UIGradient")
	flareGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	flareGradient.Parent = flare
	flare.Parent = banner

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icono"
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.12, 0.5)
	icon.Size = UDim2.fromScale(0.16, 0.8)
	icon.ZIndex = 2
	icon.Parent = banner
	local gem = Instance.new("TextLabel")
	gem.Name = "Silueta"
	gem.BackgroundTransparency = 1
	gem.Text = "◆"
	gem.TextScaled = true
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.Position = icon.Position
	gem.Size = icon.Size
	gem.ZIndex = 2
	gem.Parent = banner

	local function line(name: string, y: number, h: number, size: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Font = UiStyle.Font
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Position = UDim2.fromScale(0.25, y)
		l.Size = UDim2.fromScale(0.72, h)
		l.ZIndex = 2
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = size
		c.Parent = l
		l.Parent = banner
		return l
	end
	local top = line("Arriba", 0.1, 0.3, 18)
	local main = line("Nombre", 0.42, 0.46, 28)

	local spin: RBXScriptConnection? = nil
	local queue: { Item } = {}
	local busy = false

	local function show(item: Item)
		top.Text = item.top
		top.TextColor3 = item.color
		main.Text = item.main
		stroke.Color = item.color
		flare.BackgroundColor3 = item.color
		icon.Image = item.icon
		icon.Visible = item.icon ~= ""
		gem.Visible = item.icon == ""
		gem.TextColor3 = item.color
		banner.Position = HIDDEN
		spin = RunService.RenderStepped:Connect(function(dt)
			flare.Rotation = (flare.Rotation + dt * 90) % 360
		end)
		local down = TweenService:Create(banner, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = SHOWN })
		down:Play()
		task.wait(SHOW_SECONDS)
		local up = TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = HIDDEN })
		up:Play()
		up.Completed:Wait()
		if spin then
			spin:Disconnect()
			spin = nil
		end
	end

	local function pump()
		if busy then
			return
		end
		busy = true
		while not ToastTurn.shared:take(TURN) do
			task.wait(0.1) -- hay una tarjeta de emblema a la vista
		end
		while #queue > 0 do
			show(table.remove(queue, 1) :: Item)
		end
		ToastTurn.shared:release(TURN)
		busy = false
	end

	-- `built`: la armó en el Álbum, donde ya la ve llegar; aquí solo sale el título si lo completó.
	Remotes.get("RelicFound").OnClientEvent:Connect(function(relicId: any, newTitles: any, built: any)
		local relic = RelicConfig.byId[relicId]
		if not relic then
			return
		end
		if built ~= true then
			onFound(relic.pit)
			table.insert(queue, {
				top = "¡Nueva Reliquia Descubierta! · " .. UiStyle.RarityName[relic.rarity],
				main = relic.name,
				color = UiStyle.RarityColor[relic.rarity],
				icon = relic.icon,
			})
		end
		if typeof(newTitles) == "table" then
			for _, id in newTitles do
				local title = RelicConfig.titleById[id]
				if title then
					table.insert(queue, {
						top = "¡Título desbloqueado!",
						main = "[" .. title.name .. "]",
						color = UiStyle.TitleColor[title.style],
						icon = "",
					})
				end
			end
		end
		task.delay(if built == true then 1 else 0, pump) -- al armar, primero se ve caer la pieza en su vitrina
	end)
end

return RelicToast
