--!strict
-- Vista del menú "Recompensa diaria" Veta Viva: los 7 días de la racha con sus cristales (el 7 es la geoda),
-- el botón Reclamar y el contador de Cristales. Solo dibuja lo que le dan y avisa de los botones; las reglas y
-- el pedido al servidor los maneja DailyPanel.luau. Las piezas comunes están en VetaWindow.luau.
-- El diseño aprobado está en assets/ui/propuestas-diario (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")

local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

-- state: "done" ya cobrado, "today" toca hoy, "future" todavía no.
export type Day = { day: number, amount: number, icon: string, state: string, isToday: boolean, isTomorrow: boolean }
export type Data = {
	ready: boolean, -- llegó el perfil
	days: { Day },
	next: number?, -- día que toca hoy (nil = ya cobraste hoy)
	streak: number,
	tomorrow: number?,
	lost: boolean, -- faltaste un día y la racha volvió al 1
	left: string, -- cuánto falta para el siguiente premio, ya escrito
	crystals: number,
}
export type Actions = { press: (id: string) -> (), close: () -> () }

local DailyView: any = setmetatable({}, { __index = VetaWindow })
DailyView.__index = DailyView

local C = VetaArt.Color
local GOLD = C.Money
local GOLD_TEXT = VetaWindow.GoldText
local AMBER = Color3.fromHex("FFDD93")
local AQUA = Color3.fromHex("8FEFE6")
local MINT = Color3.fromHex("D8FFFA")
local LOCK = Color3.fromHex("B9AFCB")
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local RULE = "Si faltas un día, la racha vuelve al día 1"
local POP = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SPREAD = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GATHER = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local SPIN = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GLOW = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local frame, stretch, write = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write

-- Casilla de cada día: [ancho, alto] para los días 1-6 y para el 7.
local TILE = {
	pc = { { 134, 214 }, { 266, 214 } },
	movil = { { 94, 150 }, { 170, 150 } },
	vertical = { { 112, 118 }, { 354, 118 } },
}

local function streakText(data: Data, m: boolean): string
	if data.lost then
		return if m then "Racha nueva: día 1" else "Faltaste un día: la racha empieza de nuevo"
	elseif data.next then
		return string.format("Racha: día %d de 7", data.next)
	elseif data.streak == 7 then
		return "¡Racha de 7 completa!"
	end
	return string.format("Racha: día %d de 7", data.streak)
end

-- Placa oscura con texto; (x, y) es su centro.
local function makePlate(parent: Instance, x: number, y: number, w: number, h: number, size: number, z: number): TextLabel
	local plate = frame(parent, "Placa", x - w / 2, y - h / 2, w, h, z)
	stretch(plate, "PlacaAncha", 0, 0, w, h, 3, z)
	local text = VetaArt.text(plate, "Texto", 6, h / 2, w - 12, size, C.Cream)
	text.ZIndex = z + 1
	return text
end

-- Marca de cobrado (hexágono con ✓) de radio r con centro en (x, y).
local function makeCheck(parent: Instance, x: number, y: number, r: number, z: number): ImageLabel
	local s = r / 16
	local mark = VetaArt.sprite(parent, "MarcaCobrado", 0, 0, z)
	mark.Position = UDim2.fromOffset(x - 18 * s, y - 18 * s)
	mark.Size = UDim2.fromOffset(36 * s, 37 * s)
	return mark
end

-- Cantidad con su cristalito, centrada en ax.
local function makeAmount(parent: Instance, ax: number, cy: number, size: number, z: number): { icon: ImageLabel, text: TextLabel, ax: number, cy: number, size: number }
	local q = size * 1.25
	local icon = VetaArt.icon(parent, "ico_crystal", 0, cy - q / 2, q, z)
	local text = VetaArt.text(parent, "Cantidad", 0, cy, 80, size, C.Crystal)
	text.ZIndex = z
	return { icon = icon, text = text, ax = ax, cy = cy, size = size }
end
local function setAmount(a: any, value: string)
	local q = a.size * 1.25
	local w = VetaWindow.textWidth(value, a.size) * 1.08
	a.text.Text = value
	a.text.Size = UDim2.fromOffset(w, a.text.Size.Y.Offset)
	local left = a.ax - (w + q + 2) / 2
	a.icon.Position = UDim2.fromOffset(left, a.cy - q / 2)
	a.text.Position = UDim2.fromOffset(left + q + 2, a.text.Position.Y.Offset)
end

-- ---------- ventana ----------

function DailyView.new(gui: ScreenGui, data: Data, actions: Actions): any
	local metrics = HudScreen.current()
	local m, tall = metrics.compact, metrics.compact and metrics.stacked
	local form = if not m then "pc" elseif tall then "vertical" else "movil"
	local q = if m then "M" else ""
	local screen = gui.AbsoluteSize
	if screen.X < 10 then
		local camera = workspace.CurrentCamera
		screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	end

	-- Sin desplazamiento: si la pantalla es baja, la ventana entera se achica.
	local w, h, scale, centerY
	local top0 = if tall then 54 else 50
	if form == "vertical" then
		w, h = 378, 588
		scale = math.min(math.clamp(screen.X / 390, 0.65, 1.3), (screen.Y - 24) / (h + 12))
		centerY = screen.Y / 2
	elseif form == "movil" then
		w, h = 808, 344
		local bar = GuiService.TopbarInset.Max.Y + 16
		scale = math.min(metrics.scale, (screen.X - 12) / w, (screen.Y - bar - 8) / (h + 6))
		centerY = bar + (h / 2 + 4) * scale
	else
		w, h = 1224, 540
		local margin = if metrics.tenFoot then 80 else 16 -- la tele puede recortar los bordes
		scale = math.min(metrics.scale, (screen.Y - margin) / (h + 44), (screen.X - margin) / w)
		centerY = screen.Y / 2 + 18 * scale
	end

	local self = VetaWindow.new(DailyView, gui, {
		compact = m,
		w = w,
		h = h,
		scale = scale,
		centerY = centerY,
		sprite = if tall then "VentanaAltaM" elseif m then "VentanaM" else "Ventana",
		icon = "ico_daily",
		iconBox = if m then { 10, -14, 62 } else { 34, -34, 124 },
		title = if tall then "Diario" else "Recompensa diaria",
		titleWidth = if tall then 120 elseif m then 240 else 560,
		chip = "Cristales",
		close = actions.close,
	})
	local root: Frame = self.root
	self.form = form
	self.tiles = {}
	local boxes: { Frame } = self.boxes
	local function place(name: string, x: number, y: number, cw: number, ch: number): Frame
		local box = frame(frame(root, name, x, y, cw, ch, 3), "Caja", 0, 0, cw, ch, 3)
		table.insert(boxes, box)
		return box
	end

	-- Reclamar: su caja va primera, así no se oculta al entrar y el foco del mando empieza ahí.
	local bw, bh, bx, by
	if form == "pc" then
		bw, bh = 460, 80
		bx, by = (w - bw) / 2, 410
	elseif form == "movil" then
		bw, bh = 320, 54
		bx, by = (w - bw) / 2, top0 + 176
	else
		bw, bh = 354, 58
		bx, by = 12, 478
	end
	local claimBox = place("Reclamar", bx, by, bw, bh + 8)
	self.buttons.claim = VetaWindow.makeButton(claimBox, "Reclamar", { 0, 0, bw, bh }, m)
	self.buttons.claim.button.Activated:Connect(function()
		actions.press("claim")
	end)

	-- En qué día de la racha vas y la regla.
	if form == "pc" then
		self.headBox = place("Rotulo", 32, 100, 760, 32)
		write(root, RULE, 1192, 116, 380, 17, C.Muted, RIGHT).ZIndex = 4
	elseif form == "vertical" then
		self.headBox = place("Rotulo", 12, top0 + 4, 354, 24)
		write(root, RULE, 12, 560, 354, 13, C.Muted).ZIndex = 4
	else
		self.headText = write(root, "", 330, 25, 210, 15, GOLD_TEXT, LEFT)
		self.headText.ZIndex = 4
		write(root, RULE, 12, h - 24, 784, 12.5, C.Muted).ZIndex = 4
	end

	-- Los 7 días.
	for _, d in data.days do
		local big = d.day == 7
		local size = TILE[form][if big then 2 else 1]
		local cw, ch = size[1], size[2]
		local x, y
		if form == "pc" then
			x, y = 40 + (d.day - 1) * 148 + (if big then 6 else 0), 156
		elseif form == "movil" then
			x, y = 12 + (d.day - 1) * 102 + (if big then 4 else 0), top0 + 10
		elseif big then
			x, y = 12, 344
		else
			x, y = 12 + ((d.day - 1) % 3) * 121, 90 + ((d.day - 1) // 3) * 127
		end
		local box = place("Dia" .. d.day, x, y, cw, ch)
		local t: any = { box = box, w = cw, h = ch, x = x, y = y, big = big }
		t.glow = stretch(box, "CasillaAro" .. q, 0, 0, cw, ch, if m then 6 else 7, 1)
		t.glow.ImageColor3 = GOLD
		local face = frame(box, "Cara", 0, 0, cw, ch, 2)
		local faceScale = Instance.new("UIScale")
		faceScale.Parent = face
		t.face, t.faceScale = face, faceScale
		t.skin = stretch(face, "CasillaFutura" .. q, 0, 0, cw, ch, 4, 1)

		local ix, iy, ic -- dibujo del premio
		if form == "vertical" and big then
			ix, iy, ic = 18, 6, 106
			t.raysAt = { 71, 58, 52 }
			t.tag = write(face, "", 140, 30, 200, 17, C.Cream, LEFT)
			VetaArt.icon(face, "ico_crystal", 138, 52, 34, 5)
			t.amountText = write(face, "+" .. d.amount, 176, 70, 120, 30, C.Crystal, LEFT)
			t.sub = write(face, "", 140, 100, 200, 13, C.Muted, LEFT)
			t.check = makeCheck(face, cw - 30, 30, 16, 6)
		elseif form == "vertical" then
			ix, iy, ic = cw / 2 - 32, 26, 64
			t.tag = write(face, "", 8, 16, cw - 16, 14, C.Cream)
			t.amount = makeAmount(face, cw / 2, 102, 18, 5)
			t.check = makeCheck(face, cw - 18, 50, 12, 6)
		else
			local mm = form == "movil"
			ic = if big then (if mm then 76 else 104) else if mm then 72 else 108
			iy = if mm then 24 else 40
			ix = cw / 2 - ic / 2
			if big then
				t.raysAt = { cw / 2, iy + ic / 2, ic * 0.62 }
			end
			t.tag = makePlate(face, cw / 2, (if mm then 7 else 12) + (if mm then 10 else 14), cw - (if mm then 12 else 20), if mm then 20 else 28, if mm then 12.5 else 16.5, 4)
			local cz = if mm then 18 else 26
			t.amount = makeAmount(face, cw / 2, iy + ic + (if mm then 6 else 10) + cz * 0.5, cz, 5)
			if not mm then
				t.foot = write(face, "", 8, ch - 16, cw - 16, 15, AQUA)
			end
			t.check = makeCheck(face, cw - (if mm then 16 else 24), if mm then 44 else 62, if mm then 11 else 17, 6)
		end
		if t.raysAt then
			local r = t.raysAt
			local rays = VetaArt.sprite(face, "Rayos", 0, 0, 2)
			rays.AnchorPoint = Vector2.new(0.5, 0.5)
			rays.Position = UDim2.fromOffset(r[1], r[2])
			rays.Size = UDim2.fromOffset(r[3] * 2, r[3] * 2)
			rays.ImageTransparency = 0.55
			t.rays = rays
		end
		t.icon = VetaArt.icon(face, d.icon, ix, iy, ic, 3)
		if t.amount then
			setAmount(t.amount, "+" .. d.amount)
		end
		self.tiles[d.day] = t
	end
	return self
end

-- ---------- dibujar ----------

function DailyView.render(self: any, data: Data)
	local m, form = self.compact, self.form
	self.data = data

	local head = streakText(data, m)
	if self.headFor ~= head then
		self.headFor = head
		if self.headBox then
			self.headBox:ClearAllChildren()
			self:heading(self.headBox, head, self.headBox.Size.X.Offset)
		elseif self.headText then
			self.headText.Text = head
		end
	end

	for _, d in data.days do
		local t = self.tiles[d.day]
		local done, on = d.state == "done", d.state == "today"
		VetaArt.setSprite(t.skin, (if done then "CasillaCobrada" elseif on then "CasillaHoy" else "CasillaFutura") .. (if m then "M" else ""))
		t.glow.Visible = on
		t.icon.ImageTransparency = if done then 0.45 elseif on then 0 else 0.5
		t.check.Visible = done
		local tag
		if t.big then
			tag = if d.isToday then "Día 7 · Hoy" elseif d.isTomorrow then "Día 7 · Mañana" else "Día 7 · Gran geoda"
		else
			tag = if d.isToday then "Hoy" elseif d.isTomorrow then "Mañana" else "Día " .. d.day
		end
		t.tag.Text = tag
		t.tag.TextColor3 = if on then GOLD_TEXT elseif done then MINT elseif d.isTomorrow then C.Cream else LOCK
		if t.rays then
			t.rays.ImageColor3 = if on then GOLD else VetaWindow.Violet
		end
		if t.foot then
			t.foot.Text = if done then "Reclamado" elseif on then "¡Toca hoy!" else ""
			t.foot.TextColor3 = if done then AQUA else AMBER
		end
		if t.sub then
			t.sub.Text = if done then "Reclamado" elseif on then "¡La más grande!" else "La recompensa más grande"
			t.sub.TextColor3 = if done then AQUA elseif on then AMBER else C.Muted
		end
		-- El día de hoy late en dorado.
		if on and not t.beating and not VetaArt.reducedMotion() then
			t.beating = true
			t.glow.ImageTransparency = 0.5
			VetaArt.tween(t.glow, "glow", GLOW, { ImageTransparency = 0 })
		elseif not on and t.beating then
			t.beating = false
			VetaArt.tween(t.glow, "glow", TweenInfo.new(0), { ImageTransparency = 0 })
		end
	end

	-- Botón: Reclamar, esperando al servidor o cuánto falta.
	local big = if m then 1 else 1.55
	if self.waiting == "claim" then
		VetaWindow.setButton(self.buttons.claim, "Gris", { { text = "Reclamando…", size = 20 * big } })
	elseif not data.ready then
		VetaWindow.setButton(self.buttons.claim, "Gris", { { text = "Cargando…", size = 20 * big } })
	elseif data.next then
		VetaWindow.setButton(self.buttons.claim, "Oro", {
			{ text = string.format("Reclamar +%d", data.days[data.next].amount), size = 22 * big, icon = "ico_crystal" },
		})
	else
		local tomorrow = data.tomorrow or 1
		VetaWindow.setButton(self.buttons.claim, "Gris", {
			{ text = "Vuelve en " .. data.left, size = (if m then 18 else 26) },
			{ text = string.format("Mañana: Día %d · +%d", tomorrow, data.days[tomorrow].amount), size = if m then 12.5 else 17, color = C.Muted },
		})
	end

	if not self.holding then
		self.setChip(data.crystals)
	end
end

-- ---------- movimientos ----------

-- Mientras se espera al servidor y vuelan los cristales, el contador no se adelanta.
function DailyView.holdCrystals(self: any, on: boolean)
	self.holding = on
end

-- Premio cobrado: la casilla rebota y los cristales vuelan al contador. `arrived` corre cuando llegan.
function DailyView.claimed(self: any, day: number, arrived: () -> ())
	local t = self.tiles[day]
	if not t or VetaArt.reducedMotion() then
		arrived()
		return
	end
	local m = self.compact
	t.faceScale.Scale = 1.08
	VetaArt.tween(t.faceScale, "pop", POP, { Scale = 1 })
	if t.rays then
		t.rays.Rotation = 0
		t.rays.ImageTransparency = 0.1
		VetaArt.tween(t.rays, "spin", SPIN, { Rotation = 60, ImageTransparency = 0.55 })
	end
	local scale = self.rootScale.Scale
	local function center(object: GuiObject): Vector2
		return (object.AbsolutePosition + object.AbsoluteSize / 2 - self.root.AbsolutePosition) / scale
	end
	local from, to = center(t.icon), center(self.chip)
	to -= Vector2.new(self.chip.AbsoluteSize.X / scale * 0.3, 0) -- hacia el cristal del contador
	local size = if m then 0.55 else 1
	local layer = frame(self.root, "Vuelo", 0, 0, 0, 0, 9)
	local count = math.clamp(math.ceil(self.data.days[day].amount / 4), 4, 10)
	for i = 0, count - 1 do
		local gem = VetaArt.icon(layer, "ico_crystal", 0, 0, 30 * size, 1)
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.Position = UDim2.fromOffset(from.X, from.Y)
		gem.Size = UDim2.fromOffset(10 * size, 10 * size)
		local angle, reach = i * (6.28 / count) - 1.57, (50 + i % 3 * 16) * size
		task.delay(i * 0.04, function()
			VetaArt.tween(gem, "fly", SPREAD, {
				Position = UDim2.fromOffset(from.X + math.cos(angle) * reach, from.Y + math.sin(angle) * reach * 0.7),
				Size = UDim2.fromOffset(40 * size, 40 * size),
			})
			task.wait(SPREAD.Time)
			VetaArt.tween(gem, "fly", GATHER, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(24 * size, 24 * size) })
			task.wait(GATHER.Time)
			gem:Destroy()
		end)
	end
	task.delay(SPREAD.Time + GATHER.Time + 0.04 * (count - 1), function()
		VetaArt.pulse(self.chip, 1.12)
		arrived()
	end)
	task.delay(1.6, layer.Destroy, layer)
end

-- Con mando, el foco empieza en Reclamar.
function DailyView.focus(self: any)
	GuiService.SelectedObject = self.buttons.claim.button
end

return DailyView
