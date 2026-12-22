--!strict
-- Arte del HUD "Veta Viva": piedra facetada con vetas y cristales del color de cada pozo.
-- Las láminas salen de tools/hud-veta-atlas.js (assets/ui/veta); aquí están sus ids, los colores y cómo se colocan.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local UiStyle = require(Shared.UiStyle)
local Sprites = require(script.Parent.VetaSprites)

local VetaArt = {}

VetaArt.Sheets = {
	Piedra = "rbxassetid://78469880953167",
	Botones = "rbxassetid://135176461342395",
	Dibujos = "rbxassetid://76948876993940",
	Mejoras = "rbxassetid://94309386373669",
	Equipo = "rbxassetid://121549337871310",
	Prestigio = "rbxassetid://73918929212806",
	Taller = "rbxassetid://103835806149454",
	Viajar = "rbxassetid://129828280650022",
	Diario = "rbxassetid://136007594294457",
	Reliquias1 = "rbxassetid://121155542214777",
	Reliquias2 = "rbxassetid://102818146113757",
	Album = "rbxassetid://104826465626282",
	Opinion = "rbxassetid://128786381530626",
} :: { [string]: string }

VetaArt.Color = {
	Ink = Color3.fromHex("241D30"),
	Stone = Color3.fromHex("4A4363"),
	Dark = Color3.fromHex("2A2539"),
	Cream = Color3.fromHex("FFF5E3"),
	Muted = Color3.fromHex("D3CBDD"),
	Money = Color3.fromHex("F5C45C"),
	Crystal = Color3.fromHex("DCC4FF"),
	-- Mochila: normal, casi llena y llena (relleno y texto).
	Bag = Color3.fromHex("51D4CB"),
	BagNear = Color3.fromHex("F5C45C"),
	BagNearText = Color3.fromHex("FFDD93"),
	BagFull = Color3.fromHex("F58D92"),
	BagFullText = Color3.fromHex("FFB9BC"),
	Waiting = Color3.fromHex("8F86A3"),
	Spawn = Color3.fromHex("F5C45C"),
}

-- Color de las vetas en cada pozo. Dinero, cristales, mochila y alertas no cambian con el pozo.
local ACCENT = {
	Color3.fromHex("C68A58"),
	Color3.fromHex("B08BFA"),
	Color3.fromHex("F5C45C"),
	Color3.fromHex("FF9A57"),
	Color3.fromHex("74DEF4"),
	Color3.fromHex("7CD3A4"),
	Color3.fromHex("AFE85C"),
	Color3.fromHex("BB93FF"),
	Color3.fromHex("FFC767"),
	Color3.fromHex("83DCEB"),
}

-- pit = nil en el spawn.
function VetaArt.accent(pit: number?): Color3
	return if pit then ACCENT[pit] or VetaArt.Color.Spawn else VetaArt.Color.Spawn
end

-- Nombre del dibujo de un mineral, a partir de su modelo ("Block_Obsidian" -> "min_Obsidian").
function VetaArt.oreSprite(ore: Config.Ore): string?
	local model = ore.model
	local name = if model then "min_" .. string.gsub(model, "^Block_", "") else nil
	return if name and Sprites[name] then name else nil
end

-- Pone (o cambia) el dibujo de una imagen, sin moverla.
function VetaArt.setSprite(label: ImageLabel | ImageButton, name: string)
	local sprite = Sprites[name]
	label.Image = VetaArt.Sheets[sprite.sheet]
	label.ImageRectOffset = sprite.rect.Min
	label.ImageRectSize = Vector2.new(sprite.rect.Width, sprite.rect.Height)
	local slice = sprite.slice
	if slice then
		label.ScaleType = Enum.ScaleType.Slice
		label.SliceCenter = slice
		label.SliceScale = 1 / sprite.scale
	else
		label.ScaleType = Enum.ScaleType.Stretch
	end
end

-- Pieza colocada en su zona de diseño; (x, y) es el origen de la pieza a la que pertenece.
function VetaArt.sprite(parent: Instance, name: string, x: number?, y: number?, z: number?): ImageLabel
	local box = Sprites[name].box
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = UDim2.fromOffset((x or 0) + box.Min.X, (y or 0) + box.Min.Y)
	label.Size = UDim2.fromOffset(box.Width, box.Height)
	label.ZIndex = z or 1
	VetaArt.setSprite(label, name)
	label.Parent = parent
	return label
end

-- Dibujo cuadrado (icono o mineral) con su esquina en x, y.
function VetaArt.icon(parent: Instance, name: string, x: number, y: number, size: number, z: number?): ImageLabel
	local label = VetaArt.sprite(parent, name, 0, 0, z)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(size, size)
	return label
end

-- Texto centrado en cy; si no cabe en el ancho, se encoge.
function VetaArt.text(
	parent: Instance,
	name: string,
	x: number,
	cy: number,
	width: number,
	size: number,
	color: Color3,
	align: Enum.TextXAlignment?
): TextLabel
	local height = math.ceil(size * 1.3)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(x, cy - height / 2)
	label.Size = UDim2.fromOffset(width, height)
	label.Font = UiStyle.Font
	label.TextColor3 = color
	label.TextScaled = true
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	label.ZIndex = 5
	label.Text = ""
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = math.round(size * 1.18) -- el tamaño de Roblox mide la línea completa, no la letra
	limit.MinTextSize = 1
	limit.Parent = label
	label.Parent = parent
	return label
end

function VetaArt.lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

-- Un movimiento por objeto y canal: el nuevo cancela al anterior. Con movimiento reducido, el cambio es directo.
local running: { [Instance]: { [string]: Tween } } = setmetatable({}, { __mode = "k" }) :: any
function VetaArt.tween(object: Instance, channel: string, info: TweenInfo, goal: { [string]: any })
	local channels = running[object]
	if not channels then
		channels = {}
		running[object] = channels
	end
	if channels[channel] then
		channels[channel]:Cancel()
		channels[channel] = nil
	end
	if GuiService.ReducedMotionEnabled then
		for property, value in goal do
			(object :: any)[property] = value
		end
		return
	end
	local tween = TweenService:Create(object, info, goal)
	channels[channel] = tween
	tween:Play()
end

local PULSE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
-- Un solo latido: crece y vuelve a su tamaño.
function VetaArt.pulse(object: GuiObject, amount: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = object
		-- Crece desde el centro, sin moverse de su sitio.
		local shift, size = Vector2.new(0.5, 0.5) - object.AnchorPoint, object.Size
		object.AnchorPoint = Vector2.new(0.5, 0.5)
		object.Position += UDim2.fromOffset(size.X.Offset * shift.X, size.Y.Offset * shift.Y)
	end
	local target = scale :: UIScale
	target.Scale = amount
	VetaArt.tween(target, "pulse", PULSE, { Scale = 1 })
end

function VetaArt.reducedMotion(): boolean
	return GuiService.ReducedMotionEnabled
end

return VetaArt
