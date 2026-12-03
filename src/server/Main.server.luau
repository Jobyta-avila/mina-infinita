--!strict
-- Punto de entrada del servidor.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

-- Las pruebas corren antes de conectar los eventos de jugadores.
if RunService:IsStudio() then
	local tests = ServerStorage:FindFirstChild("Tests")
	local runner = tests and tests:FindFirstChild("RunAll")
	if runner and runner:IsA("ModuleScript") then
		(require(runner) :: any).run()
	end
end
