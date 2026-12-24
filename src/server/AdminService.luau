--!strict
-- Modo prueba del menú de admin (solo Studio): desbloquea todo para probar rápido y, al apagarlo,
-- devuelve al jugador exactamente al estado de antes. Lógica pura sobre el estado del jugador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PlayerState = require(script.Parent.PlayerState)

local AdminService = {}

-- Campos que se copian al prender y se restauran al apagar: la ronda, los bloques rotos y lo permanente.
local SNAPSHOT_FIELDS = {
	"quests",
	"moleProgress",
	"money", "levels", "backpack", "unlockedPit", "tier", "deepest", "chestsClaimed", "hasLamp", "lampOn",
	"roundEarned", "memory", "crystals", "perks", "prestiges", "startPit", "bestPit", "equippedHat", "equippedBack", "equippedPet", "permDirty",
	"relics", "fragments", "titles", "equippedTitle", "museum", "maxDepth", "blocksMined", "dailyLast", "dailyStreak", "parkour", "boss", "feedbackAsked",
	"boosts", "boostOffer", "boostLater",
}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[deepCopy(key)] = deepCopy(inner)
	end
	return setmetatable(copy, getmetatable(value))
end

-- Pozos que se pueden jugar (con minerales), en orden.
function AdminService.playablePits(): { number }
	local pits = {}
	for id in Config.Pits do
		if Formulas.pitAvailable(id) then
			table.insert(pits, id)
		end
	end
	return pits
end

-- Prende el modo prueba. Devuelve (false, "AlreadyOn" | "Loading" | "Busy") si no se puede.
function AdminService.enable(state: PlayerState.State): (boolean, string?)
	if state.testMode then
		return false, "AlreadyOn"
	end
	-- Mientras carga el perfil, la copia tendría los Cristales en cero y al apagar pisaría los reales.
	if not (state.saveEnabled or state.loadFailed) then
		return false, "Loading"
	end
	if state.travelling then
		return false, "Busy"
	end
	local raw = state :: any
	local snapshot = {}
	for _, field in SNAPSHOT_FIELDS do
		snapshot[field] = deepCopy(raw[field])
	end
	state.testSnapshot = snapshot

	local pits = AdminService.playablePits()
	for _, pit in pits do
		state.deepest[pit] = Config.Pit.Layers
		state.unlockedPit = math.max(state.unlockedPit, pit)
		state.bestPit = math.max(state.bestPit, pit) -- para probar la compra de desbloqueos
	end
	state.tier = #Config.Tiers
	state.testMode = true
	state.rainbowUntil = nil
	state.fever = nil
	return true, nil
end

-- Apaga el modo prueba y restaura la copia. Devuelve (false, "NotOn" | "Busy") si no se puede.
function AdminService.disable(state: PlayerState.State): (boolean, string?)
	if not state.testMode or state.testSnapshot == nil then
		return false, "NotOn"
	end
	if state.travelling then
		return false, "Busy"
	end
	local raw = state :: any
	for _, field in SNAPSHOT_FIELDS do
		raw[field] = deepCopy(state.testSnapshot[field])
	end
	state.testMode = false
	state.rainbowUntil = nil
	state.fever = nil
	state.testSnapshot = nil
	return true, nil
end

-- Suma dinero de prueba (también a lo ganado en la ronda, para que el prestigio dé Cristales).
function AdminService.addMoney(state: PlayerState.State): (boolean, string?)
	if not state.testMode then
		return false, "NotOn"
	end
	state.money += Config.Admin.MoneyStep
	state.roundEarned += Config.Admin.MoneyStep
	return true, nil
end

-- Suma Cristales de prueba (para probar las mejoras permanentes). Al apagar vuelven los de antes.
function AdminService.addCrystals(state: PlayerState.State): (boolean, string?)
	if not state.testMode then
		return false, "NotOn"
	end
	state.crystals += Config.Admin.CrystalStep
	return true, nil
end

-- "Día +1": simula que el último reclamo diario fue un día antes, para probar la racha sin esperar.
function AdminService.nextDay(state: PlayerState.State): (boolean, string?)
	if not state.testMode then
		return false, "NotOn"
	end
	if state.dailyLast > 0 then
		state.dailyLast -= 1
	end
	return true, nil
end

return AdminService
