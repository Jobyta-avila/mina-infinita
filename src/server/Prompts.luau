--!strict
-- Pone un ProximityPrompt en cada pieza del mapa con etiqueta y conecta sus acciones de servidor.

local CollectionService = game:GetService("CollectionService")

local PROMPTS = {
	MineEntrance = "Entrar a la mina",
	SellPoint = "Vender",
	UpgradeStand = "Mejoras", -- el menú se abre en el cliente
	PrestigeAltar = "Prestigio", -- el panel se abre en el cliente
	Portal = "Usar portal", -- el texto real viene del atributo ActionText
}

export type Handlers = { [string]: (player: Player, part: BasePart) -> () }

local Prompts = {}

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
	prompt.MaxActivationDistance = 10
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
