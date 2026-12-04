--!strict
-- Prestigio: reinicia la ronda a cambio de Cristales y vende mejoras permanentes. El servidor decide todo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PlayerState = require(script.Parent.PlayerState)
local TravelService = require(script.Parent.TravelService)

local PrestigeService = {}

-- Devuelve los Cristales ganados, o nil y el motivo: "NotReady", "Busy" o "NotAtSpawn".
function PrestigeService.prestige(state: PlayerState.State): (number?, string?)
	if state.unlockedPit < Config.Prestige.MinPit then
		return nil, "NotReady"
	end
	if state.travelling then
		return nil, "Busy"
	end
	if state.pit ~= nil then
		return nil, "NotAtSpawn"
	end

	local gained = Formulas.crystalsFor(state.roundEarned, state.unlockedPit)
	local fresh = PlayerState.new(state.userId)
	state.crystals += gained
	state.money = Formulas.perkEffect("Capital", state.perks.Capital or 0)
	state.levels = fresh.levels
	state.backpack = fresh.backpack
	state.unlockedPit = fresh.unlockedPit
	state.tier = fresh.tier
	state.deepest = fresh.deepest
	state.chestsClaimed = fresh.chestsClaimed
	state.hasLamp = fresh.hasLamp
	state.lampOn = fresh.lampOn
	state.roundEarned = fresh.roundEarned
	TravelService.resetPits(state)
	state.prestiges += 1
	state.permDirty = true
	return gained, nil
end

-- Compra el nivel siguiente de una mejora permanente. Devuelve true, o false y el motivo.
function PrestigeService.buyPerk(state: PlayerState.State, perk: any): (boolean, string?)
	if type(perk) ~= "string" or Config.Prestige.Perks[perk] == nil then
		return false, "UnknownPerk"
	end
	local level = state.perks[perk] or 0
	if level >= Config.Prestige.Perks[perk].max then
		return false, "MaxLevel"
	end
	local cost = Formulas.perkCost(perk, level)
	if state.crystals < cost then
		return false, "NotEnoughCrystals"
	end
	state.crystals -= cost
	state.perks[perk] = level + 1
	state.permDirty = true
	return true, nil
end

return PrestigeService
