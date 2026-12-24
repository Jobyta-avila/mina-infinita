--!strict
-- Vista del HUD "Veta Viva": solo dibuja lo que le dan. Los datos, los avisos y los sonidos los maneja Hud.luau.
-- Todo se coloca en medidas de diseño dentro de una raíz con UIScale (ver HudScreen).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local OpenWindow = require(Shared.OpenWindow)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)

export type Place = {
	pit: number?, -- nil = spawn
	layer: number, -- 0 = superficie; más que Config.Pit.Layers = sala del fondo
}
export type State = {
	money: number,
	crystals: number,
	used: number,
	capacity: number,
	place: Place,
}

local HudView = {}
HudView.__index = HudView

-- La mochila es la misma pieza en todas las pantallas; en computadora va un poco más grande.
local BAG_W, BAG_H, BAG_DESKTOP = 206, 48, 1.3
HudView.BagWidth = BAG_W * BAG_DESKTOP -- ancho en computadora

local NEAR_FULL = 0.85
local COUNT = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FILL = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TINT = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local MOVE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PIT_SIGN_SECONDS = 5 -- tiempo que el cartel del pozo queda a la vista al llegar
local SPROUT = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FLY = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

-- Medidas del medidor de pozo.
local SHAFT_H, STRATA_TOP, STRATA_H = 500, 26, 148
local SHAFT_TOP = HudScreen.Left.ShaftTop
local MIN_FIT = 0.5

local function frame(parent: Instance, name: string, w: number, h: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

local function block(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3, z: number, round: number?): Frame
	local f = frame(parent, name, w, h)
	f.Position = UDim2.fromOffset(x, y)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, round)
		corner.Parent = f
	end
	return f
end

local function thousands(n: number): string
	local text = string.format("%d", n)
	local out = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

-- Contador que sube o baja hasta el último valor. El primero se escribe directo.
local function counter(label: TextLabel, format: (number) -> string): (number) -> ()
	local value = Instance.new("NumberValue")
	value.Parent = label
	local goal: number? = nil
	value.Changed:Connect(function(now)
		-- Al terminar se escribe el valor real, sin restos del movimiento.
		label.Text = format(if goal and math.abs(now - goal) < 0.5 then goal else now)
	end)
	return function(new: number)
		local old = goal
		goal = new
		if old == nil or VetaArt.reducedMotion() then
			value.Value = new
			label.Text = format(new)
		elseif old ~= new then
			VetaArt.tween(value, "count", COUNT, { Value = new })
			if new > old then
				VetaArt.pulse(label, 1.12)
			end
		end
	end
end

HudView.counter = counter
HudView.thousands = thousands

-- Mientras una ventana con su propio contador ("Dinero", "Cristales" o "Mochila") está abierta, ese contador y el letrero
-- del lugar se esconden.
-- `close` cierra la ventana que se abre: si había otra, se cierra antes (dos juntas quedaban encimadas).
local covered: string? = nil
local window = OpenWindow.new()
local current: any = nil
function HudView.setCovered(chip: string?, close: (() -> ())?)
	if chip and close then
		window:take(close)
	else
		window:clear()
	end
	covered = chip
	-- La barra de objetos de Roblox va siempre por encima y tapaba los botones de abajo del menú. Se esconde con la
	-- casilla de la lámpara, que además se quedaba con el foco del mando.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, chip == nil)
	local lamp = Players.LocalPlayer.PlayerGui:FindFirstChild("CasillaLampara")
	if lamp and lamp:IsA("ScreenGui") then
		lamp.Enabled = chip == nil
	end
	if current then
		current.cover()
	end
end

-- En la pelea contra un jefe el HUD entero se esconde: BossHud ocupa la pantalla.
local fighting = false
function HudView.setFighting(on: boolean)
	fighting = on
	if current then
		current.root.Visible = not on
	end
end

-- Mochila: una fila de cristales que se llenan. `scale` = 1 en teléfono.
-- Qué menú tapa el HUD ahora (nil si ninguno): así una ventana que se abre sola no se mete debajo de otra.
function HudView.covered(): string?
	return covered
end

function HudView.bagFrame(parent: Instance, scale: number): Frame
	return frame(parent, "Mochila", BAG_W * scale, BAG_H * scale)
end

-- Dibuja la mochila dentro de `bag` (de HudView.bagFrame). Devuelve su icono y cómo ponerla (usado, capacidad).
-- El latido de mochila llena va en `bag`; la cara lleva el tamaño.
function HudView.bagMeter(bag: Frame, scale: number): (ImageLabel, (number, number) -> ())
	local C = VetaArt.Color
	local face = frame(bag, "Cara", BAG_W, BAG_H)
	local faceScale = Instance.new("UIScale")
	faceScale.Scale = scale
	faceScale.Parent = face
	VetaArt.sprite(face, "MochilaM", 0, 0, 1)
	local gemX, gemY, gemW, gemH, gemCount = 46, 24, 148, 16, 12
	local clip = frame(face, "Relleno", 0, gemH)
	clip.Position = UDim2.fromOffset(gemX, gemY)
	clip.ClipsDescendants = true
	clip.ZIndex = 3
	local gems = VetaArt.sprite(clip, "GemasM", -gemX, -gemY, 3)
	VetaArt.sprite(clip, "GemasBrilloM", -gemX, -gemY, 4)
	local icon = VetaArt.icon(face, "ico_backpack", -8, -4, 56, 5)
	local bagText = VetaArt.text(face, "Texto", gemX - 4, 14, gemW + 8, 14, C.Cream)
	local ready, wasFull = false, false
	return icon, function(used: number, capacity: number)
		local ratio = if capacity > 0 then math.clamp(used / capacity, 0, 1) else 0
		local full = capacity > 0 and used >= capacity
		local near = not full and ratio >= NEAR_FULL
		gems.ImageColor3 = if full then C.BagFull elseif near then C.BagNear else C.Bag
		bagText.TextColor3 = if full then C.BagFullText elseif near then C.BagNearText else C.Cream
		local amount = string.format("%d / %d", used, capacity)
		bagText.Text = if full then "¡Llena! " .. amount else amount
		-- Con algo dentro se ve al menos medio cristal.
		local least = if used > 0 then gemW / gemCount / 2 else 0
		local goal = UDim2.fromOffset(math.max(gemW * ratio, least), gemH)
		if ready then
			VetaArt.tween(clip, "fill", FILL, { Size = goal })
			if full and not wasFull then
				VetaArt.pulse(bag, 1.06)
			end
		else
			clip.Size = goal
		end
		ready = true
		wasFull = full
	end
end

function HudView.new(parent: Instance, metrics: HudScreen.Metrics)
	local self: any = setmetatable({}, HudView)
	local m = metrics.compact
	local C = VetaArt.Color

	-- Raíz a pantalla completa en medidas de diseño.
	local root = Instance.new("Frame")
	root.Name = "VetaViva"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1 / metrics.scale, 1 / metrics.scale)
	local scale = Instance.new("UIScale")
	scale.Scale = metrics.scale
	scale.Parent = root
	root.Visible = not fighting
	root.Parent = parent
	self.root = root
	self.compact = m
	self.tints = {} -- piezas que toman el color del pozo
	self.growths = {} -- UIScale de los cristales que brotan
	self.place = nil
	self.stratum = 0
	self.shaftWanted = false -- hay pozo que medir
	self.shaftFits = true -- y sitio donde ponerlo

	local q = if m then "M" else ""
	local margin = if metrics.tenFoot then 34 else 0 -- borde seguro del televisor, además del de Roblox
	local quest = require(script.Parent.QuickView).mount(root,m,margin)
	do
		-- Fiebre minera (combos) justo debajo de la misión rápida.
		local questScale = quest:FindFirstChildOfClass("UIScale")
		local s = if questScale then questScale.Scale else 1
		local width = quest.Size.X.Offset * s
		local below = quest.Position.Y.Offset + quest.Size.Y.Offset * s + (if m then 4 else HudScreen.Left.Gap)
		require(script.Parent.FeverView).mount(root, UDim2.fromOffset(quest.Position.X.Offset, below), width, m)
		-- Ayudas del pozo: a la derecha de la misión en computadora, bajo el combo en teléfono.
		local left = quest.Position.X.Offset
		local side = Vector2.new(left + width + 18, quest.Position.Y.Offset)
		require(script.Parent.BoostView).mountHud(root, side, Vector2.new(left, below + HudScreen.Left.ComboHeight + 4), metrics)
		require(script.Parent.EventSign).mount(root, metrics)
	end

	-- Dinero y Cristales.
	local function chip(name: string, sprite: string, icon: string, w: number, h: number, color: Color3): (Frame, TextLabel)
		local panel = frame(root, name, w, h)
		VetaArt.sprite(panel, sprite .. q, 0, 0, 1)
		self:tint(VetaArt.sprite(panel, "Veta" .. sprite .. q, 0, 0, 2), 0)
		local size = if m then 46 else 84
		VetaArt.icon(panel, icon, if m then -8 else -14, (h - size) / 2 - 1, size, 3)
		local x = if m then 37 else 72
		local label = VetaArt.text(panel, "Texto", x, h / 2 - (if m then 1.5 else 3), w - x - (if m then 10 else 20), if m then 19 else 31, color)
		return panel, label
	end
	local moneyW, moneyH = if m then 118 else 226, if m then 40 else 70
	local money, moneyText = chip("Dinero", "Dinero", "ico_money", moneyW, moneyH, C.Money)
	local crystals, crystalText = chip("Cristales", "Cristales", "ico_crystal", if m then 86 else 178, moneyH, C.Crystal)
	if m then
		money.Position = UDim2.fromOffset(16, 4)
		crystals.Position = UDim2.fromOffset(146, 4)
	else
		money.Position = UDim2.fromOffset(34 + margin, 20 + margin)
		crystals.Position = UDim2.fromOffset(34 + margin, 106 + margin)
	end
	self.money = money
	self.setMoney = counter(moneyText, function(n)
		return Formulas.formatMoney(math.max(0, math.floor(n)))
	end)
	self.setCrystals = counter(crystalText, function(n)
		return thousands(math.max(0, math.floor(n)))
	end)

	-- Mochila: una fila de cristales que se llenan.
	local bagScale = if m then 1 else BAG_DESKTOP
	local bag = HudView.bagFrame(root, bagScale)
	if m then
		bag.AnchorPoint = Vector2.new(1, 0)
		bag.Position = UDim2.new(1, -12, 0, 4)
	else
		-- Encima de la barra de objetos de Roblox, que mide siempre lo mismo en píxeles.
		local hotbar = if metrics.tenFoot then 130 else 72
		bag.AnchorPoint = Vector2.new(0.5, 1)
		bag.Position = UDim2.new(0.5, 0, 1, -hotbar / metrics.scale - margin)
	end
	local bagIcon, setBag = HudView.bagMeter(bag, bagScale)
	self.bagIcon = bagIcon
	self.bag = bag
	self.setBag = setBag

	-- Ubicación.
	local placeW, placeH = if m then 226 else 470, if m then 60 else 82
	local spawnW, spawnH = if m then 140 else 270, if m then 40 else 66
	local function sign(name: string, w: number, h: number): Frame
		local panel = frame(root, name, w, h)
		panel.AnchorPoint = Vector2.new(0.5, 0)
		if metrics.stacked then
			panel.Position = UDim2.new(0.5, 0, 0, 58)
		else
			panel.Position = UDim2.new(0.5, if m then 11 else 0, 0, if m then 2 else 16 + margin)
		end
		if not m then
			for _, x in { 22, w - 22 } do
				self:growth(panel, x, 10, 0.95)
			end
		end
		VetaArt.sprite(panel, if name == "Spawn" then "Spawn" .. q else "Lugar" .. q, 0, 0, 2)
		return panel
	end
	local spawnSign = sign("Spawn", spawnW, spawnH)
	VetaArt.icon(spawnSign, "ico_lantern", if m then 14 else 34, if m then 2 else 4, if m then 34 else 56, 3)
	local spawnText = VetaArt.text(spawnSign, "Texto", if m then 46 else 90, spawnH / 2 - 1, if m then 78 else 135, if m then 19 else 31, C.Cream)
	spawnText.Text = "Spawn"
	local pitSign = sign("Capa", placeW, placeH)
	local title: TextLabel, detail: TextLabel
	local oreIcon: ImageLabel? = nil
	local bars: { Frame } = {}
	if m then
		oreIcon = VetaArt.icon(pitSign, "min_Stone", 3, 2, 44, 3)
		title = VetaArt.text(pitSign, "Titulo", 50, 14, 162, 15, C.Cream, Enum.TextXAlignment.Left)
		detail = VetaArt.text(pitSign, "Texto", 50, 30, 162, 13, C.Cream, Enum.TextXAlignment.Left)
		for i = 0, 2 do
			local back = block(pitSign, "Tramo" .. i + 1, 50 + i * 55, 41.5, 51, 8, Color3.fromHex("1C1728"), 3)
			local fill = block(back, "Relleno", 1.5, 1.5, 48, 5, C.Spawn, 4)
			table.insert(bars, fill)
			self:tint(fill, 0)
		end
	else
		title = VetaArt.text(pitSign, "Titulo", 20, 29, placeW - 40, 28, C.Cream)
		detail = VetaArt.text(pitSign, "Texto", 20, 56, placeW - 40, 18, C.Cream)
	end
	self:tint(detail, 0.45)
	-- El cartel del pozo aparece al llegar a un pozo y sube fuera de la pantalla a los pocos segundos.
	local signHome = pitSign.Position
	local signAway = UDim2.new(signHome.X.Scale, signHome.X.Offset, 0, -placeH - 40)
	local signGone = false
	local signTicket = 0
	local function showPitSign()
		signTicket += 1
		local ticket = signTicket
		signGone = false
		VetaArt.tween(pitSign, "sign", MOVE, { Position = signHome })
		task.delay(PIT_SIGN_SECONDS, function()
			if ticket ~= signTicket then
				return
			end
			VetaArt.tween(pitSign, "sign", MOVE, { Position = signAway })
			task.delay(MOVE.Time, function()
				if ticket == signTicket then
					signGone = true
					pitSign.Visible = false
				end
			end)
		end)
	end

	-- Medidor de pozo: los tres minerales y la capa (solo en computadora y consola).
	local shaft: Frame? = nil
	local setShaft: (Place) -> () = function() end
	if not m then
		local panel = frame(root, "Medidor", 230, SHAFT_H)
		panel.Position = UDim2.fromOffset(28 + margin, SHAFT_TOP + margin)
		shaft = panel
		self:growth(panel, 26, 10, 0.9)
		VetaArt.sprite(panel, "Medidor", 0, 0, 2)
		local fit = Instance.new("UIScale")
		fit.Name = "Ajuste"
		fit.Parent = panel
		self.shaftFit = fit

		local strata: { { icon: ImageLabel, mark: ImageLabel, text: TextLabel } } = {}
		for i = 0, 2 do
			local top = STRATA_TOP + i * STRATA_H
			local mark = VetaArt.sprite(panel, "Estrato", 0, top, 3)
			self:tint(mark, 0)
			mark.Visible = false
			local icon = VetaArt.icon(panel, "min_Stone", 16, top + 22, 70, 4)
			local text = VetaArt.text(panel, "Capas" .. i + 1, 16, top + 112, 70, 18, C.Muted)
			table.insert(strata, { icon = icon, mark = mark, text = text })
			if i > 0 then
				block(panel, "Corte" .. i, 97, top - 1.5, 18, 3, C.Cream, 6)
			end
		end
		local vein = block(panel, "VetaRecorrida", 99, STRATA_TOP - 3, 14, 14, C.Spawn, 4, 7)
		self:tint(vein, 0)
		local shine = block(vein, "Brillo", 2, 3, 4, 0, Color3.new(1, 1, 1), 5, 2)
		shine.Size = UDim2.new(0, 4, 1, -8)
		shine.BackgroundTransparency = 0.45
		local marker = frame(panel, "Marcador", 230, 1)
		marker.ZIndex = 7
		VetaArt.sprite(marker, "Marcador", 0, 0, 7)
		local markerText = VetaArt.text(marker, "Texto", 134, -1, 90, 21, C.Ink)
		markerText.ZIndex = 8
		local shownPit: number? = nil

		setShaft = function(place: Place)
			local pit = place.pit
			local def = if pit then Config.Pits[pit] else nil
			self.shaftWanted = def ~= nil and #def.ores > 0
			panel.Visible = self.shaftWanted and self.shaftFits
			if not def or not self.shaftWanted then
				return
			end
			local layers = Config.Pit.Layers
			local layer = math.clamp(place.layer, 0, layers)
			local current = 0
			for i, part in strata do
				local ore = def.ores[i]
				if ore then
					local sprite = VetaArt.oreSprite(ore)
					if sprite and shownPit ~= pit then
						VetaArt.setSprite(part.icon, sprite)
					end
					part.text.Text = string.format("%d–%d", ore.firstLayer, ore.lastLayer)
					if layer >= ore.firstLayer and layer <= ore.lastLayer then
						current = i
					end
					local reached = layer >= ore.firstLayer
					part.icon.ImageTransparency = if reached then 0 else 0.5
				end
			end
			for i, part in strata do
				part.mark.Visible = i == current
				part.text.TextColor3 = if i == current then C.Cream else C.Muted
			end
			local y = STRATA_TOP + STRATA_H * 3 * layer / layers
			local fill = UDim2.fromOffset(14, math.max(14, y - STRATA_TOP + 3))
			local at = UDim2.fromOffset(0, y)
			markerText.Text = if place.layer > layers then "Fondo" elseif layer < 1 then "Arriba" else string.format("Capa %d", layer)
			if shownPit == pit then
				VetaArt.tween(vein, "layer", MOVE, { Size = fill })
				VetaArt.tween(marker, "layer", MOVE, { Position = at })
				if current ~= self.stratum and current > 0 then
					VetaArt.pulse(strata[current].icon, 1.2) -- cambio de mineral: un solo latido
				end
			else
				vein.Size = fill
				marker.Position = at
			end
			self.stratum = current
			shownPit = pit
		end
	end
	self.shaft = shaft

	self.cover = function()
		local place: Place? = self.place
		local inPit = place ~= nil and place.pit ~= nil and Config.Pits[place.pit] ~= nil
		money.Visible = covered ~= "Dinero"
		bag.Visible = covered ~= "Mochila"
		crystals.Visible = covered ~= "Cristales"
		spawnSign.Visible = covered == nil and not inPit
		pitSign.Visible = covered == nil and inPit and not signGone
	end
	current = self

	self.setPlace = function(place: Place)
		local old = self.place
		self.place = place
		local pit = place.pit
		local def = if pit then Config.Pits[pit] else nil
		self.cover()
		if def and pit then
			title.Text = def.name
			local ore = Formulas.oreForLayer(pit, math.clamp(place.layer, 1, Config.Pit.Layers))
			local where = if place.layer < 1
				then "Superficie"
				elseif place.layer > Config.Pit.Layers then "Sala del fondo"
				else string.format("Capa %d · %s", place.layer, if ore then ore.name else "")
			detail.Text = if m then where else string.format("Pozo %d · %s", pit, where)
			if oreIcon then
				local sprite = if ore then VetaArt.oreSprite(ore) else nil
				oreIcon.Visible = sprite ~= nil
				if sprite then
					VetaArt.setSprite(oreIcon, sprite)
				end
			end
			for i, bar in bars do
				local part = def.ores[i]
				local f = if part then math.clamp((place.layer - part.firstLayer + 1) / (part.lastLayer - part.firstLayer + 1), 0, 1) else 0
				bar.Visible = f > 0
				VetaArt.tween(bar, "layer", MOVE, { Size = UDim2.fromOffset(48 * f, 5) })
			end
		end
		setShaft(place)
		if not old or old.pit ~= pit then
			self:setAccent(VetaArt.accent(pit), old ~= nil)
		end
		if def and (not old or old.pit ~= pit) then
			showPitSign()
			self.cover()
		end
	end
	return self
end

-- Registra una pieza que toma el color del pozo.
function HudView.tint(self: any, object: any, lighten: number)
	local property = if object:IsA("ImageLabel") then "ImageColor3" elseif object:IsA("TextLabel") then "TextColor3" else "BackgroundColor3"
	table.insert(self.tints, { image = object, property = property, lighten = lighten })
end

-- Cristales que brotan del borde de una piedra; (x, y) es su base.
function HudView.growth(self: any, parent: Instance, x: number, y: number, size: number)
	local holder = frame(parent, "Cristales", 0, 0)
	holder.Position = UDim2.fromOffset(x, y)
	holder.ZIndex = 1
	local scale = Instance.new("UIScale")
	scale.Scale = size
	scale:SetAttribute("Talla", size)
	scale.Parent = holder
	self:tint(VetaArt.sprite(holder, "Brote", 0, 0, 1), 0)
	VetaArt.sprite(holder, "BroteTinta", 0, 0, 1)
	table.insert(self.growths, scale)
end

function HudView.setAccent(self: any, color: Color3, animate: boolean)
	for _, tint in self.tints do
		local goal = VetaArt.lighten(color, tint.lighten)
		if animate then
			VetaArt.tween(tint.image, "accent", TINT, { [tint.property] = goal })
		else
			tint.image[tint.property] = goal
		end
	end
	if animate and not VetaArt.reducedMotion() then
		-- Al llegar a otro lugar, los cristales brotan de nuevo.
		for _, scale in self.growths do
			local size = scale:GetAttribute("Talla")
			scale.Scale = size * 0.2
			VetaArt.tween(scale, "sprout", SPROUT, { Scale = size })
		end
	end
end

-- bottom: px donde acaba el sitio del medidor (el borde o el chat). Se encoge y, si ni así se leería, se esconde:
-- la capa sigue en el letrero de ubicación.
function HudView.fitShaft(self: any, bottom: number, scale: number)
	local shaft, fit = self.shaft, self.shaftFit
	if shaft and fit then
		local free = bottom / scale - shaft.Position.Y.Offset - 12
		fit.Scale = math.clamp(free / SHAFT_H, MIN_FIT, 1)
		self.shaftFits = free / SHAFT_H >= MIN_FIT
		shaft.Visible = self.shaftWanted and self.shaftFits
	end
end

function HudView.render(self: any, state: State)
	self.setMoney(state.money)
	self.setCrystals(state.crystals)
	self.setBag(state.used, state.capacity)
	self.setPlace(state.place)
end

-- Al vender: unas monedas vuelan de la mochila al dinero.
function HudView.flyCoins(self: any)
	if VetaArt.reducedMotion() then
		return
	end
	local scale = self.root:FindFirstChildOfClass("UIScale").Scale
	local origin = self.root.AbsolutePosition
	local function centre(object: GuiObject): UDim2
		local p = (object.AbsolutePosition + object.AbsoluteSize / 2 - origin) / scale
		return UDim2.fromOffset(p.X, p.Y)
	end
	local from, to = centre(self.bagIcon), centre(self.money)
	local size = if self.compact then 22 else 40
	for i = 1, 5 do
		task.delay((i - 1) * 0.06, function()
			if not self.root.Parent then
				return
			end
			local coin = VetaArt.icon(self.root, "ico_money", 0, 0, size, 20)
			coin.AnchorPoint = Vector2.new(0.5, 0.5)
			coin.Position = from
			VetaArt.tween(coin, "fly", FLY, { Position = to })
			task.delay(FLY.Time, coin.Destroy, coin)
		end)
	end
end

function HudView.destroy(self: any)
	if current == self then
		current = nil
	end
	self.root:Destroy()
end

-- Aviso central: una piedra que se ensancha con el texto. Devuelve la función que lo muestra y la que lo esconde.
function HudView.notice(parent: Instance, metrics: HudScreen.Metrics): ((string, string, boolean) -> (), () -> (), Frame)
	local m = metrics.compact
	local q = if m then "M" else ""
	local size = if m then 15 else 25
	local panel = Instance.new("Frame")
	panel.Name = "Aviso"
	panel.BackgroundTransparency = 1
	panel.Visible = false
	local scale = Instance.new("UIScale")
	scale.Scale = metrics.scale
	scale.Parent = panel
	local back = VetaArt.sprite(panel, "Aviso" .. q, 0, 0, 1)
	back.Name = "Fondo"
	back.Position = UDim2.fromOffset(-4, -4)
	back.Size = UDim2.new(1, 8, 1, 8)
	local iconSize = if m then 36 else 60
	local icon = VetaArt.icon(panel, "ico_backpack", 0, 0, iconSize, 3)
	icon.Name = "Icono"
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, if m then 12 else 22, 0.5, if m then -1 else -3)
	local text = VetaArt.text(panel, "Texto", 0, 0, 0, size, VetaArt.Color.Cream)
	local left, right = if m then 52 else 90, if m then 16 else 28
	text.Position = UDim2.fromOffset(left, if m then 7 else 10)
	text.Size = UDim2.new(1, -left - right, 1, if m then -16 else -26)
	text.TextWrapped = true
	panel.Parent = parent

	local function show(message: string, iconName: string, alert: boolean)
		VetaArt.setSprite(back, (if alert then "Alerta" else "Aviso") .. q)
		VetaArt.setSprite(icon, iconName)
		-- En teléfono, los avisos largos van en dos líneas.
		local letters = utf8.len(message) or #message
		local two = m and letters > 34
		local lines = if two then math.ceil(letters / 2) + 5 else letters
		local width = lines * size * 0.6 + left + right
		panel.Size = UDim2.fromOffset(
			math.clamp(width, if m then 230 else 420, if m then 400 else 980),
			if m then (if two then 54 else 42) else 68
		)
		text.Text = message
		-- Con un menú abierto, abajo, para no tapar sus tarjetas.
		panel.AnchorPoint = Vector2.new(0.5, if covered then 1 else 0)
		panel.Position = if covered then UDim2.new(0.5, 0, 1, -6) else UDim2.new(0.5, 0, 0, metrics.noticeTop)
		panel.Visible = true
		if VetaArt.reducedMotion() then
			scale.Scale = metrics.scale
		else
			scale.Scale = metrics.scale * 0.92
			VetaArt.tween(scale, "pop", POP, { Scale = metrics.scale })
		end
	end
	return show, function()
		panel.Visible = false
	end, panel
end

-- Vida del bloque apuntado (BillboardGui): nombre, cifra y barra del color del pozo.
export type Target = { gui: BillboardGui, set: (name: string, hp: number, maxHp: number, accent: Color3) -> () }
function HudView.target(): Target
	local gui = Instance.new("BillboardGui")
	gui.Name = "VidaBloque"
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local panel = frame(gui, "Panel", 236, 56)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	VetaArt.sprite(panel, "Bloque", 0, 0, 1)
	local name = VetaArt.text(panel, "Mineral", 20, 21, 106, 18, VetaArt.Color.Cream, Enum.TextXAlignment.Left)
	local hpText = VetaArt.text(panel, "Vida", 128, 21, 88, 18, VetaArt.Color.Cream, Enum.TextXAlignment.Right)
	block(panel, "Fondo", 20, 33, 196, 8, VetaArt.Color.Ink, 2)
	local bar = block(panel, "Relleno", 20, 33, 196, 8, VetaArt.Color.Spawn, 3)
	HudScreen.onChange(function(metrics)
		local s = if metrics.compact then metrics.scale * 0.64 else metrics.scale * 0.9
		scale.Scale = s
		gui.Size = UDim2.fromOffset(246 * s, 66 * s)
	end)
	return {
		gui = gui,
		set = function(oreName: string, hp: number, maxHp: number, accent: Color3)
			name.Text = oreName
			hpText.Text = Formulas.formatCount(hp) .. "/" .. Formulas.formatCount(maxHp)
			bar.BackgroundColor3 = accent
			bar.Size = UDim2.fromOffset(196 * math.clamp(hp / math.max(maxHp, 1), 0, 1), 8)
		end,
	}
end

return HudView
