--!strict
-- Recompensa diaria (ver "Diseño técnico - Recompensa diaria"): botón lateral "Diario" con "!" mientras haya premio
-- y una ventana con los 7 días de la racha. Se abre sola al entrar si hay premio. El servidor decide el reclamo.
-- El dibujo está en DailyView.luau; aquí quedan las reglas de siempre (DailyReward con el reloj del servidor),
-- el pedido al servidor y su respuesta.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DailyReward = require(Shared.DailyReward)
local Remotes = require(Shared.Remotes)
local AccessButton = require(script.Parent.AccessButton)
local DailyView = require(script.Parent.DailyView)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)

local player = Players.LocalPlayer
local AUTO_OPEN_DELAY = 4 -- segundos tras entrar antes de abrir la ventana sola
local AUTO_OPEN_AFTER_MENU = 1.5 -- si había otro menú abierto, respiro tras cerrarlo
local ANSWER_TIMEOUT = 6 -- si el servidor no contesta, el botón vuelve a Reclamar
local ICONS = { "dia_poco", "dia_poco", "dia_medio", "dia_medio", "dia_mucho", "dia_mucho", "dia_geoda" }

export type Status = {
	last: number?, -- DailyLast (día UTC del último reclamo, 0 = nunca); nil = el perfil no llegó
	streak: number?, -- DailyStreak
	now: number, -- segundos Unix del servidor
	crystals: number,
}

local DailyPanel = {}

-- "6 h 12 min", "12 min" o "menos de 1 min".
function DailyPanel.timeLeft(seconds: number): string
	local minutes = math.floor(math.max(0, seconds) / 60)
	if minutes < 1 then
		return "menos de 1 min"
	elseif minutes < 60 then
		return string.format("%d min", minutes)
	end
	return string.format("%d h %d min", minutes // 60, minutes % 60)
end

-- Lo mismo que decidía la ventana anterior: hasta el día ya cobrado, "Reclamado"; el que toca hoy, brilla.
function DailyPanel.read(s: Status): DailyView.Data
	local today = DailyReward.dayOf(s.now)
	local ready = typeof(s.last) == "number" and typeof(s.streak) == "number"
	local last: number = if ready then s.last :: number else 0
	local streak: number = if ready then s.streak :: number else 0
	local nextDay = if ready then DailyReward.nextDay(last, streak, today) else nil
	local claimedUpTo = if nextDay then nextDay - 1 else streak
	local tomorrow = if ready and not nextDay then streak % #DailyReward.Rewards + 1 else nil
	local days: { DailyView.Day } = {}
	for day = 1, #DailyReward.Rewards do
		table.insert(days, {
			day = day,
			amount = DailyReward.reward(day),
			icon = ICONS[day] or "dia_geoda",
			state = if day == nextDay then "today" elseif day <= claimedUpTo then "done" else "future",
			isToday = day == nextDay or (ready and not nextDay and day == streak),
			isTomorrow = day == tomorrow and day > claimedUpTo, -- tras el día 7, el 1 cobrado no dice "Mañana"
		})
	end
	return {
		ready = ready,
		days = days,
		next = nextDay,
		streak = streak,
		tomorrow = tomorrow,
		lost = nextDay == 1 and streak >= 1 and last > 0 and last < today - 1,
		left = DailyPanel.timeLeft((today + 1) * DailyReward.DaySeconds - s.now),
		crystals = s.crystals,
	}
end

function DailyPanel.start()
	local SideMenu = require(script.Parent.SideMenu) -- aquí: al cargarse arma el panel del jugador (las pruebas leen DailyPanel.read en el servidor)
	local ClaimDaily = Remotes.get("ClaimDaily")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Diario"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- por delante del botón de saltar del teléfono; los avisos van en 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón del HUD (regalo); insignia "!" si hay premio. SideMenu lo coloca.
	local openButton = AccessButton.new("Btn_Diario", "ico_daily", "Diario")
	local dot = AccessButton.badge(openButton)
	SideMenu.add(openButton, 3)

	local function read(): DailyView.Data
		local last, streak = player:GetAttribute("DailyLast"), player:GetAttribute("DailyStreak")
		return DailyPanel.read({
			last = if typeof(last) == "number" then last else nil,
			streak = if typeof(streak) == "number" then streak else nil,
			now = workspace:GetServerTimeNow(),
			crystals = player:GetAttribute("Crystals") or 0,
		})
	end

	local view: any = nil
	local builtFor = Vector2.zero
	local asked = 0

	local function refresh()
		local data = read()
		dot.Visible = data.next ~= nil
		if view then
			view:render(data)
		end
	end

	local function closeMenu()
		local old = view
		view = nil
		if not old then
			return
		end
		HudView.setCovered(nil)
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		old:close(function()
			if not view then
				gui.Enabled = false
			end
		end)
	end

	-- Deja de esperar al servidor.
	local function answered()
		if view then
			view:setWaiting(nil)
			view:holdCrystals(false)
		end
	end

	local function press(id: string)
		if id ~= "claim" or not view or view.waiting then
			return
		end
		local data = read()
		if not data.next then
			view:refuse("claim", false)
			return
		end
		asked += 1
		local mine, owner = asked, view
		view:setWaiting("claim")
		view:holdCrystals(true)
		refresh()
		ClaimDaily:FireServer()
		task.delay(ANSWER_TIMEOUT, function()
			if mine == asked and view == owner and view.waiting then
				answered()
				refresh()
			end
		end)
	end

	local function build()
		builtFor = gui.AbsoluteSize
		view = DailyView.new(gui, read(), { press = press, close = closeMenu })
		refresh()
	end

	local function open()
		if view then
			return
		end
		gui.Enabled = true
		HudView.setCovered("Cristales")
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus()
		end
	end

	openButton.Activated:Connect(function()
		if view then
			closeMenu()
		else
			open()
		end
	end)

	-- La respuesta del servidor: el premio (con su día) o por qué no.
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string, detail: any)
		if not view or not view.waiting then
			return
		end
		if code == "DailyReward" and typeof(detail) == "number" then
			local owner = view
			owner:setWaiting(nil)
			refresh()
			owner:claimed(detail, function()
				owner:holdCrystals(false)
				if view == owner then
					refresh()
				end
			end)
		elseif code == "DailyClaimed" or code == "Loading" then
			answered()
			refresh()
			view:refuse("claim", false)
		end
	end)

	-- Racha, último reclamo y Cristales llegan como atributos; se redibuja una vez por tanda.
	local queued = false
	player.AttributeChanged:Connect(function(name)
		if queued or not (name == "DailyLast" or name == "DailyStreak" or name == "Crystals") then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			refresh()
		end)
	end)

	-- Al girar el teléfono o cambiar el tamaño de la ventana, el menú se rehace.
	local function rebuild()
		if view and not view.waiting then
			local focused = GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(gui)
			view:destroy()
			build()
			if focused then
				view:focus()
			end
		end
	end
	HudScreen.onChange(rebuild)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.AbsoluteSize ~= builtFor then
			rebuild()
		end
	end)

	UserInputService.InputBegan:Connect(function(input)
		if view and input.KeyCode == Enum.KeyCode.ButtonB then
			closeMenu()
		end
	end)

	refresh()
	-- El día puede cambiar con el jugador conectado: se revisa cada 30 s (también el "Vuelve en").
	-- Al entrar, si hay premio, se abre sola.
	task.spawn(function()
		task.wait(AUTO_OPEN_DELAY)
		-- Si el jugador ya abrió otro menú, espera a que lo cierre (la ventana quedaba debajo y se tragaba los clics).
		if HudView.covered() ~= nil then
			repeat
				task.wait(0.5)
			until HudView.covered() == nil
			task.wait(AUTO_OPEN_AFTER_MENU)
		end
		if read().next and HudView.covered() == nil then
			open()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(30)
			refresh()
		end
	end)
end

return DailyPanel
