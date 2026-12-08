--!strict
-- Stand de skins en el servidor: qué piezas tiene cada jugador, equiparlas y los pases de juego.
-- Lo que se tiene no se guarda (sale de Cosmetics.owned); solo se guarda lo puesto (equippedHat, equippedBack).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CosmeticConfig = require(Shared.CosmeticConfig)
local Cosmetics = require(Shared.Cosmetics)
local PlayerState = require(script.Parent.PlayerState)

export type Worn = { Hat: string, Back: string }

local CosmeticService = {}

function CosmeticService.owned(state: PlayerState.State): { [string]: boolean }
	return Cosmetics.owned(state.prestiges, state.bestPit, state.passes)
end

-- Equipa (o quita, con id "") una pieza en su ranura. Acepta cualquier valor; devuelve si cambió algo válido.
function CosmeticService.equip(state: PlayerState.State, slot: any, id: any): boolean
	if not Cosmetics.validEquip(slot, id) then
		return false
	end
	if id ~= "" and not CosmeticService.owned(state)[id] then
		return false
	end
	if slot == "Hat" then
		state.equippedHat = id
	else
		state.equippedBack = id
	end
	state.permDirty = true
	return true
end

-- Pregunta a Roblox por cada pase con id (query devuelve si lo tiene; puede fallar). Cada consulta se reintenta
-- como el guardado. Lo que no se pudo confirmar queda fuera de state.passes. Devuelve false si alguna falló.
function CosmeticService.checkPasses(state: PlayerState.State, query: (passId: number) -> boolean,
	wait: ((seconds: number) -> ())?): boolean
	local pause = wait or task.wait
	local allOk = true
	for _, item in CosmeticConfig.items do
		if item.unlock == "Pass" and item.gamePassId > 0 and not state.passes[item.id] then
			local answered, has = false, false
			for n = 1, Config.Save.Retries do
				local ok, result = pcall(query, item.gamePassId)
				if ok then
					answered, has = true, result == true
					break
				end
				if n < Config.Save.Retries then
					pause(Config.Save.RetryBaseSeconds * 2 ^ (n - 1))
				end
			end
			if not answered then
				allOk = false
			elseif has then
				state.passes[item.id] = true
			end
		end
	end
	return allOk
end

-- Anota un pase recién comprado. Devuelve el id de su pieza, o nil si el pase no es de ninguna.
function CosmeticService.grantPass(state: PlayerState.State, passId: number): string?
	if typeof(passId) ~= "number" or passId <= 0 then
		return nil
	end
	for _, item in CosmeticConfig.items do
		if item.unlock == "Pass" and item.gamePassId == passId then
			state.passes[item.id] = true
			return item.id
		end
	end
	return nil
end

-- Lo que se pone de verdad: lo guardado, si lo tiene. Lo guardado no se toca (un pase puede confirmarse después).
function CosmeticService.worn(state: PlayerState.State): Worn
	local owned = CosmeticService.owned(state)
	return {
		Hat = if owned[state.equippedHat] then state.equippedHat else "",
		Back = if owned[state.equippedBack] then state.equippedBack else "",
	}
end

return CosmeticService
