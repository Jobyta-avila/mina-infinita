--!strict
-- Vista del menú "Teletransportar" Veta Viva: una tarjeta por destino (Spawn, cada pozo y el que aún no existe)
-- con su emblema, su capa más honda y, si está cerrado, qué falta. Solo dibuja lo que le dan y avisa de los
-- botones; las reglas y el envío al servidor los maneja TravelMenu.luau. Las piezas comunes están en VetaWindow.luau.
-- El diseño aprobado está en assets/ui/propuestas-viajar (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")

local BossConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").BossConfig)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

-- state: "go" se puede ir, "next" el siguiente pozo cerrado, "locked" uno más hondo, "soon" aún no existe.
export type Dest = {
	id: string, -- "go-spawn", "go-3"…
	pit: number, -- 0 = Spawn
	name: string,
	color: Color3,
	emblem: string?, -- dibujo del emblema; nil = "?"
	state: string,
	here: boolean,
	deepest: number,
	layers: number,
	need: number, -- prestigios que pide su portal (0 = ninguno)
	tier: number?, -- Tier que pide si tu pico no alcanza
}
export type Data = { dests: { Dest }, opened: number, unlocked: number, prestiges: number, wait: number }
export type Actions = { press: (id: string) -> (), close: () -> () }

local TravelView: any = setmetatable({}, { __index = VetaWindow })
TravelView.__index = TravelView

local C = VetaArt.Color
local GOLD_TEXT = VetaWindow.GoldText
local AMBER = Color3.fromHex("FFDD93")
local AQUA = Color3.fromHex("8FEFE6")
local LOCK = Color3.fromHex("B9AFCB")
local HERE = Color3.fromHex("2C6B6A")
local SHADE = Color3.fromHex("2A2539")
local STONE = Color3.fromHex("5A5276")
local LEFT = Enum.TextXAlignment.Left

local RING = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local frame, stretch, write = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write
local wirePress, makeHex = VetaWindow.wirePress, VetaWindow.makeHex

-- ---------- piezas ----------

local function paint(f: Frame, color: Color3)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
end

type Meter = { back: Frame, fill: Frame, inner: number, h: number }
local function makeMeter(parent: Instance, x: number, y: number, w: number, h: number, m: boolean, z: number): Meter
	local back = frame(parent, "Barra", x, y, w, h, z)
	paint(back, SHADE)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, if m then 3 else 4)
	corner.Parent = back
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.Ink
	stroke.Thickness = if m then 1.5 else 2
	stroke.Parent = back
	local inner = h - 4
	local fill = frame(back, "Relleno", 2, 2, 0, inner, z + 1)
	paint(fill, C.Bag)
	local shine = frame(fill, "Brillo", 0, 0, 0, math.max(1, math.round(inner * 0.45)), z + 2)
	shine.Size = UDim2.new(1, 0, 0, math.max(1, math.round(inner * 0.45)))
	paint(shine, Color3.new(1, 1, 1))
	shine.BackgroundTransparency = 0.6
	return { back = back, fill = fill, inner = w - 4, h = inner }
end

local function setMeter(bar: Meter, ratio: number, color: Color3)
	ratio = math.clamp(ratio, 0, 1)
	bar.fill.BackgroundColor3 = color
	bar.fill.Visible = ratio > 0
	bar.fill.Size = UDim2.fromOffset(bar.inner * ratio, bar.h)
end

-- Botoncito de la tarjeta: la tarjeta entera es el botón; esto solo dice qué pasa al pulsarla.
type Pill = { holder: Frame, skin: ImageLabel, base: ImageLabel, icon: ImageLabel, label: TextLabel, w: number, h: number, size: number, kind: string }
local function makePill(parent: Instance, x: number, y: number, w: number, h: number, size: number, z: number): Pill
	local holder = frame(parent, "Pastilla", x, y, w, h + 3, z)
	local base = stretch(holder, "BaseOroM", 0, 3, w, h, 4, 1)
	local skin = stretch(holder, "CaraOroM", 0, 0, w, h, 4, 2)
	local icon = VetaArt.icon(holder, "ico_portal", 0, 0, size * 1.35, 3)
	local label = VetaArt.text(holder, "Texto", 0, h / 2, w, size, C.Ink)
	label.ZIndex = 4
	return { holder = holder, skin = skin, base = base, icon = icon, label = label, w = w, h = h, size = size, kind = "" }
end

local function setPill(p: Pill, waiting: boolean, text: string)
	local kind = if waiting then "Gris" else "Oro"
	if p.kind ~= kind then
		p.kind = kind
		VetaArt.setSprite(p.skin, "Cara" .. kind .. "M")
		VetaArt.setSprite(p.base, "Base" .. kind .. "M")
	end
	p.label.Text = text
	p.label.TextColor3 = if waiting then C.Muted else C.Ink
	local q = p.size * 1.35
	local width = VetaWindow.textWidth(text, p.size) * 1.1
	local withIcon = not waiting and p.w >= 90 -- en las pastillas chicas del teléfono no cabe
	p.icon.Visible = withIcon
	local iconW = if withIcon then q + 2 else 0
	local left = (p.w - width - iconW) / 2
	p.icon.Position = UDim2.fromOffset(left, p.h / 2 - q / 2)
	p.label.Position = UDim2.fromOffset(left + iconW, p.label.Position.Y.Offset)
	p.label.Size = UDim2.fromOffset(width, p.label.Size.Y.Offset)
end

-- Placa oscura con texto; (x, y) es su centro.
local function makePlate(parent: Instance, x: number, y: number, w: number, h: number, size: number, z: number): TextLabel
	local plate = frame(parent, "Placa", x - w / 2, y - h / 2, w, h, z)
	stretch(plate, "PlacaAncha", 0, 0, w, h, 3, z)
	local text = VetaArt.text(plate, "Texto", 6, h / 2, w - 12, size, C.Cream)
	text.ZIndex = z + 1
	return text
end

-- ---------- ventana ----------

local CARD = { pc = { 373, 156 }, movil = { 256, 64 }, vertical = { 354, 48 } }

function TravelView.new(gui: ScreenGui, data: Data, actions: Actions): any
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
	local top0 = if tall then 54 else 50
	if m then
		w = if tall then 378 else 808
		scale = if tall then math.clamp(screen.X / 390, 0.65, 1.3) else math.min(metrics.scale, (screen.X - 12) / w)
		-- Acostado, la ventana baja lo justo para no quedar bajo los botones de Roblox de arriba.
		local bar = if tall then 0 else (GuiService.TopbarInset.Max.Y + 16) / scale
		local top = if tall then 64 else math.max(42, bar)
		h = math.min(if tall then 742 else 344, screen.Y / scale - top - 6)
		centerY = (top + h / 2) * scale
	else
		w, h = 1224, 860
		local margin = if metrics.tenFoot then 80 else 16 -- la tele puede recortar los bordes
		scale = math.min(metrics.scale, (screen.Y - margin) / (h + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local self = VetaWindow.new(TravelView, gui, {
		compact = m,
		w = w,
		h = h,
		scale = scale,
		centerY = centerY,
		sprite = if tall then "VentanaAltaM" elseif m then "VentanaM" else "Ventana",
		icon = "ico_portal",
		iconBox = if m then { 14, -12, 56 } else { 40, -26, 112 },
		title = "Teletransportar",
		titleWidth = if m then 214 else 440,
		close = actions.close,
	})
	local root: Frame = self.root
	self.form = form
	self.cards = {}

	local count = #data.dests
	local contentH = if form == "vertical" then 34 + count * 53 elseif form == "movil" then 4 + math.ceil(count / 3) * 70 else 0
	local page: GuiObject = if m
		then self:scroller("Contenido", 6, top0, w - 11, h - top0 - 12, contentH)
		else frame(root, "Contenido", 0, 0, w, h, 3)
	local boxes: { Frame } = self.boxes
	local function place(name: string, x: number, y: number, cw: number, ch: number): Frame
		local box = frame(frame(page, name, x + (if m then 6 else 0), y, cw, ch), "Caja", 0, 0, cw, ch)
		table.insert(boxes, box)
		return box
	end

	-- Cuántos pozos hay abiertos y si ya se puede viajar.
	local readyX, readyY, readyParent
	if form == "pc" then
		self.headBox = place("Rotulo", 32, 100, 820, 32)
		readyParent, readyX, readyY = page, 892, 116
	elseif form == "vertical" then
		self.headBox = place("Rotulo", 0, 2, 166, 24)
		readyParent, readyX, readyY = page, 182, 14
	else
		self.countText = write(root, "", 300, 25, 200, 15, GOLD_TEXT, LEFT)
		readyParent, readyX, readyY = root, w - 290, 25
	end
	do
		local r = if m then 9 else 14
		local holder = frame(readyParent, "Espera", readyX, readyY, 0, 0, 5)
		local hex = VetaArt.icon(holder, "MarcaTurquesa", 0, -r, 2 * r, 1)
		local portal = VetaArt.icon(holder, "ico_portal", r * 0.2, -r * 0.8, r * 1.6, 2)
		local text = write(holder, "", r * 2 + 8, 0, if m then 170 else 280, if m then 13 else 19, AQUA, LEFT)
		self.ready = { hex = hex, portal = portal, text = text }
	end

	-- Tarjetas: 3 por fila; en teléfono de pie, una columna.
	local cw, ch = CARD[form][1], CARD[form][2]
	local depth = if m then 2 else 3
	for i, dest in data.dests do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local x, y
		if form == "pc" then
			x, y = 32 + col * 393, 146 + row * 170
		elseif form == "movil" then
			x, y = 4 + col * 264, 4 + row * 70
		else
			x, y = 0, 34 + (i - 1) * 53
		end
		local box = place("Destino" .. dest.pit, x, y, cw, ch)
		local t: any = { box = box }
		local b = Instance.new("ImageButton")
		b.Name = dest.id
		b.Size = UDim2.fromOffset(cw, ch)
		b.ZIndex = 4
		local focus = stretch(b, "CasillaAro" .. q, 0, 0, cw, ch, 6, 1)
		focus.ImageColor3 = AQUA
		local face = frame(b, "Cara", 0, 0, cw, ch, 2)
		t.face = face
		t.skin = stretch(face, "Casilla" .. q, 0, 0, cw, ch, 4, 1)
		local strataH = if m then 21 else 42
		t.strata = VetaArt.sprite(face, "Estratos" .. q, 0, ch - strataH, 2)
		t.strata.Size = UDim2.fromOffset(cw, strataH)

		local ex, ey, er
		if form == "pc" then
			ex, ey, er = 66, 62, 46
		elseif form == "movil" then
			ex, ey, er = 30, 31, 23
		else
			ex, ey, er = 25, 24, 19
		end
		t.hex = makeHex(face, dest.emblem or "min_Stone", ex, ey, er, dest.color, m)
		t.hex.icon.Visible = dest.emblem ~= nil
		t.mystery = write(face, "?", ex - er, ey, 2 * er, er * 1.1, LOCK)
		t.mystery.ZIndex = 6
		t.mystery.Visible = dest.emblem == nil

		if form == "pc" then
			t.plate = makePlate(face, 66, 114, 108, 28, 16.5, 4)
			t.plate.Text = if dest.pit == 0 then "Superficie" else "Pozo " .. dest.pit
			t.name = write(face, "", 132, 34, cw - 146, 26, C.Cream, LEFT)
			t.line1 = write(face, "", 132, 66, cw - 146, 17, C.Muted, LEFT)
			t.line2 = write(face, "", 132, 92, cw - 146, 16, C.Muted, LEFT)
			t.tier = write(face, "", 132, 108, cw - 146, 14.5, AMBER, LEFT)
			t.meter = makeMeter(face, 132, 82, cw - 148, 14, false, 4)
			t.pill = makePill(face, cw - 130, ch - 46, 116, 34, 18, 5)
			t.lock = VetaArt.icon(face, "Candado", cw - 44, 14, 30, 6)
			t.flag = frame(face, "Aqui", 120, ch - 44, 118, 28, 5)
			paint(t.flag, HERE)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 6)
			corner.Parent = t.flag
			local stroke = Instance.new("UIStroke")
			stroke.Color = C.Ink
			stroke.Thickness = 3
			stroke.Parent = t.flag
			write(t.flag, "Estás aquí", 4, 14, 110, 16, Color3.fromHex("D8FFFA")).ZIndex = 6
		elseif form == "movil" then
			t.name = write(face, "", 60, 16, cw - 128, 15, C.Cream, LEFT)
			t.line1 = write(face, "", 60, 35, cw - 128, 12, C.Muted, LEFT)
			t.line2 = write(face, "", 60, 51, cw - 92, 11.5, C.Muted, LEFT)
			t.meter = makeMeter(face, 60, 47, cw - 132, 7, true, 4)
			t.pill = makePill(face, cw - 64, 17, 56, 28, 13, 5)
			t.lock = VetaArt.icon(face, "Candado", cw - 30, 20, 22, 6)
		else
			t.name = write(face, "", 52, 15, cw - 132, 15, C.Cream, LEFT)
			t.line1 = write(face, "", 52, 34, cw - 132, 12, C.Muted, LEFT)
			t.line2 = write(face, "", cw - 34, 34, 120, 11.5, C.Muted, Enum.TextXAlignment.Right) -- x = borde derecho
			t.pill = makePill(face, cw - 72, 9, 62, 28, 13.5, 5)
			t.lock = VetaArt.icon(face, "Candado", cw - 30, 6, 22, 6)
		end
		wirePress(b, face, focus, depth)
		b.Parent = box
		b.Activated:Connect(function()
			actions.press(dest.id)
		end)
		self.buttons[dest.id] = { face = face, skin = t.skin, button = b }
		self.cards[dest.id] = t
	end
	return self
end

-- ---------- dibujar ----------

function TravelView.render(self: any, data: Data)
	local m, form = self.compact, self.form
	self.data = data

	if self.countFor ~= data.opened then
		self.countFor = data.opened
		if self.headBox then
			self.headBox:ClearAllChildren()
			local text = if form == "pc"
				then string.format("Destinos · %d de 10 pozos abiertos", data.opened)
				else string.format("%d de 10 abiertos", data.opened)
			self:heading(self.headBox, text, self.headBox.Size.X.Offset)
		elseif self.countText then
			self.countText.Text = string.format("%d de 10 pozos abiertos", data.opened)
		end
	end

	local r = self.ready
	if data.wait > 0 then
		r.text.Text = string.format("Puedes viajar en %d s", data.wait)
		r.text.TextColor3 = AMBER
		r.hex.ImageColor3 = Color3.fromHex("8F86A3")
		r.portal.ImageTransparency = 0.6
	else
		r.text.Text = "Listo para viajar"
		r.text.TextColor3 = AQUA
		r.hex.ImageColor3 = Color3.new(1, 1, 1)
		r.portal.ImageTransparency = 0
	end

	for _, dest in data.dests do
		local t = self.cards[dest.id]
		local go = dest.state == "go"
		local waiting = go and data.wait > 0
		VetaArt.setSprite(t.skin, (if dest.here then "CasillaSel" else "Casilla") .. (if m then "M" else ""))
		t.skin.ImageColor3 = if go then Color3.new(1, 1, 1) else Color3.fromHex("C6C0CF") -- cerrado: más oscuro
		t.strata.ImageColor3 = if go then dest.color else STONE
		t.strata.ImageTransparency = if go then 0.62 else 0.5
		t.hex.ring.ImageColor3 = dest.color
		t.hex.icon.ImageTransparency = if go then 0 else 0.7

		-- Qué dice debajo del nombre y, si está cerrado, por qué.
		local l1, c1, l2, c2 = "", C.Muted, "", C.Muted
		local short = dest.need > data.prestiges
		if dest.pit == 0 then
			l1 = if form == "pc" then "Tiendas, museo y altar" else "La superficie"
		elseif dest.state == "soon" then
			l1 = "Próximamente"
		elseif dest.state == "next" then
			local from = dest.pit - 1
			local boss = BossConfig.forPit(from)
			if short then
				l1 = if form == "pc"
					then string.format("Pide %d prestigios · tienes %d", dest.need, data.prestiges)
					else string.format("Pide %d prestigios", dest.need)
				c1 = AMBER
				l2 = if form == "pc" then (if boss then "Y vencer a " .. boss.name else string.format("Y vencer el parkour del Pozo %d", from)) else string.format("Portal del Pozo %d", from)
			else
				l1 = if form == "pc" then (if boss then string.format("Vence a %s en el Pozo %d", boss.name, from) else string.format("Vence el parkour del Pozo %d", from)) else string.format("Portal del Pozo %d", from)
				c1 = C.Cream
				l2 = if form == "pc" then "y cruza su portal" elseif boss then "Vence a " .. boss.name else "Vence su parkour"
				c2 = GOLD_TEXT
			end
		elseif dest.state == "locked" then
			l1 = string.format("Primero abre el Pozo %d", data.unlocked + 1)
			l2 = if dest.need > 0 then string.format("Pide %d prestigios", dest.need) else ""
		elseif form == "pc" then
			l1 = string.format("Capa más honda: %d de %d", dest.deepest, dest.layers)
		elseif form == "movil" then
			l1 = string.format("P%d · capa %d/%d", dest.pit, dest.deepest, dest.layers)
		else
			l1 = string.format("Pozo %d · capa %d de %d", dest.pit, dest.deepest, dest.layers)
		end
		if dest.here and form ~= "pc" then
			l1, c1 = "Estás aquí", AQUA
		end

		t.name.Text = dest.name
		t.name.TextColor3 = if go then C.Cream else LOCK
		local nameRoom = if form == "pc"
			then 373 - 146 - (if go or dest.state == "soon" then 0 else 40)
			elseif form == "movil" then 256 - 60 - (if go then 68 else 34)
			else 354 - 52 - (if go then 80 else 34)
		t.name.Size = UDim2.fromOffset(nameRoom, t.name.Size.Y.Offset)
		t.line1.Text = l1
		-- Sin botón, la línea llega hasta el candado; de pie, deja sitio a la segunda línea (va a la derecha).
		local room1 = if form == "pc" then 373 - 146
			elseif form == "movil" then 256 - (if go then 128 else 96)
			elseif go then 354 - 132
			elseif l2 ~= "" then 354 - 52 - 160
			else 354 - 96
		t.line1.Size = UDim2.fromOffset(room1, t.line1.Size.Y.Offset)
		t.line1.TextColor3 = c1
		local hasMeter = go and dest.pit > 0
		if t.meter then
			t.meter.back.Visible = hasMeter
			if hasMeter then
				setMeter(t.meter, dest.deepest / dest.layers, dest.color)
			end
		end
		t.line2.Text = if hasMeter then "" else l2
		t.line2.TextColor3 = c2
		if t.tier then
			t.tier.Text = if go and dest.tier then string.format("Tu pico aún no extrae aquí (Tier %d)", dest.tier) else ""
		end
		if t.plate then
			t.plate.TextColor3 = if go then C.Cream else LOCK
		end
		if t.flag then
			t.flag.Visible = dest.here
		end

		t.pill.holder.Visible = go
		if go then
			setPill(t.pill, waiting, if waiting then string.format("%d s", data.wait) else "Viajar")
		end
		t.lock.Visible = dest.state == "next" or dest.state == "locked"
	end
end

-- ---------- movimientos ----------

-- Viaje pedido: un anillo de portal del color del destino sale de su emblema.
function TravelView.travelled(self: any, id: string)
	local t = self.cards[id]
	if not t or VetaArt.reducedMotion() then
		return
	end
	local m = self.compact
	local holder = t.hex.icon.Parent :: GuiObject
	for i = 0, 1 do
		local ring = VetaArt.sprite(holder, "Halo", 0, 0, 7)
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromOffset(0, 0)
		ring.Size = UDim2.fromOffset(40, 40)
		ring.ImageColor3 = if i == 0 then t.hex.ring.ImageColor3 else AQUA
		local reach = (if m then 150 else 230) * (1 + i * 0.4)
		task.delay(i * 0.09, function()
			VetaArt.tween(ring, "ring", RING, { Size = UDim2.fromOffset(reach, reach), ImageTransparency = 1 })
		end)
		task.delay(RING.Time + 0.12, ring.Destroy, ring)
	end
end

-- Con mando, el foco empieza en el pozo abierto más hondo.
function TravelView.focus(self: any, id: string)
	local b = self.buttons[id]
	if not b then
		return
	end
	-- Las tarjetas entran una tras otra: si la suya aún está oculta, el foco espera a que aparezca.
	local box = self.cards[id].box :: Frame
	if box.Visible then
		GuiService.SelectedObject = b.button
		return
	end
	local wait: RBXScriptConnection
	wait = box:GetPropertyChangedSignal("Visible"):Connect(function()
		wait:Disconnect()
		if self.alive and box.Visible then
			GuiService.SelectedObject = b.button
		end
	end)
end

return TravelView
