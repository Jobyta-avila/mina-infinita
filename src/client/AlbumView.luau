--!strict
-- Vista del "Álbum de Reliquias" Veta Viva: pestañas de los 10 pozos y la Leyenda, cuatro vitrinas por pozo (la pieza
-- sobre su peana, con el color de su rareza; las que faltan, en silueta y con lo que cuesta armarlas en fragmentos),
-- y el título del pozo con su botón.
-- Solo dibuja lo que le dan y avisa de los botones; las reglas y el pedido al servidor están en RelicAlbum.luau.
-- El diseño aprobado está en assets/ui/propuestas-album y propuestas-fragmentos (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")

local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

export type CardState = "Hallada" | "Armar" | "Falta" | "Prestigio"
export type Card = {
	id: string,
	name: string,
	rarity: string,
	lore: string,
	found: boolean,
	state: CardState,
	cost: number, -- fragmentos que cuesta armarla
	have: number, -- fragmentos que hay de ese pozo
}
export type Tab = { pit: number, found: number, total: number, complete: boolean, locked: boolean, unseen: boolean }
export type TitleInfo = { id: string, name: string, style: string, earned: boolean, equipped: boolean }
export type Data = {
	count: number,
	total: number,
	tab: number, -- 1-10 pozos, 11 Leyenda
	tabs: { Tab },
	cards: { Card }, -- las 4 del pozo abierto (vacío en la Leyenda)
	pitName: string,
	fragments: number?, -- los del pozo abierto; nil si ya no sirven (completo o Leyenda)
	title: TitleInfo?,
	pitTitles: { TitleInfo }, -- los 10 de pozo, para la Leyenda
}
export type Actions = { tab: (pit: number) -> (), equip: () -> (), card: (slot: number) -> (), build: (slot: number) -> (), close: () -> () }

local AlbumView: any = setmetatable({}, { __index = VetaWindow })
AlbumView.__index = AlbumView

local C = VetaArt.Color
local GOLD = C.Money
local GOLD_TEXT = VetaWindow.GoldText
local AQUA = Color3.fromHex("8FEFE6")
local LOCK = Color3.fromHex("B9AFCB")
local HINT = Color3.fromHex("8C84A0")
local SHADOW = Color3.fromHex("1C1728")
local SILHOUETTE = Color3.fromHex("110D1A")
local LEGEND_COLOR = Color3.fromHex("C084FC")
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local LEGEND = 11

-- Rareza: nombre, color del texto y de los destellos.
local RARITY = {
	Comun = { "Común", Color3.fromHex("B8C4D6") },
	Rara = { "Rara", Color3.fromHex("5CCBFF") },
	Mitica = { "Mítica", Color3.fromHex("D59CFF") },
}
-- Los mismos estilos de título que se ven sobre la cabeza (TitleService).
local STYLES = {
	Bronce = { Color3.fromHex("C9B2A0"), Color3.fromHex("94A3B8"), Color3.fromHex("1E293B") },
	Gelido = { Color3.fromHex("38BDF8"), Color3.fromHex("34D399"), Color3.fromHex("0F172A") },
	Dorado = { Color3.fromHex("FDE68A"), Color3.fromHex("FBBF24"), Color3.fromHex("451A03") },
	Leyenda = { Color3.fromHex("E9C6FF"), Color3.fromHex("C084FC"), Color3.fromHex("241D30") },
}

local POP = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local DROP = TweenInfo.new(0.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local RISE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local frame, stretch, write = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write

-- Texto de varias líneas que se encoge si no cabe; (x, y) es su esquina.
local function block(parent: Instance, x: number, y: number, w: number, h: number, size: number, color: Color3): TextLabel
	local label = VetaArt.text(parent, "Texto", x, y + h / 2, w, size, color)
	label.Size = UDim2.fromOffset(w, h)
	label.Position = UDim2.fromOffset(x, y)
	label.TextWrapped = true
	return label
end

-- Título con su degradado y su borde, como sobre la cabeza.
local function styleTitle(label: TextLabel, style: string, m: boolean)
	local s = STYLES[style] or STYLES.Bronce
	label.TextColor3 = Color3.new(1, 1, 1)
	local gradient = label:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(s[1], s[2])
	gradient.Parent = label
	local stroke = label:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Color = s[3]
	stroke.Thickness = if m then 1.5 else 2.5
	stroke.Parent = label
end

-- Marca de completo (hexágono con ✓) de radio r con centro en (x, y).
local function makeCheck(parent: Instance, x: number, y: number, r: number, z: number): ImageLabel
	local s = r / 16
	local mark = VetaArt.sprite(parent, "MarcaCobrado", 0, 0, z)
	mark.Position = UDim2.fromOffset(x - 18 * s, y - 18 * s)
	mark.Size = UDim2.fromOffset(36 * s, 37 * s)
	return mark
end

-- Gema de pozo: hexágono del color del bioma con el número dentro; (x, y) es su centro.
local function makeGem(parent: Instance, x: number, y: number, r: number, z: number): (ImageLabel, TextLabel)
	local gem = VetaArt.sprite(parent, "GemaPozo", 0, 0, z)
	local s = r / 15
	gem.Position = UDim2.fromOffset(x - 18 * s, y - 18 * s)
	gem.Size = UDim2.fromOffset(36 * s, 38 * s)
	local number = VetaArt.text(parent, "Numero", x - r, y, r * 2, r * 1.05, C.Ink)
	number.ZIndex = z + 1
	return gem, number
end

local function centered(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
	local label = VetaArt.sprite(parent, name, 0, 0, z)
	label.Position = UDim2.fromOffset(x - w / 2, y - h / 2)
	label.Size = UDim2.fromOffset(w, h)
	return label
end

-- Avance hacia el costo: barra del color del pozo con el fragmento delante y "14 / 20" encima.
local function makeBar(parent: Instance, x: number, y: number, w: number, h: number, m: boolean): any
	local bar = frame(parent, "Avance", x, y, w, h, 7)
	stretch(bar, "Segmento", 0, 0, w, h, 2, 1).ImageColor3 = SHADOW
	local fill = stretch(bar, "Segmento", 0, 0, w, h, 2, 2)
	VetaArt.icon(bar, "ico_fragmento", if m then -8 else -14, h / 2 - (if m then 16 else 24), if m then 32 else 48, 3)
	local label = VetaArt.text(bar, "Texto", if m then 24 else 34, h / 2, w - (if m then 36 else 48), if m then 13 else 17, C.Cream)
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.Ink
	stroke.Thickness = if m then 1.5 else 2
	stroke.Parent = label
	return { frame = bar, fill = fill, label = label, w = w }
end

-- "Armar", el fragmento y lo que cuesta, en una línea.
local function drawBuild(b: VetaWindow.Button, cost: number, m: boolean)
	local size, icon = if m then 16 else 24, if m then 26 else 38
	VetaWindow.setButton(b, "Oro", { { text = "Armar", size = size } })
	local word, number = b.labels[1], b.labels[2]
	local text = tostring(cost)
	local w1, w2 = VetaWindow.textWidth("Armar", size) + 2, VetaWindow.textWidth(text, size) + 2
	local x = (b.w - (w1 + icon + w2 + 6)) / 2
	local height = math.ceil(size * 1.3)
	word.Size, word.Position = UDim2.fromOffset(w1, height), UDim2.fromOffset(x, (b.h - height) / 2)
	VetaArt.setSprite(b.icon, "ico_fragmento")
	b.icon.Visible = true
	b.icon.Size, b.icon.Position = UDim2.fromOffset(icon, icon), UDim2.fromOffset(x + w1 + 2, (b.h - icon) / 2)
	number.Visible = true
	number.Text = text
	number.TextColor3 = word.TextColor3
	number.Size, number.Position = UDim2.fromOffset(w2, height), UDim2.fromOffset(x + w1 + icon + 6, (b.h - height) / 2)
	local limit = number:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
	limit.MaxTextSize = math.round(size * 1.18)
end

-- La mítica sin prestigios: botón gris con candado.
local function drawLocked(b: VetaWindow.Button, m: boolean)
	local size = if m then 13.5 else 18
	VetaWindow.setButton(b, "Gris", { { text = "Pide 1 prestigio", size = size, icon = "Candado" } })
	b.icon.Size = UDim2.fromOffset(size * 1.5 * 24 / 28, size * 1.5) -- el candado no es cuadrado
end

-- ---------- ventana ----------

function AlbumView.new(gui: ScreenGui, data: Data, actions: Actions): any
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
		w, h = 1320, 672
		local margin = if metrics.tenFoot then 80 else 16
		scale = math.min(metrics.scale, (screen.Y - margin) / (h + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local self = VetaWindow.new(AlbumView, gui, {
		compact = m,
		w = w,
		h = h,
		scale = scale,
		centerY = centerY,
		sprite = if m then "VentanaM" else "Ventana",
		icon = "ico_album",
		iconBox = if m then { 8, -16, 64 } else { 30, -38, 128 },
		title = if tall then "Álbum" else "Álbum de Reliquias",
		titleWidth = if tall then 110 elseif m then 240 else 560,
		chip = nil,
		close = actions.close,
	})
	local root: Frame = self.root
	self.form = form
	self.tabs = {}
	self.cards = {}
	self.found = {}
	local boxes: { Frame } = self.boxes
	local function place(parent: Instance, name: string, x: number, y: number, cw: number, ch: number): Frame
		local box = frame(frame(parent, name, x, y, cw, ch, 3), "Caja", 0, 0, cw, ch, 3)
		table.insert(boxes, box)
		return box
	end

	-- Contador de reliquias, arriba a la derecha.
	do
		local cw, ch = if m then 108 else 190, if m then 40 else 70
		local chip = frame(root, "Contador", w - cw - (if m then 62 else 146), if m then 3 else 9, cw, ch, 4)
		local back = VetaArt.sprite(chip, "Cristales" .. q, 0, 0, 1)
		back.Size = UDim2.fromOffset(cw + (back.Size.X.Offset - (if m then 86 else 178)), back.Size.Y.Offset)
		VetaArt.icon(chip, "ico_album", if m then -10 else -16, if m then -6 else -10, if m then 52 else 88, 3)
		self.countText = VetaArt.text(chip, "Texto", if m then 36 else 70, ch / 2 - (if m then 1.5 else 3), cw - (if m then 44 else 86), if m then 18 else 28, GOLD_TEXT)
		self.chip = chip
	end

	-- Botón del título: su caja va primera, así el foco del mando y la entrada empiezan bien.
	local rw, rh, rx, ry, bw, bh
	if form == "pc" then
		rw, rh, rx, ry, bw, bh = 992, 108, 304, 508, 340, 72
	elseif form == "movil" then
		rw, rh, rx, ry, bw, bh = 784, 58, 12, h - 66, 250, 44
	else
		rw, rh, rx, ry, bw, bh = 354, 112, 12, top0 + 572, 330, 48
	end
	local foot = place(root, "Titulo", rx, ry, rw, rh)
	stretch(foot, "Hueco" .. q, 0, 0, rw, rh, 0, 1)
	local bx = if form == "vertical" then (rw - bw) / 2 else rw - bw - (if m then 8 else 18)
	local by = if form == "vertical" then rh - bh - 10 else (rh - bh) / 2 - 3
	self.buttons.equip = VetaWindow.makeButton(foot, "Equipar", { bx, by, bw, bh }, m)
	self.buttons.equip.button.Activated:Connect(actions.equip)
	do
		local lx = if m then 14 else 24
		local ty = if form == "vertical" then 16 elseif m then rh / 2 - 9 else 24
		self.footLabel = write(foot, "", lx, ty, 200, if m then 12 else 16, C.Muted, LEFT)
		self.footLabel.ZIndex = 4
		local size = if m then 20 else 32
		self.titleText = VetaArt.text(foot, "NombreTitulo", lx, ty + (if m then 20 else 30), (if form == "vertical" then rw else bx) - lx - 12, size, C.Cream, LEFT)
		self.titleText.ZIndex = 4
		if not m then
			self.footHint = write(foot, "", lx, 86, 560, 14, HINT, LEFT)
			self.footHint.ZIndex = 4
		end
	end

	-- Pestañas: lista a la izquierda (PC), tira que se desliza (móvil acostado) o tres filas (de pie).
	local tabParent: Instance = root
	local tw, th
	if form == "pc" then
		tw, th = 252, 44
	elseif form == "movil" then
		tw, th = 86, 48
		local strip = Instance.new("ScrollingFrame")
		strip.Name = "Pestanas"
		strip.Position = UDim2.fromOffset(7, top0 - 2)
		strip.Size = UDim2.fromOffset(w - 14, th + 18)
		strip.BackgroundTransparency = 1
		strip.BorderSizePixel = 0
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.CanvasSize = UDim2.fromOffset(12 + #data.tabs * 92 + 6, 0)
		strip.ScrollBarThickness = 0
		strip.ElasticBehavior = Enum.ElasticBehavior.Never
		strip.Selectable = false
		strip.ClipsDescendants = true
		strip.ZIndex = 3
		strip.Parent = root
		tabParent = strip
		self.strip = strip
	else
		tw, th = 82, 48
	end
	for k, t in data.tabs do
		local x, y
		if form == "pc" then
			x, y = 24, 104 + (k - 1) * 50
		elseif form == "movil" then
			x, y = 12 + (k - 1) * 92, 8
		else
			x, y = 12 + ((k - 1) % 4) * 88, top0 + 6 + ((k - 1) // 4) * 56
		end
		local holder = frame(tabParent, "Pestana" .. t.pit, x, y, tw, th + 4, 3)
		local button = Instance.new("ImageButton")
		button.Name = "Boton"
		button.Size = UDim2.fromOffset(tw, th + 3)
		button.ZIndex = 4
		local focus = stretch(button, "FocoBoton" .. q, 0, 0, tw, th + 3, 9, 1)
		local face = frame(button, "Cara", 0, 0, tw, th, 3)
		local skin = stretch(face, "PestanaNo" .. q, 0, 0, tw, th, 4, 1)
		VetaWindow.wirePress(button, face, focus, 3)
		button.Parent = holder
		local tab: any = { button = button, face = face, skin = skin, x = x }
		local bar = Instance.new("Frame")
		bar.Name = "Marca"
		bar.BackgroundColor3 = GOLD
		bar.BorderSizePixel = 0
		bar.ZIndex = 6
		if form == "pc" then
			bar.Position = UDim2.fromOffset(tw - 9, 10)
			bar.Size = UDim2.fromOffset(5, th - 20)
		else
			bar.Position = UDim2.fromOffset(8, th - 6)
			bar.Size = UDim2.fromOffset(tw - 16, 4)
		end
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = bar
		bar.Parent = face
		tab.bar = bar
		local pitLabel = if t.pit == LEGEND then (if form == "pc" then "Leyenda" else "Ley.") elseif form == "pc" then "Pozo " .. t.pit else "P" .. t.pit
		if form == "pc" then
			tab.gem, tab.number = makeGem(face, 26, th / 2, 15, 3)
			tab.name = write(face, pitLabel, 52, th / 2, 120, 19, C.Cream, LEFT)
			tab.check = makeCheck(face, tw - 26, th / 2, 13, 5)
			tab.lock = centered(face, "Candado", tw - 24, th / 2, 20, 24, 5)
			tab.of40 = write(face, "", tw - 40, th / 2, 60, 15, LOCK, RIGHT)
			tab.diamonds = {}
			for i = 1, 4 do
				tab.diamonds[i] = centered(face, "Rombo", tw - 96 + i * 17, th / 2, 20, 20, 5)
			end
		else
			tab.gem, tab.number = makeGem(face, 22, th / 2, 13, 3)
			tab.name = write(face, pitLabel, 36, 16, 34, 15, C.Cream)
			tab.check = makeCheck(face, 53, 35, 8, 5)
			tab.lock = centered(face, "Candado", 53, 34, 13, 16, 5)
			tab.progress = write(face, "", 36, 35, 34, 13, C.Muted)
		end
		for _, label in { tab.name, tab.of40, tab.progress, tab.number } do
			if label then
				label.ZIndex = 6
			end
		end
		tab.badge = centered(holder, "Aviso1", tw - (if m then 4 else 6), if m then 4 else 6, if m then 20 else 24, if m then 20 else 24, 7)
		if t.pit == LEGEND then
			tab.number.Visible = false
			local shard = VetaArt.sprite(face, "Cristalito", 0, 0, 5)
			local s = if m then 0.5 else 0.6
			local gx = if form == "pc" then 26 else 22
			shard.Position = UDim2.fromOffset(gx - 10 * s, th / 2 - 15 * s)
			shard.Size = UDim2.fromOffset(20 * s, 30 * s)
		else
			tab.number.Text = tostring(t.pit)
		end
		tab.gem.ImageColor3 = VetaArt.accent(if t.pit == LEGEND then nil else t.pit)
		if t.pit == LEGEND then
			tab.gem.ImageColor3 = LEGEND_COLOR
		end
		button.Activated:Connect(function()
			actions.tab(t.pit)
		end)
		-- Con mando, pasar por una pestaña la abre.
		button.SelectionGained:Connect(function()
			actions.tab(t.pit)
		end)
		self.tabs[t.pit] = tab
	end

	-- Cabecera del pozo abierto.
	local hx, hy, hw = if form == "pc" then 304 else 12, if form == "pc" then 98 elseif form == "movil" then top0 + 62 else top0 + 176, if form == "pc" then 992 elseif form == "movil" then 784 else 354
	local hh = if m then 30 else 46
	self.headGem = centered(root, "GemaPozo", hx + (if m then 10 else 14), hy + hh / 2, if m then 16 else 22, if m then 17 else 23, 4)
	self.headName = write(root, "", hx + (if m then 24 else 36), hy + hh / 2, if form == "vertical" then 208 else hw * 0.66, if m then 17 else 26, GOLD_TEXT, LEFT)
	self.headName.ZIndex = 4
	self.headProgress = write(root, "", hx + hw - 4, hy + hh / 2, hw * 0.3, if m then 15 else 21, C.Cream, RIGHT)
	self.headProgress.ZIndex = 4
	-- Fragmentos de ese pozo.
	do
		local fw, fh = if m then 58 else 92, if m then 24 else 38
		local fx = hx + hw - (if form == "pc" then 262 elseif form == "movil" then 192 else 112)
		local chip = frame(root, "Fragmentos", fx, hy + (hh - fh) / 2, fw, fh, 4)
		stretch(chip, "PlacaAncha", 0, 0, fw, fh, 3, 1)
		VetaArt.icon(chip, "ico_fragmento", if m then -7 else -12, fh / 2 - (if m then 17 else 27), if m then 34 else 54, 2)
		self.fragmentText = VetaArt.text(chip, "Texto", if m then 26 else 40, fh / 2, fw - (if m then 30 else 46), if m then 15 else 22, GOLD_TEXT)
		self.fragmentChip = chip
	end

	-- Las cuatro vitrinas.
	local cw, ch = if form == "pc" then 236 else if form == "vertical" then 172 else 184, if form == "pc" then 336 elseif form == "vertical" then 170 else 148
	local cardsTop = if form == "pc" then 154 elseif form == "movil" then top0 + 96 else top0 + 212
	for i = 1, 4 do
		local x, y
		if form == "pc" then
			x, y = 304 + (i - 1) * 252, cardsTop
		elseif form == "movil" then
			x, y = 12 + (i - 1) * 200, cardsTop
		else
			x, y = 12 + ((i - 1) % 2) * 182, cardsTop + ((i - 1) // 2) * 180
		end
		local box = place(root, "Vitrina" .. i, x, y, cw, ch)
		local c: any = { box = box }
		c.glow = stretch(box, "CasillaAro" .. q, 0, 0, cw, ch, if m then 6 else 7, 1)
		c.glow.ImageColor3 = GOLD
		c.glow.Visible = false
		local face = frame(box, "Cara", 0, 0, cw, ch, 2)
		local faceScale = Instance.new("UIScale")
		faceScale.Parent = face
		c.face, c.faceScale = face, faceScale
		c.skin = stretch(face, "VitrinaOculta" .. q, 0, 0, cw, ch, 4, 1)
		local ic = if form == "pc" then 168 elseif form == "vertical" then 92 else 80
		local iy = if form == "pc" then 50 else 28
		local ax = cw / 2
		local py, pw = iy + ic * 0.86, ic * 0.74
		c.base = VetaArt.sprite(face, "Peana", 0, 0, 2)
		c.base.Position = UDim2.fromOffset(ax - pw / 2 - 2, py - 14 * pw / 124)
		c.base.Size = UDim2.fromOffset(pw + 4, 30 * pw / 124)
		c.sparks = {}
		for k = 0, 5 do
			local a, r = k * math.pi / 3 + 0.3, ic * 0.5
			local spark = centered(face, "Esquirla", ax + math.cos(a) * r, iy + ic * 0.5 + math.sin(a) * r * 0.7, if m then 7 else 10, if m then 11 else 16, 3)
			spark.Rotation = k * 60
			c.sparks[k + 1] = spark
		end
		c.icon = VetaArt.icon(face, "rel_P01_1", ax - ic / 2, iy, ic, 4)
		c.iconAt = UDim2.fromOffset(ax - ic / 2, iy)
		local pw2, ph2 = cw - (if m then 16 else 28), if m then 20 else 28
		local plate = frame(face, "Placa", ax - pw2 / 2, if m then 6 else 10, pw2, ph2, 5)
		stretch(plate, "PlacaAncha", 0, 0, pw2, ph2, 3, 1)
		c.rarity = VetaArt.text(plate, "Rareza", 6, ph2 / 2, pw2 - 12, if m then 13 else 16, LOCK)
		c.rarity.ZIndex = 6
		c.check = makeCheck(face, cw - (if m then 14 else 22), if m then 40 else 60, if m then 10 else 14, 6)
		if form == "pc" then
			c.name = block(face, 10, 226, cw - 20, 48, 18, C.Cream)
			c.lore = block(face, 14, 278, cw - 28, 52, 13.5, C.Muted)
		else
			c.name = block(face, 6, ch - (if form == "vertical" then 46 else 42), cw - 12, 38, 14, C.Cream)
			-- En teléfono la historia se lee al tocar la vitrina.
			local touch = Instance.new("TextButton")
			touch.Name = "Tocar"
			touch.BackgroundTransparency = 1
			touch.Text = ""
			touch.Size = UDim2.fromOffset(cw, ch)
			touch.ZIndex = 8
			touch.Selectable = false
			touch.Parent = face
			touch.Activated:Connect(function()
				actions.card(i)
			end)
		end
		c.name.ZIndex = 6
		if c.lore then
			c.lore.ZIndex = 6
		end
		-- La que falta: botón para armarla o el avance, en el mismo lugar.
		local ax2, ay, ah = if m then 12 else 20, if form == "pc" then 270 elseif form == "vertical" then 125 else 107, if form == "pc" then 46 elseif form == "vertical" then 34 else 31
		local bh2 = if m then 18 else 26
		c.arm = VetaWindow.makeButton(face, "Armar", { ax2, ay, cw - 2 * ax2, ah }, m)
		c.arm.button.ZIndex = 10
		c.arm.button.Activated:Connect(function()
			actions.build(i)
		end)
		self.buttons["armar" .. i] = c.arm
		c.bar = makeBar(face, ax2, ay + (ah - bh2) / 2 + (if m then 2 else 3), cw - 2 * ax2, bh2, m)
		if m then
			-- El dedo tiene más sitio que el dibujo: todo el pie de la vitrina.
			local zone = Instance.new("TextButton")
			zone.Name = "ZonaArmar"
			zone.BackgroundTransparency = 1
			zone.Text = ""
			zone.Position = UDim2.fromOffset(0, ay - 12)
			zone.Size = UDim2.fromOffset(cw, ch - ay + 12)
			zone.ZIndex = 9
			zone.Selectable = false
			zone.Parent = face
			zone.Activated:Connect(function()
				actions.build(i)
			end)
			c.zone = zone
		end
		self.cards[i] = c
	end
	-- Aviso de la historia en teléfono.
	if m then
		local note = frame(root, "Historia", 12, cardsTop, if form == "vertical" then 354 else 784, if form == "vertical" then 350 else ch, 9)
		local back = Instance.new("Frame")
		back.Name = "Fondo"
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.fromHex("231E31")
		back.BackgroundTransparency = 0.04
		back.BorderSizePixel = 0
		back.Parent = note
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = back
		local stroke = Instance.new("UIStroke")
		stroke.Color = C.Ink
		stroke.Thickness = 3
		stroke.Parent = back
		self.noteName = write(note, "", 14, 22, note.Size.X.Offset - 28, 18, GOLD_TEXT)
		self.noteName.ZIndex = 10
		self.noteText = block(note, 18, 40, note.Size.X.Offset - 36, note.Size.Y.Offset - 72, 15, C.Cream)
		self.noteText.ZIndex = 10
		write(note, "Toca para cerrar", 14, note.Size.Y.Offset - 16, note.Size.X.Offset - 28, 12, HINT).ZIndex = 10
		local shut = Instance.new("TextButton")
		shut.BackgroundTransparency = 1
		shut.Text = ""
		shut.Size = UDim2.fromScale(1, 1)
		shut.ZIndex = 11
		shut.Selectable = false
		shut.Parent = note
		shut.Activated:Connect(function()
			note.Visible = false
		end)
		note.Visible = false
		self.note = note
	end

	-- Leyenda: rayos, cristales, cuántas llevas, un segmento por pozo completo y los 10 títulos.
	do
		local lw = if form == "pc" then 992 elseif form == "vertical" then 354 else 784
		local lh = if form == "pc" then 336 elseif form == "vertical" then 352 else 148
		local legend = frame(root, "Leyenda", if form == "pc" then 304 else 12, cardsTop, lw, lh, 3)
		stretch(legend, "VitrinaOculta" .. q, 0, 0, lw, lh, 4, 1)
		local cx, cy = lw / 2, if m then 52 else 86
		local rays = VetaArt.sprite(legend, "Rayos", 0, 0, 2)
		local rr = if m then 70 else 120
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Position = UDim2.fromOffset(cx, cy)
		rays.Size = UDim2.fromOffset(rr * 2, rr * 2)
		rays.ImageColor3 = LEGEND_COLOR
		rays.ImageTransparency = 0.78
		VetaWindow.makeCrystals(legend, cx, cy + (if m then 24 else 40), if m then 1.1 else 1.9, LEGEND_COLOR, 3)
		self.legendCount = write(legend, "", cx - lw / 2 + 10, cy + (if m then 44 else 76), lw - 20, if m then 16 else 26, C.Cream)
		self.legendCount.ZIndex = 4
		local sw = math.min(lw - 40, if m then 330 else 620)
		local bx2, by2, seg = cx - sw / 2, cy + (if m then 64 else 112), sw / 10
		self.segments = {}
		for p = 1, 10 do
			local s = stretch(legend, "Segmento", bx2 + (p - 1) * seg + 2, by2, seg - 4, if m then 14 else 22, 2, 4)
			self.segments[p] = s
		end
		self.legendTitles = {}
		if not m or lh > 300 then
			write(legend, "Cada segmento es un pozo completo", 10, by2 + (if m then 30 else 46), lw - 20, if m then 12 else 15, C.Muted).ZIndex = 4
			local cols = if m then 2 else 5
			local colW = (lw - 24) / cols
			local ly = by2 + (if m then 58 else 76)
			for k = 1, 10 do
				local label = VetaArt.text(legend, "Titulo" .. k, 12 + colW * ((k - 1) % cols) + 4, ly + ((k - 1) // cols) * (if m then 28 else 34), colW - 8, if m then 14 else 15, C.Cream)
				label.ZIndex = 4
				self.legendTitles[k] = label
			end
		end
		legend.Visible = false
		self.legend = legend
	end
	return self
end

-- ---------- dibujar ----------

function AlbumView.render(self: any, data: Data)
	local m, form = self.compact, self.form
	local q = if m then "M" else ""
	local selected = GuiService.SelectedObject
	self.data = data
	self.countText.Text = string.format("%d / %d", data.count, data.total)

	for _, t in data.tabs do
		local tab = self.tabs[t.pit]
		local on = data.tab == t.pit
		VetaArt.setSprite(tab.skin, (if on then "PestanaSi" else "PestanaNo") .. q)
		tab.bar.Visible = on
		tab.name.TextColor3 = if t.locked then LOCK elseif on then GOLD_TEXT else C.Cream
		tab.gem.ImageTransparency = if t.locked then 0.35 else 0
		tab.check.Visible = t.complete
		tab.lock.Visible = t.locked
		tab.badge.Visible = t.unseen
		if tab.diamonds then
			local accent = if t.pit == LEGEND then LEGEND_COLOR else VetaArt.lighten(VetaArt.accent(t.pit), 0.2)
			for i, d in tab.diamonds do
				d.Visible = not t.complete and not t.locked and t.pit ~= LEGEND
				d.ImageColor3 = if i <= t.found then accent else Color3.fromHex("5A5078")
			end
			tab.of40.Visible = t.locked
			tab.of40.Text = string.format("%d/%d", t.found, t.total)
		else
			tab.progress.Visible = not t.complete and not t.locked
			tab.progress.Text = string.format("%d/%d", t.found, t.total)
		end
		tab.button.Name = "Boton"
	end

	-- Cabecera.
	local open = data.tabs[data.tab]
	self.headName.Text = data.pitName
	self.headGem.ImageColor3 = if data.tab == LEGEND then LEGEND_COLOR else VetaArt.accent(data.tab)
	self.headProgress.Text = if data.tab == LEGEND then string.format("%d / %d", data.count, data.total) else string.format(if form == "vertical" then "%d / 4" else "%d / 4 halladas", open.found)
	self.headProgress.TextColor3 = if open.complete then AQUA else C.Cream

	self.fragmentChip.Visible = data.fragments ~= nil
	self.fragmentText.Text = tostring(data.fragments or 0)

	-- Vitrinas o Leyenda.
	local isLegend = data.tab == LEGEND
	self.legend.Visible = isLegend
	-- Con mando: si el botón enfocado se va a ocultar (se armó esa), el foco pasa antes a otra que se pueda armar o al
	-- título. Si se oculta con el foco puesto, Roblox elige el más cercano, y si es una pestaña cambia de pozo.
	for i, c in self.cards do
		local card = data.cards[i]
		if selected == c.arm.button and not (card and (card.state == "Armar" or card.state == "Prestigio")) then
			local target = self.buttons.equip.button
			for k, other in data.cards do
				if other.state == "Armar" then
					target = self.cards[k].arm.button
					target.Visible = true
					break
				end
			end
			GuiService.SelectedObject = target
		end
	end
	for i, c in self.cards do
		local card = data.cards[i]
		c.box.Parent.Visible = not isLegend and card ~= nil
		if card and not isLegend then
			local r = RARITY[card.rarity] or RARITY.Comun
			VetaArt.setSprite(c.skin, (if card.found then "Vitrina" .. card.rarity else "VitrinaOculta") .. q)
			VetaArt.setSprite(c.icon, "rel_" .. string.sub(card.id, 7))
			-- La que falta es solo su sombra: no deja ver colores ni detalles.
			c.icon.ImageColor3 = if card.found then Color3.new(1, 1, 1) else SILHOUETTE
			c.icon.ImageTransparency = if card.found then 0 else 0.5
			c.check.Visible = card.found
			c.rarity.Text = r[1]
			c.rarity.TextColor3 = if card.found then r[2] else r[2]:Lerp(Color3.new(), 0.18)
			for _, spark in c.sparks do
				spark.Visible = card.found and card.rarity ~= "Comun"
				spark.ImageColor3 = r[2]
			end
			c.name.Text = if card.found then card.name else "Sin descubrir"
			c.name.TextColor3 = if card.found then C.Cream else LOCK
			c.name.Visible = card.found or not m -- en teléfono ese lugar es del botón
			if c.lore then
				c.lore.Text = card.lore
				c.lore.Visible = card.found
			end
			local button = card.state == "Armar" or card.state == "Prestigio"
			c.arm.button.Visible = button
			if c.zone then
				c.zone.Visible = button
			end
			if card.state == "Armar" then
				drawBuild(c.arm, card.cost, m)
			elseif button then
				drawLocked(c.arm, m)
			end
			c.bar.frame.Visible = card.state == "Falta"
			if card.state == "Falta" then
				c.bar.fill.Visible = card.have > 0
				c.bar.fill.ImageColor3 = VetaArt.lighten(VetaArt.accent(data.tab), 0.05)
				c.bar.fill.Size = UDim2.fromOffset(math.max(16, c.bar.w * card.have / card.cost) + 4, c.bar.fill.Size.Y.Offset)
				c.bar.label.Text = string.format("%d / %d", card.have, card.cost)
			end
		end
	end
	if isLegend then
		self.legendCount.Text = if data.count >= data.total then "¡Las 40 reliquias, completas!" else string.format("%d de %d reliquias", data.count, data.total)
		self.legendCount.TextColor3 = if data.count >= data.total then GOLD_TEXT else C.Cream
		for p, s in self.segments do
			local t = data.tabs[p]
			s.ImageColor3 = if t.complete then VetaArt.accent(p) else SHADOW
		end
		for k, label in self.legendTitles do
			local info = data.pitTitles[k]
			label.Text = "[" .. info.name .. "]"
			styleTitle(label, info.style, true)
			-- Los que faltan, apagados en gris: así resaltan los ganados.
			local gradient = label:FindFirstChildOfClass("UIGradient")
			if gradient and not info.earned then
				gradient.Color = ColorSequence.new(HINT)
			end
			label.TextTransparency = if info.earned then 0 else 0.35
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = if info.earned then 0 else 0.5
			end
		end
	end

	-- Pie: el título y su botón.
	local title = data.title
	local big = if m then 1 else 1.5
	if title then
		self.footLabel.Text = if isLegend then "Título legendario" else "Título del pozo"
		self.titleText.Text = "[" .. title.name .. "]"
		styleTitle(self.titleText, title.style, m)
		self.titleText.TextTransparency = if title.earned then 0 else 0.55
		local stroke = self.titleText:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = if title.earned then 0 else 0.55
		end
		if self.footHint then
			self.footHint.Text = if title.earned then "Se ve sobre tu cabeza y en el chat" elseif isLegend then "Se gana con las 40 reliquias" else "Se gana al completar el pozo"
		end
		local missing = if isLegend then data.total - data.count else 4 - open.found
		if self.waiting == "equip" then
			VetaWindow.setButton(self.buttons.equip, "Gris", { { text = if title.equipped then "Quitando…" else "Equipando…", size = 18 * big } })
		elseif title.equipped then
			VetaWindow.setButton(self.buttons.equip, "Hecho", {
				{ text = "Equipado", size = 20 * big },
				{ text = "Pulsa para quitarlo", size = if m then 11.5 else 15, color = Color3.fromHex("BFF5EE") },
			})
		elseif title.earned then
			VetaWindow.setButton(self.buttons.equip, "Oro", { { text = "Equipar título", size = 20 * big } })
		else
			VetaWindow.setButton(self.buttons.equip, "Gris", {
				{ text = if isLegend then string.format("Faltan %d reliquias", missing) else string.format("Faltan %d de 4", missing), size = if m then 17 else 24 },
				{ text = if isLegend then "Reúne las 40 del subsuelo" else "Encuéntralas o ármalas", size = if m then 11.5 else 15, color = C.Muted },
			})
		end
	end
	if self.waiting == nil then
		self.buttons.equip.skin.ImageColor3 = Color3.new(1, 1, 1)
	end

	-- Con mando y las pestañas a la izquierda: "derecha" va a la primera que se pueda armar (si no hay, al título) y
	-- "izquierda" vuelve a la pestaña abierta. Sin esto, Roblox salta a la X.
	if form == "pc" then
		local target = self.buttons.equip.button
		for i, card in data.cards do
			if card.state == "Armar" and not isLegend then
				target = self.cards[i].arm.button
				break
			end
		end
		for _, tab in self.tabs do
			tab.button.NextSelectionRight = target
		end
		for _, c in self.cards do
			c.arm.button.NextSelectionLeft = nil
		end
		self.buttons.equip.button.NextSelectionLeft = self.tabs[data.tab].button
		if target ~= self.buttons.equip.button then
			target.NextSelectionLeft = self.tabs[data.tab].button
		end
	end
end

-- ---------- movimientos ----------

-- Cambio de pozo: las vitrinas suben en cascada y, en la tira del teléfono, la pestaña queda a la vista.
function AlbumView.switched(self: any)
	if self.strip then
		local tab = self.tabs[self.data.tab]
		local want = math.clamp(tab.x - (self.strip.AbsoluteWindowSize.X / self.rootScale.Scale - 86) / 2, 0, math.max(0, self.strip.CanvasSize.X.Offset - self.strip.Size.X.Offset))
		self.strip.CanvasPosition = Vector2.new(want, 0)
	end
	if self.note then
		self.note.Visible = false
	end
	if VetaArt.reducedMotion() then
		return
	end
	for i, c in self.cards do
		c.box.Position = UDim2.fromOffset(0, 12)
		task.delay(i * 0.04, function()
			if self.alive then
				VetaArt.tween(c.box, "enter", RISE, { Position = UDim2.fromOffset(0, 0) })
			end
		end)
	end
end

-- Reliquia recién hallada con el menú abierto: la pieza cae sobre su peana y la vitrina se enciende.
function AlbumView.reveal(self: any, slot: number)
	local c = self.cards[slot]
	if not c then
		return
	end
	VetaArt.pulse(self.chip, 1.12)
	if VetaArt.reducedMotion() then
		return
	end
	c.faceScale.Scale = 0.92
	VetaArt.tween(c.faceScale, "pop", POP, { Scale = 1 })
	c.icon.Position = c.iconAt - UDim2.fromOffset(0, 30)
	VetaArt.tween(c.icon, "drop", DROP, { Position = c.iconAt })
	c.glow.Visible = true
	c.glow.ImageTransparency = 0
	VetaArt.tween(c.glow, "glow", FADE, { ImageTransparency = 1 })
	task.delay(FADE.Time, function()
		if self.alive then
			c.glow.Visible = false
		end
	end)
end

-- Título puesto o quitado: el nombre del título late.
function AlbumView.equipped(self: any)
	VetaArt.pulse(self.titleText, 1.08)
end

-- En teléfono: la historia de una reliquia hallada.
function AlbumView.showLore(self: any, name: string, lore: string)
	if not self.note then
		return
	end
	self.noteName.Text = name
	self.noteText.Text = lore
	self.note.Visible = true
end

-- Con mando, el foco empieza en la pestaña abierta.
function AlbumView.focus(self: any)
	local tab = self.tabs[self.data.tab]
	GuiService.SelectedObject = tab and tab.button or self.buttons.equip.button
end

return AlbumView
