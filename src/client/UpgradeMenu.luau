--!strict
-- Menú del stand de mejoras. Solo muestra precios; la compra la valida el servidor. El dibujo está en UpgradeView.luau.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local UpgradeView = require(script.Parent.UpgradeView)

local player = Players.LocalPlayer

local CLOSE_DISTANCE = 16
local ANSWER_TIMEOUT = 1.5 -- si el servidor no contesta, los botones vuelven a servir

-- Sonido de forja al comprar una mejora ("Metal Impact Sledge Hammer Hits On 5 Ft I-Beam 14", Pro Sound Effects).
local UPGRADE_SOUND_ID = "rbxassetid://9125672731"

local UpgradeMenu = {}

-- Lo que enseña el menú, a partir de los atributos del jugador (`get`) y el pozo elegido para regenerar.
function UpgradeMenu.read(get: (string) -> any, pit: number): UpgradeView.Data
	local money = get("Money") or 0
	local stats: { [string]: UpgradeView.Stat } = {}
	for _, stat in UpgradeView.Stats do
		local level = get("Level_" .. stat.id) or 0
		local current = Formulas.statValue(stat.id, level)
		local nextValue = Formulas.statValue(stat.id, level + 1)
		if stat.id == "Power" then
			-- El Poder se muestra con el multiplicador del pico, la mejora permanente Fuerza y el ritmo (igual que el servidor).
			local mult = Formulas.tierPowerMult(get("Tier") or 1)
				* Formulas.perkEffect("Fuerza", get("Perk_Fuerza") or 0)
				* Config.MiningSpeed
			current *= mult
			nextValue *= mult
		elseif stat.id == "Value" then
			-- El Valor se muestra con Ojo de tasador.
			local mult = Formulas.perkEffect("Tasador", get("Perk_Tasador") or 0)
			current *= mult
			nextValue *= mult
		elseif stat.id == "Capacity" then
			-- La Capacidad se muestra con la Mochila de cristal (redondeada como en el servidor).
			local mult = Formulas.perkEffect("Mochila", get("Perk_Mochila") or 0)
			current = math.floor(current * mult + 1e-9)
			nextValue = math.floor(nextValue * mult + 1e-9)
		end
		local count, total = Formulas.maxAffordable(stat.id, level, money)
		stats[stat.id] = {
			level = level,
			now = Formulas.formatStat(stat.id, current),
			next = if nextValue == current then nil else Formulas.formatStat(stat.id, nextValue),
			cost = Formulas.upgradeCost(level),
			maxCount = count,
			maxTotal = total,
		}
	end
	-- El pico se gana en el cofre del fondo, no se compra.
	local tier = get("Tier") or 1
	local tierDef, nextDef, chestPit = Config.Tiers[tier], Config.Tiers[tier + 1], Formulas.chestPitFor(tier + 1)
	return {
		money = money,
		stats = stats,
		tier = tier,
		tierName = tierDef.name,
		tierMult = Formulas.formatMult(tierDef.powerMult),
		nextPick = if nextDef and chestPit
			then { name = nextDef.name, mult = Formulas.formatMult(nextDef.powerMult), pit = chestPit }
			else nil,
		lampOwned = get("HasLamp") == true,
		lampPrice = Config.Lamp.Price,
		pit = pit,
		regenCost = Formulas.regenCost(pit) or 0,
	}
end

-- Respuestas del servidor a lo que se pide desde aquí.
local ANSWERS = {
	Upgraded = true,
	LampBought = true,
	PitRegenerated = true,
	NotEnoughMoney = true,
	MaxLevel = true,
	AlreadyOwned = true,
	Rejected = true,
	Busy = true,
	Loading = true,
}

function UpgradeMenu.start()
	local BuyUpgrade = Remotes.get("BuyUpgrade")
	local BuyLamp = Remotes.get("BuyLamp")
	local RegenPit = Remotes.get("RegenPit")

	local upgradeSound = Instance.new("Sound")
	upgradeSound.Name = "Mejora"
	upgradeSound.SoundId = UPGRADE_SOUND_ID
	upgradeSound.Volume = 0.6
	upgradeSound.Parent = SoundService

	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuMejoras"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- por delante del botón de saltar del teléfono; los avisos van en 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local view: any = nil
	local openedAt: BasePart? = nil
	local regenPit = 1
	local asked = 0 -- número de la última petición
	local levelBefore = 0
	local builtFor = Vector2.zero

	local function get(name: string): any
		return player:GetAttribute(name)
	end
	local function refresh()
		if view then
			regenPit = math.clamp(regenPit, 1, get("UnlockedPit") or 1)
			view:render(UpgradeMenu.read(get, regenPit))
		end
	end

	local function closeMenu()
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

	-- Pide algo al servidor; hasta que conteste, el menú no manda otra petición.
	local function ask(id: string, send: () -> ())
		asked += 1
		local mine = asked
		view:setWaiting(id)
		send()
		task.delay(ANSWER_TIMEOUT, function()
			if mine == asked and view then
				view:setWaiting(nil)
			end
		end)
	end

	local function press(id: string)
		if not view or view.waiting then
			return
		end
		if id == "pit" then
			-- "Pozo N" va pasando por los desbloqueados.
			regenPit = if regenPit >= (get("UnlockedPit") or 1) then 1 else regenPit + 1
			refresh()
			return
		end
		local kind = view:kind(id)
		if kind == "Gris" then
			view:refuse(id, true)
			return
		elseif kind == "Hecho" then
			return
		end
		if id == "lamp" then
			ask(id, function()
				BuyLamp:FireServer()
			end)
		elseif id == "regen" then
			ask(id, function()
				RegenPit:FireServer(regenPit)
			end)
		else
			local action, stat = string.match(id, "^(%a+)-(%a+)$")
			levelBefore = get("Level_" .. tostring(stat)) or 0
			ask(id, function()
				if action == "max" then
					BuyUpgrade:FireServer(stat, true) -- compra max: el servidor recalcula con el dinero real
				else
					BuyUpgrade:FireServer(stat)
				end
			end)
		end
	end

	local function build()
		builtFor = gui.AbsoluteSize
		view = UpgradeView.new(gui, { press = press, close = closeMenu })
		refresh()
	end
	local function open(stand: BasePart)
		openedAt = stand
		if view then
			return
		end
		gui.Enabled = true
		HudView.setCovered("Dinero", closeMenu)
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus()
		end
	end

	-- El sonido y la celebración esperan a que el servidor confirme.
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string, detail: any)
		if code == "Upgraded" or code == "LampBought" then
			upgradeSound:Play()
		end
		if not view or not ANSWERS[code] then
			return
		end
		view:setWaiting(nil)
		refresh()
		if code == "Upgraded" and typeof(detail) == "string" then
			view:celebrate(detail, (get("Level_" .. detail) or 0) - levelBefore)
		elseif code == "LampBought" then
			view:celebrate("lamp", 0)
		elseif code == "PitRegenerated" then
			view:celebrate("regen", 0)
		end
	end)

	player.AttributeChanged:Connect(refresh)

	-- Al girar el teléfono o cambiar el tamaño de la ventana, el menú se rehace.
	local function rebuild()
		if view then
			local focused = GuiService.SelectedObject ~= nil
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

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local stand = prompt.Parent
		if stand and stand:IsA("BasePart") and CollectionService:HasTag(stand, "UpgradeStand") then
			open(stand)
		end
	end)

	-- Se cierra solo al alejarse del stand.
	RunService.Heartbeat:Connect(function()
		if not openedAt then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - openedAt.Position).Magnitude > CLOSE_DISTANCE then
			closeMenu()
		end
	end)
end

return UpgradeMenu
