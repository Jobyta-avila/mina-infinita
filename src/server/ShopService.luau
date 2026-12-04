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

-- Compra el siguiente pico. Solo vale tier == state.tier + 1 con entrada en Config.Tiers.
function ShopService.buyTier(state: PlayerState.State, tier: any): (boolean, string?)
	if typeof(tier) ~= "number" or tier ~= tier or tier % 1 ~= 0 then
		return false, "UnknownTier"
	end
	local def = Config.Tiers[tier]
	if def == nil then
		return false, "UnknownTier"
	end
	if tier <= state.tier then
		return false, "AlreadyOwned"
	end
	if tier ~= state.tier + 1 then
		return false, "UnknownTier"
	end
	if state.money < def.price then
		return false, "NotEnoughMoney"
	end
	state.money -= def.price
	state.tier = tier
	return true, nil
end

return ShopService
