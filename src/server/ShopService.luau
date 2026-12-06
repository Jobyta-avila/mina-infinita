--!strict
-- Venta de la mochila y compra de mejoras. Lógica pura sobre el estado del jugador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PlayerState = require(script.Parent.PlayerState)

local ShopService = {}

-- Cobra todo lo que lleva la mochila y la vacía. Devuelve lo cobrado.
function ShopService.sell(state: PlayerState.State): number
	local earned = Formulas.sellValue(state.backpack.counts, PlayerState.valueMult(state))
	state.money += earned
	state.roundEarned += earned
	Backpack.clear(state.backpack)
	return earned
end

-- Compra el siguiente nivel de una mejora. Devuelve (false, motivo) si no se puede.
function ShopService.buyUpgrade(state: PlayerState.State, stat: string): (boolean, string?)
	if typeof(stat) ~= "string" or Config.Upgrades[stat] == nil then
		return false, "UnknownStat"
	end
	local level = state.levels[stat] or 0
	if Formulas.statValue(stat, level + 1) == Formulas.statValue(stat, level) then
		return false, "MaxLevel"
	end
	local cost = Formulas.upgradeCost(level)
	if state.money < cost then
		return false, "NotEnoughMoney"
	end
	state.money -= cost
	state.levels[stat] = level + 1
	if stat == "Capacity" then
		PlayerState.refreshCapacity(state)
	end
	return true, nil
end

-- Compra de una vez todos los niveles de una mejora que alcance el dinero (botón Max).
-- Devuelve (true, nil, niveles) o (false, motivo).
function ShopService.buyUpgradeMax(state: PlayerState.State, stat: string): (boolean, string?, number?)
	if typeof(stat) ~= "string" or Config.Upgrades[stat] == nil then
		return false, "UnknownStat"
	end
	local level = state.levels[stat] or 0
	if Formulas.statValue(stat, level + 1) == Formulas.statValue(stat, level) then
		return false, "MaxLevel"
	end
	local n, cost = Formulas.maxAffordable(stat, level, state.money)
	if n == 0 then
		return false, "NotEnoughMoney"
	end
	state.money -= cost
	state.levels[stat] = level + n
	if stat == "Capacity" then
		PlayerState.refreshCapacity(state)
	end
	return true, nil, n
end

-- Compra la lámpara de minero: una sola vez por ronda. Devuelve (false, motivo) si no se puede.
function ShopService.buyLamp(state: PlayerState.State): (boolean, string?)
	if state.hasLamp then
		return false, "AlreadyOwned"
	end
	if state.money < Config.Lamp.Price then
		return false, "NotEnoughMoney"
	end
	state.money -= Config.Lamp.Price
	state.hasLamp = true
	state.lampOn = true
	return true, nil
end

-- Saca (true) o guarda (false) la lámpara con su casilla. Devuelve (false, motivo) si no se puede.
function ShopService.toggleLamp(state: PlayerState.State, on: any): (boolean, string?)
	if typeof(on) ~= "boolean" then
		return false, "Rejected"
	end
	if not state.hasLamp then
		return false, "NoLamp"
	end
	state.lampOn = on
	return true, nil
end

return ShopService
