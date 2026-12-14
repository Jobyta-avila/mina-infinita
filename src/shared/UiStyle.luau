--!strict
-- Estilo común de botones y paneles. Las imágenes (hechas en Figma) van en Images; un id vacío usa el color de respaldo.

export type Kind =
	"Primary"
	| "Disabled"
	| "Bought"
	| "Cooldown"
	| "Close"
	| "RowUnlocked"
	| "RowLocked"
	| "RowSoon"
	| "PanelHUD"
	| "PanelHUDAlert"
	| "BannerWarning"
	| "BarBg"
	| "BarFill"
	| "BarFillFull"
	| "ModalWindow"
	| "Prestige"
	| "Tab"
	| "TabActive"
	| "Max"

type Imageable = ImageButton | ImageLabel

local RelicConfig = require(script.Parent.RelicConfig)

local UiStyle = {}

-- Único lugar con ids de imágenes. Estilo arcade (assets/ui/arcade), dibujadas a 2x: se usan con SliceScale 0.5.
-- Botones 128x80 (esquina 22 + labio abajo), cápsulas del HUD 128x80, filas 256x64.
local BUTTON = Rect.new(24, 22, 104, 52)
local HUD = Rect.new(28, 28, 100, 52)
local ROW = Rect.new(16, 16, 240, 48)
local BAR_FILL = Rect.new(10, 10, 54, 16)
UiStyle.Images = {
	Primary = { id = "rbxassetid://123437042640327", slice = BUTTON },
	Disabled = { id = "rbxassetid://119791621306618", slice = BUTTON },
	Bought = { id = "rbxassetid://118366893865346", slice = BUTTON },
	Cooldown = { id = "rbxassetid://119791621306618", slice = BUTTON }, -- igual que Disabled
	Close = { id = "rbxassetid://121644296149177", slice = BUTTON },
	RowUnlocked = { id = "rbxassetid://92915621251464", slice = ROW },
	RowLocked = { id = "rbxassetid://95196776682935", slice = ROW },
	RowSoon = { id = "rbxassetid://93069897177718", slice = ROW },
	PanelHUD = { id = "rbxassetid://104462349932483", slice = HUD },
	PanelHUDAlert = { id = "rbxassetid://139592333881822", slice = HUD },
	BannerWarning = { id = "rbxassetid://81191986721747", slice = ROW },
	BarBg = { id = "rbxassetid://130967120320620", slice = Rect.new(12, 12, 116, 20) },
	BarFill = { id = "rbxassetid://99312557645053", slice = BAR_FILL },
	BarFillFull = { id = "rbxassetid://119127815514903", slice = BAR_FILL },
	ModalWindow = { id = "rbxassetid://125761651108284", slice = Rect.new(24, 24, 104, 104) },
	Prestige = { id = "rbxassetid://90859050457486", slice = BUTTON },
	Tab = { id = "rbxassetid://90591695175769", slice = BUTTON },
	TabActive = { id = "rbxassetid://108616766884286", slice = BUTTON },
	Max = { id = "rbxassetid://94228126347250", slice = BUTTON },
} :: { [Kind]: { id: string, slice: Rect } }

UiStyle.LockIcon = "rbxassetid://100138150763979"
-- Ícono de Cristales para el HUD y el panel; vacío = texto "💎".
UiStyle.CrystalIcon = "rbxassetid://116715048255151"
-- Íconos de las cápsulas del HUD, botones laterales cuadrados (con el ícono dibujado) e insignia "!".
UiStyle.Icons = {
	Coin = "rbxassetid://139860944201979",
	Backpack = "rbxassetid://76532458072327",
	Pin = "rbxassetid://131406482653219",
	Badge = "rbxassetid://88920865061351",
	SideTravel = "rbxassetid://85055022757064",
	SideCollection = "rbxassetid://86428822298186",
	SideAdmin = "rbxassetid://126717680627112",
}

-- Letra del estilo arcade: redondeada y gruesa, con contorno oscuro.
UiStyle.Font = Enum.Font.FredokaOne
UiStyle.Ink = Color3.fromHex("1B1424")

-- Contorno oscuro para un texto (UIStroke); no duplica si ya tiene.
function UiStyle.outline(label: TextLabel, thickness: number?)
	label.Font = UiStyle.Font
	label.TextStrokeTransparency = 1
	local stroke = label:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Color = UiStyle.Ink
	stroke.Thickness = thickness or 2
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
end

-- Letra de títulos, récords y portales: de aventura, con contorno oscuro. Contadores y descripciones siguen en Font.
UiStyle.TitleFont = Enum.Font.LuckiestGuy

function UiStyle.title(label: TextLabel, thickness: number?)
	UiStyle.outline(label, thickness)
	label.Font = UiStyle.TitleFont
end

-- Carteles flotantes (BillboardGui) de un lugar, como los del spawn: pasan a la letra de títulos.
function UiStyle.titleSigns(place: Instance)
	for _, d in place:GetDescendants() do
		local gui = if d:IsA("TextLabel") then d:FindFirstAncestorWhichIsA("LayerCollector") else nil
		if gui and gui:IsA("BillboardGui") then
			(d :: TextLabel).Font = UiStyle.TitleFont
		end
	end
end

UiStyle.Fallback = {
	Primary = Color3.fromRGB(60, 150, 80),
	Disabled = Color3.fromRGB(90, 90, 90),
	Bought = Color3.fromRGB(70, 120, 120),
	Cooldown = Color3.fromRGB(90, 90, 90),
	Close = Color3.fromRGB(120, 50, 50),
	RowUnlocked = Color3.fromRGB(40, 44, 58),
	RowLocked = Color3.fromRGB(30, 32, 42),
	RowSoon = Color3.fromRGB(34, 36, 46),
	PanelHUD = Color3.fromRGB(20, 20, 25),
	PanelHUDAlert = Color3.fromRGB(110, 30, 30),
	BannerWarning = Color3.fromRGB(150, 40, 40),
	BarBg = Color3.fromRGB(15, 15, 20),
	BarFill = Color3.fromRGB(60, 150, 80),
	BarFillFull = Color3.fromRGB(200, 60, 60),
	ModalWindow = Color3.fromRGB(25, 28, 38),
	Prestige = Color3.fromRGB(140, 70, 200),
	Tab = Color3.fromRGB(84, 79, 106),
	TabActive = Color3.fromRGB(160, 98, 220),
	Max = Color3.fromRGB(200, 140, 40),
} :: { [Kind]: Color3 }

local CORNER = "Esquinas"

local function apply(gui: Imageable, kind: Kind)
	local img = UiStyle.Images[kind]
	local corner = gui:FindFirstChild(CORNER)
	if img.id ~= "" then
		gui.Image = img.id
		gui.ScaleType = Enum.ScaleType.Slice
		gui.SliceCenter = img.slice
		gui.SliceScale = 0.5
		gui.BackgroundTransparency = 1
		if corner then
			corner:Destroy()
		end
	else
		gui.Image = ""
		gui.ScaleType = Enum.ScaleType.Stretch
		gui.SliceCenter = Rect.new(0, 0, 0, 0)
		gui.SliceScale = 1
		gui.BackgroundColor3 = UiStyle.Fallback[kind]
		gui.BackgroundTransparency = 0
		if not corner then
			local c = Instance.new("UICorner")
			c.Name = CORNER
			c.CornerRadius = UDim.new(0, 8)
			c.Parent = gui
		end
	end
end

-- Imagen sin texto (paneles, barras, ventanas).
function UiStyle.image(kind: Kind): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BorderSizePixel = 0
	apply(label, kind)
	return label
end

function UiStyle.button(kind: Kind, text: string): ImageButton
	local button = Instance.new("ImageButton")
	button.AutoButtonColor = true
	button.BorderSizePixel = 0
	apply(button, kind)

	local label = Instance.new("TextLabel")
	label.Name = "Texto"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = text
	UiStyle.outline(label)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.18, 0) -- el labio de abajo: el texto queda centrado en la cara
	pad.Parent = label
	label.Parent = button
	return button
end

-- Botón lateral cuadrado: el ícono es la imagen completa y el texto va debajo (hijo "Texto", así setText sirve).
-- size es el lado en píxeles.
function UiStyle.sideButton(icon: string, text: string, size: number): ImageButton
	local button = Instance.new("ImageButton")
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Image = icon
	button.ScaleType = Enum.ScaleType.Fit
	button.Size = UDim2.fromOffset(size, size)
	local label = Instance.new("TextLabel")
	label.Name = "Texto"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 1, -2)
	label.Size = UDim2.new(1.7, 0, 0, math.floor(size * 0.3))
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = text
	UiStyle.outline(label, 2)
	label.Parent = button
	return button
end

-- Oscurece un botón lateral (por ejemplo, mientras espera).
function UiStyle.setDimmed(button: ImageButton, dimmed: boolean)
	button.ImageColor3 = if dimmed then Color3.fromRGB(120, 120, 130) else Color3.new(1, 1, 1)
end

-- Insignia roja "!" para poner en la esquina de un botón.
function UiStyle.badge(): ImageLabel
	local badge = Instance.new("ImageLabel")
	badge.Name = "Aviso"
	badge.BackgroundTransparency = 1
	badge.Image = UiStyle.Icons.Badge
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.92, 0.1)
	badge.Size = UDim2.fromScale(0.38, 0.38)
	badge.ZIndex = 3
	return badge
end

-- Cambia el aspecto de un botón o imagen creados con UiStyle.
function UiStyle.setKind(gui: Imageable, kind: Kind)
	apply(gui, kind)
end

function UiStyle.setText(button: ImageButton, text: string)
	local label = button:FindFirstChild("Texto")
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

function UiStyle.lockIcon(): GuiObject
	if UiStyle.LockIcon ~= "" then
		local icon = Instance.new("ImageLabel")
		icon.Name = "Candado"
		icon.BackgroundTransparency = 1
		icon.Image = UiStyle.LockIcon
		icon.ScaleType = Enum.ScaleType.Fit
		return icon
	end
	local label = Instance.new("TextLabel")
	label.Name = "Candado"
	label.BackgroundTransparency = 1
	label.Text = "🔒"
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	return label
end

-- Reliquias y títulos -------------------------------------------------------------------------------------------

-- Color principal de cada rareza y de cada estilo de título (el chat usa el primero del degradado).
UiStyle.RarityColor = {
	Comun = Color3.fromHex("94A3B8"),
	Rara = Color3.fromHex("38BDF8"),
	Mitica = Color3.fromHex("C084FC"),
} :: { [string]: Color3 }
UiStyle.RarityName = { Comun = "Común", Rara = "Rara", Mitica = "Mítica" } :: { [string]: string }
UiStyle.TitleColor = {
	Bronce = Color3.fromHex("94A3B8"),
	Gelido = Color3.fromHex("38BDF8"),
	Dorado = Color3.fromHex("FBBF24"),
	Leyenda = Color3.fromHex("C084FC"),
} :: { [string]: Color3 }
-- Botón del álbum (libro) y banner de hallazgo, hechos en Figma; vacío = respaldo de color y texto.
UiStyle.CollectionIcon = UiStyle.Icons.SideCollection
UiStyle.RelicBanner = "rbxassetid://113311413279876" -- 512×192 a 2x, esquinas de 32

function UiStyle.titleStyle(titleId: string): string?
	local title = RelicConfig.titleById[titleId]
	return if title then title.style else nil
end

-- Lee el atributo "Relics" (ids separados por coma); ignora los que no existen.
function UiStyle.parseRelics(list: any): { [string]: boolean }
	local owned = {}
	if typeof(list) ~= "string" then
		return owned
	end
	for _, id in string.split(list, ",") do
		if RelicConfig.byId[id] then
			owned[id] = true
		end
	end
	return owned
end

function UiStyle.crystalIcon(): GuiObject
	if UiStyle.CrystalIcon ~= "" then
		local icon = Instance.new("ImageLabel")
		icon.Name = "Cristal"
		icon.BackgroundTransparency = 1
		icon.Image = UiStyle.CrystalIcon
		icon.ScaleType = Enum.ScaleType.Fit
		return icon
	end
	local label = Instance.new("TextLabel")
	label.Name = "Cristal"
	label.BackgroundTransparency = 1
	label.Text = "💎"
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	return label
end

-- Pulso suave para brillos: 0 al empezar, 1 a medio periodo, y vuelve a 0 (coseno).
function UiStyle.pulse(t: number, period: number): number
	return (1 - math.cos((t / period) * 2 * math.pi)) / 2
end

return UiStyle
