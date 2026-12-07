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

-- Único lugar con ids de imágenes. Están dibujadas a 2x: se usan con SliceScale 0.5.
local BUTTON = Rect.new(16, 16, 112, 48)
local ROW = Rect.new(16, 16, 240, 48)
local BAR_FILL = Rect.new(10, 10, 54, 16)
UiStyle.Images = {
	Primary = { id = "rbxassetid://114715823760011", slice = BUTTON },
	Disabled = { id = "rbxassetid://131805929046004", slice = BUTTON },
	Bought = { id = "rbxassetid://96074354255548", slice = BUTTON },
	Cooldown = { id = "rbxassetid://126558818060727", slice = BUTTON },
	Close = { id = "rbxassetid://129345998820562", slice = Rect.new(16, 16, 48, 48) },
	RowUnlocked = { id = "rbxassetid://136853230588138", slice = ROW },
	RowLocked = { id = "rbxassetid://94543452549063", slice = ROW },
	RowSoon = { id = "rbxassetid://129270054523248", slice = ROW },
	PanelHUD = { id = "rbxassetid://70584425402194", slice = BUTTON },
	PanelHUDAlert = { id = "rbxassetid://103228795197493", slice = BUTTON },
	BannerWarning = { id = "rbxassetid://71076281452014", slice = ROW },
	BarBg = { id = "rbxassetid://119135925860179", slice = Rect.new(12, 12, 116, 20) },
	BarFill = { id = "rbxassetid://86479652902611", slice = BAR_FILL },
	BarFillFull = { id = "rbxassetid://135544009650642", slice = BAR_FILL },
	ModalWindow = { id = "rbxassetid://80554264672167", slice = Rect.new(24, 24, 104, 104) },
	Prestige = { id = "rbxassetid://89723055562535", slice = BUTTON },
	Tab = { id = "rbxassetid://81099873148987", slice = BUTTON },
	TabActive = { id = "rbxassetid://95544444474230", slice = BUTTON },
	Max = { id = "rbxassetid://130310036546112", slice = BUTTON },
} :: { [Kind]: { id: string, slice: Rect } }

UiStyle.LockIcon = "rbxassetid://100138150763979"
-- Ícono de Cristales para el HUD y el panel; vacío = texto "💎".
UiStyle.CrystalIcon = "rbxassetid://133017891753328"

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
	label.Font = Enum.Font.GothamBold
	label.Text = text
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = label
	label.Parent = button
	return button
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
UiStyle.CollectionIcon = "rbxassetid://107918474821266"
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

return UiStyle
