--!strict
-- Leaderboards globales: las 5 métricas históricas de cada jugador, su subida a las OrderedDataStore y la lectura
-- del top. Los almacenes siempre se reciben por parámetro: este módulo no toca DataStoreService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local Museum = require(Shared.Museum)
local MuseumConfig = require(Shared.MuseumConfig)
local PlayerState = require(script.Parent.PlayerState)

export type OrderedStore = {
	SetAsync: (self: any, key: string, value: number) -> (),
	GetSortedAsync: (self: any, ascending: boolean, pageSize: number) -> any,
}

export type Entry = { userId: number, value: number }

local LeaderboardService = {}

-- Métrica del mejor tiempo del fondo de un pozo: parkour o jefe.
function LeaderboardService.parkourMetric(pit: number): string
	return BossConfig.timeMetric(pit)
end

-- Las 5 métricas del jugador, enteras y >= 0, más el mejor tiempo de cada parkour vencido.
function LeaderboardService.stats(state: PlayerState.State): { [string]: number }
	local relics = 0
	for _, has in state.relics do
		if has then
			relics += 1
		end
	end
	local monuments = 0
	for _, mon in MuseumConfig.Monuments do
		local progress = state.museum[mon.id]
		if progress and Museum.isDone(progress, mon) then
			monuments += 1
		end
	end
	local out: { [string]: number } = {
		Prestiges = state.prestiges,
		MaxDepthScore = state.maxDepth,
		BlocksMinedTotal = state.blocksMined,
		RelicsFound = relics,
		MonumentsBuilt = monuments,
	}
	for pit, ms in state.parkour do
		if not BossConfig.forPit(pit) then -- donde ahora hay jefe, el tiempo del parkour viejo ya no compite
			out[LeaderboardService.parkourMetric(pit)] = ms
		end
	end
	for pit, ms in state.boss do
		out[LeaderboardService.parkourMetric(pit)] = ms
	end
	return out
end

-- Reintenta fn hasta Retries veces, como el guardado.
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

-- Sube las métricas que cambiaron desde `last` (lo último subido de este jugador) y lo actualiza por cada éxito.
-- Nada en modo prueba ni si la carga no salió bien. Devuelve true si todo lo pendiente se subió.
function LeaderboardService.push(stores: { [string]: OrderedStore }, state: PlayerState.State, last: { [string]: number },
	wait: ((seconds: number) -> ())?): boolean
	if state.testMode or not state.saveEnabled then
		return false
	end
	local key = "u_" .. state.userId
	local allOk = true
	for metric, value in LeaderboardService.stats(state) do
		local store = stores[metric]
		if store and last[metric] ~= value then
			if attempt(function()
				store:SetAsync(key, value)
			end, wait) then
				last[metric] = value
			else
				allOk = false
			end
		end
	end
	return allOk
end

-- Los n primeros de mayor a menor (o de menor a mayor con ascending, para los tiempos), o nil si el almacén falló.
-- Las claves que no son "u_<id>" se saltan.
function LeaderboardService.fetchTop(store: OrderedStore, n: number, ascending: boolean?): { Entry }?
	local ok, page = pcall(function()
		return store:GetSortedAsync(ascending == true, n):GetCurrentPage()
	end)
	if not ok or typeof(page) ~= "table" then
		return nil
	end
	local top: { Entry } = {}
	for _, row in page do
		local userId = tonumber(string.match(tostring(row.key), "^u_(%d+)$"))
		if userId and typeof(row.value) == "number" then
			table.insert(top, { userId = userId, value = row.value })
		end
	end
	return top
end

return LeaderboardService
