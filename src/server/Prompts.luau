--!strict
-- Pone un ProximityPrompt en cada pieza del mapa con etiqueta y conecta sus acciones de servidor.

local CollectionService = game:GetService("CollectionService")

local PROMPTS = {
	MineEntrance = "Entrar a la mina",
	SellPoint = "Vender",
	UpgradeStand = "Mejoras", -- el menú se abre en el cliente
}

export type Handlers = { [string]: (player: Player) -> () }

local Prompts = {}

local function attach(part: Instance, tag: string, handlers: Handlers)
	if not part:IsA("BasePart") or part:FindFirstChild("Prompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText = PROMPTS[tag]
	prompt.ObjectText = ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	local handler = handlers[tag]
	if handler then
		prompt.Triggered:Connect(handler)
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
