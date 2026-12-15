--!strict
-- Llegada de un viaje: el servidor deja al jugador quieto en el destino y este módulo le avisa cuando el suelo ya
-- cargó en este dispositivo, para que lo suelte. Así no cae al vacío en equipos lentos (iPad, teléfono).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local Landing = {}

function Landing.start()
	local remote = Remotes.get("Landing")
	remote.OnClientEvent:Connect(function(id: number, position: Vector3)
		local giveUp = os.clock() + Config.Landing.Timeout
		while os.clock() < giveUp do
			local params = RaycastParams.new()
			params.RespectCanCollide = true
			params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: any }
			if workspace:Raycast(position, Vector3.new(0, -Config.Landing.FloorDistance, 0), params) then
				remote:FireServer(id)
				return
			end
			task.wait(0.1)
		end
	end)
end

return Landing
