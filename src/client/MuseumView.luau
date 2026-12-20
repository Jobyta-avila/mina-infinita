--!strict
-- Vista del menú del Taller del Museo "Veta Viva": galería de los 10 monumentos y ficha del elegido con su
-- receta y el botón de depositar. Solo dibuja lo que le dan y avisa de los botones; las reglas y el envío al
-- servidor los maneja MuseumWorkshop.luau. Las piezas comunes están en VetaWindow.luau.
-- El diseño aprobado está en assets/ui/propuestas-taller (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")

local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

export type Ore = {
	id: string,
	name: string,
	sprite: string?,
	color: Color3, -- ya aclarado si es muy oscuro
	have: number, -- depositado
	need: number,
	add: number, -- lo que entraría al depositar
	carry: number, -- lo que llevas en la mochila
}
export type Monument = {
	id: string,
	pit: number,
	name: string,
	place: string, -- nombre del pozo
	color: Color3,
	ores: { Ore },
	moves: number, -- minerales que entrarían al depositar
	ratio: number, -- 0..1
	done: boolean,
}
export type Data = { used: number, capacity: number, count: number, monuments: { Monument } }
export type Actions = { press: (id: string) -> (), close: () -> () }

local MuseumView: any = setmetatable({}, { __index = VetaWindow })
MuseumView.__index = MuseumView

local C = VetaArt.Color
local GOLD_TEXT = VetaWindow.GoldText
local AMBER = Color3.fromHex("FFDD93")
local AQUA_TEXT = Color3.fromHex("A7F0E9")
local FOCUS = Color3.fromHex("8FEFE6")
local SHADE = Color3.fromHex("2A2539")
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local FILL = TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FLY = TweenInfo.new(0.52, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local SELECT = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local frame, stretch, write, textWidth = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write, VetaWindow.textWidth
local makeButton, setButton, wirePress, makeHex = VetaWindow.makeButton, VetaWindow.setButton, VetaWindow.wirePress, VetaWindow.makeHex

local function statue(pit: number): string
	return string.format("mon_%02d", pit)
end

-- Monumento que enseña la ficha: el elegido; si no, el primero que puede recibir algo de la mochila, el primero
-- sin terminar o el primero.
function MuseumView.shown(data: Data, pick: number?): Monument
	if pick and data.monuments[pick] then
		return data.monuments[pick]
	end
	for _, mon in data.monuments do
		if mon.moves > 0 then
			return mon
		end
	end
	for _, mon in data.monuments do
		if not mon.done then
			return mon
		end
	end
	return data.monuments[1]
end

-- ---------- piezas ----------

local function paint(f: Frame, color: Color3)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
end

-- Barra con hueco oscuro, relleno y, en turquesa, lo que entraría desde la mochila.
type Meter = { back: Frame, fill: Frame, shine: Frame, ghost: Frame, edge: Frame, inner: number, h: number }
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
	local ghost = frame(back, "Entra", 2, 2, 0, inner, z + 1)
	paint(ghost, C.Bag)
	ghost.BackgroundTransparency = 0.55
	local edge = frame(back, "Borde", 0, 1, if m then 2 else 3, h - 2, z + 2)
	paint(edge, C.Bag)
	return { back = back, fill = fill, shine = shine, ghost = ghost, edge = edge, inner = w - 4, h = inner }
end

local function setMeter(bar: Meter, ratio: number, after: number, color: Color3, animate: boolean)
	ratio, after = math.clamp(ratio, 0, 1), math.clamp(after, 0, 1)
	local width = bar.inner * ratio
	bar.fill.BackgroundColor3 = color
	bar.fill.Visible = ratio > 0
	local goal = UDim2.fromOffset(width, bar.h)
	if animate and not VetaArt.reducedMotion() then
		VetaArt.tween(bar.fill, "fill", FILL, { Size = goal })
	else
		VetaArt.tween(bar.fill, "fill", TweenInfo.new(0), { Size = goal })
	end
	local extra = bar.inner * (after - ratio)
	bar.ghost.Visible = extra > 0.5
	bar.edge.Visible = extra > 0.5
	bar.ghost.Position = UDim2.fromOffset(2 + width, 2)
	bar.ghost.Size = UDim2.fromOffset(extra, bar.h)
	bar.edge.Position = UDim2.fromOffset(2 + width + extra - bar.edge.Size.X.Offset / 2, 1)
end

-- Placa oscura con texto; (x, y) es su centro.
local function makePlate(parent: Instance, x: number, y: number, w: number, h: number, size: number, z: number): (Frame, TextLabel)
	local plate = frame(parent, "Placa", x - w / 2, y - h / 2, w, h, z)
	stretch(plate, "PlacaAncha", 0, 0, w, h, 3, z)
	local text = VetaArt.text(plate, "Texto", 6, h / 2, w - 12, size, C.Cream)
	text.ZIndex = z + 1
	return plate, text
end

-- Marca de esquina: palomita dorada (terminado) o mochila turquesa (puedes depositar).
local function makeMark(parent: Instance, x: number, y: number, size: number, z: number): (ImageLabel, Frame)
	local tick = VetaArt.icon(parent, "MarcaOro", x - size / 2, y - size / 2, size, z)
	local bag = frame(parent, "Mochila", x - size / 2, y - size / 2, size, size, z)
	VetaArt.icon(bag, "MarcaTurquesa", 0, 0, size, z)
	VetaArt.icon(bag, "ico_backpack", size * 0.08, size * 0.04, size * 0.84, z + 1)
	return tick, bag
end

-- ---------- ventana ----------

function MuseumView.new(gui: ScreenGui, data: Data, actions: Actions): any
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
	local top0 = if tall then 104 else 50
	if m then
		w = if tall then 378 else 808
		scale = if tall then math.clamp(screen.X / 390, 0.65, 1.3) else math.min(metrics.scale, (screen.X - 12) / w)
		local top = if tall then 60 else 42
		h = math.min(if tall then 776 else 344, screen.Y / scale - top - 6)
		centerY = (top + h / 2) * scale
	else
		w, h = 1224, 868
		local margin = if metrics.tenFoot then 80 else 16 -- la tele puede recortar los bordes
		scale = math.min(metrics.scale, (screen.Y - margin) / (h + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local self = VetaWindow.new(MuseumView, gui, {
		compact = m,
		w = w,
		h = h,
		scale = scale,
		centerY = centerY,
		sprite = if tall then "VentanaAltaM" elseif m then "VentanaM" else "Ventana",
		icon = "mon_02",
		iconBox = if m then { 12, -16, 62 } else { 36, -34, 124 },
		title = "Taller del Museo",
		titleWidth = if m then 210 else 420,
		chip = "Mochila",
		chipAt = if tall then { 12, 46 } elseif m then { w - 280, 0 } else nil,
		close = actions.close,
	})
	local root: Frame = self.root
	self.form = form
	self.tiles = {}
	self.pick = nil -- pit elegido; nil = el de MuseumView.shown

	-- Contenido: en teléfono va en una zona que se desplaza.
	-- En teléfono vertical bajo, todo se aprieta un poco para que el botón de depositar se vea sin desplazar.
	local short = form == "vertical" and h - top0 - 12 < 646
	self.short = short
	local tilePitch = if short then 92 else 98
	local rowsTop, rowPitch = if short then 112 else 122, if short then 56 else 64
	local buttonY = if short then rowsTop + 3 * rowPitch + 6 else 348
	local contentH = if form == "vertical" then 36 + 2 * tilePitch + buttonY + 62 + 4 elseif form == "movil" then 282 else 0
	local page: GuiObject = if m
		then self:scroller("Contenido", 6, top0, w - 11, h - top0 - 12, contentH)
		else frame(root, "Contenido", 0, 0, w, h, 3)
	local boxes: { Frame } = self.boxes
	local function place(name: string, x: number, y: number, cw: number, ch: number): Frame
		local box = frame(frame(page, name, x + (if m then 6 else 0), y, cw, ch), "Caja", 0, 0, cw, ch)
		table.insert(boxes, box)
		return box
	end

	-- Ficha (va primera: ahí empieza el foco del mando).
	local cardW, cardH, cardX, cardY
	if form == "pc" then
		cardW, cardH, cardX, cardY = 1160, 510, 32, 316
	elseif form == "movil" then
		cardW, cardH, cardX, cardY = 448, 282, 336, 0
	else
		cardW, cardH, cardX, cardY = 354, buttonY + 62, 0, 36 + 2 * tilePitch
	end
	local d: any = { box = place("Ficha", cardX, cardY, cardW, cardH) }
	self.detail = d
	do
		local box = d.box
		stretch(box, "Tarjeta" .. q, 0, 0, cardW, cardH, 4, 1)
		local sx, sy, sw, sh, z, statueY, nameX, nameY, placeY, statusY, nameSize, placeSize
		if form == "pc" then
			sx, sy, sw, sh, z, statueY = 18, 18, 396, 474, 380, -6
			nameX, nameY, placeY, nameSize, placeSize = 438, 46, 84, 34, 19
			d.crystals = VetaWindow.makeCrystals(box, cardW - 60, 6, 1, VetaWindow.Violet, 1)
		elseif form == "movil" then
			sx, sy, sw, sh, z, statueY = 10, 10, 84, 84, 90, 0
			nameX, nameY, placeY, statusY, nameSize, placeSize = 104, 26, 48, 72, 18, 13.5
		else
			local side = if short then 90 else 100
			sx, sy, sw, sh, z, statueY = 10, 10, side, side, side * 1.08, 0
			nameX, nameY, placeY, statusY, nameSize, placeSize = side + 22, 30, 54, 80, 19, 14
			if short then
				nameY, placeY, statusY = 26, 50, 74
			end
		end
		stretch(box, "Hueco" .. q, sx, sy, sw, sh, 0, 2)
		local cx, cy = sx + sw / 2, sy + sh / 2
		-- Brillo octogonal detrás de la estatua.
		local R = z * 0.52 / 0.98
		d.halo = VetaArt.sprite(box, "Halo", 0, 0, 3)
		d.halo.Position = UDim2.fromOffset(cx - R, cy + sh * 0.06 - R)
		d.halo.Size = UDim2.fromOffset(2 * R, 2 * R)
		d.halo.ImageTransparency = 0.68
		d.statue = VetaArt.icon(box, "mon_01", cx - z / 2, cy - z / 2 + statueY, z, 4)
		d.statueAt = d.statue.Position
		d.statueCenter = Vector2.new(cx, cy)
		local room = cardW - nameX - 12
		d.name = write(box, "", nameX, nameY, if form == "pc" then 520 else room, nameSize, C.Cream, LEFT)
		d.place = write(box, "", nameX, placeY, if form == "pc" then 640 else room, placeSize, C.Cream, LEFT)
		if form == "pc" then
			d.plate, d.status = makePlate(box, 216, 426, 300, 44, 20, 6)
		else
			d.status = write(box, "", nameX, statusY, room, if form == "movil" then 13.5 else 14.5, C.Muted, LEFT)
		end

		-- Filas de la receta.
		d.rows = {}
		for k = 1, 3 do
			local rx, ry, rw
			local r, bx, by, bh, nameS, numS, nameY2
			if form == "pc" then
				rx, ry, rw = 438, 122 + (k - 1) * 88, 704
				r, bx, by, bh, nameS, numS, nameY2 = 36, 96, 44, 24, 22, 21, 18
			elseif form == "movil" then
				rx, ry, rw = 10, 104 + (k - 1) * 42, cardW - 20
				r, by, bh, nameS, numS, nameY2 = 17, 22, 12, 14.5, 14, 9
				bx = 2 * r + 12
			else
				rx, ry, rw = 10, rowsTop + (k - 1) * rowPitch, cardW - 20
				r, by, bh, nameS, numS, nameY2 = 20, 26, 12, 14.5, 14, 9
				bx = 2 * r + 12
			end
			local bw = rw - bx - (if m then 4 else 12)
			local row = frame(box, "Mineral" .. k, rx, ry, rw, by + bh + (if form == "vertical" then 20 else 2), 3)
			local entry: any = { row = row, bx = bx, bw = bw, numSize = numS, nameY = nameY2 }
			entry.hex = makeHex(row, "min_Stone", r + 2, r + (if m then 2 else 4), r, C.Bag, m)
			entry.name = write(row, "", bx, nameY2, bw * 0.6, nameS, C.Cream, LEFT)
			entry.numbers = write(row, "", bx + bw, nameY2, bw * 0.45, numS, C.Cream, RIGHT)
			entry.numbersAt = entry.numbers.Position
			entry.meter = makeMeter(row, bx, by, bw, bh, m, 3)
			if form == "pc" then
				entry.note = write(row, "", 0, nameY2, 300, 17, C.Muted, RIGHT)
			elseif form == "movil" then
				entry.note = write(row, "", 0, nameY2, 80, 14, AQUA_TEXT, RIGHT)
			else
				entry.note = write(row, "", bx, by + bh + 10, bw, 12.5, C.Muted, LEFT)
			end
			d.rows[k] = entry
		end

		if form == "pc" or (form == "vertical" and not short) then
			d.hint = if form == "pc"
				then write(box, "", 438, 400, 704, 17, C.Muted)
				else write(box, "", 10, 330, cardW - 20, 13.5, C.Muted)
		end
		local B = if form == "pc"
			then { 438, 424, 704, 64 }
			elseif form == "movil" then { 10, 230, cardW - 20, 44 }
			else { 10, buttonY, cardW - 20, 48 }
		local b = makeButton(box, "deposit", B, m)
		self.buttons.deposit = b
		b.button.Activated:Connect(function()
			actions.press("deposit")
		end)
	end

	-- Rótulo con cuántos van.
	if form == "pc" then
		self.headBox = place("Rotulo", 32, 100, 1160, 32)
	elseif form == "vertical" then
		self.headBox = place("Rotulo", 0, 2, 354, 24)
	else
		self.countText = write(root, "", 300, 25, 200, 15, GOLD_TEXT, LEFT)
	end

	-- Galería.
	local tw, th, z = 108, 150, 96
	if form == "movil" then
		tw, th, z = 62, 132, 58
	elseif form == "vertical" then
		tw, th, z = 66, tilePitch - 6, if short then 46 else 52
	end
	for i, mon in data.monuments do
		local col, rowN = (i - 1) % 5, (i - 1) // 5
		local x, y
		if form == "pc" then
			x, y = 32 + (i - 1) * 116, 144
		elseif form == "movil" then
			x, y = 4 + col * 66, 6 + rowN * 140
		else
			x, y = 3 + col * 70, 36 + rowN * tilePitch
		end
		local box = place("Monumento" .. i, x, y, tw, th)
		local t: any = { box = box }
		local b = Instance.new("ImageButton")
		b.Name = "mon-" .. i
		b.Size = UDim2.fromOffset(tw, th)
		b.ZIndex = 4
		local focus = stretch(b, "CasillaAro" .. q, 0, 0, tw, th, 6, 1)
		focus.ImageColor3 = FOCUS
		t.ring = stretch(b, "CasillaAro" .. q, 0, 0, tw, th, 5, 1)
		t.ring.ImageColor3 = C.Cream
		t.ring.ZIndex = 0 -- detrás del foco del mando
		local face = frame(b, "Cara", 0, 0, tw, th, 2)
		t.face = face
		t.skin = stretch(face, "Casilla" .. q, 0, 0, tw, th, 4, 1)
		local R = z * 0.5 / 0.98
		t.halo = VetaArt.sprite(face, "Halo", 0, 0, 2)
		t.halo.Position = UDim2.fromOffset(tw / 2 - R, z * 0.52 + 2 - R)
		t.halo.Size = UDim2.fromOffset(2 * R, 2 * R)
		t.halo.ImageColor3 = C.Money
		t.halo.ImageTransparency = 0.6
		t.statue = VetaArt.icon(face, statue(mon.pit), (tw - z) / 2, if m then 1 else 2, z, 3)
		local py = th - (if form == "pc" then 50 elseif form == "movil" then 44 else 36)
		t.plate, t.plateText = makePlate(face, tw / 2, py, tw - (if m then 8 else 14), if m then 18 else 26, if m then 12.5 else 16.5, 4)
		t.plateText.Text = (if m then "P" else "Pozo ") .. mon.pit
		t.meter = makeMeter(face, if m then 6 else 10, th - (if m then 14 else 20), tw - (if m then 12 else 20), if m then 8 else 12, m, 4)
		if form == "movil" then
			t.label = write(face, "", 0, py - 15, tw, 12, C.Muted)
		end
		local markSize = 26 * (if m then 0.8 else 1.15)
		t.tick, t.bag = makeMark(b, tw - (if m then 8 else 12), if m then 8 else 12, markSize, 7)
		wirePress(b, face, focus, if m then 2 else 3)
		b.Parent = box
		b.Activated:Connect(function()
			actions.press("mon-" .. mon.pit)
		end)
		self.tiles[mon.pit] = t
	end

	return self
end

-- ---------- dibujar ----------

function MuseumView.render(self: any, data: Data, animate: boolean?)
	local m, form = self.compact, self.form
	self.setChip(data.used, data.capacity)
	local mon = MuseumView.shown(data, self.pick)
	self.mon = mon.pit

	-- Cuántos van.
	if self.countFor ~= data.count then
		self.countFor = data.count
		if self.headBox then
			self.headBox:ClearAllChildren()
			local text = string.format("%d de 10 exhibidos", data.count)
			self:heading(self.headBox, if form == "pc" then "Monumentos · " .. text else text, self.headBox.Size.X.Offset)
		elseif self.countText then
			self.countText.Text = string.format("%d de 10 exhibidos", data.count)
		end
	end

	-- Galería.
	for _, entry in data.monuments do
		local t = self.tiles[entry.pit]
		local chosen = entry.pit == mon.pit
		local fresh = entry.ratio <= 0 and entry.moves == 0
		VetaArt.setSprite(t.skin, (if entry.done then "CasillaHecha" elseif chosen then "CasillaSel" else "Casilla") .. (if m then "M" else ""))
		t.ring.Visible = chosen
		t.halo.Visible = entry.done
		t.statue.ImageTransparency = if fresh then 0.58 else 0
		t.plateText.TextColor3 = if entry.done then GOLD_TEXT else C.Cream
		setMeter(t.meter, entry.ratio, entry.ratio, if entry.done then C.Money else entry.color, animate == true)
		t.tick.Visible = entry.done
		t.bag.Visible = not entry.done and entry.moves > 0
		if t.label then
			t.label.Text = if entry.done then "¡Listo!" else string.format("%d %%", math.floor(entry.ratio * 100))
			t.label.TextColor3 = if entry.done then GOLD_TEXT else C.Muted
		end
	end

	-- Ficha.
	local d = self.detail
	local look = if mon.ratio <= 0 and mon.moves == 0 then 0.5 else 0 -- sin empezar y sin nada que llevar: apagada
	if d.showing ~= mon.pit then
		local first = d.showing == nil
		d.showing = mon.pit
		VetaArt.setSprite(d.statue, statue(mon.pit))
		if not first and not VetaArt.reducedMotion() then
			d.statue.ImageTransparency = 1
		end
		VetaArt.tween(d.statue, "select", SELECT, { ImageTransparency = look })
		for k, ore in mon.ores do
			local row = d.rows[k]
			if ore.sprite then
				VetaArt.setSprite(row.hex.icon, ore.sprite)
			end
			row.name.Text = ore.name
		end
	elseif d.look ~= look then
		VetaArt.tween(d.statue, "select", TweenInfo.new(0), { ImageTransparency = look })
	end
	d.look = look
	d.halo.ImageColor3 = if mon.done then C.Money else mon.color
	d.name.Text = mon.name
	d.place.Text = string.format("Pozo %d · %s", mon.pit, mon.place)
	d.place.TextColor3 = VetaArt.lighten(mon.color, 0.4)
	local percent = string.format("%d %% terminado", math.floor(mon.ratio * 100))
	if form == "pc" then
		d.status.Text = if mon.done then "¡Exhibido!" else percent
		d.status.TextColor3 = if mon.done then GOLD_TEXT else C.Cream
		local limit = d.status:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
		limit.MaxTextSize = math.round((if mon.done then 26 else 20) * 1.18)
	else
		d.status.Text = if mon.done then "¡Exhibido en el museo!" else percent
		d.status.TextColor3 = if mon.done then GOLD_TEXT else C.Muted
	end

	for k, ore in mon.ores do
		local row = d.rows[k]
		local full = ore.have >= ore.need
		row.hex.ring.ImageColor3 = if full then C.Money else ore.color
		local numbers = string.format("%d / %d", ore.have, ore.need)
		row.numbers.Text = numbers
		row.numbers.TextColor3 = if full then GOLD_TEXT else C.Cream
		setMeter(row.meter, ore.have / ore.need, (ore.have + ore.add) / ore.need, if full then C.Money else ore.color, animate == true)
		local note, color = "", C.Muted
		if full then
			note, color = "¡Completo!", GOLD_TEXT
		elseif ore.add > 0 then
			note, color = string.format("+%d desde tu mochila", ore.add), AQUA_TEXT
		elseif ore.carry == 0 then
			note = string.format("Sale del Pozo %d", mon.pit)
		end
		local numbersW = textWidth(numbers, row.numSize) * 1.1 -- en pantallas pequeñas Roblox redondea la letra hacia arriba
		if form == "pc" then
			row.note.Text = note
			row.note.TextColor3 = color
			row.note.Position = UDim2.fromOffset(row.bx + row.bw - numbersW - 22 - 300, row.note.Position.Y.Offset)
		elseif form == "movil" then
			row.note.Text = if not full and ore.add > 0 then "+" .. ore.add else ""
			row.note.Position = UDim2.fromOffset(row.bx + row.bw - numbersW - 12 - 80, row.note.Position.Y.Offset)
		else
			row.note.Text = note
			row.note.TextColor3 = color
		end
	end

	if d.hint then
		d.hint.Text = if mon.done
			then "Ya gira en su pedestal del museo"
			elseif mon.moves > 0 then (if form == "pc"
				then "Solo se usan los de esta receta: el resto se queda en tu mochila"
				else "El resto se queda en tu mochila")
			else (if form == "pc" then "Cuando los lleves en la mochila, se depositan aquí" else "Llévalos en la mochila y vuelve")
	end
	local b, big = self.buttons.deposit, if m then 17 else 24
	if mon.done then
		setButton(b, "Hecho", { { text = "¡Exhibido en el museo!", size = big } })
	elseif mon.moves > 0 then
		local text = if mon.moves == 1 then "Depositar 1 mineral" else string.format("Depositar %d minerales", mon.moves)
		setButton(b, "Oro", { { text = text, size = big, icon = "ico_backpack" } })
	else
		setButton(b, "Gris", {
			{ text = "Nada que depositar", size = if m then 15.5 else 21 },
			{ text = string.format("Busca sus minerales en el Pozo %d", mon.pit), size = if m then 13 else 16, color = AMBER },
		})
	end
end

-- ---------- movimientos ----------

-- Elegir otro monumento: la casilla late.
function MuseumView.select(self: any, pit: number)
	local t = self.tiles[pit]
	if t and not VetaArt.reducedMotion() then
		VetaArt.pulse(t.statue, 1.12) -- la cara no: el botón la mueve al pulsar
	end
end

-- Depósito confirmado: esquirlas de cada mineral van de la mochila a su barra y la cifra late.
-- `moved` = cuánto entró de cada mineral de la ficha (en el orden de la receta).
function MuseumView.deposited(self: any, moved: { number })
	if VetaArt.reducedMotion() then
		return
	end
	local m, d = self.compact, self.detail
	local scale = self.rootScale.Scale
	local function center(object: GuiObject): Vector2
		return (object.AbsolutePosition + object.AbsoluteSize / 2 - self.root.AbsolutePosition) / scale
	end
	local from = center(self.chipIcon)
	local layer = frame(self.root, "Vuelo", 0, 0, 0, 0, 9)
	local size = if m then 0.6 else 1
	for k, amount in moved do
		local row = d.rows[k]
		if amount > 0 and row then
			local to = center(row.meter.back)
			local color = row.meter.fill.BackgroundColor3
			for i = 0, 3 do
				local shard = VetaArt.sprite(layer, "Esquirla", 0, 0, 1)
				shard.AnchorPoint = Vector2.new(0.5, 0.5)
				shard.Position = UDim2.fromOffset(from.X, from.Y)
				shard.Size = UDim2.fromOffset(12 * size, 19 * size)
				shard.ImageColor3 = color
				task.delay((k - 1) * 0.06 + i * 0.04, function()
					VetaArt.tween(shard, "fly", FLY, {
						Position = UDim2.fromOffset(to.X + (i - 1.5) * 18 * size, to.Y),
						Rotation = 90 + i * 40,
						Size = UDim2.fromOffset(8 * size, 13 * size),
					})
					task.wait(FLY.Time)
					shard:Destroy()
				end)
			end
			task.delay((k - 1) * 0.06 + FLY.Time, function()
				if self.alive then
					VetaArt.pulse(row.numbers, 1.18)
				end
			end)
		end
	end
	task.delay(1.2, layer.Destroy, layer)
end

-- Monumento terminado: la estatua salta, el sello late y salen chispas doradas.
function MuseumView.completed(self: any, pit: number)
	local d = self.detail
	if VetaArt.reducedMotion() or d.showing ~= pit then
		return
	end
	task.delay(FLY.Time, function()
		if not self.alive then
			return
		end
		local up = d.statueAt - UDim2.fromOffset(0, if self.compact then 8 else 22)
		VetaArt.tween(d.statue, "jump", TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = up })
		task.delay(0.2, function()
			VetaArt.tween(d.statue, "jump", TweenInfo.new(0.32, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
				Position = d.statueAt,
			})
		end)
		if d.plate then
			VetaArt.pulse(d.plate, 1.2)
		else
			VetaArt.pulse(d.status, 1.2)
		end
		self:sparks(d.box, d.statueCenter.X, d.statueCenter.Y, C.Money, 0)
		local t = self.tiles[pit]
		if t then
			VetaArt.pulse(t.statue, 1.15)
		end
	end)
end

-- Con mando, el foco empieza en el botón de depositar.
function MuseumView.focus(self: any)
	GuiService.SelectedObject = self.buttons.deposit.button
end

return MuseumView
