--!strict
-- Lo que se ve de una pelea contra un jefe (con figuras simples: falta el arte): Brumito, las marcas en el suelo,
-- los corazones, la barra, el reloj y los avisos. El servidor decide todo; aquí solo se dibujan sus eventos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossAttacks = require(Shared.BossAttacks)
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local HudScreen = require(script.Parent.HudScreen)
local Leaderboard = require(script.Parent.Leaderboard)

local player = Players.LocalPlayer
local SPEC = BossConfig.Brumito

local WHITE = Color3.new(1, 1, 1)
local ORANGE = Color3.fromRGB(255, 120, 20)
local ICE = Color3.fromRGB(165, 210, 238)
local SAPPHIRE = Color3.fromRGB(40, 100, 200)
local DARK = Color3.fromRGB(20, 26, 44)
local HEART = Color3.fromRGB(255, 80, 95)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local SLICES = 4 -- triángulos por rebanada de la ola
local KNOCKBACK = 40

type Limb = { part: BasePart, offset: CFrame }
type Warning = { folder: Folder, startT: number, untilT: number, grow: (f: number) -> () }
type View = {
	center: Vector3,
	model: Folder,
	limbs: { Limb },
	eyes: { Limb },
	arms: { BasePart },
	yaw: number,
	fixedYaw: number?, -- cansado, dormido o vencido: no gira
	raise: number, -- giro de los brazos ahora y al que van
	raiseTo: number,
	shakeUntil: number,
	warning: Warning?,
	phase: number,
	climbing: boolean,
	startT: number?,
	said: { [string]: boolean },
	messageUntil: number,
	loop: RBXScriptConnection?,
}

local BossView = {}

local view: View? = nil

-- Pantalla provisional ------------------------------------------------------------------------------------------------

type Ui = { gui: ScreenGui, hearts: { TextLabel }, bars: { Frame }, clock: TextLabel, message: TextLabel, flash: Frame }
local ui: Ui? = nil

local function label(name: string, size: UDim2, position: UDim2, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = position
	l.Font = UiStyle.Font
	l.TextColor3 = WHITE
	l.TextScaled = true
	l.Text = ""
	UiStyle.outline(l, 2)
	l.Parent = parent
	return l
end

local function screen(): Ui
	if ui then
		return ui
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "JefeHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Size = UDim2.fromOffset(320, 92)
	panel.BackgroundTransparency = 1
	panel.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	label("Nombre", UDim2.fromOffset(150, 24), UDim2.fromOffset(0, 0), panel).Text = SPEC.name
	local clock = label("Reloj", UDim2.fromOffset(110, 24), UDim2.fromOffset(210, 0), panel)
	local bars = {}
	local n = #SPEC.phases
	for i = 1, n do
		local back = Instance.new("Frame")
		back.Size = UDim2.new(1 / n, -4, 0, 14)
		back.Position = UDim2.new((i - 1) / n, 2, 0, 28)
		back.BackgroundColor3 = DARK
		back.BorderSizePixel = 0
		back.Parent = panel
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = Color3.fromRGB(0, 225, 200)
		fill.BorderSizePixel = 0
		fill.Parent = back
		bars[i] = fill
	end
	local hearts = {}
	for i = 1, SPEC.hearts do
		local h = label("Corazon" .. i, UDim2.fromOffset(40, 40), UDim2.fromOffset(160 + (i - (SPEC.hearts + 1) / 2) * 46 - 20, 48), panel)
		h.Text = "♥"
		hearts[i] = h
	end
	local message = label("Aviso", UDim2.new(0.6, 0, 0, 40), UDim2.new(0.2, 0, 0, 0), gui)
	message.TextColor3 = Color3.fromRGB(255, 225, 110)
	local flash = Instance.new("Frame")
	flash.Name = "Golpe"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = HEART
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.ZIndex = -1
	flash.Parent = gui
	HudScreen.onChange(function(metrics)
		scale.Scale = metrics.scale
		panel.Position = UDim2.new(0.5, 0, 0, metrics.noticeTop)
		message.Position = UDim2.new(0.2, 0, 0, metrics.noticeTop + 96 * metrics.scale)
		message.Size = UDim2.new(0.6, 0, 0, 34 * metrics.scale)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
	local built: Ui = { gui = gui, hearts = hearts, bars = bars, clock = clock, message = message, flash = flash }
	ui = built
	return built
end

local function paint(phase: number, hearts: number, hits: number)
	local s = screen()
	for i, h in s.hearts do
		h.TextColor3 = if i <= hearts then HEART else DARK
	end
	for i, fill in s.bars do
		local left = if i < phase then 0 elseif i > phase then 1 else 1 - hits / SPEC.phases[phase].hits
		fill.Size = UDim2.fromScale(math.clamp(left, 0, 1), 1)
	end
end

local function say(v: View, text: string, seconds: number)
	screen().message.Text = text
	v.messageUntil = workspace:GetServerTimeNow() + seconds
end

local function sayOnce(v: View, text: string)
	if not v.said[text] then
		v.said[text] = true
		say(v, text, 2.5)
	end
end

-- Brumito -------------------------------------------------------------------------------------------------------------

local function piece(size: Vector3, color: Color3, parent: Instance, shape: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- Esfera estirada: la pieza redonda de Roblox solo hace esferas parejas.
local function egg(size: Vector3, color: Color3, parent: Instance): BasePart
	local p = piece(size, color, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function buildBoss(v: View)
	local function add(part: BasePart, offset: CFrame)
		table.insert(v.limbs, { part = part, offset = offset })
	end
	add(egg(Vector3.new(19, 24, 18), ICE, v.model), CFrame.new(0, 9, 0))
	add(egg(Vector3.new(13, 11, 12), ICE:Lerp(WHITE, 0.3), v.model), CFrame.new(0, 23, 0.5))
	for _, x in { -6, 6 } do
		local crystal = piece(Vector3.new(3, 8, 3), SAPPHIRE, v.model)
		add(crystal, CFrame.new(x, 21, -3) * CFrame.Angles(math.rad(-20), math.rad(45), math.rad(-x * 4)))
	end
	for _, x in { -2.6, 2.6 } do
		local eye = egg(Vector3.new(1.8, 2.6, 1), DARK, v.model)
		table.insert(v.eyes, { part = eye, offset = CFrame.new(x, 23.6, 6) })
	end
	for _ = 1, 2 do
		table.insert(v.arms, egg(Vector3.new(6, 15, 6), ICE:Lerp(SAPPHIRE, 0.2), v.model))
	end
end

local function eyesOpen(v: View, open: boolean)
	for _, eye in v.eyes do
		local mesh = eye.part:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale = if open then Vector3.one else Vector3.new(1, 0.15, 1)
		end
	end
end

local function pose(v: View, now: number)
	local wobble = if now < v.shakeUntil then math.sin(now * 60) * 0.5 else 0
	local breath = math.sin(now * 2) * 0.25
	local base = CFrame.new(v.center) * CFrame.Angles(0, v.yaw, 0) * CFrame.new(wobble, breath, 0)
	for _, limb in v.limbs do
		limb.part.CFrame = base * limb.offset
	end
	for _, eye in v.eyes do
		eye.part.CFrame = base * eye.offset
	end
	for i, arm in v.arms do
		local side = if i == 1 then -1 else 1
		arm.CFrame = base * CFrame.new(side * 10.5, 16, 0) * CFrame.Angles(math.rad(v.raise), 0, 0) * CFrame.new(0, -6, 0)
	end
	-- el núcleo es del servidor (hay que poder golpearlo); aquí solo sigue al cuerpo mientras gira
	for _, core in CollectionService:GetTagged("BossCore") do
		if core:IsA("BasePart") and core:GetAttribute("Owner") == player.UserId then
			core.CFrame = base * CFrame.new(0, SPEC.coreHeight, SPEC.coreRadius)
		end
	end
end

-- Marcas en el suelo --------------------------------------------------------------------------------------------------

local function flat(name: string, y: number, r: number, x: number, z: number, color: Color3, transparency: number, v: View, parent: Instance): BasePart
	local p = piece(Vector3.new(0.1, r * 2, r * 2), color, parent, Enum.PartType.Cylinder)
	p.Name = name
	p.CFrame = CFrame.new(v.center + Vector3.new(x, y, z)) * UPRIGHT
	p.Material = Enum.Material.Neon
	p.Transparency = transparency
	return p
end

-- Dos cuñas forman el triángulo con punta en el centro que mira hacia `mid` y se abre `half` radianes a cada lado.
local function triangle(v: View, parent: Instance, color: Color3, y: number, transparency: number): (mid: number, half: number, r: number) -> ()
	local halves = {}
	for i = 1, 2 do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CanTouch = false
		w.Color = color
		w.Material = Enum.Material.Neon
		w.Transparency = transparency
		w.Parent = parent
		halves[i] = w
	end
	return function(mid: number, half: number, r: number)
		local h, side = r * math.cos(half), r * math.sin(half)
		local out = Vector3.new(math.sin(mid), 0, math.cos(mid))
		local across = Vector3.new(out.Z, 0, -out.X)
		for i, w in halves do
			local up = if i == 1 then across else -across
			w.Size = Vector3.new(0.1, side, h)
			w.CFrame = CFrame.fromMatrix(v.center + Vector3.new(0, y, 0) + out * h / 2 + up * side / 2, up:Cross(out), up, out)
		end
	end
end

local function clearWarning(v: View)
	local w = v.warning
	if w then
		w.folder:Destroy()
		v.warning = nil
	end
end

local function showWarning(v: View, attack: BossAttacks.Attack, untilT: number)
	clearWarning(v)
	local folder = Instance.new("Folder")
	folder.Name = "Marcas"
	folder.Parent = v.model
	local grow: (number) -> ()
	if attack.kind ~= "Wave" then
		local fills = {}
		for _, c in attack.circles do
			flat("Borde", 0.1, c.r, c.x, c.z, WHITE, 0.1, v, folder)
			flat("Fondo", 0.16, c.r - 0.7, c.x, c.z, Color3.fromRGB(130, 60, 20), 0.2, v, folder)
			table.insert(fills, { part = flat("Relleno", 0.22, 0.1, c.x, c.z, ORANGE, 0, v, folder), r = c.r - 0.7 })
		end
		grow = function(f: number)
			for _, fill in fills do
				local d = math.max(fill.r * 2 * f, 0.1)
				fill.part.Size = Vector3.new(0.1, d, d)
			end
		end
	else
		local width = BossAttacks.wedgeWidth(SPEC)
		local half = width / SLICES / 2
		local fills = {}
		for i = 0, SPEC.waveWedges - 1 do
			local from = attack.angle + i * 2 * width
			for s = 0, SLICES - 1 do
				local mid = from + (s * 2 + 1) * half
				triangle(v, folder, Color3.fromRGB(130, 60, 20), 0.1, 0.2)(mid, half, SPEC.arenaRadius)
				table.insert(fills, { set = triangle(v, folder, ORANGE, 0.2, 0), mid = mid })
			end
			for _, a in { from, from + width } do -- bordes blancos
				local line = piece(Vector3.new(0.8, 0.1, SPEC.arenaRadius), WHITE, folder)
				line.Material = Enum.Material.Neon
				line.CFrame = CFrame.new(v.center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, SPEC.arenaRadius / 2)
			end
		end
		grow = function(f: number)
			for _, fill in fills do
				fill.set(fill.mid, half, SPEC.bodyRadius + (SPEC.arenaRadius - SPEC.bodyRadius) * f)
			end
		end
	end
	v.warning = { folder = folder, startT = untilT - SPEC.warnSeconds[attack.kind], untilT = untilT, grow = grow }
end

-- Eventos del servidor ------------------------------------------------------------------------------------------------

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function push(v: View)
	local root = rootPart()
	if not root then
		return
	end
	local away = Vector3.new(root.Position.X - v.center.X, 0, root.Position.Z - v.center.Z)
	if away.Magnitude > 0.1 then
		root.AssemblyLinearVelocity = away.Unit * KNOCKBACK + Vector3.new(0, 25, 0)
	end
	screen().flash.BackgroundTransparency = 0.55
end

local function onEvent(v: View, e: any)
	local now = workspace:GetServerTimeNow()
	v.phase = e.phase
	paint(e.phase, e.hearts, e.hits)
	if e.kind == "Wake" then
		screen().gui.Enabled = true -- en la repisa todavía no: ahí se lee el letrero del récord
		v.startT = e.untilT - SPEC.wakeSeconds
		eyesOpen(v, true)
		v.fixedYaw = nil
		v.shakeUntil = now + 0.6
	elseif e.kind == "PhaseStart" then
		v.fixedYaw = nil
		say(v, "Fase " .. e.phase, 1.2)
	elseif e.kind == "Warn" then
		v.raiseTo = -165
		showWarning(v, e.attack, e.untilT)
		sayOnce(v, "¡Esquiva!")
	elseif e.kind == "Strike" then
		clearWarning(v)
		v.raise = -20
		v.raiseTo = 0
		if e.hurt then
			push(v)
		end
	elseif e.kind == "Tired" then
		v.fixedYaw = e.yaw
		v.raiseTo = 12
		v.climbing = true
		sayOnce(v, "¡Está cansado, trepa!")
	elseif e.kind == "Recover" then
		v.fixedYaw = nil
		v.climbing = false
	elseif e.kind == "CoreHit" then
		v.shakeUntil = now + 0.2
	elseif e.kind == "PhaseDone" then
		v.climbing = false
		v.shakeUntil = now + 1.5
	elseif e.kind == "Retry" then
		say(v, "¡Otra vez! Repites la fase " .. e.phase, 2)
	elseif e.kind == "Won" then
		v.climbing = false
		v.shakeUntil = now + 0.5
		v.raiseTo = 0
		eyesOpen(v, false)
		screen().gui.Enabled = false -- el tiempo y los premios los dice el aviso normal
	end
end

local function frame(v: View, dt: number)
	local now = workspace:GetServerTimeNow()
	local root = rootPart()
	local s = screen()
	-- gira por el lado corto hacia el jugador
	local goal = v.fixedYaw
	if not goal and root then
		goal = math.atan2(root.Position.X - v.center.X, root.Position.Z - v.center.Z)
	end
	if goal then
		local d = (goal - v.yaw + math.pi) % (2 * math.pi) - math.pi
		v.yaw += d * math.min(dt * 6, 1)
	end
	v.raise += (v.raiseTo - v.raise) * math.min(dt * 7, 1)
	pose(v, now)
	local w = v.warning
	if w then
		w.grow(math.clamp((now - w.startT) / (w.untilT - w.startT), 0, 1))
	end
	if v.startT then
		s.clock.Text = Leaderboard.formatValue("Parkour", math.max((now - v.startT) * 1000, 0))
	end
	-- en la última plataforma: qué hacer
	if v.climbing and root and v.fixedYaw and BossClimb.onFinal(SPEC, v.phase, v.fixedYaw, root.Position - v.center) then
		local character = player.Character
		if character and not character:FindFirstChild("Pico") then
			say(v, "Saca tu pico", 0.3)
		else
			sayOnce(v, "¡Golpea el núcleo!")
		end
	end
	s.message.Visible = now < v.messageUntil
	s.flash.BackgroundTransparency = math.min(s.flash.BackgroundTransparency + dt * 1.5, 1)
end

local function leave()
	local v = view
	view = nil
	if v then
		if v.loop then
			v.loop:Disconnect()
		end
		v.model:Destroy()
	end
	if ui then
		ui.gui.Enabled = false
	end
end

local function enter(center: Vector3)
	leave()
	local model = Instance.new("Folder")
	model.Name = "Brumito"
	model.Parent = workspace
	local v: View = {
		center = center, model = model, limbs = {}, eyes = {}, arms = {},
		yaw = math.pi, fixedYaw = math.pi, raise = 0, raiseTo = 0, shakeUntil = 0,
		warning = nil, phase = 1, climbing = false, startT = nil,
		said = {}, messageUntil = 0, loop = nil,
	}
	buildBoss(v)
	eyesOpen(v, false)
	view = v
	local s = screen()
	s.clock.Text = ""
	s.message.Text = ""
	paint(1, SPEC.hearts, 0)
	s.gui.Enabled = false
	v.loop = RunService.RenderStepped:Connect(function(dt)
		frame(v, dt)
	end)
end

function BossView.start()
	Remotes.get("Boss").OnClientEvent:Connect(function(code: any, data: any)
		if code == "Enter" then
			enter(data.center)
		elseif code == "Leave" then
			leave()
		elseif code == "Rest" and view then -- llegó por el atajo: Brumito sigue dormido
			screen().gui.Enabled = false
		elseif code == "Event" and view then
			onEvent(view, data)
		end
	end)
end

return BossView
