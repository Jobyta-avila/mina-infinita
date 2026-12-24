--!strict
-- Picar desde el cliente: apuntar, resaltar el bloque, mostrar su vida y pedir golpes al ritmo de la Velocidad.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local MineralFx = require(Shared.MineralFx)
local MiningInput = require(Shared.MiningInput)
local Remotes = require(Shared.Remotes)
local BossView = require(script.Parent.BossView)
local SideMenu = require(script.Parent.SideMenu)
local AccessButton = require(script.Parent.AccessButton)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)

local FloatingText = require(script.Parent.FloatingText)
local HitEffects = require(script.Parent.HitEffects)
local PickAnimator = require(script.Parent.PickAnimator)
local FeverView = require(script.Parent.FeverView)
local SpecialView = require(script.Parent.SpecialView)

local player = Players.LocalPlayer
local HitBlock = Remotes.get("HitBlock")

local MiningController = {}

local MAX_RAY = 100
local FRAGMENT_LIFT = Vector3.new(0, 1.5, 0) -- studs por encima del "+1 mineral"
local FRAGMENT_COLOR = VetaArt.Color.Cream

local press = MiningInput.new()
local autoOn = false -- botón "Auto" (mejora permanente Minado automático): golpea sin mantener el clic
-- Bloques que el servidor rechazó en automático ("Termina las capas de arriba"): Auto no los golpea, para no repetir
-- el aviso en cada golpe. Se olvidan al romper otro bloque, porque eso puede desbloquear la capa.
local refused: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lastAutoBlock: BasePart? = nil
local lastSent = 0
local target: BasePart? = nil
local aimPoint = Vector3.zero
local aimNormal = Vector3.yAxis
local BREAK_WINDOW = 1.5 -- segundos: si el bloque desaparece justo después de golpearlo, se rompió
local watched: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any -- bloque -> último golpe

local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.7
highlight.OutlineColor = Color3.fromRGB(255, 230, 120)
highlight.DepthMode = Enum.HighlightDepthMode.Occluded

local health = HudView.target()

local function pickaxeEquipped(): boolean
	local character = player.Character
	return character ~= nil and character:FindFirstChild("Pico") ~= nil
end

-- El núcleo del jefe contra el que pelea este jugador.
local function isBossCore(part: BasePart): boolean
	return part:GetAttribute("BossCore") == true and part:GetAttribute("Owner") == player.UserId
end

local function aimTarget(): BasePart?
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then
		return nil
	end
	-- El toque viene en coordenadas de pantalla (sin la barra de Roblox); el ratón, en coordenadas del viewport.
	local ray
	local pointer = press.pointer
	if pointer then
		ray = camera:ScreenPointToRay(pointer.X, pointer.Y)
	else
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- con la cámara alejada, la barrera invisible de la plataforma queda entre la mira y los bloques
	local ignored: { Instance } = CollectionService:GetTagged(Config.PlatformRoom.BarrierTag)
	table.insert(ignored, character)
	params.FilterDescendantsInstances = ignored
	local result = workspace:Raycast(ray.Origin, ray.Direction * MAX_RAY, params)
	local hit = result and result.Instance
	if hit and hit:IsA("BasePart") and (hit:GetAttribute("Ore") ~= nil or isBossCore(hit)) then
		aimPoint = result.Position
		aimNormal = result.Normal
		return hit
	end
	return nil
end

local function updateVisuals()
	if target and target.Parent then
		highlight.Adornee = target
		highlight.Parent = target
		if isBossCore(target) then
			highlight.Adornee = BossView.gem() or target -- el núcleo que se golpea va escondido dentro del cristal
			health.gui.Parent = nil -- su vida va en la barra del jefe
			return
		end
		health.gui.Adornee = target
		health.gui.Parent = player:FindFirstChildOfClass("PlayerGui")
		local oreId = target:GetAttribute("Ore") :: string
		local hp = target:GetAttribute("HP") :: number
		local ore = Formulas.oreById(oreId)
		local pit = player:GetAttribute("Pit")
		health.set(SpecialView.name(target, if ore then ore.name else oreId), hp, if ore then ore.hp else hp, VetaArt.accent(if typeof(pit) == "number" then pit else nil))
	else
		highlight.Parent = nil
		health.gui.Parent = nil
	end
end

local function inReach(block: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and (block.Position - root.Position).Magnitude <= Config.Reach
end

-- Con un pico de tier bajo el bloque se rompe, pero no da mineral.
local function canExtractHere(): boolean
	local tier, pit = player:GetAttribute("Tier"), player:GetAttribute("Pit")
	return typeof(tier) ~= "number" or typeof(pit) ~= "number" or pit <= 0 or Formulas.canExtract(tier, pit)
end

-- La primera vez que se golpea un bloque se vigila: si el servidor lo quita poco después, se rompió.
local function watchForBreak(block: BasePart)
	local first = watched[block] == nil
	watched[block] = os.clock()
	if not first then
		return
	end
	local color, center = block.Color, block.Position
	local size = block.Size.X
	local oreId = block:GetAttribute("Ore")
	local rank = if typeof(oreId) == "string" then Formulas.oreRank(oreId) else nil
	local connection
	connection = block.AncestryChanged:Connect(function(child, parent)
		if child ~= block or parent ~= nil then
			return
		end
		connection:Disconnect()
		local last = watched[block]
		watched[block] = nil
		if last and os.clock() - last <= BREAK_WINDOW then
			HitEffects.broken(oreId, color, center, size, rank, not canExtractHere())
		end
	end)
end

local function backpackFull(): boolean
	local used = player:GetAttribute("BackpackUsed")
	local capacity = player:GetAttribute("BackpackCapacity")
	return typeof(used) == "number" and typeof(capacity) == "number" and capacity > 0 and used >= capacity
end

-- interval: segundos hasta el golpe siguiente, para que el brazo dure lo mismo.
local function strike(block: BasePart, hot: boolean, interval: number)
	-- Mochila llena: no se pica (ni brazo, ni polvo, ni sonido). El servidor responde con el aviso.
	if backpackFull() then
		PickAnimator.rest()
		HitBlock:FireServer(block)
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChild("Pico")
	if character and tool and tool:IsA("Tool") and not PickAnimator.strike(character, interval) then
		HitEffects.swing(tool)
	end
	watchForBreak(block)
	local oreId = block:GetAttribute("Ore")
	local ore = if typeof(oreId) == "string" then Formulas.oreById(oreId) else nil
	HitEffects.hit(block, aimPoint, aimNormal, hot, MineralFx.progress(block:GetAttribute("HP"), ore and ore.hp))
	HitBlock:FireServer(block)
end

-- Golpe al núcleo del jefe: no mira la mochila ni el tier, y el ritmo es igual para todos.
local function strikeCore()
	local interval = BossConfig.Brumito.hitInterval
	local now = os.clock()
	if now - lastSent < interval then
		return
	end
	lastSent = now
	local character = player.Character
	local tool = character and character:FindFirstChild("Pico")
	if character and tool and tool:IsA("Tool") and not PickAnimator.strike(character, interval) then
		HitEffects.swing(tool)
	end
	Remotes.get("HitCore"):FireServer()
end

function MiningController.start()
	SpecialView.start()
	require(script.Parent.QuickView).start()
	-- El servidor avisa solo cuando el mineral entró en la mochila.
	Remotes.get("OreMined").OnClientEvent:Connect(function(oreId: any, position: any, count: any, wave: any, report: any)
		local ore = if typeof(oreId) == "string" then Formulas.oreById(oreId) else nil
		if not ore or typeof(position) ~= "Vector3" then
			return
		end
		local n = if typeof(count) == "number" and count > 1 then math.floor(count) else 1
		if typeof(wave) == "Vector3" then HitEffects.wave(wave) end
		if report then SpecialView.show(position, report) end
		-- Una veta rota a tiempo da más de una unidad y se resalta igual que los minerales raros.
		FloatingText.world(position, "+" .. n .. " " .. ore.name, ore.color, n > 1 or Formulas.oreRank(ore.id) == 3)
		table.clear(refused)
	end)
	Remotes.get("Notify").OnClientEvent:Connect(function(code: any, amount: any, position: any)
		if code == "FinishUpper" and lastAutoBlock then
			refused[lastAutoBlock] = true
		elseif code == "Fragment" and typeof(amount) == "number" and typeof(position) == "Vector3" then
			-- Encima del "+1 mineral" del mismo bloque.
			FloatingText.world(position + FRAGMENT_LIFT, if amount == 1 then "+1 fragmento" else string.format("+%d fragmentos", amount), FRAGMENT_COLOR, false, "ico_fragmento")
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		MiningInput.began(press, input, processed)
	end)
	UserInputService.InputChanged:Connect(function(input)
		MiningInput.changed(press, input)
	end)
	UserInputService.InputEnded:Connect(function(input)
		MiningInput.ended(press, input)
	end)

	RunService.RenderStepped:Connect(function(dt)
		HitEffects.frame(dt)
		local hot = FeverView.update()
		-- Con la ventana de ayudas abierta no se pica, ni apretando ni en automático.
		if not pickaxeEquipped() or HudView.covered() == "Ayudas" then
			target = nil
			updateVisuals()
			PickAnimator.rest()
			return
		end
		target = aimTarget()
		updateVisuals()
		if target and isBossCore(target) then
			if (press.holding or autoOn) and inReach(target) then
				strikeCore()
			else
				PickAnimator.rest()
			end
			return
		end
		-- En automático no se golpea con la mochila llena: el aviso saldría en cada golpe.
		local auto = autoOn and not press.holding and not backpackFull() and not (target and refused[target])
		if (press.holding or auto) and target and inReach(target) then
			local speed = player:GetAttribute("Stat_Speed")
			local tier, pit = player:GetAttribute("Tier"), player:GetAttribute("Pit")
			local slowdown = if typeof(tier) == "number" and typeof(pit) == "number" and pit > 0
				then Formulas.slowdown(tier, pit)
				else 1
			local interval = slowdown / FeverView.speed() / (if typeof(speed) == "number" and speed > 0 then speed else 1)
			local now = os.clock()
			if now - lastSent >= interval then
				lastSent = now
				lastAutoBlock = if auto then target else nil
				strike(target, hot, interval)
			end
		else
			PickAnimator.rest()
		end
	end)
end

-- Botón "Auto" del HUD. Solo se ve con el Minado automático comprado; empieza apagado.
function MiningController.mountAutoButton()
	local button = AccessButton.new("Auto", "ico_pick", "Auto: no")

	local function paint()
		AccessButton.setText(button, if autoOn then "Auto: sí" else "Auto: no")
		AccessButton.setOn(button, autoOn)
	end
	local function refresh()
		local owned = Formulas.perkEffect("Auto", player:GetAttribute("Perk_Auto") or 0) > 0
		button.Visible = owned
		if not owned then
			autoOn = false
		end
		paint()
	end
	button.Activated:Connect(function()
		autoOn = not autoOn
		paint()
	end)
	player:GetAttributeChangedSignal("Perk_Auto"):Connect(refresh)
	refresh()
	SideMenu.add(button, 5)
end

return MiningController
