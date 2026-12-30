--!strict
-- Vista de la ventana "Elige una ayuda" (potenciadores): rótulo, tres tarjetas y "Después". Solo dibuja y avisa de los
-- botones; cuándo se abre y qué se manda al servidor lo decide BoostPanel.luau. Las piezas son las de VetaWindow.luau.
-- El diseño aprobado está en assets/ui/propuestas-potenciadores (las medidas son las de ese dibujo).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boosts = require(ReplicatedStorage:WaitForChild("Shared").Boosts)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

export type Box = { x: number, y: number, w: number, h: number }
export type Layout = {
	form: string, -- "pc", "movil" (acostado) o "vertical" (de pie)
	w: number,
	h: number,
	scale: number,
	centerY: number, -- px de pantalla
	title: Box,
	cards: { Box },
	pick: number, -- alto del botón Elegir, con su base
	later: Box, -- con su base
}
export type Data = {
	index: number, -- 1: segundo mineral del pozo; 2: tercero
	chosen: { string }, -- ayudas que ya tiene en este pozo
	ore: string?, -- dibujo del mineral nuevo
	accent: Color3, -- color del pozo
}
export type Actions = { pick: (id: string) -> (), later: () -> () }

local BoostView: any = setmetatable({}, { __index = VetaWindow })
BoostView.__index = BoostView

local C = VetaArt.Color
local frame, stretch, write = VetaWindow.frame, VetaWindow.stretch, VetaWindow.write
local LEFT = Enum.TextXAlignment.Left
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

BoostView.Color = {
	Pico = Color3.fromHex("A9C4FF"),
	Ojo = Color3.fromHex("F5C45C"),
	Racha = Color3.fromHex("FF9A57"),
} :: { [string]: Color3 }

local ICON: { [string]: string } = { Pico = "pot_pico", Ojo = "pot_ojo", Racha = "pot_racha" }
function BoostView.icon(id: string): string
	return ICON[id]
end

local ROMAN = { "I", "II" }
function BoostView.roman(level: number): string
	return ROMAN[math.clamp(level, 1, #ROMAN)]
end

-- Medidas de cada forma: tarjeta, separación, rótulo, dónde empiezan las tarjetas y Después (con su base).
local DIM = {
	pc = { card = { 340, 430 }, gap = 44, title = { 700, 84 }, top = 126, later = { 210, 54 }, below = 42, pick = 56 },
	movil = { card = { 240, 236 }, gap = 14, title = { 330, 44 }, top = 56, later = { 130, 42 }, below = 11, pick = 44 },
	vertical = { card = { 354, 158 }, gap = 14, title = { 330, 44 }, top = 64, later = { 130, 42 }, below = 20, pick = 40 },
}

-- Cuenta pura: dónde va cada cosa, dentro de la ventana, y a qué escala.
function BoostView.layout(screen: Vector2, metrics: HudScreen.Metrics): Layout
	local form = if not metrics.compact then "pc" elseif screen.X < screen.Y and screen.X < 700 then "vertical" else "movil"
	local d = (DIM :: any)[form]
	local cw, ch = d.card[1], d.card[2]
	local tall = form == "vertical"
	local w = if tall then cw else cw * 3 + d.gap * 2
	local cardsH = if tall then ch * 3 + d.gap * 2 else ch
	local h = d.top + cardsH + d.below + d.later[2]
	local margin = if metrics.tenFoot then 80 else 24 -- la tele puede recortar los bordes
	local fit = math.min((screen.X - margin) / w, (screen.Y - margin) / h)
	-- En teléfonos pequeños la escala del HUD dejaría los botones muy bajos: aquí se usa el sitio que haya.
	local scale = math.min(fit, if metrics.compact then math.max(metrics.scale, 1) else metrics.scale)
	local cards: { Box } = {}
	for i = 0, 2 do
		table.insert(cards, {
			x = if tall then 0 else i * (cw + d.gap),
			y = d.top + (if tall then i * (ch + d.gap) else 0),
			w = cw,
			h = ch,
		})
	end
	return {
		form = form,
		w = w,
		h = h,
		scale = scale,
		centerY = screen.Y / 2,
		title = { x = (w - d.title[1]) / 2, y = 0, w = d.title[1], h = d.title[2] },
		cards = cards,
		pick = d.pick,
		later = { x = (w - d.later[1]) / 2, y = d.top + cardsH + d.below, w = d.later[1], h = d.later[2] },
	}
end

-- Texto centrado en `cx`.
local function center(parent: Instance, text: string, cx: number, cy: number, width: number, size: number, color: Color3): TextLabel
	return write(parent, text, cx - width / 2, cy, width, size, color)
end

local function plate(parent: Instance, text: string, cx: number, cy: number, w: number, h: number, size: number, color: Color3)
	local holder = frame(parent, "Nivel", cx - w / 2, cy - h / 2, w, h, 5)
	stretch(holder, "PlacaAncha", 0, 0, w, h, 3, 1)
	center(holder, text, w / 2, h / 2, w - 12, size, color)
end

function BoostView.new(gui: ScreenGui, data: Data, actions: Actions): any
	local screen = gui.AbsoluteSize
	if screen.X < 10 then
		local camera = workspace.CurrentCamera
		screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	end
	local l = BoostView.layout(screen, HudScreen.current())
	local m, tall = l.form ~= "pc", l.form == "vertical"
	local q = if m then "M" else ""

	local self: any = setmetatable({}, BoostView)
	self.compact, self.buttons, self.boxes, self.cards = m, {}, {}, {}
	self.waiting, self.alive, self.scaleGoal = nil, true, l.scale
	self.veil, self.root, self.rootScale = VetaWindow.stage(gui, l.w, l.h, l.scale, l.centerY)
	local root: Frame = self.root
	-- Se abre sola en plena mina: en primera persona o con la cámara fija, suelta el ratón.
	local free = Instance.new("TextButton")
	free.Name = "SueltaRaton"
	free.Modal, free.Text, free.BackgroundTransparency = true, "", 1
	free.Selectable, free.Active = false, false
	free.Size = UDim2.fromOffset(1, 1)
	free.Parent = root

	-- Rótulo con el mineral nuevo.
	do
		local b = l.title
		local title = frame(root, "Rotulo", b.x, b.y, b.w, b.h, 3)
		stretch(title, "Tarjeta" .. q, 0, 0, b.w, b.h, 4, 1)
		if data.ore then
			VetaArt.icon(title, data.ore, if m then 6 else 20, if m then 2 else 6, if m then 38 else 70, 3)
		end
		local cx = b.w / 2 + (if m then 18 else 36)
		center(title, if data.index > 1 then "¡Otro mineral nuevo!" else "¡Mineral nuevo!", cx, if m then 14 else 27, if m then 250 else 540, if m then 17 else 30, C.Cream)
		center(title, "Elige una ayuda para este pozo", cx, if m then 30 else 59, if m then 250 else 540, if m then 13 else 20, VetaArt.lighten(data.accent, 0.45))
	end

	for i, boost in Boosts.List do
		local id, b = boost.id, l.cards[i]
		local w, h = b.w, b.h
		local color = BoostView.Color[id]
		local level = Boosts.level(data.chosen, id) + 1
		local lines = Boosts.describe(id, level)
		local gold = if level > 1 then VetaWindow.GoldText else C.Cream
		local rank = "Nivel " .. BoostView.roman(level)
		local box = frame(frame(root, id, b.x, b.y, w, h, 3), "Caja", 0, 0, w, h, 3)
		table.insert(self.boxes, box)
		if level > 1 then
			stretch(box, "CasillaAro" .. q, 0, 0, w, h, if m then 6 else 8, 1).ImageColor3 = C.Money
		end
		VetaWindow.makeCrystals(box, w - (if m then 24 else 46), if m then 8 else 12, if m then 0.6 else 1.1, color, 1)
		stretch(box, "Tarjeta" .. q, 0, 0, w, h, 4, 2)
		local bright = VetaArt.lighten(color, 0.4)
		local pickBox
		if tall then
			VetaWindow.makeHex(box, BoostView.icon(id), 50, 48, 38, color, true)
			plate(box, rank, 50, 88, 74, 20, 13.5, gold)
			write(box, boost.name, 104, 22, w - 140, 20, C.Cream, LEFT)
			stretch(box, "HuecoM", 100, 38, w - 112, 66, 0, 3)
			local cx = 100 + (w - 112) / 2
			center(box, lines[1], cx, 52, w - 128, 17, bright)
			center(box, lines[2], cx, 72, w - 128, 13, C.Muted)
			center(box, lines[3], cx, 89, w - 128, 13, C.Muted)
			pickBox = { 12, 111, w - 24, 36 }
		else
			if m then
				VetaWindow.makeHex(box, BoostView.icon(id), 48, 48, 40, color, true)
				write(box, boost.name, 96, 34, w - 104, 18.5, C.Cream, LEFT)
				plate(box, rank, 133, 61, 74, 21, 13.5, gold)
			else
				VetaWindow.makeHex(box, BoostView.icon(id), w / 2, 98, 74, color, false)
				plate(box, rank, w / 2, 190, 128, 32, 20, gold)
				center(box, boost.name, w / 2, 231, w - 40, 31, C.Cream)
			end
			local y, ih = if m then 96 else 256, if m then 78 else 96
			stretch(box, "Hueco" .. q, if m then 10 else 18, y, w - (if m then 20 else 36), ih, 0, 3)
			local inside = w - (if m then 30 else 56)
			center(box, lines[1], w / 2, y + (if m then 19 else 24), inside, if m then 18.5 else 25, bright)
			center(box, lines[2], w / 2, y + (if m then 42 else 53), inside, if m then 13.5 else 18, C.Muted)
			center(box, lines[3], w / 2, y + (if m then 60 else 76), inside, if m then 13.5 else 18, C.Muted)
			pickBox = { if m then 10 else 18, if m then 183 else 364, w - (if m then 20 else 36), if m then 40 else 50 }
		end
		local pick = VetaWindow.makeButton(box, "Elegir", pickBox, m)
		VetaWindow.setButton(pick, "Oro", { { text = "Elegir", size = if tall then 18 elseif m then 20 else 27 } })
		pick.button.Activated:Connect(function()
			actions.pick(id)
		end)
		self.buttons[id] = pick
		self.cards[id] = { box = box, w = w, h = h, color = color, sparkY = if tall then 48 elseif m then 48 else 98, sparkX = if m then 48 else w / 2 }
	end

	local b = l.later
	local depth = if m then 4 else 6
	local later = VetaWindow.makeButton(root, "Despues", { b.x, b.y, b.w, b.h - depth }, m)
	VetaWindow.setButton(later, "Piedra", { { text = "Después", size = if m then 16 else 23 } })
	later.button.Activated:Connect(actions.later)
	self.buttons.later = later
	return self
end

-- Con mando, el foco empieza en la primera tarjeta.
function BoostView.focus(self: any)
	GuiService.SelectedObject = self.buttons[Boosts.List[1].id].button
end

-- La ayuda quedó elegida: su tarjeta brinca con chispas y las otras se apagan. Devuelve cuánto dura.
function BoostView.picked(self: any, id: string): number
	local card = self.cards[id]
	if not card or VetaArt.reducedMotion() then
		return 0
	end
	for other, c in self.cards do
		if other ~= id then
			c.box.Visible = false
		end
	end
	VetaArt.pulse(card.box, 1.08)
	self:sparks(card.box, card.sparkX, card.sparkY, card.color, 0)
	return 0.45
end

-- ---------- junto a la misión: botón pendiente y ayudas elegidas ----------

-- Lo que hace el botón "Elige tu ayuda"; lo pone BoostPanel.
BoostView.onOpen = function() end

-- Hexágono con la ayuda; `q` es su ancho.
local function chip(parent: Instance, id: string, level: number, x: number, q: number, m: boolean)
	local holder = frame(parent, id, x, 0, q, q, 2)
	VetaWindow.makeHex(holder, BoostView.icon(id), q / 2, q / 2, q / 2, BoostView.Color[id], true)
	if level > 1 then
		local r = if m then 9 else 13
		local mark = frame(holder, "Dos", q - r * 1.4, q - r * 1.4, 2 * r, 2 * r, 5)
		for i, tint in { C.Ink, C.Money } do
			local size = 2 * r - (i - 1) * 3
			local hex = VetaArt.sprite(mark, "HexFondo", 0, 0, 4 + i)
			hex.ImageColor3 = tint
			hex.AnchorPoint = Vector2.new(0.5, 0.5)
			hex.Position = UDim2.fromScale(0.5, 0.5)
			hex.Size = UDim2.fromOffset(size, size * 0.885)
		end
		center(mark, "II", r, r, 2 * r, if m then 9.5 else 14, C.Ink).ZIndex = 7
	end
end

-- `side`: esquina a la derecha de la misión (computadora); `below`: esquina bajo el combo (teléfono).
function BoostView.mountHud(root: Frame, side: Vector2, below: Vector2, metrics: HudScreen.Metrics)
	local m = metrics.compact
	local at = if m then below else side
	local holder = frame(root, "Ayudas", at.X, at.Y, 0, 0, 1)
	local w, h = if m then 164 else 238, if not m then 54 elseif metrics.stacked then 42 else 38
	local open = VetaWindow.makeButton(holder, "ElegirAyuda", { 0, 0, w, h }, m)
	VetaWindow.setButton(open, "Oro", { { text = "Elige tu ayuda", size = if m then 15.5 else 22 } })
	-- El HUD ordena las capas de todo junto, no por grupos: la cara del botón tiene que ir por encima de su base.
	for _, part in open.face:GetDescendants() do
		if part:IsA("GuiObject") then
			part.ZIndex += 3
		end
	end
	open.button.Activated:Connect(function()
		BoostView.onOpen()
	end)
	local chips = frame(holder, "Elegidas", 0, 0, 0, 0, 1)

	local HudView = require(script.Parent.HudView) -- aquí: HudView es quien llama a esta función
	local player = game:GetService("Players").LocalPlayer
	local drawn = ""
	local function refresh()
		local offer = player:GetAttribute("BoostOffer")
		local pending = typeof(offer) == "number" and offer > 0
		local text = player:GetAttribute("Boosts")
		holder.Visible = not HudScreen.leftBusy and player:GetAttribute("InPit") == true
		open.button.Visible = pending and HudView.covered() ~= "Ayudas"
		chips.Position = if not pending then UDim2.fromOffset(0, 0) elseif m and not metrics.stacked then UDim2.fromOffset(w + 8, 4) else UDim2.fromOffset(0, h + 12)
		local list = if typeof(text) == "string" then text else ""
		if list == drawn then
			return
		end
		drawn = list
		chips:ClearAllChildren()
		local chosen, x = Boosts.parse(list), 0
		local q = if m then 34 else 54
		for _, boost in Boosts.List do
			local level = Boosts.level(chosen, boost.id)
			if level > 0 then
				chip(chips, boost.id, level, x, q, m)
				x += q + (if m then 6 else 10)
			end
		end
	end
	-- Se mira varias veces por segundo, como la barra de combo: `leftBusy` no avisa cuando cambia.
	local elapsed = 1
	local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.1 then
			elapsed = 0
			refresh()
		end
	end)
	root.Destroying:Once(function()
		connection:Disconnect()
	end)
	refresh()
end

return BoostView
