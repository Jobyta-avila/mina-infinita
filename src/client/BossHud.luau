--!strict
-- Marcador de la pelea contra un jefe: barra con un cristal por golpe, corazones, avisos y el borde rojo al recibir un
-- golpe. Solo dibuja lo que le dice BossView. Mientras está a la vista, el HUD normal se esconde (nada de eso se usa ahí).
-- Diseño: assets/ui/propuestas-jefe. Se coloca en medidas de diseño, como HudView.

local Players = game:GetService("Players")

local BossConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BossConfig"))
local BossHudLayout = require(script.Parent.BossHudLayout)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local SideMenu = require(script.Parent.SideMenu)
local VetaArt = require(script.Parent.VetaArt)

type Message = { text: string, icon: string, danger: boolean }

local BossHud = {}

local SPEC = BossConfig.Brumito
local ICE = Color3.fromHex("74DEF4")
local ICE_TEXT = Color3.fromHex("B3EDF9")
local HURT = Color3.fromHex("E23B55")
local FADE = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local EDGE = 0.17 -- ancho del borde rojo, sobre el lado corto de la pantalla

-- Estado: se guarda para dibujarlo de nuevo si cambia la pantalla a media pelea.
local shown = false
local crystals = BossHudLayout.crystals(SPEC.phases, 1, 0)
local hearts = SPEC.hearts
local phaseNow = 1
local clockText = ""
local tired = false
local message: Message? = nil

type Ui = {
	gui: ScreenGui,
	edge: ScreenGui,
	edges: { Frame },
	root: Frame?,
	place: () -> (),
	crystals: { ImageLabel },
	hearts: { ImageLabel },
	phase: TextLabel?,
	clock: TextLabel?,
	portrait: ImageLabel?,
	notice: Frame?,
	small: boolean,
	scale: number,
}
local ui: Ui? = nil

local function sizes(small: boolean): typeof(BossHudLayout.Big)
	return if small then BossHudLayout.Small else BossHudLayout.Big
end

local function frame(parent: Instance, name: string, size: Vector2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(size.X, size.Y)
	f.Parent = parent
	return f
end

-- Texto de una línea. El límite de letra de Roblox va en píxeles de pantalla: hay que contarle la escala o, en iPad y
-- televisor, la letra se queda chica.
local function text(u: Ui, parent: Instance, name: string, x: number, cy: number, width: number, size: number, color: Color3, align: Enum.TextXAlignment): TextLabel
	local label = VetaArt.text(parent, name, x, cy, width, size, color, align)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = math.round(limit.MaxTextSize * math.max(u.scale, 1))
	end
	return label
end

local function screenGui(name: string, insets: Enum.ScreenInsets, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ScreenInsets = insets
	gui.DisplayOrder = order
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- Cuatro franjas que se apagan hacia el centro: se ve el golpe sin perder de vista la pelea.
local function buildEdges(gui: ScreenGui): { Frame }
	local list = {}
	for _, side in {
		{ name = "Izquierda", at = Vector2.new(0, 0), wide = false, turn = 0 },
		{ name = "Derecha", at = Vector2.new(1, 0), wide = false, turn = 180 },
		{ name = "Arriba", at = Vector2.new(0, 0), wide = true, turn = 90 },
		{ name = "Abajo", at = Vector2.new(0, 1), wide = true, turn = 270 },
	} do
		local f = frame(gui, side.name, Vector2.zero)
		f.AnchorPoint = side.at
		f.Position = UDim2.fromScale(side.at.X, side.at.Y)
		f.Size = if side.wide then UDim2.fromScale(1, EDGE) else UDim2.fromScale(EDGE, 1)
		f.BackgroundColor3 = HURT
		f.BorderSizePixel = 0
		f.Interactable = false
		local fade = Instance.new("UIGradient")
		fade.Rotation = side.turn
		fade.Transparency = NumberSequence.new(0.25, 1)
		fade.Parent = f
		table.insert(list, f)
	end
	return list
end

-- Las franjas miden lo mismo por los cuatro lados: una parte del lado corto de la pantalla.
local function sizeEdges(list: { Frame })
	local camera = workspace.CurrentCamera
	local tall = camera ~= nil and camera.ViewportSize.Y > camera.ViewportSize.X
	for _, f in list do
		local wide = f.Size.X.Scale == 1
		f.SizeConstraint = if wide and tall
			then Enum.SizeConstraint.RelativeXX
			elseif not wide and not tall then Enum.SizeConstraint.RelativeYY
			else Enum.SizeConstraint.RelativeXY
	end
end

local function drawNotice(u: Ui, pop: boolean)
	if u.notice then
		u.notice:Destroy()
		u.notice = nil
	end
	local msg, root = message, u.root
	if not msg or not root then
		return
	end
	local s = sizes(u.small)
	local letters = utf8.len(msg.text) or #msg.text
	local width = math.min(letters * s.textSize * 0.52 + s.textX + s.textRight + (if u.small then 6 else 16), s.notice.X)
	local panel = frame(root, "Aviso", Vector2.new(width, s.notice.Y))
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	local back = VetaArt.sprite(panel, (if msg.danger then "JefeAlerta" else "JefeAviso") .. s.q, 0, 0, 1)
	back.Position = UDim2.fromOffset(-4, -4)
	back.Size = UDim2.new(1, 8, 1, 8)
	VetaArt.icon(panel, msg.icon, s.icon.X, s.icon.Y, s.icon.Z, 3)
	text(
		u, panel, "Mensaje", s.textX, s.notice.Y / 2 - s.textUp, width - s.textX - s.textRight, s.textSize,
		VetaArt.Color.Cream, Enum.TextXAlignment.Left
	).Text = msg.text
	u.notice = panel
	u.place()
	if pop and not VetaArt.reducedMotion() then
		local scale = Instance.new("UIScale")
		scale.Scale = 0.85
		scale.Parent = panel
		VetaArt.tween(scale, "pop", POP, { Scale = 1 })
	end
end

local function build(u: Ui, metrics: HudScreen.Metrics)
	if u.root then
		u.root:Destroy()
	end
	u.notice = nil
	u.small = metrics.compact
	u.scale = metrics.scale
	local s = sizes(u.small)
	local root = Instance.new("Frame")
	root.Name = "Marcador"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1 / metrics.scale, 1 / metrics.scale)
	local scale = Instance.new("UIScale")
	scale.Scale = metrics.scale
	scale.Parent = root
	u.root = root

	-- Barra: retrato, nombre, fase, reloj y un cristal por golpe.
	local bar = frame(root, "Barra", s.bar)
	if not u.small then
		local sprout = frame(bar, "Cristales", Vector2.zero)
		sprout.Position = UDim2.fromOffset(s.bar.X - 26, 10)
		VetaArt.sprite(sprout, "Brote", 0, 0, 1).ImageColor3 = ICE
		VetaArt.sprite(sprout, "BroteTinta", 0, 0, 1)
	end
	VetaArt.sprite(bar, "JefeBarra" .. s.q, 0, 0, 2)
	u.portrait = VetaArt.icon(bar, "ico_brumito", s.portrait.X, s.portrait.Y, s.portrait.Z, 4)
	local left = Enum.TextXAlignment.Left
	text(u, bar, "Nombre", s.name.X, s.name.Y, s.phase.X - s.name.X - 8, s.name.Z, VetaArt.Color.Cream, left).Text = SPEC.name
	local clockW = s.clock.Z * 5
	local clockX = s.bar.X - s.clock.X - clockW
	u.phase = text(u, bar, "Fase", s.phase.X, s.phase.Y, clockX - s.phase.X - 4, s.phase.Z, ICE_TEXT, left)
	u.clock = text(u, bar, "Reloj", clockX, s.clock.Y, clockW, s.clock.Z, VetaArt.Color.Cream, Enum.TextXAlignment.Right)
	u.crystals = {}
	local groups = #SPEC.phases
	local step = (s.bar.X - s.lifeX - s.lifeRight - s.gap * (groups - 1)) / #crystals
	local x = s.lifeX
	for p = groups, 1, -1 do
		for _ = 1, SPEC.phases[p].hits do
			table.insert(u.crystals, VetaArt.sprite(bar, "JefeVida" .. s.q, x, s.lifeY, 3))
			x += step
		end
		x += s.gap
	end

	-- Corazones.
	local box = frame(root, "Corazones", s.hearts)
	VetaArt.sprite(box, "JefeCorazones" .. s.q, 0, 0, 1)
	u.hearts = {}
	local first = (s.hearts.X - s.heartStep * (SPEC.hearts - 1) - s.heart) / 2
	for i = 1, SPEC.hearts do
		local icon = VetaArt.icon(box, "ico_corazon", first + (i - 1) * s.heartStep, s.heartY, s.heart, 2)
		icon.Name = "Corazon" .. i
		u.hearts[i] = icon
	end

	u.place = function()
		local at = BossHudLayout.layout(metrics, u.gui.AbsoluteSize / metrics.scale)
		bar.Position = UDim2.fromOffset(at.bar.Min.X, at.bar.Min.Y)
		box.Position = UDim2.fromOffset(at.hearts.Min.X, at.hearts.Min.Y)
		if u.notice then
			u.notice.Position = UDim2.fromOffset((at.notice.Min.X + at.notice.Max.X) / 2, (at.notice.Min.Y + at.notice.Max.Y) / 2)
		end
	end
	root.Parent = u.gui
	u.place()
end

-- Pone los datos en las piezas. `animate`: lo que se acaba de perder da un latido.
local function refresh(u: Ui, old: { crystals: { boolean }, hearts: number }?)
	local q = sizes(u.small).q
	for i, on in crystals do
		VetaArt.setSprite(u.crystals[i], (if on then "JefeVida" else "JefeVidaNo") .. q)
		if old and old.crystals[i] and not on then
			VetaArt.pulse(u.crystals[i], 1.6)
		end
	end
	for i, icon in u.hearts do
		VetaArt.setSprite(icon, if i <= hearts then "ico_corazon" else "ico_corazon_vacio")
		if old and i <= old.hearts and i > hearts then
			VetaArt.pulse(icon, 1.35)
		end
	end
	if u.phase and u.clock and u.portrait then
		u.phase.Text = string.format("Fase %d de %d", phaseNow, #SPEC.phases)
		u.clock.Text = clockText
		VetaArt.setSprite(u.portrait, if tired then "ico_brumito_cansado" else "ico_brumito")
	end
end

local function getUi(): Ui
	if ui then
		return ui
	end
	local gui = screenGui("JefeHud", Enum.ScreenInsets.CoreUISafeInsets, -1) -- como el HUD: las ventanas se abren por encima
	local edge = screenGui("JefeGolpe", Enum.ScreenInsets.None, -2)
	local u: Ui = {
		gui = gui, edge = edge, edges = buildEdges(edge), root = nil, place = function() end,
		crystals = {}, hearts = {}, phase = nil, clock = nil, portrait = nil, notice = nil, small = false, scale = 1,
	}
	ui = u
	HudScreen.onChange(function(metrics)
		sizeEdges(u.edges)
		build(u, metrics)
		refresh(u)
		drawNotice(u, false)
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		u.place()
	end)
	return u
end

-- Saca o guarda el marcador. Con él a la vista se esconde el HUD normal y, en teléfono, se pliega el menú lateral.
function BossHud.show(on: boolean)
	local u = getUi()
	if on == shown then
		return
	end
	shown = on
	u.gui.Enabled = on
	u.edge.Enabled = on
	HudView.setFighting(on)
	SideMenu.setFolded(on)
	if on then
		u.place()
	end
end

function BossHud.paint(phase: number, heartsLeft: number, hits: number)
	local u = getUi()
	local old = { crystals = crystals, hearts = hearts }
	phaseNow, hearts = phase, heartsLeft
	crystals = BossHudLayout.crystals(SPEC.phases, phase, hits)
	refresh(u, if shown then old else nil)
end

function BossHud.setClock(text: string)
	if text ~= clockText then
		clockText = text
		local label = getUi().clock
		if label then
			label.Text = text
		end
	end
end

function BossHud.setTired(on: boolean)
	if on ~= tired then
		tired = on
		refresh(getUi())
	end
end

-- danger: aviso rojo (peligro); si no, azul (te toca actuar).
function BossHud.say(text: string, icon: string, danger: boolean)
	if message and message.text == text then
		return
	end
	message = { text = text, icon = icon, danger = danger }
	drawNotice(getUi(), true)
end

function BossHud.quiet()
	if message then
		message = nil
		drawNotice(getUi(), false)
	end
end

function BossHud.hurt()
	for _, f in getUi().edges do
		if VetaArt.reducedMotion() then
			f.BackgroundTransparency = 0.4 -- sin desvanecido: se ve un momento, más suave, y se quita
			task.delay(FADE.Time, function()
				f.BackgroundTransparency = 1
			end)
		else
			f.BackgroundTransparency = 0
			VetaArt.tween(f, "hurt", FADE, { BackgroundTransparency = 1 })
		end
	end
end

return BossHud
