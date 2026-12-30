--!strict
-- Pases de juego: preguntarle a Roblox con reintentos y anotar los que no son skins (PassConfig).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local PassConfig = require(Shared.PassConfig)
local PlayerState = require(script.Parent.PlayerState)

type Query = (passId: number) -> boolean
type Wait = (seconds: number) -> ()

local PassService = {}

-- Una consulta, reintentada como el guardado. Devuelve si Roblox respondió y si el jugador tiene el pase.
function PassService.ask(passId: number, query: Query, wait: Wait?): (boolean, boolean)
	local pause: Wait = wait or task.wait :: any
	for n = 1, Config.Save.Retries do
		local ok, result = pcall(query, passId)
		if ok then
			return true, result == true
		end
		if n < Config.Save.Retries then
			pause(Config.Save.RetryBaseSeconds * 2 ^ (n - 1))
		end
	end
	return false, false
end

-- Anota en state.passes los pases que tiene. Devuelve false si alguno no se pudo confirmar.
function PassService.check(state: PlayerState.State, query: Query, wait: Wait?): boolean
	local allOk = true
	for _, pass in PassConfig.list do
		if pass.gamePassId > 0 and not state.passes[pass.id] then
			local answered, has = PassService.ask(pass.gamePassId, query, wait)
			if has then
				state.passes[pass.id] = true
			end
			allOk = allOk and answered
		end
	end
	return allOk
end

-- Anota un pase recién comprado. Devuelve su id, o nil si el número no es de ninguno.
function PassService.grant(state: PlayerState.State, passId: number): string?
	if typeof(passId) ~= "number" or passId <= 0 then
		return nil
	end
	for _, pass in PassConfig.list do
		if pass.gamePassId == passId then
			state.passes[pass.id] = true
			return pass.id
		end
	end
	return nil
end

return PassService
