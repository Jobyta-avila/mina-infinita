--!strict
-- Portal del fondo del pozo: desbloquea el siguiente pozo si ya venció el parkour (gratis desde el 2026-12-21) y lleva a él.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)

-- "Unlocked": lo acaba de desbloquear. "Open": ya estaba desbloqueado.
export type PortalResult = "Unlocked" | "Open" | "NeedPrestiges" | "ParkourFirst" | "BossFirst" | "Rejected"

local PortalService = {}

function PortalService.promptText(state: PlayerState.State, toPit: number): string
	local def = Config.Pits[toPit]
	if state.unlockedPit >= toPit then
		return "Ir " .. Formulas.toPit(toPit)
	end
	if def.minPrestiges and state.prestiges < def.minPrestiges then
		return string.format("Necesitas %d prestigios (tienes %d)", def.minPrestiges, state.prestiges)
	end
	return "Abrir portal"
end

-- Acepta cualquier valor: el cliente solo dispara el prompt, pero se valida igual.
function PortalService.use(state: PlayerState.State, portal: any): PortalResult
	if typeof(portal) ~= "Instance" or not portal:IsA("BasePart") then
		return "Rejected"
	end
	if portal:GetAttribute("Owner") ~= state.userId then
		return "Rejected"
	end
	local to = portal:GetAttribute("PortalTo")
	if not Formulas.pitAvailable(to) or to > state.unlockedPit + 1 then
		return "Rejected"
	end
	if state.unlockedPit >= to then
		return "Open"
	end
	local def = Config.Pits[to]
	if def.minPrestiges and state.prestiges < def.minPrestiges then
		return "NeedPrestiges"
	end
	if not PlayerState.passed(state, to - 1) then
		-- abrir un portal nuevo pide vencer el parkour o al jefe del pozo donde está
		return if BossConfig.forPit(to - 1) then "BossFirst" else "ParkourFirst"
	end
	state.unlockedPit = to
	if to > state.bestPit then
		state.bestPit = to -- permanente: habilita comprar "Empieza en el Pozo N"
		state.permDirty = true
	end
	return "Unlocked"
end

function PortalService.openIn(state: PlayerState.State): BasePart?
	local slot, pit = state.slot, state.pit
	local def = pit and Config.Pits[pit]
	local portalTo = def and def.portalTo
	if not slot or not portalTo then
		return nil
	end
	return PitService.openPortal(slot, state.userId, PortalService.promptText(state, portalTo))
end

return PortalService
