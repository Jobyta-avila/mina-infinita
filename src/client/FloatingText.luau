--!strict
-- Textos que suben y se desvanecen: "+1 Cobre" sobre el bloque roto y "+$120" junto al contador de dinero.
-- Solo visual y solo en este cliente; cada texto se destruye solo.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local UiStyle = require(game:GetService("ReplicatedStorage").Shared.UiStyle)
local VetaArt = require(script.Parent.VetaArt)

local FloatingText = {}

local WORLD_SECONDS = 0.9
local SCREEN_SECONDS = 1.1

local function makeLabel(text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = UiStyle.Font
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(20, 20, 30)
	stroke.Parent = label
	return label
end

local function fade(label: TextLabel, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	end
end

-- En el mundo, sobre un punto: sube unos 2.5 studs. "big" es para el mineral valioso del pozo; `icon`, un dibujo de
-- las láminas delante del texto.
function FloatingText.world(position: Vector3, text: string, color: Color3, big: boolean, icon: string?)
	local anchor = Instance.new("Part")
	anchor.Name = "TextoFlotante"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.Position = position + Vector3.new(0, 1.5, 0)

	local billboard = Instance.new("BillboardGui")
	billboard.Size = if big then UDim2.fromScale(9, 2) else UDim2.fromScale(6, 1.3)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 120
	billboard.Parent = anchor
	local label = makeLabel(text, color)
	label.Parent = billboard
	local art: ImageLabel? = nil
	if icon then
		-- El texto a la derecha del dibujo, y los dos centrados sobre el punto.
		label.Size, label.Position = UDim2.fromScale(0.68, 0.8), UDim2.fromScale(0.3, 0.1)
		label.TextXAlignment = Enum.TextXAlignment.Left
		local image = VetaArt.sprite(billboard, icon)
		image.AnchorPoint = Vector2.new(1, 0.5)
		image.Position = UDim2.fromScale(0.28, 0.5)
		image.Size = UDim2.fromScale(1.3, 1.3)
		image.SizeConstraint = Enum.SizeConstraint.RelativeYY
		art = image
	end
	anchor.Parent = workspace

	local rise = TweenInfo.new(WORLD_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, rise, { Position = anchor.Position + Vector3.new(0, 2.5, 0) }):Play()
	-- Se queda opaco la primera mitad y luego se desvanece.
	task.delay(WORLD_SECONDS * 0.45, function()
		fade(label, WORLD_SECONDS * 0.55)
		if art then
			TweenService:Create(art, TweenInfo.new(WORLD_SECONDS * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
		end
	end)
	Debris:AddItem(anchor, WORLD_SECONDS + 0.1)
end

-- En la pantalla, junto a un elemento del HUD: aparece debajo y sube hacia él.
function FloatingText.screen(target: GuiObject, text: string, color: Color3)
	local gui = target:FindFirstAncestorOfClass("ScreenGui")
	if not gui then
		return
	end
	local width, height = target.AbsoluteSize.X, target.AbsoluteSize.Y * 0.8
	local origin = target.AbsolutePosition - gui.AbsolutePosition
	local label = makeLabel(text, color)
	label.Name = "TextoFlotante"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Size = UDim2.fromOffset(width, height)
	label.Position = UDim2.fromOffset(origin.X + target.AbsoluteSize.X / 2, origin.Y + target.AbsoluteSize.Y * 1.9)
	label.ZIndex = 20
	label.Parent = gui

	local rise = TweenInfo.new(SCREEN_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, rise, { Position = label.Position - UDim2.fromOffset(0, target.AbsoluteSize.Y * 0.8) }):Play()
	task.delay(SCREEN_SECONDS * 0.5, fade, label, SCREEN_SECONDS * 0.5)
	Debris:AddItem(label, SCREEN_SECONDS + 0.1)
end

return FloatingText
