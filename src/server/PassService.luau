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
	if allOk then
		state.passesChecked = true
	end
	return allOk
end

-- Pausas entre preguntas al confirmar una compra. Roblox suele responder bien a la primera.
local CONFIRM_WAITS = { 0, 1, 3, 6, 15, 30 }
local confirming: { [PlayerState.State]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- El juego avisó de una compra, pero un cliente alterado puede fingir ese aviso: el pase se anota solo si Roblox lo
-- confirma. Devuelve su id la primera vez; nil si no es de esta lista, ya lo tenía, ya se está confirmando o no lo tiene.
function PassService.confirm(state: PlayerState.State, passId: number, query: Query, wait: Wait?): string?
	if typeof(passId) ~= "number" or passId <= 0 then
		return nil
	end
	local pause: Wait = wait or task.wait :: any
	for _, pass in PassConfig.list do
		if pass.gamePassId ~= passId then
			continue
		end
		local busy = confirming[state] or {}
		confirming[state] = busy
		if state.passes[pass.id] or busy[pass.id] then
			return nil
		end
		busy[pass.id] = true
		local has = false
		for _, seconds in CONFIRM_WAITS do
			if seconds > 0 then
				pause(seconds)
			end
			local ok, result = pcall(query, passId)
			if ok and result == true then
				has = true
				break
			end
		end
		busy[pass.id] = nil
		if has and not state.passes[pass.id] then
			state.passes[pass.id] = true
			return pass.id
		end
		return nil
	end
	return nil
end

return PassService
