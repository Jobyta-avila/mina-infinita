--!strict
-- Piezas y ventana que comparten los menús "Veta Viva" (Mejoras, Prestigio, Taller y Teletransportar): botones, emblemas, placas, velo,
-- contador, cerrar y sus movimientos. Cada menú coloca lo suyo en UpgradeView.luau y PrestigeView.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local UiStyle = require(Shared.UiStyle)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)

local VetaWindow = {}

local C = VetaArt.Color
local VIOLET = Color3.fromHex("B08BFA")
local GOLD_TEXT = Color3.fromHex("FFE3A0")
local VEIL = 0.55

local DOWN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local UP = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local OPEN = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local BURST = TweenInfo.new(0.56, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SHAKE = TweenInfo.new(0.045, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

-- ---------- piezas ----------

local function frame(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

-- Pieza estirable: cubre (x, y, w, h) y deja fuera `out` px de contorno.
local function stretch(parent: Instance, sprite: string, x: number, y: number, w: number, h: number, out: number, z: number): ImageLabel
	local label = VetaArt.sprite(parent, sprite, 0, 0, z)
	label.Position = UDim2.fromOffset(x - out, y - out)
	label.Size = UDim2.fromOffset(w + 2 * out, h + 2 * out)
	return label
end

export type Line = { text: string, size: number, color: Color3?, icon: string? } -- icon = dibujo delante del texto
export type Button = {
	button: ImageButton,
	base: ImageLabel,
	face: Frame,
	skin: ImageLabel,
	icon: ImageLabel,
	labels: { TextLabel },
	w: number,
	h: number,
	q: string,
	kind: string, -- "Oro" compra con dinero, "Ritual" con Cristales, "Seguro" pide confirmar, "Max", "Gris" no alcanza, "Hecho" ya está, "Piedra" selector
	signature: string,
}

local LETTER: { [string]: Color3 } = {
	Oro = C.Ink,
	Max = Color3.new(1, 1, 1),
	Gris = C.Muted,
	Hecho = Color3.fromHex("D8FFFA"),
	Piedra = C.Cream,
	Ritual = Color3.new(1, 1, 1),
	Seguro = Color3.new(1, 1, 1),
}

local function textWidth(text: string, size: number): number
	return TextService:GetTextSize(text, math.round(size * 1.18), UiStyle.Font, Vector2.new(4000, 200)).X
end

-- La cara se hunde hasta la base; el área que se pulsa no cambia.
local function wirePress(button: ImageButton, face: Frame, focus: ImageLabel, depth: number)
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Image = ""
	local none = Instance.new("Frame")
	none.BackgroundTransparency = 1
	button.SelectionImageObject = none -- el anillo propio sustituye al de Roblox
	focus.Visible = false
	button.SelectionGained:Connect(function()
		focus.Visible = true
	end)
	button.SelectionLost:Connect(function()
		focus.Visible = false
	end)
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
			VetaArt.tween(face, "press", DOWN, { Position = UDim2.fromOffset(0, depth) })
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Focus then
			VetaArt.tween(face, "press", UP, { Position = UDim2.fromOffset(0, 0) })
		end
	end)
end

local function makeButton(parent: Instance, name: string, box: { number }, m: boolean): Button
	local x, y, w, h = box[1], box[2], box[3], box[4]
	local q, depth = if m then "M" else "", if m then 4 else 6
	local button = Instance.new("ImageButton")
	button.Name = name
	button.Position = UDim2.fromOffset(x, y)
	button.Size = UDim2.fromOffset(w, h + depth)
	button.ZIndex = 4
	local focus = stretch(button, "FocoBoton" .. q, 0, 0, w, h + depth, 9, 1)
	local base = stretch(button, "BaseGris" .. q, 0, depth, w, h, 4, 2)
	local face = frame(button, "Cara", 0, 0, w, h, 3)
	local skin = stretch(face, "CaraGris" .. q, 0, 0, w, h, 4, 1)
	local icon = VetaArt.icon(face, "ico_money", 0, 0, 24, 2)
	local labels = {}
	for i = 1, 2 do
		table.insert(labels, VetaArt.text(face, "Linea" .. i, 0, 0, w, 16, C.Cream))
	end
	wirePress(button, face, focus, depth)
	button.Parent = parent
	return {
		button = button,
		base = base,
		face = face,
		skin = skin,
		icon = icon,
		labels = labels,
		w = w,
		h = h,
		q = q,
		kind = "",
		signature = "",
	}
end

local function setButton(b: Button, kind: string, lines: { Line })
	local signature = kind
	for _, line in lines do
		signature ..= "|" .. line.text
	end
	if signature == b.signature then
		return
	end
	b.signature = signature
	if b.kind ~= kind then
		b.kind = kind
		VetaArt.setSprite(b.skin, "Cara" .. kind .. b.q)
		VetaArt.setSprite(b.base, "Base" .. kind .. b.q)
	end
	local gap = if #lines > 1 then 1.2 else 1.12
	local total = 0
	for _, line in lines do
		total += line.size * gap
	end
	local top = b.h / 2 - total / 2 + (if #lines > 1 then 1.5 else 0)
	b.icon.Visible = false
	for i, label in b.labels do
		local line = lines[i]
		label.Visible = line ~= nil
		if line then
			local size = line.size
			local middle = top + size * 0.5
			local iconSize = if line.icon then size * 1.5 else 0
			local width = math.min(textWidth(line.text, size) + 4, b.w - 24 - iconSize)
			local height = math.ceil(size * 1.3)
			label.Text = line.text
			label.TextColor3 = line.color or LETTER[kind]
			label.Size = UDim2.fromOffset(width, height)
			label.Position = UDim2.fromOffset((b.w - width + iconSize) / 2, middle - height / 2)
			local limit = label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
			limit.MaxTextSize = math.round(size * 1.18)
			if line.icon then
				VetaArt.setSprite(b.icon, line.icon)
				b.icon.Visible = true
				b.icon.Size = UDim2.fromOffset(iconSize, iconSize)
				b.icon.Position = UDim2.fromOffset((b.w - width - iconSize) / 2 - 3, middle - iconSize / 2)
			end
			top += size * gap
		end
	end
end

export type Hex = { icon: ImageLabel, ring: ImageLabel, x: number, y: number }
local function makeHex(parent: Instance, icon: string, x: number, y: number, r: number, color: Color3, m: boolean): Hex
	local q, r0 = if m then "M" else "G", if m then 28 else 62
	local holder = frame(parent, "Emblema", x, y, 0, 0, 3)
	local scale = Instance.new("UIScale")
	scale.Scale = r / r0
	scale.Parent = holder
	VetaArt.sprite(holder, "Hex" .. q, 0, 0, 1)
	local ring = VetaArt.sprite(holder, "Aro" .. q, 0, 0, 2)
	ring.ImageColor3 = color
	local size = r0 * 1.56
	return { icon = VetaArt.icon(holder, icon, -size / 2, -size / 2 - 1, size, 3), ring = ring, x = x, y = y }
end

-- Placa con el nivel; (x, y) es su centro.
local function makePlate(parent: Instance, x: number, y: number, m: boolean): (Frame, TextLabel)
	local w, h = if m then 62 else 104, if m then 19 else 30
	local plate = frame(parent, "Placa", x - w / 2, y - h / 2, w, h, 5)
	stretch(plate, if m then "PlacaM" else "Placa", 0, 0, w, h, 3, 1)
	return plate, VetaArt.text(plate, "Nivel", 8, h / 2, w - 16, if m then 13.5 else 19, C.Cream)
end

local function makeCrystals(parent: Instance, x: number, y: number, size: number, color: Color3, z: number): Frame
	local holder = frame(parent, "Cristales", x, y, 0, 0, z)
	local scale = Instance.new("UIScale")
	scale.Scale = size
	scale.Parent = holder
	VetaArt.sprite(holder, "Brote", 0, 0, 1).ImageColor3 = color
	VetaArt.sprite(holder, "BroteTinta", 0, 0, 1)
	return holder
end

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
-- Texto fijo; a la derecha, `x` es donde termina.
local function write(
	parent: Instance,
	text: string,
	x: number,
	cy: number,
	width: number,
	size: number,
	color: Color3,
	align: Enum.TextXAlignment?
): TextLabel
	local label = VetaArt.text(parent, "Texto", if align == RIGHT then x - width else x, cy, width, size, color, align)
	label.Text = text
	return label
end

VetaWindow.Violet = VIOLET
VetaWindow.GoldText = GOLD_TEXT
VetaWindow.frame = frame
VetaWindow.stretch = stretch
VetaWindow.textWidth = textWidth
VetaWindow.wirePress = wirePress
VetaWindow.makeButton = makeButton
VetaWindow.setButton = setButton
VetaWindow.makeHex = makeHex
VetaWindow.makePlate = makePlate
VetaWindow.makeCrystals = makeCrystals
VetaWindow.write = write

-- ---------- ventana ----------

export type Options = {
	compact: boolean,
	w: number,
	h: number,
	scale: number,
	centerY: number, -- px de pantalla
	sprite: string, -- fondo de la ventana
	icon: string,
	iconBox: { number }, -- x, y, tamaño
	title: string,
	titleWidth: number?, -- si el título es largo
	chip: string?, -- "Dinero", "Cristales", "Mochila" o nada
	chipAt: { number }?, -- dónde va el contador, si no es arriba a la derecha
	close: () -> (),
}

-- Velo y marco vacío, en medidas de diseño, donde se coloca cada ventana.
function VetaWindow.stage(gui: ScreenGui, w: number, h: number, scale: number, centerY: number): (Frame, Frame, UIScale)
	local veil = Instance.new("Frame")
	veil.Name = "Velo"
	veil.AnchorPoint = Vector2.new(0.5, 0.5)
	veil.Position = UDim2.fromScale(0.5, 0.5)
	veil.Size = UDim2.new(1, 600, 1, 600) -- también tapa los bordes fuera del área segura
	veil.BackgroundColor3 = Color3.fromHex("1C1728")
	veil.BackgroundTransparency = VEIL
	veil.BorderSizePixel = 0
	veil.Parent = gui

	local root = frame(gui, "Ventana", 0, 0, w, h, 2)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.new(0.5, 0, 0, centerY)
	root.Active = true -- los clics no atraviesan la ventana
	root.SelectionGroup = true
	root.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	root.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	root.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	root.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	local rootScale = Instance.new("UIScale")
	rootScale.Scale = scale
	rootScale.Parent = root
	return veil, root, rootScale
end

-- Velo, ventana, título, contador y botón de cerrar. `class` es la vista que la usa.
function VetaWindow.new(class: any, gui: ScreenGui, o: Options): any
	local self: any = setmetatable({}, class)
	local m, w, h = o.compact, o.w, o.h
	local q = if m then "M" else ""
	self.compact = m
	self.buttons = {}
	self.boxes = {}
	self.waiting = nil
	self.alive = true
	self.scaleGoal = o.scale

	local root
	self.veil, root, self.rootScale = VetaWindow.stage(gui, w, h, o.scale, o.centerY)
	self.root = root

	self.back = stretch(root, o.sprite, 0, 0, w, h, 4, 2)
	VetaArt.icon(root, o.icon, o.iconBox[1], o.iconBox[2], o.iconBox[3], 4)
	if m then
		makeCrystals(root, 26, 8, 0.7, VIOLET, 1)
		write(root, o.title, 74, 24, o.titleWidth or 130, 25, C.Cream, LEFT)
	else
		makeCrystals(root, 52, 14, 1.5, VIOLET, 1)
		makeCrystals(root, w - 120, 12, 1.2, VIOLET, 1)
		VetaArt.sprite(root, "Esquina", 6, 8, 3)
		VetaArt.sprite(root, "EsquinaD", w - 6, 8, 3)
		write(root, o.title, 168, 46, o.titleWidth or 300, 46, C.Cream, LEFT)
	end

	-- Dinero, Cristales o Mochila, para no tener que mirar fuera del menú.
	if o.chip == nil then
		-- sin contador (Teletransportar)
	elseif o.chip == "Mochila" then
		local size = if m then 1 else 1.32
		local chip = HudView.bagFrame(root, size)
		local at = o.chipAt or { w - chip.Size.X.Offset - (if m then 62 else 146), if m then 0 else 12 }
		chip.Position = UDim2.fromOffset(at[1], at[2])
		chip.ZIndex = 4
		local icon, set = HudView.bagMeter(chip, size)
		self.chip, self.chipIcon, self.setChip = chip, icon, set
	else
		local chipName: string = o.chip
		local isMoney = chipName == "Dinero"
		local chipW = if isMoney then (if m then 118 else 226) else (if m then 86 else 178)
		local chipH = if m then 40 else 70
		local chip = frame(root, chipName, w - chipW - (if m then 62 else 146), if m then 3 else 9, chipW, chipH, 4)
		VetaArt.sprite(chip, chipName .. q, 0, 0, 1)
		VetaArt.sprite(chip, "Veta" .. chipName .. q, 0, 0, 2).ImageColor3 = C.Money
		local coinSize = if m then 46 else 84
		local coinX = if m then -8 else -14
		VetaArt.icon(chip, if isMoney then "ico_money" else "ico_crystal", coinX, (chipH - coinSize) / 2 - 1, coinSize, 3)
		local textX = if m then 37 else 72
		local text = VetaArt.text(
			chip,
			"Texto",
			textX,
			chipH / 2 - (if m then 1.5 else 3),
			chipW - textX - (if m then 10 else 20),
			if m then 19 else 31,
			if isMoney then C.Money else C.Crystal
		)
		self.chip = chip
		self.setChip = HudView.counter(text, function(n)
			local amount = math.max(0, math.floor(n))
			return if isMoney then Formulas.formatMoney(amount) else HudView.thousands(amount)
		end)
	end

	-- Cerrar.
	local R = if m then 22 else 38
	local close = Instance.new("ImageButton")
	close.Name = "Cerrar"
	close.Position = UDim2.fromOffset(if m then w - 52 else w - 112, if m then -1 else 5)
	close.Size = UDim2.fromOffset(R * 2, R * 2)
	close.ZIndex = 5
	local closeFocus = VetaArt.sprite(close, "FocoG", 0, 0, 1)
	local grow = (R + 6) / 68
	closeFocus.Position = UDim2.fromOffset(R - 77 * grow, R - 77 * grow)
	closeFocus.Size = UDim2.fromOffset(154 * grow, 156 * grow)
	VetaArt.sprite(close, "CerrarBase" .. q, R, R, 2)
	local closeFace = frame(close, "Cara", 0, 0, R * 2, R * 2, 3)
	VetaArt.sprite(closeFace, "Cerrar" .. q, R, R, 1)
	wirePress(close, closeFace, closeFocus, if m then 3 else 6)
	close.Parent = root
	close.Activated:Connect(o.close)
	return self
end

-- Zona que se desplaza, en teléfono.
function VetaWindow.scroller(self: any, name: string, x: number, y: number, w: number, h: number, contentH: number): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = name
	scroll.Position = UDim2.fromOffset(x, y)
	scroll.Size = UDim2.fromOffset(w, h)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.CanvasSize = UDim2.fromOffset(0, contentH)
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = C.Money
	scroll.Selectable = false
	scroll.ZIndex = 3
	scroll.Parent = self.root
	return scroll
end

-- Rótulo de sección: cristalito, texto y línea hasta el final del ancho.
function VetaWindow.heading(self: any, box: Instance, text: string, width: number)
	local m = self.compact
	local size, middle = if m then 16 else 21, if m then 12 else 16
	local shard = VetaArt.sprite(box, "Cristalito", 16, middle + 10, 2)
	if m then
		shard.Position = UDim2.fromOffset(5, 1)
		shard.Size = UDim2.fromOffset(14, 21)
	end
	local textX = if m then 26 else 34
	write(box, text, textX, middle, 260, size, GOLD_TEXT, LEFT)
	-- Con un 10 % de más: en pantallas pequeñas Roblox redondea la letra hacia arriba.
	local from = textX + textWidth(text, size) * 1.1 + 8
	local line = VetaArt.sprite(box, "Linea", 0, 0, 2)
	line.Position = UDim2.fromOffset(from, middle - 3)
	line.Size = UDim2.fromOffset(width - 6 - from, if m then 6 else 8)
end

-- Estado del botón: ver Button.kind.
function VetaWindow.kind(self: any, id: string): string
	return self.buttons[id].kind
end

-- Esperando la respuesta del servidor: el botón se atenúa solo si tarda.
function VetaWindow.setWaiting(self: any, id: string?)
	local old = self.waiting
	if old then
		self.buttons[old].skin.ImageColor3 = Color3.new(1, 1, 1)
	end
	self.waiting = id
	if id then
		task.delay(0.15, function()
			if self.alive and self.waiting == id then
				self.buttons[id].skin.ImageColor3 = Color3.fromHex("A8A0B5")
			end
		end)
	end
end

-- No se puede: el botón tiembla y, si es porque no alcanza (`poor`), el contador se resalta.
function VetaWindow.refuse(self: any, id: string, poor: boolean)
	if VetaArt.reducedMotion() then
		return
	end
	if poor then
		VetaArt.pulse(self.chip, 1.08)
	end
	local face = self.buttons[id].face
	local token = {}
	self.shaking = token
	task.spawn(function()
		for _, x in { -5, 5, -3, 0 } do
			if not self.alive or self.shaking ~= token then
				return
			end
			VetaArt.tween(face, "press", SHAKE, { Position = UDim2.fromOffset(x, 0) })
			task.wait(SHAKE.Time)
		end
	end)
end

-- Chispas de una compra confirmada. `levels` = niveles que subió (0 = sin cifra).
function VetaWindow.sparks(self: any, box: Instance, x: number, y: number, color: Color3, levels: number)
	if VetaArt.reducedMotion() then
		return
	end
	local m = self.compact
	local old = box:FindFirstChild("Chispas")
	if old then
		old:Destroy() -- compras seguidas: no se acumulan
	end
	local sparks = frame(box, "Chispas", x, y, 0, 0, 8)
	local size = if m then 0.55 else 1
	for i = 0, 8 do
		local shard = VetaArt.sprite(sparks, "Esquirla", 0, 0, 1)
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Position = UDim2.fromOffset(0, 0)
		shard.Size = UDim2.fromOffset(20 * size, 32 * size)
		shard.ImageColor3 = if i % 3 == 0 then GOLD_TEXT else color
		local angle, reach = i * 0.7 - 1.2, (78 + i % 3 * 22) * size
		VetaArt.tween(shard, "burst", BURST, {
			Position = UDim2.fromOffset(math.cos(angle) * reach, math.sin(angle) * reach + 20 * size),
			Rotation = i * 60,
			Size = UDim2.fromOffset(6 * size, 10 * size),
			ImageTransparency = 0.2,
		})
	end
	if levels > 0 then
		local plus = VetaArt.text(sparks, "Niveles", -50, if m then -14 else -34, 100, if m then 20 else 32, GOLD_TEXT)
		plus.Text = "+" .. levels
		local stroke = Instance.new("UIStroke")
		stroke.Color = C.Ink
		stroke.Thickness = if m then 2 else 3.5
		stroke.Parent = plus
		VetaArt.tween(plus, "rise", BURST, { Position = plus.Position - UDim2.fromOffset(0, if m then 16 else 34) })
	end
	task.delay(BURST.Time + 0.02, sparks.Destroy, sparks)
end

-- ---------- abrir y cerrar ----------

function VetaWindow.open(self: any)
	if VetaArt.reducedMotion() then
		return
	end
	self.rootScale.Scale = self.scaleGoal * 0.94
	VetaArt.tween(self.rootScale, "open", OPEN, { Scale = self.scaleGoal })
	self.veil.BackgroundTransparency = 1
	VetaArt.tween(self.veil, "open", OPEN, { BackgroundTransparency = VEIL })
	self:enter(self.boxes)
end

-- Las tarjetas entran una tras otra.
function VetaWindow.enter(self: any, boxes: { Frame })
	if VetaArt.reducedMotion() then
		return
	end
	local token = {}
	self.entering = token
	for i, box in boxes do
		box.Visible = i <= 2 -- la primera tarjeta no se oculta: ahí empieza el foco del mando
		box.Position = UDim2.fromOffset(0, 16)
		task.delay(0.03 + i * 0.026, function()
			if self.alive then
				box.Visible = true
				if self.entering == token then
					VetaArt.tween(box, "enter", OPEN, { Position = UDim2.fromOffset(0, 0) })
				else
					box.Position = UDim2.fromOffset(0, 0)
				end
			end
		end)
	end
end

-- Sin animación: para rehacer la ventana cuando cambia la pantalla.
function VetaWindow.destroy(self: any)
	self.alive = false
	self.root:Destroy()
	self.veil:Destroy()
end

-- Se encoge y se quita; desde que empieza, la vista ya no responde.
function VetaWindow.close(self: any, done: () -> ())
	self.alive = false
	if VetaArt.reducedMotion() then
		self:destroy()
		done()
		return
	end
	self.root.Interactable = false
	VetaArt.tween(self.rootScale, "open", CLOSE, { Scale = self.scaleGoal * 0.9 })
	VetaArt.tween(self.veil, "open", CLOSE, { BackgroundTransparency = 1 })
	task.delay(CLOSE.Time, function()
		self:destroy()
		done()
	end)
end

return VetaWindow
