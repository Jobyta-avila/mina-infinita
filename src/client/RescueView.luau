--!strict
-- Ventana de la celebración de un rescate: rayos, tarjeta dorada, el personaje en su escenario, globo, premio y botón.
-- Solo dibuja el segundo que le piden (`render`); los tiempos y medidas salen de Shared.RescueShow y el reloj lo lleva
-- RescueCelebration.luau. Lo dibujado son piezas Veta Viva y la lámina "Rescate".

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RescueConfig = require(Shared.RescueConfig)
local Show = require(Shared.RescueShow)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

type Fades = { { object: any, property: string, base: number } }
type Limb = { part: BasePart, offset: CFrame, size: Vector3, side: number? } -- side: +1 mano izquierda de la pantalla, -1 derecha

local RescueView: any = setmetatable({}, { __index = VetaWindow })
RescueView.__index = RescueView

local C = VetaArt.Color
local T = Show.T
local frame, write = VetaWindow.frame, VetaWindow.write
local LEFT = Enum.TextXAlignment.Left
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local GOLD, GOLD_LIGHT, GOLD_DARK = C.Money, VetaWindow.GoldText, hex("C98A35")
local PAPER, SAND, BROWN = C.Cream, hex("FBE3B4"), hex("7A4A2C")
local SHADE = hex("1C1728")
local VEIL = 0.4
local CONFETTI = { GOLD, PAPER, hex("51D4CB"), hex("B08BFA"), hex("FF9A57"), hex("F58D92") }

-- El personaje se ve con una cámara casi plana: el cuadro mide VIEW lados y los pies quedan a FEET de su alto.
local VIEW, FEET, FOV, TILT = 1.5, 0.86, 14, math.rad(7)

-- ---------- piezas ----------

local function round(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: number, color: Color3, z: number): Frame
	local f = frame(parent, name, x, y, w, h, z)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, r)
	corner.Parent = f
	return f
end

-- Recuadro con contorno: dos piezas, para que el grosor crezca igual que todo lo demás.
local function outlined(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: number, color: Color3, o: number, line: Color3, z: number): Frame
	round(parent, name .. "Borde", x - o, y - o, w + 2 * o, h + 2 * o, r + o, line, z)
	return round(parent, name, x, y, w, h, r, color, z)
end

-- Algo que crece desde (cx, cy). Dentro se usan las mismas medidas que fuera.
local function popper(parent: Instance, name: string, cx: number, cy: number, z: number): (Frame, UIScale)
	local holder = frame(parent, name, cx, cy, 0, 0, z)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	return frame(holder, "Dentro", -cx, -cy, 0, 0), scale
end

-- Pieza de la lámina con su centro en (x, y).
local function centered(parent: Instance, sprite: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
	local label = VetaArt.sprite(parent, sprite, 0, 0, z)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	return label
end

local function collect(root: Instance): Fades
	local out: Fades = {}
	for _, object in root:GetDescendants() do
		local names = if object:IsA("ImageLabel") then { "ImageTransparency" }
			elseif object:IsA("TextLabel") then { "TextTransparency" }
			elseif object:IsA("Frame") and object.BackgroundTransparency < 1 then { "BackgroundTransparency" }
			else {}
		for _, name in names do
			table.insert(out, { object = object, property = name, base = (object :: any)[name] })
		end
	end
	return out
end

local function fade(list: Fades, alpha: number)
	for _, item in list do
		item.object[item.property] = 1 - (1 - item.base) * alpha
	end
end

-- ---------- el personaje ----------

local function buildModel(viewport: ViewportFrame, data: RescueConfig.Rescue): { limbs: { Limb }, shoulders: { [number]: CFrame }, side: number }?
	local folder = ReplicatedStorage:FindFirstChild("Cosmetics")
	local template = folder and folder:FindFirstChild(data.model)
	if not template or not template:IsA("Model") or not template.PrimaryPart then
		return nil
	end
	local model = template:Clone()
	local box, size = model:GetBoundingBox()
	local feet = box * CFrame.new(0, -size.Y / 2, 0)
	local hands: { [string]: number } = {}
	for _, name in data.hands.left do
		hands[name] = 1
	end
	for _, name in data.hands.right do
		hands[name] = -1
	end
	local limbs: { Limb } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			table.insert(limbs, { part = part, offset = feet:ToObjectSpace(part.CFrame), size = part.Size, side = hands[part.Name] })
		end
	end
	local body = feet:ToObjectSpace((model.PrimaryPart :: BasePart).CFrame)
	local s = data.shoulder
	local shoulders = {}
	for _, side in { 1, -1 } do
		shoulders[side] = body * CFrame.new(side * s.X, s.Y, s.Z)
	end
	model.Parent = viewport

	local side = size.Y / Show.Height -- lado del cuadro, en studs
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	local far = VIEW * side / 2 / math.tan(math.rad(FOV / 2))
	local target = Vector3.new(0, (FEET - 0.5) * VIEW * side, 0)
	camera.CFrame = CFrame.lookAt(target + Vector3.new(0, math.sin(TILT), -math.cos(TILT)) * far, target)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return { limbs = limbs, shoulders = shoulders, side = side, raise = data.raise }
end

local function pose(rig: any, p: Show.Pose)
	local root = CFrame.new(0, p.y * rig.side, 0) * CFrame.Angles(0, 0, math.rad(p.roll))
	local squash = Vector3.new(p.sx, p.sy, p.sx)
	local raise: RescueConfig.Raise = rig.raise
	for _, limb: Limb in rig.limbs do
		local at, side = limb.offset, limb.side
		if side then
			local up = if side > 0 then p.left else p.right
			local spread = raise.spread - (if side < 0 then 4 + 20 * p.wave else 0) -- el derecho saluda
			local shoulder: CFrame = rig.shoulders[side]
			at = shoulder
				* CFrame.new(side * raise.shift.X * up, raise.shift.Y * up, raise.shift.Z * up)
				* CFrame.Angles(0, 0, math.rad(side * spread * up))
				* CFrame.Angles(math.rad(raise.turn) * up, 0, 0)
				* shoulder:Inverse()
				* at
		else
			limb.part.Size = limb.size * squash
		end
		limb.part.CFrame = root * (at.Rotation + at.Position * squash)
	end
end

-- ---------- ventana ----------

function RescueView.new(gui: ScreenGui, data: RescueConfig.Rescue, worn: boolean, actions: { skip: () -> (), close: () -> () }): any
	local screen = gui.AbsoluteSize
	if screen.X < 10 then
		local camera = workspace.CurrentCamera
		screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	end
	local l = Show.layout(screen, HudScreen.current().tenFoot)
	local m = l.form ~= "pc"
	local q = if m then "M" else ""
	local small = if m then 0.62 else 1

	local self: any = setmetatable({}, RescueView)
	self.alive, self.scaleGoal, self.last, self.still, self.l = true, l.scale, {}, false, l
	self.veil, self.root, self.rootScale = VetaWindow.stage(gui, l.w, l.h, l.scale, screen.Y / 2)
	self.veil.BackgroundTransparency = 1
	local root: Frame = self.root
	root.Active = false -- solo la tarjeta detiene los toques: alrededor se puede seguir picando

	-- En primera persona o con la cámara fija, suelta el ratón para llegar al botón.
	local free = Instance.new("TextButton")
	free.Name = "SueltaRaton"
	free.Modal, free.Text, free.BackgroundTransparency = true, "", 1
	free.Selectable, free.Active = false, false
	free.Size = UDim2.fromOffset(1, 1)
	free.Parent = root

	-- Rayos y confeti, detrás de la tarjeta: nunca tapan un texto.
	local cx, cy = l.card.x + l.card.w / 2, l.card.y + l.card.h / 2
	self.rays = centered(root, "Destellos", cx, cy, 0, 0, 1)
	self.rays.ImageColor3 = hex("FFD978")
	self.reach = if m then 860 else 1920
	self.confettiScale = if m then 0.5 else 1.1
	local confetti = frame(root, "Confeti", cx, cy - l.card.h * 0.15, 0, 0, 2)
	self.confetti = {}
	for i = 1, if m then 22 else 44 do
		local bit: any
		if i % 3 == 0 then
			bit = VetaArt.sprite(confetti, "Triangulo", 0, 0, 1)
			bit.ImageColor3 = CONFETTI[i % 6 + 1]
		else
			bit = frame(confetti, "Papelito", 0, 0, 0, 0)
			bit.BackgroundTransparency = 0
			bit.BackgroundColor3 = CONFETTI[i % 6 + 1]
		end
		bit.AnchorPoint = Vector2.new(0.5, 0.5)
		bit.Visible = false
		self.confetti[i] = bit
	end

	-- Tarjeta: sombra, canto dorado con grosor y papel crema.
	local card
	card, self.cardScale = popper(root, "Tarjeta", cx, cy, 3)
	self.card = card
	local b = l.card
	local o, r, e, lip = if m then 3.5 else 6, if m then 24 else 46, if m then 8 else 16, if m then 6 else 14
	round(card, "Sombra", b.x - o, b.y + lip + o, b.w + 2 * o, b.h + o, r + o, SHADE, 1).BackgroundTransparency = 0.55
	outlined(card, "Canto", b.x, b.y + lip, b.w, b.h, r, GOLD_DARK, o, C.Ink, 1)
	outlined(card, "Marco", b.x, b.y, b.w, b.h, r, GOLD, o, C.Ink, 2).Active = true
	round(card, "Brillo", b.x + r, b.y + e * 0.2, b.w - 2 * r, e * 0.42, e, GOLD_LIGHT, 2)
	outlined(card, "Papel", b.x + e, b.y + e, b.w - 2 * e, b.h - 2 * e, r - e * 0.7, PAPER, if m then 1.5 else 2.5, GOLD_DARK, 2)

	self:buildStage(card, data, m, small)

	-- Globo.
	b = l.bubble
	local tailY = b.y + b.h * 0.62
	local bubble
	bubble, self.bubbleScale = popper(card, "Globo", b.x, tailY, 6)
	o = if m then 2.5 else 4.5
	outlined(bubble, "Fondo", b.x, b.y, b.w, b.h, if m then 14 else 26, WHITE, o, C.Ink, 1)
	local tail = VetaArt.sprite(bubble, "Cola", 0, 0, 2)
	local grow = if m then 0.55 else 1
	tail.Position = UDim2.fromOffset(b.x - 36 * grow, tailY - 22 * grow)
	tail.Size = UDim2.fromOffset(48.33 * grow, 44.17 * grow)
	round(bubble, "Union", b.x + 1, tailY - 13 * grow, 14 * grow, 28 * grow, 0, WHITE, 3) -- tapa el contorno entre la cola y el globo
	for i, line in data.message do
		local at = b.y + b.h / 2 + (i - (#data.message + 1) / 2) * l.bubbleSize * 1.16
		write(bubble, line, b.x + 6, at, b.w - 12, l.bubbleSize, C.Ink)
	end

	-- Premio.
	b = l.reward
	local reward = frame(card, "Premio", 0, 0, 0, 0, 5)
	self.reward = reward
	outlined(reward, "Fondo", b.x, b.y, b.w, b.h, if m then 14 else 26, SAND, if m then 1.5 else 2.5, GOLD_DARK, 1)
	local middle = b.y + b.h / 2
	VetaWindow.makeHex(reward, data.icon, b.x + (if m then 38 else 72), middle, if m then 32 else 48, GOLD, m)
	local textX = b.x + (if m then 78 else 138)
	write(reward, data.label, textX, middle - (if m then 25 else 21), if m then 190 else 360, if m then 13.5 else 22, BROWN, LEFT)
	write(reward, data.name, textX, middle + (if m then -4 else 17), if m then 190 else 380, if m then 21 else 36, C.Ink, LEFT)
	local px, py, pw, ph = b.x + b.w - 240, middle - 27, 218, 54
	if m then
		px, py, pw, ph = textX, middle + 11, 146, 23
	end
	local pill
	pill, self.pillScale = popper(reward, "Estado", px + pw / 2, py + ph / 2, 4)
	outlined(pill, "Fondo", px, py, pw, ph, ph / 2, if worn then hex("2C6B6A") else hex("5A3FA0"), if m then 2 else 3.5, C.Ink, 1)
	write(pill, if worn then "¡Ya te sigue!" else "En tu colección", px + 8, py + ph / 2, pw - 16, if m then 14 else 24, if worn then hex("D8FFFA") else hex("F1E8FF"))
	self.rewardFades = collect(reward)

	-- Un botón a la vez: "Saltar" durante la secuencia y "¡Vamos!" al final.
	local depth = if m then 4 else 6
	b = l.skip
	self.skip = VetaWindow.makeButton(card, "Saltar", { b.x, b.y, b.w, b.h - depth }, m)
	VetaWindow.setButton(self.skip, "Piedra", { { text = "Saltar", size = if m then 16 else 25 } })
	self.skip.button.Activated:Connect(actions.skip)
	b = l.go
	local go
	go, self.goScale = popper(card, "Final", b.x + b.w / 2, b.y + b.h / 2, 5)
	self.goBox = go
	self.go = VetaWindow.makeButton(go, "Vamos", { b.x, b.y, b.w, b.h - depth }, m)
	VetaWindow.setButton(self.go, "Oro", { { text = "¡Vamos!", size = if m then 22 else 36 } })
	self.go.button.Activated:Connect(actions.close)

	-- Rótulo.
	b = l.title
	local title
	title, self.titleScale = popper(root, "Rotulo", b.x + b.w / 2, b.y + b.h / 2, 4)
	local ratio = b.w / (if m then 404 else 900)
	for _, x in { b.w * 0.06, b.w * 0.94 } do
		VetaWindow.makeCrystals(title, b.x + x, b.y + (if m then 7 else 12), if m then 0.72 else 1.5, GOLD, 1)
	end
	local slab = VetaArt.sprite(title, "Rotulo" .. q, 0, 0, 2)
	slab.Position = UDim2.fromOffset(b.x - 4 * ratio, b.y - 4 * ratio)
	slab.Size = UDim2.fromOffset(b.w + 8 * ratio, b.h + 8 * ratio)
	local drop = if m then 2.5 else 6
	for i, color in { C.Ink, GOLD_LIGHT } do
		write(title, data.title, b.x + b.w * 0.03, b.y + b.h * 0.47 + (if i == 1 then drop else 0), b.w * 0.94, l.titleSize, color).ZIndex = 2 + i
	end

	self.stars = {}
	for i, s in l.stars do
		self.stars[i] = centered(root, if i % 3 == 0 then "EstrellaClara" else "Estrella", s.x, s.y, 0, 0, 5)
	end
	return self
end

-- Cielo con rayos, suelo, madriguera y el personaje.
function RescueView.buildStage(self: any, card: Frame, data: RescueConfig.Rescue, m: boolean, small: number)
	local l: Show.Layout = self.l
	local s, z = l.stage, l.moleZ
	local scene = data.scene
	local o, r = if m then 3 else 5, if m then 16 else 30
	round(card, "EscenarioBorde", s.x - o, s.y - o, s.w + 2 * o, s.h + 2 * o, r + o, C.Ink, 3)
	-- CanvasGroup: es lo que recorta los rayos, que giran, a las esquinas redondas.
	local sky = Instance.new("CanvasGroup")
	sky.Name = "Cielo"
	sky.Position, sky.Size = UDim2.fromOffset(s.x, s.y), UDim2.fromOffset(s.w, s.h)
	sky.BackgroundColor3, sky.BorderSizePixel, sky.ZIndex = scene.sky, 0, 3
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, r)
	corner.Parent = sky
	sky.Parent = card
	local mx, lightY = l.moleX - s.x, l.ground - s.y - z * 0.3
	self.skyRays = centered(sky, "Destellos", mx, lightY, 0, 0, 1)
	self.skyRays.ImageColor3 = scene.rays
	self.halo = centered(sky, "Ovalo", mx, lightY, 0, 0, 2)
	self.halo.ImageColor3, self.halo.ImageTransparency = scene.halo, 0.2
	VetaArt.sprite(card, "Escena" .. scene.suffix .. (if m then "M" else ""), s.x, s.y, 4)

	-- Madriguera: el hueco va detrás del personaje y el montón de tierra, delante.
	local size = z * 0.66 / 290
	local holeY = l.ground + 6 * small
	local back, front
	back, self.holeScale = popper(card, "Madriguera", l.moleX, holeY, 4)
	centered(back, "Madriguera" .. scene.suffix, l.moleX, holeY, 300 * size, 76.67 * size, 1)
	front, self.pileScale = popper(card, "Monton", l.moleX, holeY, 5)
	local pile = VetaArt.sprite(front, "Monton" .. scene.suffix, 0, 0, 1)
	pile.Position = UDim2.fromOffset(l.moleX - 160 * size, holeY - 10 * size)
	pile.Size = UDim2.fromOffset(320 * size, 80 * size)
	self.hole, self.pile = back, front

	local feetY = l.ground + 16 * small
	self.shadow = centered(card, "Ovalo", l.moleX, feetY - 2 * small, 0, 0, 4)
	self.shadow.ImageColor3 = C.Ink

	-- Mientras está bajo tierra se recorta por detrás del montón; al saltar ya puede salirse del cuadro.
	local clip = frame(card, "Personaje", s.x, s.y, s.w, holeY + 40 * size - s.y, 4)
	self.clip = clip
	local side = z * VIEW
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Modelo"
	viewport.BackgroundTransparency = 1
	viewport.Position = UDim2.fromOffset(l.moleX - s.x - side / 2, feetY - s.y - side * FEET)
	viewport.Size = UDim2.fromOffset(side, side)
	viewport.Ambient = Color3.fromRGB(176, 164, 160)
	viewport.LightColor = Color3.fromRGB(255, 244, 226)
	viewport.LightDirection = Vector3.new(-0.5, -1, 0.9)
	viewport.Parent = clip
	self.viewport = viewport
	self.rig = buildModel(viewport, data)
	if not self.rig then
		local icon = VetaArt.icon(clip, data.icon, 0, 0, z * 0.7, 1)
		icon.AnchorPoint = Vector2.new(0.5, 0.93)
		self.icon, self.iconAt = icon, Vector2.new(l.moleX - s.x, feetY - s.y)
	end

	self.dust = {}
	self.dustAt = Vector2.new(l.moleX, l.ground)
	for i = 1, 6 do
		local puff = centered(card, "Ovalo", 0, 0, 0, 0, 5)
		puff.ImageColor3 = scene.dust
		self.dust[i] = puff
	end
end

-- Con mando, el foco va al botón del final.
function RescueView.focus(self: any)
	GuiService.SelectedObject = self.go.button
end

-- ---------- un instante ----------

-- Si el valor cambió desde la última vez; así lo que ya está quieto no se vuelve a escribir.
local function changed(self: any, key: string, value: any): boolean
	if self.last[key] == value then
		return false
	end
	self.last[key] = value
	return true
end

local function setScale(self: any, key: string, scale: UIScale, holder: GuiObject, value: number)
	if changed(self, key, value) then
		holder.Visible = value > 0.01
		scale.Scale = math.max(value, 0.01)
	end
end

function RescueView.render(self: any, t: number)
	local l: Show.Layout = self.l
	local m = l.form ~= "pc"
	local small = if m then 0.62 else 1

	local veil = Show.progress(t, T.veil)
	if changed(self, "veil", veil) then
		self.veil.BackgroundTransparency = 1 - (1 - VEIL) * veil
	end
	local card = if t < T.card[1] then 0 else 0.5 + 0.5 * Show.back(t, T.card)
	setScale(self, "card", self.cardScale, self.card, card)
	setScale(self, "title", self.titleScale, self.titleScale.Parent, Show.title(t))

	-- Rayos.
	local light = Show.quad(t, T.light)
	local turn = if self.still then 0 else t * 6
	self.rays.Rotation, self.skyRays.Rotation = turn, turn
	if changed(self, "light", light) then
		self.rays.Size = UDim2.fromOffset(self.reach * light, self.reach * light)
		self.rays.ImageTransparency = 1 - 0.36 * light
		local inside = l.stage.w * 2.4 * light
		self.skyRays.Size = UDim2.fromOffset(inside, inside)
		self.halo.Size = UDim2.fromOffset(l.moleZ * 1.04 * light, l.moleZ * 1.04 * light)
	end

	self:renderMole(t, small)

	setScale(self, "bubble", self.bubbleScale, self.bubbleScale.Parent, if t < T.bubble[1] then 0 else Show.back(t, T.bubble))
	local reward = Show.quad(t, T.reward)
	if changed(self, "reward", reward) then
		self.reward.Visible = reward > 0
		self.reward.Position = UDim2.fromOffset(0, (1 - reward) * (if m then 18 else 40))
		fade(self.rewardFades, reward)
	end
	setScale(self, "state", self.pillScale, self.pillScale.Parent, if t < T.state[1] then 0 else Show.back(t, T.state))

	local last = t >= T.go[1]
	self.skip.button.Visible = t >= T.skip and not last
	setScale(self, "go", self.goScale, self.goBox, if last then Show.go(t) else 0)

	for i, star in self.stars do
		local size = l.stars[i].r * 2.38 * (if self.still then 1 else Show.star(t, i))
		star.Size = UDim2.fromOffset(size, size)
	end
	local u = if self.still then 0 else t - T.land
	if u > 0 and u < Show.ConfettiSeconds + 0.5 then
		self:renderConfetti(u)
	elseif self.still and changed(self, "clear", true) then
		self:renderConfetti(0)
	end
end

function RescueView.renderMole(self: any, t: number, small: number)
	local l: Show.Layout = self.l
	local p = Show.pose(t)
	self.clip.Visible = p ~= nil
	local open = if t < T.peek[1] - 0.1 then 0 else math.min(Show.back(t, { T.peek[1] - 0.1, T.peek[1] + 0.1 }), 1 - Show.progress(t, T.burrow))
	setScale(self, "hole", self.holeScale, self.hole, open)
	setScale(self, "pile", self.pileScale, self.pile, open)
	if not p then
		self.shadow.Visible = false
		self:renderDust(0, small)
		return
	end
	self.clip.ClipsDescendants = p.inside
	self.shadow.Visible = not p.inside
	self.shadow.Size = UDim2.fromOffset(l.moleZ * 0.54 * (1 - 0.35 * p.air), l.moleZ * 0.1)
	self.shadow.ImageTransparency = 0.66 + 0.18 * p.air
	if self.rig then
		pose(self.rig, p)
	else
		self.icon.Position = UDim2.fromOffset(self.iconAt.X, self.iconAt.Y - p.y * l.moleZ)
	end
	self:renderDust(if self.still then 0 else t - T.land, small)
end

-- Polvo al caer.
function RescueView.renderDust(self: any, u: number, small: number)
	local on = u > 0 and u < 0.45
	if not on and not changed(self, "dust", on) then
		return
	end
	self.last.dust = on
	local z = self.l.moleZ
	for i, puff in self.dust do
		local step, dir = (i - 1) % 3, if i > 3 then 1 else -1
		local size = 2 * (15 - step * 3) * small * (1 - u * 1.4)
		puff.Visible = on
		if on then
			puff.Position = UDim2.fromOffset(self.dustAt.X + dir * z * (0.2 + step * 0.06 + u * 0.35), self.dustAt.Y + (10 - step * 10 - u * 26) * small)
			puff.Size = UDim2.fromOffset(size, size)
			puff.ImageTransparency = u / 0.45
		end
	end
end

function RescueView.renderConfetti(self: any, u: number)
	local k = self.confettiScale
	for i, object in self.confetti do
		local bit = Show.confetti(i, u)
		object.Visible = bit ~= nil
		if bit then
			local size = bit.size * k * 2
			object.Position = UDim2.fromOffset(bit.x * k, bit.y * k)
			object.Size = UDim2.fromOffset(size, size * bit.squash * (if bit.shape == 1 then 1 else 0.6))
			object.Rotation = bit.spin
			if object:IsA("ImageLabel") then
				object.ImageTransparency = bit.fade
			else
				object.BackgroundTransparency = bit.fade
			end
		end
	end
end

return RescueView
