--!strict
-- Guardado de lo permanente (Cristales, mejoras de cristal y prestigios) en un almacén tipo DataStore.
-- El almacén siempre se recibe por parámetro: este módulo no toca DataStoreService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)
local Museum = require(Shared.Museum)
local Cosmetics = require(Shared.Cosmetics)
local PlayerState = require(script.Parent.PlayerState)

export type Store = {
	GetAsync: (self: any, key: string) -> any,
	UpdateAsync: (self: any, key: string, fn: (any) -> any) -> any,
}

export type PermData = {
	version: number,
	crystals: number,
	perks: { [string]: number },
	prestiges: number,
	startPit: number,
	bestPit: number,
	equippedHat: string,
	equippedBack: string,
	relics: { [string]: boolean },
	titles: { [string]: boolean },
	equippedTitle: string,
	museum: { [string]: { [string]: number } },
}

local SaveService = {}

function SaveService.key(userId: number): string
	return "u_" .. userId
end

-- Entero >= 0; cualquier otra cosa pasa a 0 y los decimales se redondean hacia abajo.
local function count(value: any): number
	if typeof(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end
	if value == math.huge then
		return 0
	end
	return math.floor(value)
end

-- Último pozo jugable (el Pozo 11 "???" no cuenta).
local LAST_PIT = 1
while Formulas.pitAvailable(LAST_PIT + 1) do
	LAST_PIT += 1
end

-- Pozo guardado: entero entre 1 y `max`; cualquier otra cosa pasa a 1.
local function pit(value: any, max: number): number
	if typeof(value) ~= "number" or value ~= value or value < 1 then
		return 1
	end
	return math.min(math.floor(value), max)
end

function SaveService.clean(raw: any): PermData
	local source: { [any]: any } = if typeof(raw) == "table" then raw else {}
	local rawPerks: { [any]: any } = if typeof(source.perks) == "table" then source.perks else {}
	local perks: { [string]: number } = {}
	for id, def in Config.Prestige.Perks do
		perks[id] = math.min(count(rawPerks[id]), def.max)
	end
	-- Solo reliquias que existen y con valor true; los títulos salen de ellas, nunca de lo guardado.
	local rawRelics: { [any]: any } = if typeof(source.relics) == "table" then source.relics else {}
	local relics: { [string]: boolean } = {}
	for id, has in rawRelics do
		if has == true and typeof(id) == "string" and RelicConfig.byId[id] then
			relics[id] = true
		end
	end
	local titles = Relics.titlesFrom(relics)
	local equipped = source.equippedTitle
	local bestPit = pit(source.bestPit, LAST_PIT)
	return {
		version = Config.Save.Version,
		crystals = count(source.crystals),
		perks = perks,
		prestiges = count(source.prestiges),
		startPit = pit(source.startPit, bestPit),
		bestPit = bestPit,
		-- Lo puesto del stand: solo un id de esa ranura. No se comprueba si lo tiene (un pase puede no estar
		-- confirmado todavía): eso lo decide CosmeticService.worn al ponerlo.
		equippedHat = if source.equippedHat ~= "" and Cosmetics.validEquip("Hat", source.equippedHat)
			then source.equippedHat
			else "",
		equippedBack = if source.equippedBack ~= "" and Cosmetics.validEquip("Back", source.equippedBack)
			then source.equippedBack
			else "",
		relics = relics,
		titles = titles,
		equippedTitle = if typeof(equipped) == "string" and titles[equipped] then equipped else "",
		museum = Museum.sanitize(source.museum),
	}
end

function SaveService.snapshot(state: PlayerState.State): PermData
	return SaveService.clean({
		crystals = state.crystals,
		perks = state.perks,
		prestiges = state.prestiges,
		startPit = state.startPit,
		bestPit = state.bestPit,
		equippedHat = state.equippedHat,
		equippedBack = state.equippedBack,
		relics = state.relics,
		equippedTitle = state.equippedTitle,
		museum = state.museum,
	})
end

-- Reintenta fn hasta Retries veces, esperando RetryBaseSeconds × 2^(n−1) entre intentos.
local function attempt(fn: () -> (), wait: ((number) -> ())?): boolean
	local pause = wait or task.wait
	for n = 1, Config.Save.Retries do
		if pcall(fn) then
			return true
		end
		if n < Config.Save.Retries then
			pause(Config.Save.RetryBaseSeconds * 2 ^ (n - 1))
		end
	end
	return false
end

function SaveService.loadInto(store: Store, state: PlayerState.State, wait: ((seconds: number) -> ())?): boolean
	local raw: any = nil
	local ok = attempt(function()
		raw = store:GetAsync(SaveService.key(state.userId))
	end, wait)
	if not ok then
		state.loadFailed = true
		state.saveEnabled = false
		return false
	end
	local data = SaveService.clean(raw)
	state.crystals = data.crystals
	state.perks = data.perks
	state.prestiges = data.prestiges
	state.relics = data.relics
	state.titles = data.titles
	state.equippedTitle = data.equippedTitle
	state.museum = data.museum
	state.startPit = data.startPit
	state.bestPit = data.bestPit
	state.equippedHat = data.equippedHat
	state.equippedBack = data.equippedBack
	state.money += Formulas.perkEffect("Capital", data.perks.Capital or 0)
	PlayerState.applyStart(state)
	state.saveEnabled = true
	state.permDirty = false
	return true
end

-- Un solo guardado a la vez por jugador. Si llega otro mientras uno corre, no lanza un UpdateAsync en
-- paralelo: lo marca con saveAgain y devuelve true; el guardado en curso vuelve a guardar al terminar
-- si quedaron cambios. Así quien espera (BindToClose) solo tiene que esperar al guardado en curso.
function SaveService.save(store: Store, state: PlayerState.State, wait: ((seconds: number) -> ())?): boolean
	if not state.saveEnabled or state.testMode then
		return false -- en modo prueba nada llega al DataStore; al apagarlo se restaura lo de antes
	end
	if state.saving then
		state.saveAgain = true
		return true
	end
	state.saving = true
	local key = SaveService.key(state.userId)
	local ok = false
	repeat
		state.saveAgain = false
		ok = attempt(function()
			-- El modo prueba pudo prenderse mientras este guardado esperaba: entonces ya no se escribe nada.
			if state.testMode then
				return
			end
			-- Se limpia antes de cada intento: un cambio que llegue mientras el guardado espera vuelve a marcarla.
			state.permDirty = false
			store:UpdateAsync(key, function(): any
				if state.testMode then
					return nil -- nil cancela la escritura
				end
				-- La foto se toma al escribir, en cada intento: un reintento tardío nunca escribe datos viejos.
				return SaveService.snapshot(state)
			end)
		end, wait)
		if not ok then
			state.permDirty = true
		end
	until state.testMode or not (state.saveAgain and state.permDirty)
	state.saveAgain = false
	state.saving = false
	return ok
end

return SaveService
