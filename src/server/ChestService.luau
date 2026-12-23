--!strict
-- Cofre de la sala del fondo: valida y concede el pico que guarda. No toca el mundo ni avisa (eso lo hace Main).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local PlayerState = require(script.Parent.PlayerState)

local ChestService = {}

-- Acepta cualquier valor: el cliente solo dispara el prompt, pero se valida igual.
function ChestService.claim(state: PlayerState.State, chest: any, rootPosition: Vector3?): (boolean, string?)
	if typeof(chest) ~= "Instance" or not chest:IsA("BasePart") then
		return false, "Rejected"
	end
	local pit = chest:GetAttribute("Pit")
	local tier = chest:GetAttribute("ChestTier")
	if chest:GetAttribute("Owner") ~= state.userId or pit == nil or pit ~= state.pit then
		return false, "Rejected"
	end
	if type(tier) ~= "number" or Config.Tiers[tier] == nil then
		return false, "Rejected"
	end
	if state.chestsClaimed[pit] == true then
		return false, "AlreadyClaimed"
	end
	if not PlayerState.passed(state, pit) then
		-- el cofre está en la meta: primero hay que vencer el parkour o al jefe
		return false, if BossConfig.forPit(pit) then "BossFirst" else "ParkourFirst"
	end
	if state.tier >= tier then
		return false, "AlreadyHaveTier"
	end
	local reach = Config.Room.PromptDistance + Config.Room.ClaimMargin
	if rootPosition == nil or (rootPosition - chest.Position).Magnitude > reach then
		return false, "TooFar"
	end
	state.tier = tier
	state.chestsClaimed[pit] = true
	return true, nil
end

-- Quien cruza el portal de un pozo sin abrir su cofre se lleva igual el pico: sin él no podría picar en el siguiente.
-- El cofre queda reclamado. Devuelve el tier que dio, o nil si no hacía falta.
function ChestService.collectAtPortal(state: PlayerState.State, pit: number): number?
	local def = Config.Pits[pit]
	local tier = def and def.chestTier
	if not tier or state.tier >= tier then
		return nil
	end
	state.tier = tier
	state.chestsClaimed[pit] = true
	return tier
end

return ChestService
