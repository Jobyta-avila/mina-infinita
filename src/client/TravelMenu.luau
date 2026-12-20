--!strict
-- Menú "Teletransportar": una tarjeta para el spawn y una por pozo. El servidor valida el viaje.
-- El dibujo está en TravelView.luau; aquí quedan las reglas de siempre: qué destino está abierto, la espera
-- entre viajes (Config.TeleportCooldown) con su cuenta atrás en el botón, y el pedido al servidor.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local AccessButton = require(script.Parent.AccessButton)
local HudScreen = require(script.Parent.HudScreen)
local HudView = require(script.Parent.HudView)
local TravelView = require(script.Parent.TravelView)
local VetaArt = require(script.Parent.VetaArt)

local player = Players.LocalPlayer

-- Emblema de cada pozo: su mineral más raro (los dibujos de Blender del HUD).
local EMBLEM = {
	"min_Iron",
	"min_Emerald",
	"min_Platinum",
	"min_Magma",
	"min_Cryocrystal",
	"min_AncientRelic",
	"min_Plutonium",
	"min_DarkMatter",
	"min_StellarCore",
	"min_Singularity",
}

export type Status = {
	unlocked: number, -- UnlockedPit
	prestiges: number,
	tier: number,
	pit: number, -- pozo donde estás (0 = fuera de los pozos)
	deepest: { [number]: number },
	wait: number, -- segundos que faltan para poder viajar
}

local TravelMenu = {}

-- Lo mismo que decidía el menú anterior: el spawn siempre se puede; un pozo sin minerales es "Próximamente";
-- uno más hondo que UnlockedPit está cerrado (el siguiente dice qué falta).
function TravelMenu.read(s: Status): TravelView.Data
	local dests: { TravelView.Dest } = {
		{
			id = "go-spawn",
			pit = 0,
			name = "Spawn",
			color = VetaArt.Color.Spawn,
			emblem = "esp_spawn",
			state = "go",
			here = s.pit == 0,
			deepest = 0,
			layers = Config.Pit.Layers,
			need = 0,
			price = "",
			tier = nil,
		},
	}
	local opened = 0
	for index, def in Config.Pits do
		local state
		if not Formulas.pitAvailable(index) then
			state = "soon"
		elseif index > s.unlocked then
			state = if index == s.unlocked + 1 then "next" else "locked"
		else
			state = "go"
			opened += 1
		end
		local soon = state == "soon"
		table.insert(dests, {
			id = "go-" .. index,
			pit = index,
			name = def.name,
			color = if soon then Color3.fromHex("857AA3") else VetaArt.accent(index),
			emblem = if soon then nil else EMBLEM[index],
			state = state,
			here = s.pit == index,
			deepest = math.max(1, s.deepest[index] or 1),
			layers = Config.Pit.Layers,
			need = def.minPrestiges or 0,
			price = Formulas.formatMoney(def.portalPrice),
			tier = if state == "go" and s.tier < def.minTier then def.minTier else nil, -- aviso: se puede entrar igual
		})
	end
	return { dests = dests, opened = math.min(10, opened), unlocked = s.unlocked, prestiges = s.prestiges, wait = s.wait }
end

function TravelMenu.start(openButton: ImageButton)
	local Travel = Remotes.get("Travel")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuTeletransporte"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- el velo llega hasta el borde
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3 -- por delante del botón de saltar del teléfono; los avisos van en 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local lastTravel = -math.huge
	local function remaining(): number
		return Config.TeleportCooldown - (os.clock() - lastTravel)
	end
	local function waitSeconds(): number
		local left = remaining()
		return if left > 0 then math.ceil(left) else 0
	end

	local function read(): TravelView.Data
		local deepest = {}
		for index in Config.Pits do
			deepest[index] = player:GetAttribute("Deepest_" .. index) or 1
		end
		return TravelMenu.read({
			unlocked = player:GetAttribute("UnlockedPit") or 1,
			prestiges = player:GetAttribute("Prestiges") or 0,
			tier = player:GetAttribute("Tier") or 1,
			pit = if player:GetAttribute("InPit") then player:GetAttribute("Pit") or 0 else 0,
			deepest = deepest,
			wait = waitSeconds(),
		})
	end

	local view: any = nil
	local builtFor = Vector2.zero

	local function refresh()
		if view then
			view:render(read())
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

	local function press(id: string)
		if not view or not view.alive then
			return
		end
		local data = read()
		local dest
		for _, d in data.dests do
			if d.id == id then
				dest = d
			end
		end
		if not dest then
			return
		end
		if dest.state ~= "go" or data.wait > 0 then
			view:refuse(id, false)
			return
		end
		lastTravel = os.clock()
		Travel:FireServer(if dest.pit == 0 then "Spawn" else dest.pit)
		local owner = view
		owner:travelled(id)
		task.delay(if VetaArt.reducedMotion() then 0 else 0.26, function()
			if view == owner then
				closeMenu()
			end
		end)
	end

	local function deepestOpen(): string
		return "go-" .. math.clamp(player:GetAttribute("UnlockedPit") or 1, 1, #Config.Pits)
	end

	local function build()
		builtFor = gui.AbsoluteSize
		view = TravelView.new(gui, read(), { press = press, close = closeMenu })
		refresh()
	end

	local function open()
		if view then
			return
		end
		gui.Enabled = true
		-- Sin contador propio: solo se esconden la barra de objetos y la lámpara, que tapaban la última fila.
		HudView.setCovered("Viajar")
		build()
		view:open()
		if HudScreen.current().tenFoot or string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			view:focus(deepestOpen())
		end
	end

	openButton.Activated:Connect(function()
		if view then
			closeMenu()
		else
			open()
		end
	end)

	-- Prestigios, pozos, capas y Tier llegan como atributos; se redibuja una vez por tanda.
	local queued = false
	player.AttributeChanged:Connect(function()
		if not view or queued then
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
		if view then
			local selected = GuiService.SelectedObject
			local focused = if selected and selected:IsDescendantOf(gui) then selected.Name else nil
			view:destroy()
			build()
			if focused then
				view:focus(focused)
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

	-- Cuenta atrás de la espera, en el botón y en el menú.
	local shown = -1
	RunService.Heartbeat:Connect(function()
		local seconds = waitSeconds()
		if seconds == shown then
			return
		end
		shown = seconds
		AccessButton.setWait(openButton, seconds, Config.TeleportCooldown)
		refresh()
	end)
end

return TravelMenu
