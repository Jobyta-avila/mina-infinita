--!strict
-- Pone un ProximityPrompt en cada pieza del mapa con etiqueta y conecta sus acciones de servidor.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PROMPTS = {
	MineEntrance = "Entrar a la mina",
	SellPoint = "Vender",
	UpgradeStand = "Mejoras", -- el menú se abre en el cliente
	PrestigeAltar = "Prestigio", -- el panel se abre en el cliente
	SkinStand = "Skins", -- el panel se abre en el cliente
	MuseumWorkshop = "Taller del Museo", -- el taller se abre en el cliente
	Portal = "Usar portal", -- el texto real viene del atributo ActionText
	TreasureChest = "Abrir cofre", -- el texto real viene del atributo ActionText
	ParkourShortcut = "Atajo", -- puerta-ascensor del inicio a la meta (solo con el parkour vencido)
	ParkourRestart = "Volver al inicio", -- en la meta
	BenchSeat = "Sentarse",
}

export type Handlers = { [string]: (player: Player, part: BasePart) -> () }

local Prompts = {}

-- El portal, el cofre y las bancas se activan de cerca; los del parkour a 8; el resto, a 10 studs.
function Prompts.distanceFor(tag: string): number
	if tag == "Portal" or tag == "TreasureChest" or tag == "BenchSeat" then
		return Config.Room.PromptDistance
	end
	if tag == "ParkourShortcut" or tag == "ParkourRestart" then
		return 8
	end
	return 10
end

local function attach(part: Instance, tag: string, handlers: Handlers)
	if not part:IsA("BasePart") or part:FindFirstChild("Prompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	local custom = part:GetAttribute("ActionText")
	prompt.ActionText = if typeof(custom) == "string" then custom else PROMPTS[tag]
	prompt.ObjectText = ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Prompts.distanceFor(tag)
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	local handler = handlers[tag]
	if handler then
		prompt.Triggered:Connect(function(player: Player)
			handler(player, part)
		end)
	end
end

function Prompts.setup(handlers: Handlers)
	for tag in PROMPTS do
		for _, part in CollectionService:GetTagged(tag) do
			attach(part, tag, handlers)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(part)
			attach(part, tag, handlers)
		end)
	end
end

return Prompts
