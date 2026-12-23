--!strict
-- Reglas puras del stand de skins: qué piezas tiene un jugador y qué se puede equipar.
-- Lo que se tiene no se guarda: sale de los prestigios, del pozo más hondo alcanzado, de los jefes vencidos y de los pases comprados.

local CosmeticConfig = require(script.Parent.CosmeticConfig)
local Mole = require(script.Parent.MoleProgress)

local Cosmetics = {}

-- Piezas que tiene el jugador. `passes` tiene true por id de pieza con su pase comprado.
function Cosmetics.owned(prestiges: number, bestPit: number, passes: { [string]: boolean }, progress: number?,
	boss: { [number]: number }?): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	for _, item in CosmeticConfig.items do
		local has = (item.unlock == "Free")
			or (item.unlock == "Prestige" and prestiges >= 1)
			or (item.unlock == "Pit10" and bestPit >= 10)
			or (item.unlock == "Boss5" and boss ~= nil and boss[5] ~= nil)
			or (item.unlock == "Pass" and passes[item.id] == true)
		if has and not (item.id == Mole.Id and progress and progress < Mole.Done) then
			owned[item.id] = true
		end
	end
	return owned
end

-- ¿`slot` es una ranura y `id` es "" (quitar) o una pieza de esa ranura? Acepta cualquier valor.
function Cosmetics.validEquip(slot: any, id: any): boolean
	if slot ~= "Hat" and slot ~= "Back" and slot ~= "Pet" then
		return false
	end
	if id == "" then
		return true
	end
	local item = if typeof(id) == "string" then CosmeticConfig.byId[id] else nil
	return item ~= nil and item.slot == slot
end

-- Piezas que están en `after` y no en `before`, en el orden del stand.
function Cosmetics.newlyOwned(before: { [string]: boolean }, after: { [string]: boolean }): { string }
	local new = {}
	for _, item in CosmeticConfig.items do
		if after[item.id] and not before[item.id] then
			table.insert(new, item.id)
		end
	end
	return new
end

-- Qué falta para una pieza que se gana jugando; nil para las demás.
function Cosmetics.lockText(id: string): string?
	if id == Mole.Id then return "Rescátalo en la mina" end
	local item = CosmeticConfig.byId[id]
	if item and item.unlock == "Prestige" then
		return "Haz tu primer prestigio"
	elseif item and item.unlock == "Pit10" then
		return "Llega al Pozo 10"
	elseif item and item.unlock == "Boss5" then
		return "Vence a Brumito en el Pozo 5"
	end
	return nil
end

-- Texto del botón de un pase. `live` es el precio que Roblox le cobra a este jugador (con precios administrados
-- cambia según la región); si no llegó o es raro, se muestra el de la config.
function Cosmetics.priceText(item: CosmeticConfig.Item, live: number?): string
	local price = if typeof(live) == "number" and live == live and live >= 0 and live < math.huge
		then math.floor(live)
		else item.price or 0
	return string.format("R$ %d", price)
end

return Cosmetics
