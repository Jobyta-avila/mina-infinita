--!strict
-- Guardado de lo permanente (Cristales, mejoras de cristal y prestigios) en un almacén tipo DataStore.
-- El almacén siempre se recibe por parámetro: este módulo no toca DataStoreService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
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

function SaveService.clean(raw: any): PermData
	local source: { [any]: any } = if typeof(raw) == "table" then raw else {}
	local rawPerks: { [any]: any } = if typeof(source.perks) == "table" then source.perks else {}
	local perks: { [string]: number } = {}
	for id, def in Config.Prestige.Perks do
		perks[id] = math.min(count(rawPerks[id]), def.max)
	end
	return {
		version = Config.Save.Version,
		crystals = count(source.crystals),
		perks = perks,
		prestiges = count(source.prestiges),
	}
end

function SaveService.snapshot(state: PlayerState.State): PermData
	return SaveService.clean({
		crystals = state.crystals,
		perks = state.perks,
		prestiges = state.prestiges,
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
	state.money += Formulas.perkEffect("Capital", data.perks.Capital or 0)
	state.saveEnabled = true
	state.permDirty = false
	return true
end

function SaveService.save(store: Store, state: PlayerState.State, wait: ((seconds: number) -> ())?): boolean
	if not state.saveEnabled then
		return false
	end
	-- Se limpia antes de tomar la foto: un cambio que llegue mientras el guardado espera vuelve a marcarla.
	state.permDirty = false
	local data = SaveService.snapshot(state)
	local ok = attempt(function()
		store:UpdateAsync(SaveService.key(state.userId), function()
			return data
		end)
	end, wait)
	if not ok then
		state.permDirty = true
	end
	return ok
end

return SaveService
