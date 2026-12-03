--!strict
-- Estilo común de botones. Las imágenes (hechas en Figma) se enchufan en Images; mientras estén vacías se usa el color de respaldo.

export type Kind = "Primary" | "Disabled" | "Bought" | "Close" | "RowUnlocked" | "RowLocked" | "RowSoon"

local UiStyle = {}

-- Único lugar con ids de imágenes de botones (la Tarea 9 los rellena).
UiStyle.Images = {
	Primary = { id = "", slice = Rect.new(16, 16, 48, 48) },
	Disabled = { id = "", slice = Rect.new(16, 16, 48, 48) },
	Bought = { id = "", slice = Rect.new(16, 16, 48, 48) },
	Close = { id = "", slice = Rect.new(16, 16, 48, 48) },
	RowUnlocked = { id = "", slice = Rect.new(16, 16, 48, 48) },
	RowLocked = { id = "", slice = Rect.new(16, 16, 48, 48) },
	RowSoon = { id = "", slice = Rect.new(16, 16, 48, 48) },
} :: { [Kind]: { id: string, slice: Rect } }

UiStyle.LockIcon = ""

UiStyle.Fallback = {
	Primary = Color3.fromRGB(60, 150, 80),
	Disabled = Color3.fromRGB(90, 90, 90),
	Bought = Color3.fromRGB(70, 120, 120),
	Close = Color3.fromRGB(120, 50, 50),
	RowUnlocked = Color3.fromRGB(40, 44, 58),
	RowLocked = Color3.fromRGB(30, 32, 42),
	RowSoon = Color3.fromRGB(34, 36, 46),
} :: { [Kind]: Color3 }

local function apply(button: ImageButton, kind: Kind)
	local img = UiStyle.Images[kind]
	if img.id ~= "" then
		button.Image = img.id
		button.ScaleType = Enum.ScaleType.Slice
		button.SliceCenter = img.slice
		button.BackgroundTransparency = 1
	else
		button.Image = ""
		button.BackgroundColor3 = UiStyle.Fallback[kind]
		button.BackgroundTransparency = 0
	end
end

function UiStyle.button(kind: Kind, text: string): ImageButton
	local button = Instance.new("ImageButton")
	button.AutoButtonColor = true
	apply(button, kind)
	if UiStyle.Images[kind].id == "" then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = button
	end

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

function UiStyle.setKind(button: ImageButton, kind: Kind)
	apply(button, kind)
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

return UiStyle
