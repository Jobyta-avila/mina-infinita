--!strict
-- Botón hexagonal de piedra para los accesos del HUD (Teletransportar, Álbum, Diario, Música, Auto).
-- Cada script crea el suyo y SideMenu decide dónde va y en qué tamaño. El área que se pulsa no cambia al hundirse.

local GuiService = game:GetService("GuiService")

local VetaArt = require(script.Parent.VetaArt)
local Sprites = require(script.Parent.VetaSprites)

local AccessButton = {}

-- "G": Teletransportar en computadora; "N": los demás; "M": teléfono.
export type Size = "G" | "N" | "M"
type Shape = { suffix: string, r: number, w: number, h: number, plate: string, plateH: number, text: number, seconds: number }
local SHAPE: { [Size]: Shape } = {
	G = { suffix = "G", r = 62, w = 150, h = 136, plate = "PlacaG", plateH = 27, text = 17, seconds = 34 },
	N = { suffix = "", r = 50, w = 104, h = 112, plate = "Placa", plateH = 27, text = 17, seconds = 28 },
	M = { suffix = "M", r = 28, w = 58, h = 64, plate = "PlacaM", plateH = 17, text = 12.5, seconds = 18 },
}

type State = {
	button: ImageButton,
	icon: string,
	label: string,
	short: string, -- texto en teléfono
	size: Size,
	accent: Color3,
	on: boolean, -- aro turquesa (Auto encendido)
	off: boolean, -- tachado y apagado (Música en silencio)
	waitLeft: number,
	waitTotal: number,
	badge: ImageLabel?,
	view: Frame?,
	ring: ImageLabel?,
	parts: { icon: ImageLabel, slash: Frame, clip: Frame, level: ImageLabel, seconds: TextLabel, text: TextLabel }?,
}
local states: { [ImageButton]: State } = setmetatable({}, { __mode = "k" }) :: any

local DOWN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local UP = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TINT = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SECOND = TweenInfo.new(1, Enum.EasingStyle.Linear)

local function ringColor(state: State): Color3
	if state.waitLeft > 0 or state.off then
		return VetaArt.Color.Waiting
	end
	return if state.on then VetaArt.Color.Bag else state.accent
end

-- Pinta el estado (textos, aro, espera) sobre las piezas ya dibujadas.
local function paint(state: State)
	local parts, ring = state.parts, state.ring
	if not parts or not ring then
		return
	end
	local shape = SHAPE[state.size]
	local waiting = state.waitLeft > 0
	parts.text.Text = if state.size == "M" then state.short else state.label
	parts.icon.ImageTransparency = if waiting then 0.7 elseif state.off then 0.4 else 0
	parts.slash.Visible = state.off
	parts.seconds.Visible = waiting
	parts.seconds.Text = string.format("%d s", state.waitLeft)
	parts.clip.Visible = waiting
	parts.level.ImageColor3 = state.accent
	VetaArt.tween(ring, "color", TINT, { ImageColor3 = ringColor(state) })
	if waiting then
		-- El hexágono se va llenando: cada segundo sube un escalón de forma continua.
		local full = shape.r * 1.52
		local from = full * (state.waitTotal - state.waitLeft) / state.waitTotal
		local to = full * (state.waitTotal - state.waitLeft + 1) / state.waitTotal
		parts.clip.Size = UDim2.fromOffset(full, from)
		VetaArt.tween(parts.clip, "level", SECOND, { Size = UDim2.fromOffset(full, to) })
	end
end

local function draw(state: State)
	local old = state.view
	if old then
		old:Destroy()
	end
	local shape = SHAPE[state.size]
	local button = state.button
	local cx, cy = shape.w / 2, shape.r
	button.Size = UDim2.fromOffset(shape.w, shape.h)

	local view = Instance.new("Frame")
	view.Name = "Vista"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Parent = button
	state.view = view

	-- Lo que se hunde al pulsar; la placa con el nombre se queda quieta.
	local face = Instance.new("Frame")
	face.Name = "Cara"
	face.BackgroundTransparency = 1
	face.Size = UDim2.fromScale(1, 1)
	face.Parent = view
	VetaArt.sprite(face, "Hex" .. shape.suffix, cx, cy, 1)
	local ring = VetaArt.sprite(face, "Aro" .. shape.suffix, cx, cy, 2)
	ring.ImageColor3 = ringColor(state)
	state.ring = ring

	local z = shape.r * 1.42
	local lift = if state.size == "M" then 2 else 4
	local icon = VetaArt.icon(face, state.icon, cx - z / 2, cy - z / 2 - lift, z, 3)

	local slash = Instance.new("Frame")
	slash.Name = "Tachado"
	slash.AnchorPoint = Vector2.new(0.5, 0.5)
	slash.Position = UDim2.fromOffset(cx, cy - lift)
	slash.Size = UDim2.fromOffset(shape.r * 1.25, math.max(4, shape.r * 0.12))
	slash.Rotation = -45
	slash.BackgroundColor3 = VetaArt.Color.BagFull
	slash.BorderSizePixel = 0
	slash.ZIndex = 4
	slash.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Color = VetaArt.Color.Ink
	stroke.Thickness = if state.size == "M" then 1.5 else 2.5
	stroke.Parent = slash
	slash.Parent = face

	local full = shape.r * 1.52
	local clip = Instance.new("Frame")
	clip.Name = "Espera"
	clip.AnchorPoint = Vector2.new(0.5, 1)
	clip.Position = UDim2.fromOffset(cx, cy + full / 2)
	clip.Size = UDim2.fromOffset(full, 0)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.ZIndex = 4
	clip.Visible = false
	clip.Parent = face
	local level = VetaArt.sprite(clip, "Nivel", 0, 0, 4)
	level.AnchorPoint = Vector2.new(0.5, 1)
	level.Position = UDim2.fromScale(0.5, 1)
	level.Size = UDim2.fromOffset(full * 1.064, full * 1.064)
	level.ImageTransparency = 0.55

	local seconds = VetaArt.text(face, "Segundos", cx - shape.r, cy - 2, shape.r * 2, shape.seconds, VetaArt.Color.Cream)
	seconds.ZIndex = 6
	seconds.Visible = false

	local plate = VetaArt.sprite(view, shape.plate, 0, shape.h - shape.plateH, 5)
	local plateW = plate.Size.X.Offset - 6
	plate.Position = UDim2.fromOffset(cx - plateW / 2 - 3, shape.h - shape.plateH - 3)
	local margin = if state.size == "M" then 5 else 10
	local text = VetaArt.text(view, "Texto", cx - plateW / 2 + margin, shape.h - shape.plateH / 2, plateW - 2 * margin, shape.text, VetaArt.Color.Cream)
	text.ZIndex = 6

	-- Foco del mando: el hexágono turquesa, por debajo de la placa para no tapar el nombre.
	local ringName = if state.size == "M" then "FocoM" else "FocoG"
	local focusBox = Sprites[ringName].box
	local grow = if state.size == "N" then shape.r / 62 else 1
	local focus = Instance.new("ImageLabel")
	focus.Name = "Foco"
	focus.BackgroundTransparency = 1
	focus.Position = UDim2.fromOffset(cx + focusBox.Min.X * grow, cy + focusBox.Min.Y * grow)
	focus.Size = UDim2.fromOffset(focusBox.Width * grow, focusBox.Height * grow)
	focus.ZIndex = 4
	focus.Visible = GuiService.SelectedObject == button
	VetaArt.setSprite(focus, ringName)
	focus.Parent = view

	local badge = state.badge
	if badge then
		local s = if state.size == "M" then 22 else 38
		badge.Position = UDim2.fromOffset(cx + shape.r * 0.74, if state.size == "M" then 7 else 14)
		badge.Size = UDim2.fromOffset(s, s)
	end
	state.parts = { icon = icon, slash = slash, clip = clip, level = level, seconds = seconds, text = text }
	paint(state)
end

function AccessButton.new(name: string, icon: string, label: string, short: string?): ImageButton
	local button = Instance.new("ImageButton")
	button.Name = name
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Image = ""
	local state: State = {
		button = button,
		icon = icon,
		label = label,
		short = short or label,
		size = "N",
		accent = VetaArt.Color.Spawn,
		on = false,
		off = false,
		waitLeft = 0,
		waitTotal = 1,
		badge = nil,
		view = nil,
		ring = nil,
		parts = nil,
	}
	states[button] = state
	draw(state)

	-- El anillo propio sustituye al de Roblox.
	local none = Instance.new("Frame")
	none.BackgroundTransparency = 1
	button.SelectionImageObject = none
	local function focused(on: boolean)
		local ring = state.view and state.view:FindFirstChild("Foco")
		if ring and ring:IsA("ImageLabel") then
			ring.Visible = on
		end
	end
	button.SelectionGained:Connect(function()
		focused(true)
	end)
	button.SelectionLost:Connect(function()
		focused(false)
	end)

	local function press(down: boolean)
		local face = state.view and state.view:FindFirstChild("Cara")
		if face and face:IsA("Frame") then
			local depth = if not down then 0 elseif state.size == "M" then 2 else 4
			VetaArt.tween(face, "press", if down then DOWN else UP, { Position = UDim2.fromOffset(0, depth) })
		end
	end
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
			press(true)
		end
	end)
	-- También se suelta si el dedo o el ratón salen del botón.
	button.InputEnded:Connect(function()
		press(false)
	end)
	return button
end

function AccessButton.setSize(button: ImageButton, size: Size)
	local state = states[button]
	if state and state.size ~= size then
		state.size = size
		draw(state)
	end
end

-- Medidas de diseño de cada tamaño (ancho, alto).
function AccessButton.sizeOf(size: Size): (number, number)
	return SHAPE[size].w, SHAPE[size].h
end

function AccessButton.setText(button: ImageButton, label: string, short: string?)
	local state = states[button]
	state.label = label
	state.short = short or label
	paint(state)
end

-- Color de las vetas del pozo en que está el jugador.
function AccessButton.setAccent(button: ImageButton, color: Color3)
	local state = states[button]
	if state then
		state.accent = color
		local ring, parts = state.ring, state.parts
		if ring and parts then
			parts.level.ImageColor3 = color
			VetaArt.tween(ring, "color", TINT, { ImageColor3 = ringColor(state) })
		end
	end
end

function AccessButton.setOn(button: ImageButton, on: boolean)
	local state = states[button]
	state.on = on
	paint(state)
end

function AccessButton.setOff(button: ImageButton, off: boolean)
	local state = states[button]
	state.off = off
	paint(state)
end

-- Espera en segundos enteros; 0 = listo. Solo se ve: la espera la decide quien llama.
function AccessButton.setWait(button: ImageButton, seconds: number, total: number)
	local state = states[button]
	state.waitLeft = seconds
	state.waitTotal = math.max(total, 1)
	paint(state)
end

-- Insignia "!" del botón; quien la pide decide cuándo se ve.
function AccessButton.badge(button: ImageButton): ImageLabel
	local state = states[button]
	local badge = VetaArt.sprite(button, "Aviso1", 0, 0, 8)
	badge.Name = "Aviso"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Visible = false
	state.badge = badge
	draw(state)
	return badge
end

return AccessButton
