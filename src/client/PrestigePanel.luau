--!strict
-- Panel del altar de prestigio: pestaña "Prestigio" y pestaña "Mejoras permanentes". El dibujo está en PrestigeView.luau.
-- Solo muestra datos y pide acciones; el servidor decide el umbral, los Cristales y las compras.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local PrestigeView = require(script.Parent.PrestigeView)

local player = Players.LocalPlayer

local CLOSE_DISTANCE = 16
local ANSWER_TIMEOUT = 1.5 -- si el servidor no contesta, los botones vuelven a servir
local ALTAR_TAG = "PrestigeAltar"
local LIGHT_NAME = "Brillo"

-- Efecto de una mejora permanente, tal como lo ve el jugador.
local function effectText(perk: string, level: number): string
	local effect = Formulas.perkEffect(perk, level)
	if perk == "Capital" then
		return Formulas.formatMoney(effect)
	elseif perk == "Auto" then
		return if effect > 0 then "Botón Auto activo" else "Con el botón Auto"
	end
	return "×" .. string.format("%g", math.round(effect * 100) / 100)
end

local PrestigePanel = {}

-- Lo que enseña el panel, a partir de los atributos del jugador (`get`).
function PrestigePanel.read(get: (string) -> any): PrestigeView.Data
	local unlocked = get("UnlockedPit") or 1
	local startPit = get("StartPit") or 1
	local bestPit = get("BestPit") or 1
	local following = if Formulas.pitAvailable(unlocked + 1) then Config.Pits[unlocked + 1] else nil

	local perks: { [string]: PrestigeView.Perk } = {}
	for id, def in Config.Prestige.Perks do
		local level = get("Perk_" .. id) or 0
		perks[id] = {
			level = level,
			max = def.max,
			now = effectText(id, level),
			next = if level < def.max and id ~= "Auto" then effectText(id, level + 1) else nil,
			cost = Formulas.perkCost(id, level),
		}
	end

	-- "Empieza en el Pozo N": se compran en orden y solo después de llegar jugando a ese pozo.
	local starts: { PrestigeView.Start } = {}
	for pit = 2, #Config.Pits do
		local cost = Formulas.unlockCost(pit)
		if cost then
			table.insert(starts, {
				pit = pit,
				name = Config.Pits[pit].name,
				pick = Config.Pits[pit].minTier,
				cost = cost,
				state = if pit <= startPit
					then "Tuyo"
					elseif pit > startPit + 1 then "Orden"
					elseif bestPit < pit then "Llegar"
					else "Comprar",
			})
		end
	end

	local home = Config.Pits[startPit]
	local pick = Config.Tiers[home.minTier].name
	return {
		crystals = get("Crystals") or 0,
		gain = get("CrystalsOnPrestige") or 0,
		can = get("CanPrestige") == true,
		why = if unlocked < Config.Prestige.MinPit
			then "Llega a " .. Formulas.pitWithArticle(Config.Prestige.MinPit)
			else string.format("Llega al fondo del Pozo %d o abre uno nuevo", unlocked),
		pit = unlocked,
		nextPit = if following
			then { pit = unlocked + 1, name = following.name, crystals = Formulas.crystalsFor(unlocked + 1) }
			else nil,
		bag = (get("BackpackUsed") or 0) > 0,
		-- Igual que el servidor: Capital inicial más lo que trae el pozo de inicio.
		startMoney = Formulas.formatMoney(Formulas.perkEffect("Capital", get("Perk_Capital") or 0) + (home.startMoney or 0)),
		startPit = startPit,
		startPick = string.lower(string.sub(pick, 1, 1)) .. string.sub(pick, 2),
		lamp = get("HasLamp") == true,
		prestiges = get("Prestiges") or 0,
		perks = perks,
		starts = starts,
	}
end

-- Respuestas del servidor a lo que se pide desde aquí.
local ANSWERS = {
	Prestiged = true,
	NeedBottom = true,
	NotReady = true,
	NotAtSpawn = true,
	PerkBought = true,
	StartBought = true,
	MaxLevel = true,
	NotReached = true,
	NotEnoughCrystals = true,
	UnknownPerk = true,
	Busy = true,
	Loading = true,
}

-- Enciende el PointLight "Brillo" de cada altar cuando se puede prestigiar.
local function updateAltars()
	local can = player:GetAttribute("CanPrestige") == true
	for _, altar in CollectionService:GetTagged(ALTAR_TAG) do
		local light = altar:FindFirstChild(LIGHT_NAME, true) -- va en el centro de la corona
		if light and light:IsA("PointLight") then
			light.Enabled = can
		end
	end
end

function PrestigePanel.start()
	local Prestige = Remotes.get("Prestige")
	local BuyPerk = Remotes.get("BuyPerk")

	local gui = Instance.new("ScreenGui")
	gui.Name = "PanelPrestigio"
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
	local builtFor = Vector2.zero

	local function read(): PrestigeView.Data
		return PrestigePanel.read(function(name)
			return player:GetAttribute(name)
		end)
	end

	-- Segundo toque del botón "Prestigiar".
	local confirmToken = 0
	local confirming = false
	local confirmStartedAt = 0
	local function resetConfirm()
		confirmToken += 1
		confirming = false
		if view then
			view:setConfirm(nil)
		end
	end

	local function refresh()
		if not view then
			return
		end
		local data = read()
		if confirming and not data.can then
			resetConfirm()
		end
		view:render(data)
	end

	local function closePanel()
		resetConfirm()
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

	-- Deja de esperar al servidor.
	local function answered()
		view:setWaiting(nil)
		view:holdCrystals(false)
	end
	-- Pide algo al servidor; hasta que conteste, el panel no manda otra petición.
	local function ask(id: string, send: () -> ())
		asked += 1
		local mine, owner = asked, view
		view:setWaiting(id)
		send()
		task.delay(ANSWER_TIMEOUT, function()
			if mine == asked and view == owner and view and view.waiting then
				answered()
				refresh()
			end
		end)
	end

	local function pressPrestige()
		if player:GetAttribute("CanPrestige") ~= true then
			view:refuse("prestige", false)
			return
		end
		if confirming then
			-- Un doble clic rápido no confirma: el segundo toque tiene que ser a propósito.
			if os.clock() - confirmStartedAt < Config.Prestige.ConfirmMinSeconds then
				return
			end
			resetConfirm()
			refresh()
			view:holdCrystals(true)
			ask("prestige", function()
				Prestige:FireServer()
			end)
			return
		end
		confirming = true
		confirmStartedAt = os.clock()
		confirmToken += 1
		local token = confirmToken
		view:setConfirm(Config.Prestige.ConfirmSeconds)
		refresh()
		task.delay(Config.Prestige.ConfirmSeconds, function()
			if token == confirmToken then
				resetConfirm()
				refresh()
			end
		end)
	end

	local function press(id: string)
		if not view or view.waiting then
			return
		end
		local action, detail = string.match(id, "^(%a+)-?(%w*)$")
		if action == "tab" then
			if detail ~= view.tab then
				resetConfirm()
				view.pick = nil
				refresh()
				view:showTab(detail, true)
			end
		elseif action == "pit" then
			view.pick = tonumber(detail)
			refresh()
		elseif action == "prestige" then
			pressPrestige()
		else
			local kind = view:kind(id)
			if kind == "Gris" then
				local chosen = view:chosen(read())
				view:refuse(id, action == "perk" or (chosen ~= nil and chosen.state == "Comprar"))
			elseif kind ~= "Hecho" then
				ask(id, function()
					BuyPerk:FireServer(if action == "start" then "StartPit" else detail)
				end)
			end
		end
	end

	local function build()
		builtFor = gui.AbsoluteSize
		view = PrestigeView.new(gui, read(), { press = press, close = closePanel })
		refresh()
	end
	local function open(altar: BasePart)
		openedAt = altar
		if view then
			return
		end
		resetConfirm()
		gui.Enabled = true
		HudView.setCovered("Cristales", closePanel)
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus()
		end
	end

	-- La celebración espera a que el servidor confirme.
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string, detail: any)
		if not view or not ANSWERS[code] then
			return
		end
		if code == "Prestiged" then
			local owner = view
			view:setWaiting(nil)
			view:holdCrystals(true)
			refresh()
			view:celebratePrestige(function()
				owner:holdCrystals(false)
				if view == owner then
					refresh()
				end
			end)
			return
		end
		answered()
		if code == "StartBought" then
			view.pick = nil -- el detalle pasa al siguiente pozo
		end
		refresh()
		if code == "PerkBought" then
			view:celebratePerk(detail)
		elseif code == "StartBought" then
			view:celebrateStart(detail)
		end
	end)

	-- El servidor publica muchos atributos seguidos: se redibuja una vez por tanda.
	local queued = false
	player.AttributeChanged:Connect(function()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			updateAltars()
			refresh()
		end)
	end)

	-- Al girar el teléfono o cambiar el tamaño de la ventana, el panel se rehace en la misma pestaña.
	local function rebuild()
		if view then
			local focused = GuiService.SelectedObject ~= nil
			local tab, pick = view.tab, view.pick
			resetConfirm()
			view:destroy()
			build()
			view.pick = pick
			view:showTab(tab, false)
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
			closePanel()
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local altar = prompt.Parent
		if altar and altar:IsA("BasePart") and CollectionService:HasTag(altar, ALTAR_TAG) then
			open(altar)
		end
	end)

	-- Altar encendido en el cliente.
	CollectionService:GetInstanceAddedSignal(ALTAR_TAG):Connect(function()
		task.defer(updateAltars)
	end)
	updateAltars()

	-- Se cierra solo al alejarse del altar.
	RunService.Heartbeat:Connect(function()
		if not openedAt then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - openedAt.Position).Magnitude > CLOSE_DISTANCE then
			closePanel()
		end
	end)
end

return PrestigePanel
