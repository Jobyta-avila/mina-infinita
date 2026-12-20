--!strict
-- Vista del menú de Prestigio "Veta Viva". Solo dibuja lo que le dan y avisa de los botones; las reglas, la
-- confirmación y las compras las maneja PrestigePanel.luau. Las piezas comunes están en VetaWindow.luau.
-- El diseño aprobado está en assets/ui/propuestas-prestigio (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

export type Perk = {
	level: number,
	max: number,
	now: string,
	next: string?, -- nil = solo se enseña `now`
	cost: number,
}
export type Start = {
	pit: number,
	name: string,
	pick: number, -- pico con el que se empieza
	cost: number,
	state: string, -- "Tuyo", "Comprar", "Orden" (falta el anterior) o "Llegar" (no ha llegado jugando)
}
export type Data = {
	crystals: number,
	gain: number,
	can: boolean,
	why: string, -- qué falta para prestigiar
	pit: number, -- pozo más hondo abierto en la ronda
	nextPit: { pit: number, name: string, crystals: number }?, -- nil = ya está en el último
	bag: boolean, -- lleva algo en la mochila
	startMoney: string,
	startPit: number,
	startPick: string,
	lamp: boolean,
	prestiges: number,
	perks: { [string]: Perk },
	starts: { Start }, -- pozos en los que se puede comprar empezar, en orden
}

local PrestigeView: any = setmetatable({}, { __index = VetaWindow })
PrestigeView.__index = PrestigeView

PrestigeView.Perks = {
	{ id = "Fuerza", detail = "Poder", icon = "ico_fuerza", color = Color3.fromHex("FF9A57") },
	{ id = "Tasador", detail = "Precio al vender", icon = "ico_tasador", color = Color3.fromHex("B08BFA") },
	{ id = "Capital", detail = "Dinero al empezar", icon = "ico_capital", color = Color3.fromHex("F5C45C") },
	{ id = "Auto", detail = "Pica solo", icon = "ico_auto", color = Color3.fromHex("51D4CB") },
	{ id = "Mochila", detail = "Espacio", icon = "ico_mochila", color = Color3.fromHex("8FB4FF") },
	{ id = "Reliquias", detail = "Suerte", icon = "ico_reliquias", color = Color3.fromHex("7CD3A4") },
}

local C = VetaArt.Color
local GOLD_TEXT = VetaWindow.GoldText
local VIOLET = VetaWindow.Violet
local PINK = C.BagFullText
local ROSE = Color3.fromHex("F2848C")
local WARNING = Color3.fromHex("FFD3D5")
local SHADE = Color3.fromHex("1C1728")
local DULL = Color3.fromHex("6C6285")
local FOCUS = Color3.fromHex("8FEFE6")

local SLIDE = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RING = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SPREAD = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GATHER = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

type Button = VetaWindow.Button
type Hex = VetaWindow.Hex
local frame, stretch, write, textWidth = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write, VetaWindow.textWidth
local makeButton, setButton, wirePress = VetaWindow.makeButton, VetaWindow.setButton, VetaWindow.wirePress

local function bar(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number): Frame
	local f = frame(parent, "Barra", x, y, w, h, z)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end

-- Hexágono con el número de un pozo. `full` = relleno con el color del pozo.
type Number = { hex: ImageLabel, full: ImageLabel, ring: ImageLabel, label: TextLabel }
local function makeNumber(parent: Instance, n: number, x: number, y: number, r: number, color: Color3, m: boolean): Number
	local function scaled(r0: number): Frame
		local holder = frame(parent, "Hex", x, y, 0, 0, 2)
		local scale = Instance.new("UIScale")
		scale.Scale = r / r0
		scale.Parent = holder
		return holder
	end
	local holder = scaled(if m then 28 else 62)
	local hex = VetaArt.sprite(holder, if m then "HexM" else "HexG", 0, 0, 1)
	local full = VetaArt.sprite(scaled(50), "HexLleno", 0, 0, 1)
	full.ImageColor3 = color
	full.Visible = false
	local ring = VetaArt.sprite(frame(holder, "Encima", 0, 0, 0, 0, 3), if m then "AroM" else "AroG", 0, 0, 1)
	ring.ImageColor3 = color
	local label = VetaArt.text(parent, "Numero", x - r, y, r * 2, r * (if n > 9 then 0.74 else 0.86), C.Cream)
	label.Text = tostring(n)
	return { hex = hex, full = full, ring = ring, label = label }
end

export type Actions = { press: (id: string) -> (), close: () -> () }

function PrestigeView.new(gui: ScreenGui, data: Data, actions: Actions): any
	local metrics = HudScreen.current()
	local m, tall = metrics.compact, metrics.compact and metrics.stacked
	local q = if m then "M" else ""
	local screen = gui.AbsoluteSize
	if screen.X < 10 then
		local camera = workspace.CurrentCamera
		screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	end

	-- En teléfono cada pestaña tiene su alto; el borde de arriba no se mueve al cambiar.
	local pathH = if not m then 190 elseif tall then 242 else 130
	local perksH = if tall then 2 + 6 * 122 + 32 + pathH + 8 else 2 + 3 * 122 + 32 + pathH + 8
	local w, scale, centerY
	local heights: { [string]: number }
	local top0 = if tall then 98 else 50
	if m then
		w = if tall then 378 else 808
		scale = if tall then math.clamp(screen.X / 390, 0.65, 1.3) else math.min(metrics.scale, (screen.X - 12) / w)
		local top = if tall then 60 else 50
		local room = screen.Y / scale - top - 6
		heights = {
			Prestigio = math.min(if tall then 776 else 388, room),
			Mejoras = math.min(perksH + top0 + 12, room),
		}
		centerY = (top + heights.Prestigio / 2) * scale
	else
		w = 1224
		heights = { Prestigio = 868, Mejoras = 868 }
		local margin = if metrics.tenFoot then 80 else 16 -- la tele puede recortar los bordes
		scale = math.min(metrics.scale, (screen.Y - margin) / (868 + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local self = VetaWindow.new(PrestigeView, gui, {
		compact = m,
		w = w,
		h = heights.Prestigio,
		scale = scale,
		centerY = centerY,
		sprite = if tall then "VentanaAltaM" else "Ventana" .. q,
		icon = "ico_altar",
		iconBox = if m then { 10, -14, 62 } else { 30, -38, 132 },
		title = "Prestigio",
		chip = "Cristales",
		close = actions.close,
	})
	local root: Frame = self.root
	self.w, self.heights, self.centerY = w, heights, centerY
	self.perks = {}
	self.nodes = {}
	self.pages = {}
	self.pageBoxes = {}
	self.tabs = {}
	self.pick = nil -- pozo elegido en la ruta; nil = el siguiente por comprar

	local function button(parent: Instance, id: string, box: { number }): Button
		local b = makeButton(parent, id, box, m)
		self.buttons[id] = b
		b.button.Activated:Connect(function()
			actions.press(id)
		end)
		return b
	end

	-- Pestañas.
	local function tab(id: string, text: string, x: number, y: number, tw: number, th: number)
		local b = Instance.new("ImageButton")
		b.Name = "tab-" .. id
		b.Position = UDim2.fromOffset(x, y)
		b.Size = UDim2.fromOffset(tw, th)
		b.ZIndex = 4
		local focus = stretch(b, "FocoBoton" .. q, 0, 0, tw, th, if m then 6 else 9, 1)
		local face = frame(b, "Cara", 0, 0, tw, th, 2)
		local skin = stretch(face, "PestanaNo" .. q, 0, 0, tw, th, 4, 1)
		local line = bar(face, tw * 0.2, th - (if m then 5 else 7), tw * 0.6, if m then 3 else 5, C.Money, 2)
		local label = VetaArt.text(face, "Texto", 10, th / 2 - 1.5, tw - 20, if m then 16.5 else 23, C.Muted)
		label.Text = text
		wirePress(b, face, focus, if m then 2 else 3)
		b.Parent = root
		b.Activated:Connect(function()
			actions.press("tab-" .. id)
		end)
		self.tabs[id] = { button = b, skin = skin, line = line, label = label }
	end
	if not m then
		tab("Prestigio", "Prestigio", 32, 102, 572, 54)
		tab("Mejoras", "Mejoras permanentes", 620, 102, 572, 54)
	elseif tall then
		tab("Prestigio", "Prestigio", 10, 48, 150, 40)
		tab("Mejoras", "Mejoras permanentes", 168, 48, 200, 40)
	else
		tab("Prestigio", "Prestigio", 214, 4, 160, 37)
		tab("Mejoras", "Mejoras permanentes", 382, 4, 220, 37)
	end

	-- Cada pieza va en una caja que se puede deslizar sin mover su sitio.
	local page: GuiObject
	local boxes: { Frame }
	local function openPage(name: string, contentH: number)
		local h = heights[name]
		page = if m then self:scroller(name, 6, top0, w - 11, h - top0 - 12, contentH) else frame(root, name, 0, 0, w, h, 3)
		boxes = {}
		self.pages[name], self.pageBoxes[name] = page, boxes
	end
	local function place(name: string, x: number, y: number, cw: number, ch: number, slab: boolean): Frame
		local box = frame(frame(page, name, x + (if m then 6 else 0), y, cw, ch), "Caja", 0, 0, cw, ch)
		table.insert(boxes, box)
		if slab then
			stretch(box, "Tarjeta" .. q, 0, 0, cw, ch, 4, 1)
		end
		return box
	end

	-- ---------- pestaña Prestigio ----------
	local g = 8
	local actionH = if not m then 74 elseif tall and data.bag then 92 else 54
	local viewH = heights.Prestigio - top0 - 12
	local rewardW, rewardH, listW, loseH, keepH, rowY
	if not m then
		rewardW, rewardH, listW, loseH, keepH = 1160, 220, 572, 284, 284
		openPage("Prestigio", 0)
	elseif tall then
		-- Las filas de las dos listas se reparten el sitio que queda.
		rewardW, rewardH, listW = 354, 140, 354
		rowY = math.clamp((viewH - 4 - rewardH - actionH - 3 * g - 94) / 7, 30, 39)
		loseH, keepH = 47 + 4 * rowY, 47 + 3 * rowY
		openPage("Prestigio", math.max(viewH, 4 + rewardH + loseH + keepH + actionH + 3 * g))
	else
		rewardW, listW = 236, 258
		rewardH = math.clamp(viewH - actionH - g - 4, 180, 260)
		loseH, keepH = rewardH, rewardH
		openPage("Prestigio", 4 + rewardH + g + actionH)
	end

	do
		local box = place("Recompensa", if m then 0 else 32, if m then 2 else 184, rewardW, rewardH, true)
		local r: any = { box = box }
		local ax, ay, size -- centro del altar
		if not m then
			ax, ay, size = 140, 102, 196
			VetaWindow.makeCrystals(box, rewardW - 90, 8, 1, VIOLET, 1)
		elseif tall then
			ax, ay, size = 70, 64, 120
		else
			ax, ay, size = rewardW / 2, 62 + (rewardH - 210) / 2, 112
		end
		local halo = if m then 58 else 94
		r.halo = VetaArt.sprite(box, "Halo", 0, 0, 2)
		r.halo.Position = UDim2.fromOffset(ax - halo, ay + (if m then 4 else 6) - halo)
		r.halo.Size = UDim2.fromOffset(halo * 2, halo * 2)
		r.halo.ImageTransparency = 0.68
		r.altar = VetaArt.icon(box, "ico_altar", ax - size / 2, ay - size / 2, size, 3)
		local numSize = if not m then 68 elseif tall then 42 else 38
		r.gemSize = numSize * 1.19
		r.gem = VetaArt.icon(box, "ico_crystal", 0, 0, r.gemSize, 3)
		r.num = VetaArt.text(box, "Ganancia", 0, 0, 10, numSize, C.Crystal, LEFT)
		r.numSize = numSize
		if not m then
			r.title = write(box, "", 270, 52, 480, 23, C.Cream, LEFT)
			r.numX, r.numY = 264, 109
			r.where = write(box, "", 270, 169, 510, 19, C.Muted, LEFT)
			stretch(box, "Hueco", 800, 38, 328, 134, 0, 2)
		elseif tall then
			r.title = write(box, "", 140, 28, 206, 15.5, C.Cream, LEFT)
			r.numX, r.numY = 138, 64
			r.where = write(box, "", 140, 97, 206, 14, C.Muted, LEFT)
			r.name = write(box, "", 140, 114, 206, 13, C.Muted, LEFT)
		else
			local dy = (rewardH - 210) / 2
			r.numY = 142 + dy
			r.where = write(box, "", 8, 174 + dy, rewardW - 16, 14.5, C.Cream)
			r.name = write(box, "", 8, 190 + dy, rewardW - 16, 13, C.Muted)
		end
		self.reward = r
	end

	-- Las dos listas: qué vuelve a empezar y qué no se pierde.
	local function list(name: string, lose: boolean, x: number, y: number, h: number, rows: { { string } }): { TextLabel }
		local box = place(name, x, y, listW, h, true)
		local color = if lose then ROSE else C.Bag
		local sign = VetaArt.sprite(box, if lose then "SignoPierde" else "SignoQueda", 0, 0, 2)
		local signSize = if m then 20 else 32
		sign.Position = UDim2.fromOffset(if m then 9 else 16, if m then 8 else 12)
		sign.Size = UDim2.fromOffset(signSize, signSize)
		write(box, name, if m then 35 else 58, if m then 18 else 28, 200, if m then 17 else 25, VetaArt.lighten(color, 0.4), LEFT)
		local head, x0, gap = if m then 34 else 54, if m then 10 else 18, if m then 3 else 6
		local rowH = (h - head - (if m then 13 else 22)) / #rows
		local icon = math.min(rowH + (if m then 4 else 2), if m then 38 else 50)
		local size = if m then 14 else 19
		local values = {}
		for i, row in rows do
			local ry = head + (i - 1) * rowH
			local middle = ry + (rowH - gap) / 2
			stretch(box, "Hueco" .. q, x0, ry, listW - 2 * x0, rowH - gap, 0, 2)
			VetaArt.icon(box, row[1], x0 + 5, middle - icon / 2, icon, 3)
			local textX = x0 + icon + 13
			local nameW = math.min(textWidth(row[2], size) * 1.08 + 4, listW - textX - x0 - 8)
			write(box, row[2], textX, middle + 0.5, nameW, size, C.Cream, LEFT)
			local valueW = math.max(listW - x0 - 10 - textX - nameW - 6, 1)
			table.insert(values, write(box, "", listW - x0 - 10, middle + 0.5, valueW, if m then 12.5 else 16.5, C.Muted, RIGHT))
		end
		return values
	end
	local LOSE = {
		{ "ico_money", "Dinero" },
		{ "ico_power", "Mejoras y pico" },
		{ "ico_portal", "Pozos" },
		{ "ico_lantern", "Lámpara" },
	}
	local KEEP = {
		{ "ico_crystal", "Cristales" },
		{ "ico_fuerza", "Mejoras permanentes" },
		{ "ico_corona", "Prestigios hechos" },
	}
	local actionY
	if not m then
		self.lose = list("Se reinicia", true, 32, 426, loseH, LOSE)
		self.keep = list("Se conserva", false, 620, 426, keepH, KEEP)
		actionY = 732
	elseif tall then
		local y = 2 + rewardH + g
		self.lose = list("Se reinicia", true, 0, y, loseH, LOSE)
		self.keep = list("Se conserva", false, 0, y + loseH + g, keepH, KEEP)
		actionY = math.max(y + loseH + keepH + 2 * g, viewH - actionH - 2)
	else
		self.lose = list("Se reinicia", true, 244, 2, loseH, LOSE)
		self.keep = list("Se conserva", false, 510, 2, keepH, KEEP)
		actionY = 2 + rewardH + g
	end
	self.short = m and not tall

	do
		local width = if not m then 1160 elseif tall then 354 else 772
		local box = place("Accion", if m then 0 else 32, actionY, width, actionH, false)
		table.insert(boxes, 1, table.remove(boxes) :: Frame) -- la primera no se oculta al abrir: ahí empieza el foco del mando
		local bw, bh = if not m then 560 elseif tall then width else 380, if m then 46 else 66
		local side = width - bw
		local warn = frame(box, "AvisoMochila", 0, 0, 0, 0, 2)
		if tall then
			stretch(warn, "HuecoAvisoM", 0, 0, width, 36, 0, 1)
			VetaArt.icon(warn, "ico_backpack", 5, 1, 34, 2)
			write(warn, "Vende antes: la mochila se pierde", 44, 18, width - 54, 14.5, WARNING, LEFT)
		else
			local ww, wh = side - (if m then 12 else 20), bh + (if m then 2 else 4)
			local icon, textX = if m then 34 else 54, if m then 45 else 74
			stretch(warn, "HuecoAviso" .. q, 0, 0, ww, wh, 0, 1)
			VetaArt.icon(warn, "ico_backpack", if m then 5 else 10, (wh - icon) / 2, icon, 2)
			write(warn, "Lo que lleves en la mochila se pierde", textX, wh / 2 - (if m then 8 else 11), ww - textX - 10, if m then 14.5 else 20, WARNING, LEFT)
			write(warn, "Véndelo antes de prestigiar", textX, wh / 2 + (if m then 9 else 14), ww - textX - 10, if m then 13 else 17, PINK, LEFT)
			local tip = frame(box, "Consejo", 0, 0, 0, 0, 2)
			local tw = side - 24
			self.tipTitle = write(tip, "", 4, bh / 2 - (if m then 8 else 12), tw, if m then 15.5 else 22, C.Cream)
			write(tip, "Los cristales compran mejoras que no se pierden", 4, bh / 2 + (if m then 10 else 15), tw, if m then 13 else 17, C.Muted)
			self.tip = tip
		end
		self.warn = warn
		local b = button(box, "prestige", { side, if tall then actionH - 50 else 0, bw, bh })
		-- Tiempo que queda para el segundo toque.
		local inset, lineH = 20, if m then 3 else 5
		local timer = bar(b.face, inset, bh - (if m then 9 else 13), bw - inset * 2, lineH, Color3.fromHex("551726"), 6)
		self.timerFill = bar(timer, 0, 0, 0, lineH, GOLD_TEXT, 1)
		timer.Visible = false
		self.timer = timer
	end

	-- ---------- pestaña Mejoras permanentes ----------
	openPage("Mejoras", perksH)
	for i, def in PrestigeView.Perks do
		local info = Config.Prestige.Perks[def.id]
		local cw, ch = if not m then 376 elseif tall then 354 else 384, if m then 114 else 196
		local x, y
		if not m then
			x, y = 32 + ((i - 1) % 3) * 392, 176 + math.floor((i - 1) / 3) * 208
		elseif tall then
			x, y = 0, 2 + (i - 1) * 122
		else
			x, y = ((i - 1) % 2) * 392, 2 + math.floor((i - 1) / 2) * 122
		end
		local box = place(def.id, x, y, cw, ch, true)
		local hex: Hex
		local plate = frame(box, "PlacaCaja", if m then 42 else 66, if m then 75 else 119, 0, 0, 5)
		local level: TextLabel
		local P: { number }, B: { number }
		local lx
		if m then
			hex = VetaWindow.makeHex(box, def.icon, 42, 37, 30, def.color, true)
			write(box, info.name, 84, 19, cw - 98, 17, C.Cream, LEFT)
			P, B = { 84, 33, cw - 96, 26 }, { 84, 63, cw - 96, 40 }
		else
			hex = VetaWindow.makeHex(box, def.icon, 66, 62, 47, def.color, false)
			write(box, info.name, 128, 29, cw - 144, 21, C.Cream, LEFT)
			write(box, def.detail, 128, 52, cw - 144, 15.5, C.Muted, LEFT)
			P, B = { 128, 66, cw - 146, 42 }, { 18, 134, cw - 36, 46 }
		end
		plate, level = VetaWindow.makePlate(plate, 0, 0, m)
		stretch(box, "Hueco" .. q, P[1], P[2], P[3], P[4], 0, 2)
		local middle = P[2] + P[4] / 2 + 0.5
		lx = P[1]
		if m then
			local detailW = textWidth(def.detail, 12.5) * 1.06
			write(box, def.detail, P[1] + 9, middle, detailW, 12.5, C.Muted, LEFT)
			lx += 9 + detailW
		end
		local lw, size = P[1] + P[3] - lx, if m then 15 else 21
		local bright = VetaArt.lighten(def.color, 0.45)
		local arrowW, arrowH = if m then 16 else 30, if m then 13.5 else 25
		local arrow = VetaArt.sprite(box, "Flecha", 0, 0, 3)
		arrow.Position = UDim2.fromOffset(lx + lw / 2 - arrowW / 2, middle - arrowH / 2)
		arrow.Size = UDim2.fromOffset(arrowW, arrowH)
		arrow.ImageColor3 = def.color
		local now = VetaArt.text(box, "Actual", lx + lw * 0.03, middle, lw * 0.42, size, C.Cream)
		local after = VetaArt.text(box, "Siguiente", lx + lw * 0.56, middle, lw * 0.42, size * 1.1, bright)
		self.perks[def.id] = {
			box = box,
			hex = hex,
			plate = plate,
			level = level,
			now = now,
			after = after,
			only = VetaArt.text(box, "Unico", lx + 4, middle, lw - 8, if def.id == "Auto" then (if m then 13.5 else 18) else size * 1.1, bright),
			arrow = arrow,
			buy = button(box, "perk-" .. def.id, B),
			color = def.color,
			nowAt = now.Position,
			afterAt = after.Position,
		}
	end

	-- Ruta de pozos: cada hexágono se toca para ver su detalle; solo el siguiente se puede comprar.
	local headY = if not m then 594 elseif tall then 2 + 6 * 122 else 2 + 3 * 122
	local pathW = if not m then 1160 elseif tall then 354 else 776
	self:heading(place("Rotulo", if m then 0 else 32, headY, pathW, if m then 24 else 32, false), "Empieza más hondo", pathW)
	do
		local box = place("Ruta", if m then 0 else 32, if m then headY + 32 else 634, pathW, pathH, true)
		local function nodeAt(i: number): (number, number, number)
			if not m then
				return 66 + i * 83, 80, 35
			elseif not tall then
				return 38 + i * 52.5, 54, 23
			elseif i < 5 then
				return 40 + i * 68, 36, 26
			end
			return 74 + (i - 5) * 68, 92, 26
		end
		local thick = if m then 9 else 14
		for i, start in data.starts do
			local x, y, r = nodeAt(i - 1)
			local node: any = { x = x, y = y }
			if i < #data.starts then
				local x2, y2 = nodeAt(i)
				if y2 == y then
					bar(box, x, y - thick / 2, x2 - x, thick, C.Ink, 2)
					local line = if m then 4 else 7
					node.line = bar(box, x, y - line / 2, x2 - x, line, SHADE, 3)
				end
			end
			local hitW, hitY, hitH = if m then 2 * r + 4 else 82, y - r - 8, 2 * r + (if m then 20 else 48)
			local id = "pit-" .. start.pit
			local b = Instance.new("ImageButton")
			b.Name = id
			b.Position = UDim2.fromOffset(x - hitW / 2, hitY)
			b.Size = UDim2.fromOffset(hitW, hitH)
			b.ZIndex = 4
			local cx, cy = hitW / 2, y - hitY
			local function outline(color: Color3, z: number): ImageLabel
				local R = (r + (if m then 5 else 8)) * 68 / 62
				local mark = VetaArt.sprite(b, "HexMarco", 0, 0, z)
				mark.Position = UDim2.fromOffset(cx - R, cy - R)
				mark.Size = UDim2.fromOffset(R * 2, R * 2)
				mark.ImageColor3 = color
				mark.Visible = false
				return mark
			end
			node.chosen = outline(C.Cream, 1)
			local focus = outline(FOCUS, 2)
			local face = frame(b, "Cara", 0, 0, hitW, hitH, 3)
			node.number = makeNumber(face, start.pit, cx, cy, r, VetaArt.accent(start.pit), m)
			local function badge(sprite: string, at: number, k: number): ImageLabel
				local label = VetaArt.sprite(face, sprite, 0, 0, 6)
				local size = label.Size
				label.Position = UDim2.fromOffset(cx + r * at + label.Position.X.Offset * k, cy + r * at + label.Position.Y.Offset * k)
				label.Size = UDim2.fromOffset(size.X.Offset * k, size.Y.Offset * k)
				return label
			end
			node.lock = badge("Candado", 0.74, if m then 0.6 else 0.9)
			node.tick = badge("Palomita", 0.72, if m then 0.75 else 1.1)
			if not m then
				node.gem = VetaArt.icon(face, "ico_crystal", cx - 28, cy + 49, 22, 3)
				node.cost = write(face, tostring(start.cost), cx - 4, cy + 60, 44, 16.5, C.Muted, LEFT)
				node.ready = write(face, "Listo", 0, cy + 60, hitW, 15.5, Color3.fromHex("A7F0E9"))
			end
			wirePress(b, face, focus, if m then 2 else 3)
			b.Parent = box
			b.Activated:Connect(function()
				actions.press(id)
			end)
			node.button = b
			node.face = face
			self.nodes[start.pit] = node
		end
		local d: any = {}
		local dx, dw = if not m then 800 elseif tall then 12 else 506, if not m then 342 elseif tall then 330 else 258
		local dy = if tall then 128 else 12
		if m then
			d.title = write(box, "", dx, dy + 9, dw - 50, 16, C.Cream, LEFT)
			d.name = write(box, "", dx, dy + 28, dw - 50, 13.5, C.Cream, LEFT)
			d.brings = write(box, "", dx, dy + 45, dw - 50, 13, C.Muted, LEFT)
			d.pick = VetaArt.icon(box, "pico_1", dx + dw - 46, dy - 2, 48, 3)
		else
			d.title = write(box, "", dx, 34, dw - 84, 22, C.Cream, LEFT)
			d.name = write(box, "", dx, 61, dw - 84, 18, C.Cream, LEFT)
			d.brings = write(box, "", dx, 86, dw - 84, 16.5, C.Muted, LEFT)
			d.pick = VetaArt.icon(box, "pico_1", dx + dw - 76, 18, 78, 3)
		end
		d.box = box
		d.buy = button(box, "start", if not m then { 800, 110, 342, 54 } elseif tall then { 12, 186, 330, 42 } else { 506, 70, 258, 44 })
		self.detail = d
	end

	self:showTab("Prestigio", false)
	return self
end

-- ---------- estado ----------

-- Compra con Cristales: morado si alcanza; si no, apagado y con lo que falta.
local function payButton(b: Button, cost: number, crystals: number, m: boolean)
	local text = "Comprar " .. cost
	if crystals >= cost then
		setButton(b, "Ritual", { { text = text, size = if m then 16 else 20, icon = "ico_crystal" } })
	else
		local missing = cost - crystals
		setButton(b, "Gris", {
			{ text = text, size = if m then 14 else 17.5, icon = "ico_crystal" },
			{ text = if missing == 1 then "Te falta 1" else "Te faltan " .. missing, size = if m then 13 else 15, color = PINK },
		})
	end
end

-- Recuadro (solo en computadora) con lo que daría el pozo siguiente.
local function drawNext(r: any, data: Data)
	if r.nextBox then
		r.nextBox:Destroy()
	end
	local box = frame(r.box, "Siguiente", 0, 0, 0, 0, 3)
	r.nextBox, r.nextFor = box, data.pit
	local nextPit = data.nextPit
	if nextPit then
		write(box, "Si abres el siguiente pozo", 810, 64, 308, 17, C.Muted)
		makeNumber(box, nextPit.pit, 858, 118, 33, VetaArt.accent(nextPit.pit), false)
		write(box, nextPit.name, 906, 104, 212, 19, C.Cream, LEFT)
		VetaArt.icon(box, "ico_crystal", 905, 120, 32, 3)
		write(box, "+" .. nextPit.crystals, 942, 136, 160, 23, C.Crystal, LEFT)
	else
		write(box, "¡Es el premio más alto!", 810, 105, 308, 22, GOLD_TEXT)
	end
end

-- Pozo que enseña el detalle de la ruta.
function PrestigeView.chosen(self: any, data: Data): Start?
	local fallback: Start? = nil
	for _, start in data.starts do
		if start.pit == self.pick then
			return start
		end
		if not fallback or fallback.state == "Tuyo" then
			fallback = start -- el primero sin comprar, o el último si ya los tiene todos
		end
	end
	return fallback
end

function PrestigeView.render(self: any, data: Data)
	local m = self.compact
	if not self.holding then
		self.setChip(data.crystals)
	end

	-- Recompensa.
	local r, first = self.reward, data.gain == 0
	local def = Config.Pits[data.pit]
	local tint = if data.can then VIOLET else C.Waiting
	r.halo.ImageColor3 = tint
	r.altar.ImageTransparency = if data.can then 0 else 0.45
	r.num.Text = "+" .. data.gain
	r.num.TextColor3 = if data.can then C.Crystal else C.Muted
	local numW = textWidth(r.num.Text, r.numSize) + 6
	local gemW = r.numSize * 1.06
	local x0 = r.numX or (self.reward.box.Size.X.Offset - gemW - numW) / 2
	r.gem.Position = UDim2.fromOffset(x0 + gemW / 2 - r.gemSize / 2, r.numY - r.gemSize / 2)
	r.num.Position = UDim2.fromOffset(x0 + gemW + 4, r.numY - r.num.Size.Y.Offset / 2)
	r.num.Size = UDim2.fromOffset(numW, r.num.Size.Y.Offset)
	if r.title then
		r.title.Text = if data.can or m then "Al prestigiar recibes" else "Al prestigiar recibirás"
	end
	if r.name then
		r.where.Text = if first then string.format("El Pozo %d da los", Config.Prestige.MinPit) else "por llegar al Pozo " .. data.pit
		r.name.Text = if first then "primeros cristales" else def.name
	else
		r.where.Text = if first
			then string.format("El Pozo %d da los primeros cristales", Config.Prestige.MinPit)
			else string.format("por llegar al Pozo %d · %s", data.pit, def.name)
	end

	if not m and r.nextFor ~= data.pit then
		drawNext(r, data)
	end

	-- Listas.
	local lose, keep = self.lose, self.keep
	lose[1].Text = "vuelve a " .. data.startMoney
	lose[2].Text = if self.short then "nivel 0" else "nivel 0 y " .. data.startPick
	lose[3].Text = "desde el Pozo " .. data.startPit
	lose[4].Text = if data.lamp then (if self.short then "se pierde" else "se vuelve a comprar") else "no la tienes"
	local owned = HudView.thousands(data.crystals)
	keep[1].Text = if first then owned else string.format("%s y suman %d", owned, data.gain)
	keep[2].Text = if self.short then "" else "todas"
	keep[3].Text = if self.short then "+1" else string.format("%d y suma 1", data.prestiges)

	-- Aviso y botón.
	self.warn.Visible = data.bag
	if self.tip then
		self.tip.Visible = not data.bag
		self.tipTitle.Text = if data.can then "Empiezas otra ronda más fuerte" else "Sigue bajando"
	end
	local b = self.buttons.prestige
	if not data.can then
		setButton(b, "Gris", {
			{ text = "Aún no puedes prestigiar", size = if m then 15.5 else 22 },
			{ text = data.why, size = if m then 13 else 17, color = Color3.fromHex("FFDD93") },
		})
	elseif self.confirming then
		setButton(b, "Seguro", { { text = "¿Seguro? Pulsa otra vez", size = if m then 19 else 28 } })
	else
		setButton(b, "Ritual", { { text = "Prestigiar", size = if m then 21 else 32, icon = "ico_crystal" } })
	end

	-- Mejoras permanentes.
	for id, perk in data.perks do
		local card = self.perks[id]
		local pair = perk.next ~= nil
		card.level.Text = string.format("Nv %d/%d", perk.level, perk.max)
		card.now.Text = perk.now
		card.only.Text = perk.now
		card.after.Text = perk.next or ""
		card.now.Visible, card.after.Visible, card.arrow.Visible = pair, pair, pair
		card.only.Visible = not pair
		if perk.level >= perk.max then
			setButton(card.buy, "Hecho", { { text = "¡Al máximo!", size = if m then 15.5 else 20 } })
		else
			payButton(card.buy, perk.cost, data.crystals, m)
		end
	end

	-- Ruta de pozos.
	local chosen = self:chosen(data)
	for _, start in data.starts do
		local node = self.nodes[start.pit]
		local own, upcoming = start.state == "Tuyo", start.pit == data.startPit + 1
		node.number.hex.Visible = not own
		node.number.full.Visible = own
		node.number.ring.ImageColor3 = if own or upcoming then VetaArt.accent(start.pit) else DULL
		node.number.label.TextColor3 = if own or upcoming then C.Cream else C.Muted
		node.tick.Visible = own
		node.lock.Visible = start.state == "Orden" or start.state == "Llegar"
		node.chosen.Visible = start == chosen
		if node.line then
			node.line.BackgroundColor3 = if start.pit < data.startPit then C.Bag else SHADE
		end
		if node.ready then
			node.ready.Visible, node.gem.Visible, node.cost.Visible = own, not own, not own
			node.cost.TextColor3 = if upcoming then C.Crystal else C.Muted
		end
	end
	local d, size = self.detail, if m then 16 else 20
	if chosen then
		d.title.Text = "Empieza en el Pozo " .. chosen.pit
		d.name.Text = chosen.name
		d.name.TextColor3 = VetaArt.lighten(VetaArt.accent(chosen.pit), 0.4)
		local pick = Config.Tiers[chosen.pick].name
		d.brings.Text = "Trae el " .. string.lower(string.sub(pick, 1, 1)) .. string.sub(pick, 2)
		VetaArt.setSprite(d.pick, "pico_" .. chosen.pick)
		if chosen.state == "Tuyo" then
			setButton(d.buy, "Hecho", { { text = "Ya lo tienes", size = size } })
		elseif chosen.state == "Orden" then
			setButton(d.buy, "Gris", { { text = "Primero el Pozo " .. chosen.pit - 1, size = size - 1 } })
		elseif chosen.state == "Llegar" then
			setButton(d.buy, "Gris", { { text = "Llega al Pozo " .. chosen.pit, size = size - 1 } })
		else
			payButton(d.buy, chosen.cost, data.crystals, m)
		end
	end
end

function PrestigeView.showTab(self: any, name: string, animate: boolean)
	self.tab = name
	local m = self.compact
	for id, tab in self.tabs do
		local on = id == name
		VetaArt.setSprite(tab.skin, (if on then "PestanaSi" else "PestanaNo") .. (if m then "M" else ""))
		tab.line.Visible = on
		tab.label.TextColor3 = if on then C.Cream else C.Muted
		self.pages[id].Visible = on
	end
	self.boxes = self.pageBoxes[name]
	if m then
		-- El borde de arriba se queda en su sitio.
		local h, before = self.heights[name], self.heights.Prestigio
		self.root.Size = UDim2.fromOffset(self.w, h)
		self.root.Position = UDim2.new(0.5, 0, 0, self.centerY + (h - before) / 2 * self.scaleGoal)
		self.back.Size = UDim2.fromOffset(self.w + 8, h + 8)
		self.pages[name].CanvasPosition = Vector2.zero
	end
	if animate then
		self:enter(self.boxes)
	end
end

-- El botón pide el segundo toque y la barra se vacía en `seconds`. nil = vuelve a "Prestigiar".
-- Después hay que llamar a render.
function PrestigeView.setConfirm(self: any, seconds: number?)
	self.confirming = seconds ~= nil
	self.timer.Visible = seconds ~= nil and not VetaArt.reducedMotion()
	if seconds then
		local full = self.timer.Size
		self.timerFill.Size = full
		VetaArt.tween(self.timerFill, "time", TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
			Size = UDim2.fromOffset(0, full.Y.Offset),
		})
	end
end

-- Mejora permanente confirmada por el servidor.
function PrestigeView.celebratePerk(self: any, id: string)
	local card = self.perks[id]
	if not card or VetaArt.reducedMotion() then
		return
	end
	local m = self.compact
	VetaArt.pulse(card.hex.icon, 1.25)
	card.hex.ring.ImageTransparency = 0.8
	VetaArt.tween(card.hex.ring, "flash", RING, { ImageTransparency = 0 })
	VetaArt.pulse(card.plate, 1.25)
	card.now.Position = card.nowAt + UDim2.fromOffset(if m then 40 else 90, 0)
	VetaArt.tween(card.now, "slide", SLIDE, { Position = card.nowAt })
	card.after.Position = card.afterAt + UDim2.fromOffset(24, 0)
	card.after.TextTransparency = 1
	VetaArt.tween(card.after, "slide", SLIDE, { Position = card.afterAt, TextTransparency = 0 })
	self:sparks(card.box, card.hex.x, card.hex.y, card.color, 1)
end

-- Pozo de inicio confirmado por el servidor.
function PrestigeView.celebrateStart(self: any, pit: number)
	local node = self.nodes[pit]
	if node and not VetaArt.reducedMotion() then
		VetaArt.pulse(node.face, 1.2)
		self:sparks(self.detail.box, node.x, node.y, VetaArt.accent(pit), 0)
	end
end

-- Mientras el servidor contesta al prestigio, el contador espera a que lleguen los cristales.
function PrestigeView.holdCrystals(self: any, on: boolean)
	self.holding = on
end

-- Prestigio confirmado: los cristales salen del altar y van al contador. `arrived` corre cuando llegan.
function PrestigeView.celebratePrestige(self: any, arrived: () -> ())
	if VetaArt.reducedMotion() then
		arrived()
		return
	end
	local m, altar = self.compact, self.reward.altar
	local scale = self.rootScale.Scale
	local function center(object: GuiObject): Vector2
		return (object.AbsolutePosition + object.AbsoluteSize / 2 - self.root.AbsolutePosition) / scale
	end
	local from, to = center(altar), center(self.chip)
	local size = if m then 0.6 else 1.1
	VetaArt.pulse(altar, 1.16)
	local layer = frame(self.root, "Vuelo", 0, 0, 0, 0, 9)
	for i = 0, 9 do
		local shard = VetaArt.sprite(layer, "Esquirla", 0, 0, 1)
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Position = UDim2.fromOffset(from.X, from.Y)
		shard.Size = UDim2.fromOffset(8 * size, 13 * size)
		shard.ImageColor3 = if i % 2 == 0 then C.Crystal else VIOLET
		local angle, reach = i * 0.63, (60 + i % 3 * 18) * size
		task.delay(i * 0.026, function()
			VetaArt.tween(shard, "fly", SPREAD, {
				Position = UDim2.fromOffset(from.X + math.cos(angle) * reach, from.Y + math.sin(angle) * reach),
				Size = UDim2.fromOffset(20 * size, 32 * size),
			})
			task.wait(SPREAD.Time)
			VetaArt.tween(shard, "fly", GATHER, {
				Position = UDim2.fromOffset(to.X, to.Y),
				Size = UDim2.fromOffset(12 * size, 19 * size),
			})
			task.wait(GATHER.Time)
			shard:Destroy()
		end)
	end
	task.delay(SPREAD.Time + GATHER.Time, arrived)
	task.delay(1.2, layer.Destroy, layer)
end

-- Con mando, el foco empieza en la acción de la pestaña.
function PrestigeView.focus(self: any)
	GuiService.SelectedObject = if self.tab == "Mejoras"
		then self.buttons["perk-" .. PrestigeView.Perks[1].id].button
		else self.buttons.prestige.button
end

return PrestigeView
