--!strict
-- Prestigio: reinicia la ronda a cambio de Cristales y vende mejoras permanentes. El servidor decide todo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PlayerState = require(script.Parent.PlayerState)
local TravelService = require(script.Parent.TravelService)

local PrestigeService = {}

-- Devuelve los Cristales ganados, o nil y el motivo: "NotReady", "NeedBottom", "Busy" o "NotAtSpawn".
function PrestigeService.prestige(state: PlayerState.State): (number?, string?)
	if state.unlockedPit < Config.Prestige.MinPit then
		return nil, "NotReady"
	end
	if not Formulas.canPrestige(state.unlockedPit, state.startPit, PlayerState.deepestIn(state, state.unlockedPit)) then
		return nil, "NeedBottom" -- sin abrir un pozo nuevo ni llegar al fondo del más hondo
	end
	if state.travelling then
		return nil, "Busy"
	end
	if state.pit ~= nil then
		return nil, "NotAtSpawn"
	end

	local gained = Formulas.crystalsFor(state.unlockedPit)
	local fresh = PlayerState.new(state.userId)
	state.crystals += gained
	state.money = Formulas.perkEffect("Capital", state.perks.Capital or 0)
	state.levels = fresh.levels
	state.backpack = fresh.backpack
	state.rainbowUntil = nil
	state.fever = nil
	state.unlockedPit = fresh.unlockedPit
	state.tier = fresh.tier
	state.deepest = fresh.deepest
	state.chestsClaimed = fresh.chestsClaimed
	state.boosts = fresh.boosts
	state.boostOffer = fresh.boostOffer
	state.boostLater = fresh.boostLater
	state.hasLamp = fresh.hasLamp
	state.lampOn = fresh.lampOn
	state.roundEarned = fresh.roundEarned
	TravelService.resetPits(state)
	PlayerState.applyStart(state)
	PlayerState.refreshCapacity(state) -- la mochila nueva con la Mochila de cristal
	state.prestiges += 1
	state.permDirty = true
	return gained, nil
end

-- Compra el desbloqueo siguiente, "Empieza en el Pozo startPit + 1". No cambia la ronda en curso (que se guarda):
-- vale desde el próximo prestigio. Devuelve true, o false y el motivo.
function PrestigeService.buyStart(state: PlayerState.State): (boolean, string?)
	if not (state.saveEnabled or state.loadFailed) then
		return false, "Loading" -- con los Cristales todavía en cero, la compra se perdería al cargar
	end
	local nextPit = state.startPit + 1
	local cost = Formulas.unlockCost(nextPit)
	if cost == nil then
		return false, "MaxLevel"
	end
	if state.bestPit < nextPit then
		return false, "NotReached"
	end
	if state.crystals < cost then
		return false, "NotEnoughCrystals"
	end
	state.crystals -= cost
	state.startPit = nextPit
	state.permDirty = true
	return true, nil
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
	if perk == "Mochila" then
		PlayerState.refreshCapacity(state)
	end
	state.permDirty = true
	return true, nil
end

return PrestigeService
