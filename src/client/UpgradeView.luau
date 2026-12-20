--!strict
-- Vista del menú de Mejoras "Veta Viva": tarjetas de piedra con la misma dirección de arte que el HUD.
-- Solo dibuja lo que le dan y avisa de los botones; precios, compras y sonido los maneja UpgradeMenu.luau.
-- El diseño aprobado está en assets/ui/propuestas-mejoras (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

export type Stat = {
	level: number,
	now: string,
	next: string?, -- nil = ya está en su tope
	cost: number,
	maxCount: number, -- niveles que alcanza el dinero
	maxTotal: number,
}
export type Data = {
	money: number,
	stats: { [string]: Stat },
	tier: number,
	tierName: string,
	tierMult: string,
	nextPick: { name: string, mult: string, pit: number }?, -- nil = no hay otro pico
	lampOwned: boolean,
	lampPrice: number,
	pit: number,
	regenCost: number,
}

local UpgradeView: any = setmetatable({}, { __index = VetaWindow })
UpgradeView.__index = UpgradeView

UpgradeView.Stats = {
	{ id = "Power", name = "Poder", detail = "Daño por golpe", icon = "ico_power", color = Color3.fromHex("FF9A57") },
	{ id = "Speed", name = "Velocidad", detail = "Golpes por segundo", icon = "ico_speed", color = Color3.fromHex("F5C45C") },
	{ id = "Value", name = "Valor", detail = "Precio al vender", icon = "ico_value", color = Color3.fromHex("B08BFA") },
	{ id = "Capacity", name = "Capacidad", detail = "Espacio en la mochila", icon = "ico_capacity", color = Color3.fromHex("51D4CB") },
}

local C = VetaArt.Color
local VIOLET = VetaWindow.Violet
local WARM = Color3.fromHex("FFD98A")
local SLIDE = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RING = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

type Button = VetaWindow.Button
type Hex = VetaWindow.Hex
local stretch, makeButton, setButton = VetaWindow.stretch, VetaWindow.makeButton, VetaWindow.setButton
local makeHex, makePlate, makeCrystals = VetaWindow.makeHex, VetaWindow.makePlate, VetaWindow.makeCrystals
local frame, write = VetaWindow.frame, VetaWindow.write

-- ---------- ventana ----------

-- Medidas de cada tarjeta: "pc" en la cuadrícula, "fila" teléfono acostado, "pila" teléfono de pie.
local CARD_SIZE = { pc = { 572, 200 }, fila = { 776, 88 }, pila = { 354, 142 } }

export type Actions = { press: (id: string) -> (), close: () -> () }

function UpgradeView.new(gui: ScreenGui, actions: Actions)
	local metrics = HudScreen.current()
	local m = metrics.compact
	local form = if not m then "pc" elseif metrics.stacked then "pila" else "fila"
	local screen = gui.AbsoluteSize
	if screen.X < 10 then
		local camera = workspace.CurrentCamera
		screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	end
	-- Alto del contenido en teléfono: rótulos de 22 y tarjetas, con 8 de separación.
	local cardW, cardH = CARD_SIZE[form][1], CARD_SIZE[form][2]
	local regenH = if form == "pila" then 164 else cardH
	local contentH = 2 + 3 * 30 + 6 * (cardH + 8) + regenH + 8

	local w, h, scale, centerY
	if m then
		w = if form == "pila" then 378 else 808
		scale = if form == "pila"
			then math.clamp(screen.X / 390, 0.65, 1.3)
			else math.min(metrics.scale, (screen.X - 12) / w)
		local top = if form == "pila" then 60 else 50
		h = math.min(contentH + 62, screen.Y / scale - top - 6)
		centerY = (top + h / 2) * scale
	else
		w, h = 1224, 868
		local margin = if metrics.tenFoot then 80 else 16 -- la tele puede recortar los bordes
		scale = math.min(metrics.scale, (screen.Y - margin) / (h + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local q = if m then "M" else ""
	local self = VetaWindow.new(UpgradeView, gui, {
		compact = m,
		w = w,
		h = h,
		scale = scale,
		centerY = centerY,
		sprite = "Ventana" .. q,
		icon = "ico_forge",
		iconBox = if m then { 12, -8, 56 } else { 34, -26, 122 },
		title = "Mejoras",
		chip = "Dinero",
		close = actions.close,
	})
	self.cards = {}
	local root = self.root

	-- Contenido: fijo en computadora, con desplazamiento en teléfono.
	local body: GuiObject
	if m then
		body = self:scroller("Contenido", 6, 50, w - 11, h - 62, contentH)
	else
		body = frame(root, "Contenido", 0, 0, w, h, 3)
	end

	-- Cada tarjeta va en una caja que se puede deslizar sin mover su sitio. En teléfono se apilan en orden.
	local nextY = 2
	local function place(name: string, x: number, y: number, cw: number, ch: number): Frame
		if m then
			x, y = 6, nextY
			nextY += ch + 8
		end
		local box = frame(frame(body, name, x, y, cw, ch), "Caja", 0, 0, cw, ch)
		table.insert(self.boxes, box)
		return box
	end
	local function section(text: string, x: number, y: number, width: number)
		if m then
			width = cardW
		end
		local box = place("Rotulo" .. text, x, y, width, if m then 22 else 32)
		self:heading(box, text, width)
	end
	local function card(name: string, x: number, y: number, cw: number, ch: number): Frame
		local box = place(name, x, y, cw, ch)
		stretch(box, "Tarjeta" .. q, 0, 0, cw, ch, 4, 1)
		return box
	end
	local function button(parent: Instance, id: string, box: { number }): Button
		local b = makeButton(parent, id, box, m)
		self.buttons[id] = b
		b.button.Activated:Connect(function()
			actions.press(id)
		end)
		return b
	end

	-- Estadísticas.
	section("Estadísticas", 32, 100, w - 64)
	for i, def in UpgradeView.Stats do
		local box = card(def.id, 32 + ((i - 1) % 2) * 588, 140 + math.floor((i - 1) / 2) * 214, cardW, cardH)
		local hex: Hex, plate: Frame, level: TextLabel
		local P: { number }, B1: { number }, B2: { number }
		if form == "pc" then
			VetaArt.sprite(box, "VetaTarjeta", 0, 0, 2).ImageColor3 = def.color
			hex = makeHex(box, def.icon, 80, 79, 56, def.color, false)
			plate, level = makePlate(box, 80, 155, false)
			write(box, def.name, 156, 31, 190, 28, C.Cream, LEFT)
			write(box, def.detail, cardW - 22, 33, 210, 16, C.Muted, RIGHT)
			P, B1, B2 = { 156, 54, 394, 48 }, { 156, 114, 250, 52 }, { 418, 114, 132, 52 }
		else
			hex = makeHex(box, def.icon, 42, 36, 29, def.color, true)
			plate, level = makePlate(box, 42, 71.5, true)
			write(box, def.name, 84, 19, 110, 18, C.Cream, LEFT)
			if form == "fila" then
				write(box, def.detail, 190, 20, 200, 13, C.Muted, LEFT)
				P, B1, B2 = { 84, 36, 350, 36 }, { 452, 17, 190, 48 }, { 654, 17, 108, 48 }
			else
				write(box, def.detail, cardW - 14, 20, 160, 13, C.Muted, RIGHT)
				P, B1, B2 = { 84, 36, 256, 36 }, { 12, 84, 204, 46 }, { 226, 84, 114, 46 }
			end
		end
		stretch(box, "Hueco" .. q, P[1], P[2], P[3], P[4], 0, 2)
		local middle, size = P[2] + P[4] / 2 + 1, if m then 18 else 25
		local bright = VetaArt.lighten(def.color, 0.4)
		local now = VetaArt.text(box, "Actual", P[1] + P[3] * 0.05, middle, P[3] * 0.4, size, C.Cream)
		local after = VetaArt.text(box, "Siguiente", P[1] + P[3] * 0.56, middle, P[3] * 0.4, size * 1.1, bright)
		local top = VetaArt.text(box, "Tope", P[1], middle, P[3], size * 1.12, bright)
		local arrow = VetaArt.sprite(box, "Flecha", P[1] + P[3] / 2, middle, 3)
		if m then
			arrow.Position = UDim2.fromOffset(P[1] + P[3] / 2 - 13, middle - 11)
			arrow.Size = UDim2.fromOffset(26, 22)
		end
		arrow.ImageColor3 = def.color
		local full = makeButton(box, "AlMaximo", { B1[1], B1[2], B2[1] + B2[3] - B1[1], B1[4] }, m)
		full.button.Interactable = false
		setButton(full, "Hecho", { { text = "¡Al máximo!", size = if m then 17 else 22 } })
		self.cards[def.id] = {
			box = box,
			hex = hex,
			plate = plate,
			level = level,
			now = now,
			after = after,
			top = top,
			arrow = arrow,
			full = full,
			buy = button(box, "buy-" .. def.id, B1),
			max = button(box, "max-" .. def.id, B2),
			crystals = if m then nil else makeCrystals(box, cardW - 40, 6, 0.7, def.color, 1),
			color = def.color,
			nowAt = now.Position,
			afterAt = after.Position,
		}
	end

	-- Equipo: solo informa; el pico se gana en el cofre del fondo.
	section("Equipo", 32, 570, 420)
	do
		local cw = if m then cardW else 420
		local box = card("Equipo", 32, 610, cw, cardH)
		local equip: any = {}
		local x, y, hw, hh
		if m then
			equip.hex = makeHex(box, "pico_1", 42, 39, 30, C.Money, true)
			equip.name = write(box, "", 84, 29, 250, 18, C.Cream, LEFT)
			equip.mult = write(box, "", 84, 53, 250, 15.5, C.Money, LEFT)
			if form == "fila" then
				x, y, hw, hh = 396, 17, 366, 50
			else
				x, y, hw, hh = 12, 84, 328, 50
			end
		else
			equip.hex = makeHex(box, "pico_1", 70, 64, 50, C.Money, false)
			equip.name = write(box, "", 136, 42, 270, 25, C.Cream, LEFT)
			equip.mult = write(box, "", 136, 74, 270, 20, C.Money, LEFT)
			x, y, hw, hh = 18, 122, cw - 36, 54
		end
		stretch(box, "Hueco" .. q, x, y, hw, hh, 0, 2)
		local textX = if m then x + 58 else 82
		local room = x + hw - textX - 8
		equip.nextIcon = VetaArt.icon(box, "pico_2", if m then x + 5 else 22, if m then y + 2 else 122, if m then 46 else 52, 3)
		equip.nextName = write(box, "", textX, if m then y + 17 else 141, room, if m then 14.5 else 16, C.Cream, LEFT)
		equip.nextWhere = write(box, "", textX, if m then y + 36 else 161, room, if m then 13.5 else 15.5, C.Muted, LEFT)
		equip.best = write(box, "Tienes el mejor pico", x, y + hh / 2, hw, if m then 16 else 18, C.Cream)
		self.equip = equip
	end

	-- Utilidades: lámpara y regenerar.
	section("Utilidades", 468, 570, 724)
	local utilW = if m then cardW else 354
	do
		local box = card("Lampara", 468, 610, utilW, cardH)
		local hex: Hex
		if m then
			hex = makeHex(box, "ico_lantern", 42, 39, 30, VIOLET, true)
			write(box, "Lámpara de minero", 84, 29, 250, 18, C.Cream, LEFT)
			write(box, "Ilumina las profundidades", 84, 53, 250, 13.5, C.Muted, LEFT)
		else
			hex = makeHex(box, "ico_lantern", 62, 62, 46, VIOLET, false)
			write(box, "Lámpara de minero", 120, 36, 220, 21, C.Cream, LEFT)
			write(box, "Ilumina las", 120, 65, 220, 15.5, C.Muted, LEFT)
			write(box, "profundidades", 120, 84, 220, 15.5, C.Muted, LEFT)
		end
		local at = if form == "pc"
			then { 18, 122, utilW - 36, 52 }
			elseif form == "fila" then { 452, 17, 310, 48 }
			else { 12, 84, 328, 46 }
		button(box, "lamp", at)
		self.cards.lamp = { box = box, hex = hex, color = WARM }
	end
	do
		local box = card("Regenerar", 838, 610, utilW, regenH)
		local hex: Hex
		local pitAt: { number }, regenAt: { number }
		if form == "pc" then
			hex = makeHex(box, "ico_regen", 62, 62, 46, C.Bag, false)
			write(box, "Regenerar pozo", 120, 27, 220, 21, C.Cream, LEFT)
			write(box, "Vuelve a tener minerales", 120, 50, 220, 15.5, C.Muted, LEFT)
			pitAt, regenAt = { 120, 66, utilW - 138, 38 }, { 18, 122, utilW - 36, 52 }
		else
			local wide = form == "fila"
			hex = makeHex(box, "ico_regen", 42, 39, 30, C.Bag, true)
			write(box, "Regenerar pozo", 84, if wide then 29 else 20, 190, if wide then 18 else 17, C.Cream, LEFT)
			write(box, "Vuelve a tener minerales", 84, if wide then 53 else 40, 200, 13.5, C.Muted, LEFT)
			pitAt = if wide then { 290, 17, 150, 48 } else { 84, 54, 256, 42 }
			regenAt = if wide then { 452, 17, 310, 48 } else { 12, 106, 328, 46 }
		end
		local pit = button(box, "pit", pitAt)
		VetaArt.sprite(pit.face, "Punta", pitAt[3] - 24, pitAt[4] / 2, 3)
		button(box, "regen", regenAt)
		self.cards.regen = { box = box, hex = hex, color = C.Bag }
	end
	return self
end

-- ---------- estado ----------

-- Botón de pago: dorado si alcanza; si no, apagado y con lo que falta.
local function payButton(b: Button, verb: string, cost: number, money: number, m: boolean)
	local text = verb .. " " .. Formulas.formatMoney(cost)
	if money >= cost then
		setButton(b, "Oro", { { text = text, size = if m then 16 else 21, icon = "ico_money" } })
	else
		setButton(b, "Gris", {
			{ text = text, size = if m then 14.5 else 18 },
			{
				text = "Te faltan " .. Formulas.formatMoney(math.ceil(cost - money)),
				size = if m then 13 else 15.5,
				color = C.BagFullText,
			},
		})
	end
end

function UpgradeView.render(self: any, data: Data)
	local m = self.compact
	self.setChip(data.money)
	for id, stat in data.stats do
		local card = self.cards[id]
		local full = stat.next == nil
		card.level.Text = "Nv " .. stat.level
		card.now.Text = stat.now
		card.top.Text = stat.now
		card.after.Text = stat.next or ""
		card.now.Visible = not full
		card.after.Visible = not full
		card.arrow.Visible = not full
		card.top.Visible = full
		card.full.button.Visible = full
		card.buy.button.Visible = not full
		card.max.button.Visible = not full
		if card.crystals then
			card.crystals.Visible = full
		end
		if not full then
			payButton(card.buy, "Comprar", stat.cost, data.money, m)
			if stat.maxCount > 0 then
				setButton(card.max, "Max", {
					{ text = "Max ×" .. stat.maxCount, size = if m then 15.5 else 20 },
					{ text = Formulas.formatMoney(stat.maxTotal), size = if m then 13 else 15.5, color = Color3.fromHex("EADFFF") },
				})
			else
				setButton(card.max, "Gris", { { text = "Max", size = if m then 16 else 20 } })
			end
		end
	end

	local equip, nextPick = self.equip, data.nextPick
	VetaArt.setSprite(equip.hex.icon, "pico_" .. data.tier)
	equip.name.Text = data.tierName
	equip.mult.Text = "Poder " .. data.tierMult
	equip.best.Visible = nextPick == nil
	equip.nextIcon.Visible = nextPick ~= nil
	equip.nextName.Visible = nextPick ~= nil
	equip.nextWhere.Visible = nextPick ~= nil
	if nextPick then
		VetaArt.setSprite(equip.nextIcon, "pico_" .. data.tier + 1)
		equip.nextName.Text = string.format("Siguiente: %s %s", nextPick.name, nextPick.mult)
		equip.nextWhere.Text = string.format("Cofre del fondo del Pozo %d", nextPick.pit)
	end

	self.cards.lamp.hex.ring.ImageColor3 = if data.lampOwned then WARM else VIOLET
	local lamp = self.buttons.lamp
	if data.lampOwned then
		setButton(lamp, "Hecho", { { text = "Comprada", size = if m then 17 else 21 } })
	else
		payButton(lamp, "Comprar", data.lampPrice, data.money, m)
	end
	setButton(self.buttons.pit, "Piedra", { { text = "Pozo " .. data.pit, size = if m then 16 else 18 } })
	payButton(self.buttons.regen, "Regenerar", data.regenCost, data.money, m)
end

-- Compra confirmada por el servidor. `levels` = niveles que subió (0 = sin cifra).
function UpgradeView.celebrate(self: any, id: string, levels: number)
	local card = self.cards[id]
	if not card or VetaArt.reducedMotion() then
		return
	end
	local m = self.compact
	VetaArt.pulse(card.hex.icon, 1.25)
	card.hex.ring.ImageTransparency = 0.8
	VetaArt.tween(card.hex.ring, "flash", RING, { ImageTransparency = 0 })
	if card.plate then
		VetaArt.pulse(card.plate, 1.25)
		-- El valor nuevo ocupa el sitio del actual.
		card.now.Position = card.nowAt + UDim2.fromOffset(if m then 46 else 150, 0)
		VetaArt.tween(card.now, "slide", SLIDE, { Position = card.nowAt })
		card.after.Position = card.afterAt + UDim2.fromOffset(24, 0)
		card.after.TextTransparency = 1
		VetaArt.tween(card.after, "slide", SLIDE, { Position = card.afterAt, TextTransparency = 0 })
	end
	self:sparks(card.box, card.hex.x, card.hex.y, card.color, levels)
end

-- Con mando, el foco empieza en la primera compra.
function UpgradeView.focus(self: any)
	local first = self.buttons["buy-Power"].button
	GuiService.SelectedObject = if first.Visible then first else self.buttons.pit.button
end

return UpgradeView
