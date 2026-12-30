--!strict
-- Letrero de los eventos en la mina: cuál viene o cuál está pasando, qué hacer, cuántos van y el tiempo que queda.
-- Va a la derecha del cartel del pozo en computadora y debajo en teléfono. Qué dice lo decide MineEvents.sign.
-- El diseño aprobado está en assets/ui/propuestas-eventos (las medidas son las de ese dibujo).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MineEvents = require(ReplicatedStorage:WaitForChild("Shared").MineEvents)
local EventState = require(script.Parent.EventState)
local HudScreen = require(script.Parent.HudScreen)
local VetaArt = require(script.Parent.VetaArt)
local VetaWindow = require(script.Parent.VetaWindow)

local EventSign = {}

local CHECK = 0.1 -- segundos entre miradas
local DONE_SECONDS = 4 -- lo que se queda "¡Completo!"
local HURRY = Color3.fromHex("F58D92")
local POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

-- Medidas del dibujo. pad: del texto a la orilla derecha; count: ancho reservado para "12 / 12".
local PC = { w = 390, h = 84, hexX = 46, hexR = 40, x = 92, pad = 18, count = 84, name = { 24, 26 }, right = 25, text = { 49, 17.5 }, bar = { 63, 9 } }
local PHONE = { w = 226, h = 46, hexX = 24, hexR = 21, x = 47, pad = 9, count = 50, name = { 13, 15 }, right = 15, text = { 28, 11.5 }, bar = { 36, 5 } }

-- Dónde va, en medidas de diseño: a la derecha del cartel (470 de ancho) si cabe; si no, centrado debajo.
-- Devuelve también si queda donde salen los avisos.
function EventSign.place(screenW: number, metrics: HudScreen.Metrics): (UDim2, boolean)
	if metrics.compact then
		return UDim2.new(0.5, HudScreen.signShift(metrics), 0, if metrics.stacked then 122 else 62), true
	end
	local top = 16 + (if metrics.tenFoot then 34 else 0)
	if screenW / metrics.scale / 2 >= 254 + PC.w + 12 then
		return UDim2.new(0.5, 254 + PC.w / 2, 0, top), false
	end
	return UDim2.new(0.5, 0, 0, top + 90), true
end

local function bar(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3, z: number): Frame
	local f = VetaWindow.frame(parent, name, x, y, w, h, z)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	return f
end

function EventSign.mount(root: Frame, metrics: HudScreen.Metrics)
	local C = VetaArt.Color
	local m = metrics.compact
	local d = if m then PHONE else PC
	local panel = VetaWindow.frame(root, "EventoMina", 0, 0, d.w, d.h, 1)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	VetaWindow.stretch(panel, "Tarjeta" .. (if m then "M" else ""), 0, 0, d.w, d.h, 4, 1)
	local hex = VetaWindow.makeHex(panel, "ev_temblor", d.hexX, d.h / 2, d.hexR, C.Money, m)
	-- El HUD ordena las capas de todo junto: el dibujo tiene que ir por encima de la piedra.
	for _, part in panel.Emblema:GetDescendants() do
		if part:IsA("GuiObject") then
			part.ZIndex += 1
		end
	end
	local inner = d.w - d.pad - d.x
	local title = VetaArt.text(panel, "Nombre", d.x, d.name[1], inner - d.count, d.name[2], C.Cream, LEFT)
	local right = VetaArt.text(panel, "Cuenta", d.w - d.pad - d.count, d.name[1], d.count, d.right, C.Money, RIGHT)
	local text = VetaArt.text(panel, "Texto", d.x, d.text[1], inner, d.text[2], C.Muted, LEFT)
	local back = bar(panel, "Tiempo", d.x, d.bar[1], inner, d.bar[2], Color3.fromHex("1C1728"), 3)
	local fill = bar(back, "Relleno", 0, 0, inner, d.bar[2], C.Money, 4)

	local HudView = require(script.Parent.HudView) -- aquí: HudView es quien llama a esta función
	local busy = false -- va donde salen los avisos: mientras haya uno, se esconde
	local function place()
		local position
		position, busy = EventSign.place(root.AbsoluteSize.X, metrics)
		panel.Position = position
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function noticeUp(): boolean
		local notices = gui:FindFirstChild("HudAvisos")
		local notice = notices and notices:FindFirstChild("Aviso")
		return notice ~= nil and notice:IsA("GuiObject") and notice.Visible
	end

	local drawnKind, drawnDuring, drawnRight = "", false, ""
	local doneId, doneAt = -1, 0
	local function refresh()
		local event = EventState.event()
		local sign = MineEvents.sign(event, EventState.view())
		if event and sign and sign.done then
			if doneId ~= event.id then
				doneId, doneAt = event.id, os.clock()
			end
			if os.clock() - doneAt > DONE_SECONDS then
				sign = nil
			end
		end
		if not event or not sign or HudView.covered() ~= nil or (busy and noticeUp()) then
			panel.Visible = false
			return
		end
		local color = EventState.Color[event.kind]
		if drawnKind ~= event.kind then
			drawnKind = event.kind
			VetaArt.setSprite(hex.icon, EventState.Icon[event.kind])
			hex.ring.ImageColor3 = color
		end
		title.Text, text.Text, right.Text = sign.title, sign.text, sign.right
		right.TextColor3 = if sign.during then VetaArt.lighten(color, 0.45) else C.Money
		fill.BackgroundColor3 = if not sign.during then C.Money elseif sign.hurry then HURRY else color
		fill.Size = UDim2.fromOffset(math.max(d.bar[2], inner * math.clamp(sign.fraction, 0, 1)), d.bar[2])
		if not panel.Visible then
			panel.Visible = true
			scale.Scale = if VetaArt.reducedMotion() then 1 else 0.85
			VetaArt.tween(scale, "pop", POP, { Scale = 1 })
		elseif sign.during and (not drawnDuring or drawnRight ~= sign.right) and not VetaArt.reducedMotion() then
			-- Empieza, o se rompió uno más: un latido.
			scale.Scale = if drawnDuring then 1.04 else 1.1
			VetaArt.tween(scale, "pop", POP, { Scale = 1 })
		end
		drawnDuring, drawnRight = sign.during, sign.right
	end
	local elapsed = CHECK
	local connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= CHECK then
			elapsed = 0
			refresh()
		end
	end)
	root.Destroying:Once(function()
		connection:Disconnect()
	end)
end

return EventSign
