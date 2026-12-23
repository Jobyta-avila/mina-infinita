--!strict
-- Taller del Museo: galería de los 10 monumentos y ficha del elegido con su receta y el botón de depositar.
-- El dibujo está en MuseumView.luau. Solo muestra datos y pide depositar; el servidor decide qué entra
-- (Museum.deposit: de cada mineral de la receta, lo que llevas sin pasar lo que falta).

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Museum = require(Shared.Museum)
local MuseumConfig = require(Shared.MuseumConfig)
local Remotes = require(Shared.Remotes)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local MuseumHall = require(script.Parent.MuseumHall)
local MuseumView = require(script.Parent.MuseumView)
local VetaArt = require(script.Parent.VetaArt)

local player = Players.LocalPlayer
local CLOSE_DISTANCE = 16
local ANSWER_TIMEOUT = 1.5 -- si el servidor no contesta, el botón vuelve a servir
local WORKSHOP_TAG = "MuseumWorkshop"

local ores: { [string]: Config.Ore } = {}
for _, pit in Config.Pits do
	for _, ore in pit.ores do
		ores[ore.id] = ore
	end
end

-- Los minerales muy oscuros (Sombrita, Meteorito…) se aclaran para que su barra se vea sobre la piedra.
local function barColor(color: Color3): Color3
	local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return if light < 0.32 then VetaArt.lighten(color, 0.42) else color
end

local function readBag(): { [string]: number }
	local raw = player:GetAttribute("Bag")
	if typeof(raw) ~= "string" then
		return {}
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and typeof(data) == "table" then data else {}
end

local MuseumWorkshop = {}

-- Lo que enseña el menú: progreso de cada monumento (`museum`), lo que llevas (`bag`) y la mochila.
-- `add` es lo mismo que movería Museum.deposit.
function MuseumWorkshop.read(museum: { [string]: { [string]: number } }, bag: { [string]: number }, used: number, capacity: number): MuseumView.Data
	local monuments: { MuseumView.Monument } = {}
	local count = 0
	for _, mon in MuseumConfig.Monuments do
		local progress = museum[mon.id] or {}
		local list: { MuseumView.Ore } = {}
		local moves = 0
		for _, ing in mon.recipe do
			local ore = ores[ing.ore]
			local have = math.min(progress[ing.ore] or 0, ing.amount)
			local carry = math.max(0, math.floor(tonumber(bag[ing.ore]) or 0))
			local add = math.max(0, math.min(carry, ing.amount - have))
			moves += add
			table.insert(list, {
				id = ing.ore,
				name = if ore then ore.name else ing.ore,
				sprite = if ore then VetaArt.oreSprite(ore) else nil,
				color = barColor(if ore then ore.color else Color3.new(0.6, 0.6, 0.6)),
				have = have,
				need = ing.amount,
				add = add,
				carry = carry,
			})
		end
		local done = Museum.isDone(progress, mon)
		if done then
			count += 1
		end
		monuments[mon.pit] = {
			id = mon.id,
			pit = mon.pit,
			name = mon.name,
			place = Config.Pits[mon.pit].name,
			color = VetaArt.accent(mon.pit),
			ores = list,
			moves = moves,
			ratio = Museum.percent(progress, mon),
			done = done,
		}
	end
	return { used = used, capacity = capacity, count = count, monuments = monuments }
end

function MuseumWorkshop.start()
	local Deposit = Remotes.get("DepositMuseum")

	local gui = Instance.new("ScreenGui")
	gui.Name = "TallerMuseo"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- por delante del botón de saltar del teléfono; los avisos van en 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local view: any = nil
	local openedAt: BasePart? = nil
	local asked = 0 -- número de la última petición
	local before: MuseumView.Data? = nil -- datos al pedir el depósito, para saber qué entró
	local builtFor = Vector2.zero

	local function read(): MuseumView.Data
		return MuseumWorkshop.read(
			MuseumHall.read(),
			readBag(),
			player:GetAttribute("BackpackUsed") or 0,
			player:GetAttribute("BackpackCapacity") or 0
		)
	end

	local function refresh(animate: boolean?)
		if view then
			view:render(read(), animate)
		end
	end

	local function answered()
		before = nil
		if view then
			view:setWaiting(nil)
		end
	end

	local function closeMenu()
		answered()
		local old = view
		openedAt, view = nil, nil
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

	local function press(id: string)
		if not view or view.waiting then
			return
		end
		local pit = tonumber(string.match(id, "^mon%-(%d+)$"))
		if pit then
			if pit ~= view.mon then
				view.pick = pit
				refresh()
				view:select(pit)
			end
			return
		end
		if id ~= "deposit" then
			return
		end
		local kind = view:kind("deposit")
		if kind == "Gris" then
			view:refuse("deposit", false)
		elseif kind == "Oro" then
			local data = read()
			local mon = MuseumView.shown(data, view.pick)
			asked += 1
			local mine, owner = asked, view
			before = data
			view.pick = mon.pit -- la ficha se queda en este monumento aunque se termine
			view:setWaiting("deposit")
			Deposit:FireServer(mon.id)
			task.delay(ANSWER_TIMEOUT, function()
				if mine == asked and view == owner and view and view.waiting then
					answered()
					refresh()
				end
			end)
		end
	end

	local function build()
		builtFor = gui.AbsoluteSize
		view = MuseumView.new(gui, read(), { press = press, close = closeMenu })
		refresh()
	end
	local function open(part: BasePart)
		openedAt = part
		if view then
			return
		end
		gui.Enabled = true
		HudView.setCovered("Mochila", closeMenu)
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus()
		end
	end

	-- Llegó el progreso nuevo: si es la respuesta al depósito, los minerales vuelan a sus barras.
	local function museumChanged()
		if not view then
			return
		end
		local old = before
		if not old or not view.waiting then
			refresh()
			return
		end
		answered()
		local data = read()
		local pit = view.mon
		local was, now = old.monuments[pit], data.monuments[pit]
		local moved = {}
		for k, ore in now.ores do
			moved[k] = math.max(0, ore.have - was.ores[k].have)
		end
		view:render(data, true)
		view:deposited(moved)
		if now.done and not was.done then
			view:completed(pit)
		end
	end

	-- El servidor contesta "NothingToDeposit" si no entró nada.
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string)
		if view and code == "NothingToDeposit" and view.waiting then
			answered()
			refresh()
			view:refuse("deposit", false)
		end
	end)

	-- Mochila y museo llegan como atributos; se redibuja una vez por tanda.
	local queued = false
	local museumQueued = false
	local function schedule()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if museumQueued then
				museumQueued = false
				museumChanged()
			else
				refresh()
			end
		end)
	end
	player:GetAttributeChangedSignal("Museum"):Connect(function()
		museumQueued = true
		schedule()
	end)
	for _, name in { "Bag", "BackpackUsed", "BackpackCapacity" } do
		player:GetAttributeChangedSignal(name):Connect(schedule)
	end

	-- Al girar el teléfono o cambiar el tamaño de la ventana, el menú se rehace con el mismo monumento.
	local function rebuild()
		if view then
			local focused = GuiService.SelectedObject ~= nil
			local pick = view.pick
			answered()
			view:destroy()
			build()
			view.pick = pick
			refresh()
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

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local part = prompt.Parent
		if part and part:IsA("BasePart") and CollectionService:HasTag(part, WORKSHOP_TAG) then
			open(part)
		end
	end)

	-- Se cierra solo al alejarse del taller.
	RunService.Heartbeat:Connect(function()
		local at = openedAt
		if not at then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - at.Position).Magnitude > CLOSE_DISTANCE then
			closeMenu()
		end
	end)
end

return MuseumWorkshop
