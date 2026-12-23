--!strict
-- Vista del "Stand de skins" Veta Viva: el probador con el personaje del jugador y un solo botón a la izquierda; las
-- tres secciones y sus vitrinas a la derecha (arriba y abajo en el teléfono de pie).
-- Solo dibuja lo que le dan y avisa de los botones; las reglas y los pedidos están en SkinStand.luau.
-- El diseño aprobado está en assets/ui/propuestas-skins (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local HudScreen = require(script.Parent.HudScreen)
local SkinBooth = require(script.Parent.SkinBooth)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

-- "on" puesta, "own" en la colección, "pass" a la venta, "soon" pase sin publicar, "lock" se gana jugando.
export type State = "on" | "own" | "pass" | "soon" | "lock"
export type Card = { id: string, name: string, state: State, tag: string }
export type Tab = { slot: string, name: string, icon: string, found: number, total: number }
export type Selected = {
	id: string,
	name: string,
	state: State,
	badge: string, -- "Probando" o "Lo llevas puesto"
	source: string, -- cómo se consigue, o que ya es suya
	note: string, -- aviso (los cascos tapan el pelo)
	action: string, -- texto del botón
	detail: string, -- segunda línea del botón
}
export type Data = {
	count: number,
	total: number,
	tab: string,
	tabs: { Tab },
	cards: { Card },
	selected: Selected,
	look: SkinBooth.Worn, -- lo puesto, con la pieza que se prueba en su ranura
}
export type Actions = { tab: (slot: string) -> (), pick: (id: string) -> (), main: () -> (), close: () -> () }

local SkinView: any = setmetatable({}, { __index = VetaWindow })
SkinView.__index = SkinView

local C = VetaArt.Color
local GOLD, GOLD_TEXT = C.Money, VetaWindow.GoldText
local AQUA = Color3.fromHex("8FEFE6")
local LOCK = Color3.fromHex("B9AFCB")
local HINT = Color3.fromHex("9D94B2")
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local RISE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Vitrina, franja, color de su texto y del hexágono de fondo.
local LOOKS: { [string]: { any } } = {
	on = { "Puesta", Color3.fromHex("D8FFFA"), Color3.fromHex("263B49") },
	own = { "Tuya", C.Cream, Color3.fromHex("3B305E") },
	pass = { "Venta", GOLD, Color3.fromHex("332946") },
	soon = { "Falta", C.Muted, Color3.fromHex("272238") },
	lock = { "Falta", LOCK, Color3.fromHex("272238") },
}

local frame, stretch, write = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write

local function spriteOf(id: string): string
	return "pz_" .. string.gsub(id, "^Acc_", "")
end

-- Texto de una o dos líneas que se encoge si no cabe; (x, y) es su esquina.
local function block(parent: Instance, x: number, y: number, w: number, h: number, size: number, color: Color3, align: Enum.TextXAlignment?): TextLabel
	local label = VetaArt.text(parent, "Texto", x, y + h / 2, w, size, color, align)
	label.Size = UDim2.fromOffset(w, h)
	label.Position = UDim2.fromOffset(x, y)
	label.TextWrapped = true
	label.ZIndex = 6
	return label
end

local function at(label: ImageLabel, x: number, y: number, w: number, h: number)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
end

local function makeCheck(parent: Instance, x: number, y: number, r: number, z: number): ImageLabel
	local s = r / 16
	local mark = VetaArt.sprite(parent, "MarcaCobrado", 0, 0, z)
	at(mark, x - 18 * s, y - 18 * s, 36 * s, 37 * s)
	return mark
end

function SkinView.new(gui: ScreenGui, data: Data, actions: Actions): any
	local metrics = HudScreen.current()
	local m, tall = metrics.compact, metrics.compact and metrics.stacked
	local form = if not m then "pc" elseif tall then "vertical" else "movil"
	local q = if m then "M" else ""
	local screen = gui.AbsoluteSize
	if screen.X < 10 then
		local camera = workspace.CurrentCamera
		screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	end

	local w, h, scale, centerY
	if form == "vertical" then
		w, h = 378, 746
		scale = math.min(math.clamp(screen.X / 390, 0.65, 1.3), (screen.Y - 24) / (h + 12))
		centerY = screen.Y / 2
	elseif form == "movil" then
		w, h = 808, 368
		local bar = GuiService.TopbarInset.Max.Y + 16
		scale = math.min(metrics.scale, (screen.X - 12) / w, (screen.Y - bar - 8) / (h + 6))
		centerY = bar + (h / 2 + 4) * scale
	else
		w, h = 1320, 700
		local margin = if metrics.tenFoot then 80 else 16
		scale = math.min(metrics.scale, (screen.Y - margin) / (h + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local self = VetaWindow.new(SkinView, gui, {
		compact = m,
		w = w,
		h = h,
		scale = scale,
		centerY = centerY,
		sprite = if m then "VentanaM" else "Ventana",
		icon = "pz_Hat_ClassicMiner",
		iconBox = if m then { 8, -16, 62 } else { 32, -38, 124 },
		title = if tall then "Skins" else "Stand de skins",
		titleWidth = if tall then 100 elseif m then 240 else 560,
		chip = nil,
		close = actions.close,
	})
	local root: Frame = self.root
	self.form = form
	self.actions = actions
	self.tabs = {}
	self.cards = {}

	-- Cuántas piezas tiene, arriba a la derecha.
	do
		local cw, ch = if m then 104 else 190, if m then 40 else 70
		local chip = frame(root, "Contador", w - cw - (if m then 62 else 146), if m then 3 else 9, cw, ch, 4)
		local back = VetaArt.sprite(chip, "Cristales" .. q, 0, 0, 1)
		back.Size = UDim2.fromOffset(cw + (back.Size.X.Offset - (if m then 86 else 178)), back.Size.Y.Offset)
		makeCheck(chip, if m then 16 else 28, ch / 2 - 1, if m then 11 else 19, 3)
		self.countText = VetaArt.text(chip, "Texto", if m then 32 else 60, ch / 2 - (if m then 1.5 else 3), cw - (if m then 40 else 76), if m then 18 else 28, GOLD_TEXT)
		self.chip = chip
	end

	-- Probador.
	local bx, by, bw, bh
	if form == "pc" then
		bx, by, bw, bh = 32, 102, 400, 558
	elseif form == "movil" then
		bx, by, bw, bh = 14, 54, 232, 300
	else
		bx, by, bw, bh = 12, 58, 354, 246
	end
	local booth = frame(frame(root, "Probador", bx, by, bw, bh, 3), "Caja", 0, 0, bw, bh, 3)
	table.insert(self.boxes, booth)
	stretch(booth, "Cabina" .. q, 0, 0, bw, bh, 4, 1)
	do
		local sw = if form == "vertical" then 176 else bw
		local sh = if form == "vertical" then bh elseif m then bh - 112 else bh - 176
		local floor = sh - (if m then 12 else 22)
		at(VetaArt.sprite(booth, "HazLuz", 0, 0, 2), 0, 4, sw, floor - 4)
		local pw, ph, d = sw * 0.84, if m then 14 else 26, if m then 9 else 18
		local stand = VetaArt.sprite(booth, "Tarima", 0, 0, 3)
		stand.SliceScale = (ph + d) / 88 -- más chico que el alto: solo se estira la arista
		at(stand, (sw - pw) / 2 - 2, floor - ph - 2, pw + 4, ph + d + 4)
		local top = if m then 26 else 46
		self.booth = SkinBooth.new(booth, 0, top, sw, floor + d - top, d + ph * 0.45, 4)
		local plateW, plateH = if m then 112 else 176, if m then 20 else 32
		local plate = frame(booth, "Placa", sw / 2 - plateW / 2, if m then 6 else 12, plateW, plateH, 6)
		stretch(plate, "PlacaAncha", 0, 0, plateW, plateH, 3, 1)
		self.badge = VetaArt.text(plate, "Estado", 8, plateH / 2, plateW - 16, if m then 12.5 else 18, GOLD_TEXT)
		if form == "vertical" then
			self.name = block(booth, sw + 4, 40, bw - sw - 14, 50, 20, GOLD_TEXT)
			self.source = block(booth, sw + 4, 94, bw - sw - 14, 36, 13.5, C.Muted)
			self.note = block(booth, sw + 4, 132, bw - sw - 14, 34, 12.5, HINT)
			self.buttons.main = VetaWindow.makeButton(booth, "Accion", { sw, bh - 62, bw - sw - 8, 48 }, true)
		else
			self.name = write(booth, "", 14, sh + (if m then 14 else 22), bw - 28, if m then 18 else 29, GOLD_TEXT)
			self.source = write(booth, "", 14, sh + (if m then 33 else 54), bw - 28, if m then 12 else 17, C.Muted)
			self.buttons.main = VetaWindow.makeButton(booth, "Accion", if m then { 10, bh - 58, bw - 20, 46 } else { 22, bh - 96, bw - 44, 74 }, m)
			self.name.ZIndex, self.source.ZIndex = 6, 6
		end
		self.buttons.main.button.ZIndex = 7
		self.buttons.main.button.Activated:Connect(actions.main)
	end

	-- Secciones.
	local tx, ty, tw, th, step
	if form == "pc" then
		tx, ty, tw, th, step = 454, 102, 270, 56, 283
	elseif form == "movil" then
		tx, ty, tw, th, step = 258, 54, 174, 44, 181
	else
		tx, ty, tw, th, step = 12, 314, 114, 46, 120
	end
	for k, t in data.tabs do
		local depth = if m then 3 else 5
		local button = Instance.new("ImageButton")
		button.Name = "Seccion" .. t.slot
		button.Position = UDim2.fromOffset(tx + (k - 1) * step, ty)
		button.Size = UDim2.fromOffset(tw, th + depth)
		button.ZIndex = 4
		local focus = stretch(button, "FocoBoton" .. q, 0, 0, tw, th + depth, 9, 1)
		local face = frame(button, "Cara", 0, 0, tw, th, 3)
		local skin = stretch(face, "PestanaNo" .. q, 0, 0, tw, th, 4, 1)
		VetaWindow.wirePress(button, face, focus, depth)
		local size = if form == "pc" then 50 elseif form == "movil" then 36 else 30
		local textX = size + (if form == "pc" then 24 elseif form == "movil" then 12 else 7)
		VetaArt.icon(face, spriteOf(t.icon), if form == "pc" then 14 elseif form == "movil" then 8 else 5, th / 2 - size / 2 - 1, size, 4)
		local tab: any = { button = button, skin = skin }
		if m then
			tab.name = write(face, t.name, textX, th / 2 - 9, tw - textX - 4, if form == "vertical" then 14 else 16, C.Cream, LEFT)
			tab.count = write(face, "", textX, th / 2 + 9, tw - textX - 4, 12.5, C.Muted, LEFT)
		else
			tab.name = write(face, t.name, textX, th / 2 - 1, 140, 24, C.Cream, LEFT)
			tab.count = write(face, "", tw - 18, th / 2 - 1, 50, 19, C.Muted, RIGHT)
		end
		local bar = Instance.new("Frame")
		bar.Name = "Marca"
		bar.BackgroundColor3 = GOLD
		bar.BorderSizePixel = 0
		bar.ZIndex = 6
		bar.Position = UDim2.fromOffset(if m then 9 else 13, th - (if m then 6 else 8))
		bar.Size = UDim2.fromOffset(tw - (if m then 18 else 26), if m then 4 else 6)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = bar
		bar.Parent = face
		tab.bar = bar
		button.Parent = root
		button.Activated:Connect(function()
			actions.tab(t.slot)
		end)
		self.tabs[t.slot] = tab
	end

	-- Hueco de las vitrinas: siempre lleno, sin deslizar.
	if form == "pc" then
		self.area = { 454, 182, 836, 478, 14 }
	elseif form == "movil" then
		self.area = { 260, 114, 532, 238, 10 }
	else
		self.area = { 14, 376, 350, 354, 10 }
	end
	self:build(data)

	self.spin = RunService.RenderStepped:Connect(function(dt)
		self.booth:step(dt, VetaArt.reducedMotion())
	end)
	return self
end

-- Vitrinas de la sección abierta: 3 altas, 4 en cuadro o 6 en dos filas.
function SkinView.build(self: any, data: Data)
	local m, form = self.compact, self.form
	local q = if m then "M" else ""
	for _, c in self.cards do
		c.holder:Destroy()
	end
	table.clear(self.cards)
	self.shown = data.tab
	local n = #data.cards
	local ax, ay, aw, ah, gap = table.unpack(self.area)
	local cols = if form == "vertical" then (if n == 3 then 1 else 2) elseif n == 4 then 2 else 3
	local rows = math.ceil(n / cols)
	local cw, ch = (aw - gap * (cols - 1)) / cols, (ah - gap * (rows - 1)) / rows
	for i, card in data.cards do
		local holder = frame(self.root, "Vitrina" .. i, ax + ((i - 1) % cols) * (cw + gap), ay + ((i - 1) // cols) * (ch + gap), cw, ch, 3)
		local box = frame(holder, "Caja", 0, 0, cw, ch, 3)
		local c: any = { holder = holder, box = box, id = card.id }
		local button = Instance.new("ImageButton")
		button.Name = "Boton"
		button.Size = UDim2.fromOffset(cw, ch)
		button.ZIndex = 4
		local ringOut = if m then 6 else 9
		local focus = stretch(button, "FocoBoton" .. q, 0, 0, cw, ch, ringOut + (if m then 7 else 9), 1)
		c.ring = stretch(button, "CasillaAro" .. q, 0, 0, cw, ch, ringOut, 2)
		c.ring.ImageColor3 = GOLD
		local face = frame(button, "Cara", 0, 0, cw, ch, 3)
		c.skin = stretch(face, "SkinFalta" .. q, 0, 0, cw, ch, 4, 1)
		VetaWindow.wirePress(button, face, focus, if m then 2 else 3)
		button.Parent = box

		local tagH, pad = if m then 24 else 36, if m then 7 else 12
		local tagY = ch - tagH - pad
		local ix, iy, size
		if m and ch < 150 then
			-- Vitrina baja: la pieza a la izquierda y el nombre al lado.
			size = if cw > 250 then 78 else 72
			ix, iy = 8, 6
			c.name = block(face, size + 14, 8, cw - size - 20, size - 4, if cw > 250 then 18 else 14, C.Cream, LEFT)
		else
			local big = ch > 300
			local nameH = if m then 40 elseif big then 74 else 34
			size = math.min(cw - 40, tagY - nameH - (if m then 8 else 14))
			ix = (cw - size) / 2
			iy = if m then 6 elseif big then 10 + (tagY - nameH - 14 - size) / 2 else 10
			c.name = block(face, 10, tagY - nameH, cw - 20, nameH - 2, if m then 15 elseif big then 24 else 20, C.Cream)
		end
		c.hex = VetaArt.sprite(face, "HexFondo", 0, 0, 2)
		at(c.hex, ix + size / 2 - size * 0.52, iy + size / 2 - size * 0.46, size * 1.04, size * 0.92)
		c.art = VetaArt.icon(face, spriteOf(card.id), ix, iy, size, 3)
		c.artScale = Instance.new("UIScale")
		c.artScale.Parent = c.art
		c.art.AnchorPoint = Vector2.new(0.5, 0.5)
		c.art.Position = UDim2.fromOffset(ix + size / 2, iy + size / 2)
		c.tag = stretch(face, "FranjaFalta" .. q, pad, tagY, cw - pad * 2, tagH, 2, 4)
		c.tagW, c.tagY, c.tagH, c.pad = cw - pad * 2, tagY, tagH, pad
		c.tagText = VetaArt.text(face, "Estado", pad + 8, tagY + tagH / 2, cw - pad * 2 - 16, if m then 13.5 else 18, C.Cream)
		c.tagText.ZIndex = 6
		c.lock = VetaArt.sprite(face, "Candado", 0, 0, 6)
		c.check = makeCheck(face, cw - (if m then 14 else 24), if m then 14 else 24, if m then 10 else 16, 6)
		button.Activated:Connect(function()
			self.actions.pick(card.id)
		end)
		c.button = button
		self.cards[i] = c
	end
end

-- ---------- dibujar ----------

function SkinView.render(self: any, data: Data)
	local m = self.compact
	local q = if m then "M" else ""
	self.data = data
	if self.shown ~= data.tab then
		self:build(data)
	end
	self.countText.Text = string.format("%d / %d", data.count, data.total)
	for _, t in data.tabs do
		local tab = self.tabs[t.slot]
		local on = t.slot == data.tab
		VetaArt.setSprite(tab.skin, (if on then "PestanaSi" else "PestanaNo") .. q)
		tab.bar.Visible = on
		tab.name.TextColor3 = if on then GOLD_TEXT else C.Cream
		tab.count.Text = string.format(if m then "%d de %d" else "%d/%d", t.found, t.total)
	end
	for i, card in data.cards do
		local c = self.cards[i]
		local look = LOOKS[card.state]
		local missing = card.state == "lock" or card.state == "soon"
		VetaArt.setSprite(c.skin, "Skin" .. look[1] .. q)
		VetaArt.setSprite(c.tag, "Franja" .. look[1] .. q)
		c.hex.ImageColor3 = look[3]
		c.art.ImageTransparency = if missing then 0.22 else 0
		c.name.Text = card.name
		c.name.TextColor3 = if missing then LOCK else C.Cream
		c.tagText.Text = card.tag
		c.tagText.TextColor3 = look[2]
		c.ring.Visible = card.id == data.selected.id
		c.check.Visible = card.state == "on"
		-- Con candado, el texto se corre para dejarle sitio.
		local locked = card.state == "lock"
		c.lock.Visible = locked
		local size = if m then 13.5 else 18
		local iconW, iconH = c.tagH * 0.5, c.tagH * 0.62
		local room = c.tagW - 16 - (if locked then iconW + 6 else 0)
		local start = c.pad + 8
		if locked then
			start += math.max(0, (room - VetaWindow.textWidth(card.tag, size)) / 2)
			at(c.lock, start, c.tagY + (c.tagH - iconH) / 2, iconW, iconH)
			start += iconW + 6
			room = c.pad + c.tagW - 8 - start
		end
		c.tagText.TextXAlignment = if locked then LEFT else Enum.TextXAlignment.Center
		c.tagText.Size = UDim2.fromOffset(room, c.tagText.Size.Y.Offset)
		c.tagText.Position = UDim2.fromOffset(start, c.tagText.Position.Y.Offset)
	end

	local s = data.selected
	local waiting = self.waiting == "main"
	self.badge.Text = s.badge
	self.badge.TextColor3 = if s.state == "on" then AQUA else GOLD_TEXT
	self.name.Text = s.name
	if self.note then
		self.source.Text, self.note.Text = s.source, s.note
	else
		self.source.Text = if s.note ~= "" then s.note else s.source
	end
	self.booth:dress(data.look, data.tab)

	local big, small = if m then 19 else 28, if m then 11.5 else 15
	local kind = if waiting or s.state == "lock" or s.state == "soon" then "Gris" elseif s.state == "on" then "Hecho" else "Oro"
	local lines = { { text = if waiting then self.waitText or "Un momento…" else s.action, size = if waiting or s.state == "pass" then (if m then 17.5 else 26) else big } } :: { VetaWindow.Line }
	if not waiting and s.detail ~= "" then
		table.insert(lines, {
			text = s.detail,
			size = small,
			color = if s.state == "on" then Color3.fromHex("BFF5EE") elseif s.state == "pass" then Color3.fromHex("6B4A1E") else C.Muted,
		})
	end
	VetaWindow.setButton(self.buttons.main, kind, lines)
	if not waiting then
		self.buttons.main.skin.ImageColor3 = Color3.new(1, 1, 1)
	end
end

-- ---------- movimientos ----------

-- Cambio de sección: las vitrinas suben en cascada.
function SkinView.switched(self: any)
	if VetaArt.reducedMotion() then
		return
	end
	for i, c in self.cards do
		c.box.Position = UDim2.fromOffset(0, 12)
		task.delay(i * 0.035, function()
			if self.alive and c.box.Parent then
				VetaArt.tween(c.box, "enter", RISE, { Position = UDim2.fromOffset(0, 0) })
			end
		end)
	end
end

-- Pieza elegida: su dibujo late.
function SkinView.picked(self: any, id: string)
	if VetaArt.reducedMotion() then
		return
	end
	for _, c in self.cards do
		if c.id == id then
			c.artScale.Scale = 0.9
			VetaArt.tween(c.artScale, "pop", POP, { Scale = 1 })
		end
	end
end

-- Se puso de verdad: el personaje salta. Si es una pieza nueva, el contador late.
function SkinView.wore(self: any, new: boolean)
	if new then
		VetaArt.pulse(self.chip, 1.12)
	end
	if not VetaArt.reducedMotion() then
		self.booth:hop()
	end
end

-- Con mando, el foco empieza en la pieza elegida.
function SkinView.focus(self: any)
	for _, c in self.cards do
		if c.id == self.data.selected.id then
			GuiService.SelectedObject = c.button
			return
		end
	end
	GuiService.SelectedObject = self.buttons.main.button
end

function SkinView.destroy(self: any)
	self.spin:Disconnect()
	VetaWindow.destroy(self)
end

return SkinView
