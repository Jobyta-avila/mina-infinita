--!strict
-- Parkour de la sala del fondo, en el cliente: el reloj arriba al centro mientras corre un intento y el letrero
-- "Tu mejor · Récord" sobre la plataforma de inicio del propio jugador. El servidor decide todo: el reloj es solo
-- para mirar (empieza con el aviso ParkourStarted y se esconde al terminar, al reiniciar o al salir del pozo).

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.BossConfig)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)
local Leaderboard = require(script.Parent.Leaderboard)
local HudScreen = require(script.Parent.HudScreen)

local player = Players.LocalPlayer

local ParkourHud = {}

local function time(ms: number?): string
	return if ms then Leaderboard.formatValue("Parkour", ms) else "—"
end

-- Mejor tiempo propio de un pozo, del atributo Parkour o, si tiene jefe, de Boss (JSON con llaves de texto).
local function myBest(pit: number): number?
	local raw = player:GetAttribute(if BossConfig.forPit(pit) then "Boss" else "Parkour")
	if typeof(raw) ~= "string" then
		return nil
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or typeof(data) ~= "table" then
		return nil
	end
	local ms = data[tostring(pit)]
	return if typeof(ms) == "number" then ms else nil
end

-- Primer puesto de la tabla del pozo, si el servidor ya la publicó.
local function record(board: Instance?, pit: number): number?
	local raw = board and board:GetAttribute("Top_" .. BossConfig.timeMetric(pit))
	if typeof(raw) ~= "string" then
		return nil
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or typeof(data) ~= "table" or typeof(data[1]) ~= "table" then
		return nil
	end
	return tonumber(data[1].value)
end

local function startClock()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ParkourHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Debajo del aviso central, para que "¡Parkour vencido!" no lo tape.
	local panel = UiStyle.image("PanelHUD")
	panel.Name = "Reloj"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	HudScreen.onChange(function(metrics)
		panel.Position = UDim2.new(0.5, 0, 0, metrics.belowNotice)
	end)
	panel.Size = UDim2.fromScale(0.14, 0.065)
	panel.Visible = false
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(120, 34)
	limit.MaxSize = Vector2.new(220, 56)
	limit.Parent = panel
	local text = Instance.new("TextLabel")
	text.Name = "Texto"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextScaled = true
	text.Font = UiStyle.Font
	text.Text = "0:00.00"
	UiStyle.outline(text, 2)
	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MaxTextSize = 30
	textLimit.Parent = text
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = text
	text.Parent = panel
	panel.Parent = gui

	local startedAt: number? = nil
	local function hide()
		startedAt = nil
		panel.Visible = false
	end

	Remotes.get("Notify").OnClientEvent:Connect(function(code: string)
		if code == "ParkourStarted" then
			startedAt = os.clock()
			text.Text = "0:00.00"
			panel.Visible = true
		elseif code == "ParkourDone" or code == "ParkourInvalid" then
			hide()
		end
	end)
	-- "Volver al inicio" y el atajo cortan el intento sin aviso del servidor.
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local part = prompt.Parent
		if part and (CollectionService:HasTag(part, "ParkourRestart") or CollectionService:HasTag(part, "ParkourShortcut")) then
			hide()
		end
	end)
	player:GetAttributeChangedSignal("Pit"):Connect(hide) -- salió del pozo o cambió de pozo
	player.CharacterAdded:Connect(hide)

	RunService.RenderStepped:Connect(function()
		if startedAt then
			text.Text = time(math.floor((os.clock() - startedAt) * 1000))
		end
	end)
end

-- Letrero sobre la plataforma de inicio del propio jugador. El atajo lleva el dueño: su carpeta es la del jugador.
local function startSign()
	local board: Instance? = nil
	task.spawn(function()
		local spawnFolder = workspace:WaitForChild("Spawn", 30)
		board = spawnFolder and spawnFolder:WaitForChild("Leaderboards", 30)
	end)

	local current: { label: TextLabel, conn: RBXScriptConnection? }? = nil

	local function refresh()
		if not current then
			return
		end
		local pit = player:GetAttribute("Pit")
		if typeof(pit) ~= "number" or pit < 1 then
			return
		end
		current.label.Text = string.format("Tu mejor: %s · Récord: %s", time(myBest(pit)), time(record(board, pit)))
	end

	local function attach(shortcut: Instance)
		if shortcut:GetAttribute("Owner") ~= player.UserId then
			return
		end
		local folder = shortcut.Parent
		local start = folder and folder:FindFirstChild("Inicio")
		if not start or not start:IsA("BasePart") then
			return
		end
		local sign = Instance.new("BillboardGui")
		sign.Name = "LetreroParkour"
		sign.Size = UDim2.fromScale(14, 1.6) -- en studs
		sign.StudsOffsetWorldSpace = Vector3.new(0, 6 + (if start.Size.Y > 10 then start.Size.Y / 2 else 0), 0) -- la repisa del jefe es un bloque alto
		sign.MaxDistance = 80
		sign.LightInfluence = 0
		sign.AlwaysOnTop = false
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(255, 230, 140)
		label.TextScaled = true
		UiStyle.title(label, 2)
		label.Parent = sign
		sign.Adornee = start
		sign.Parent = start -- hecho en el cliente: solo lo ve este jugador, y se va con la caverna
		if current and current.conn then
			current.conn:Disconnect()
		end
		local entry = { label = label, conn = nil :: RBXScriptConnection? }
		current = entry
		entry.conn = sign.Destroying:Connect(function()
			if current == entry then
				current = nil
			end
		end)
		refresh()
	end

	CollectionService:GetInstanceAddedSignal("ParkourShortcut"):Connect(attach)
	for _, shortcut in CollectionService:GetTagged("ParkourShortcut") do
		attach(shortcut)
	end
	player:GetAttributeChangedSignal("Parkour"):Connect(refresh)
	player:GetAttributeChangedSignal("Boss"):Connect(refresh)
	player:GetAttributeChangedSignal("Pit"):Connect(refresh)
	-- El récord se lee cuando el servidor publica la tabla de cada pozo (uno cada 30 s).
	task.spawn(function()
		while true do
			task.wait(5)
			refresh()
		end
	end)
end

function ParkourHud.start()
	startClock()
	startSign()
end

return ParkourHud
