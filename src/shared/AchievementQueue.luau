--!strict
-- Qué dice el aviso de un emblema. Función pura: el servidor manda los ids ganados y varios de golpe van en un solo aviso.

local AchievementConfig = require(script.Parent.AchievementConfig)

local AchievementQueue = {}

export type Item = { id: string, top: string, title: string, detail: string, rarity: string }

local RANK: { [string]: number } = {}
for rank, rarity in AchievementConfig.RarityOrder do
	RANK[rarity] = rank
end

function AchievementQueue.item(ids: any): Item?
	if typeof(ids) ~= "table" then
		return nil
	end
	local n = 0
	local best: AchievementConfig.Achievement? = nil -- el más raro: su medalla y su color van en el aviso
	for _, id in ids do
		local a = if typeof(id) == "string" then AchievementConfig.byId[id] else nil
		if a then
			n += 1
			if not best or RANK[a.rarity] > RANK[best.rarity] then
				best = a
			end
		end
	end
	if not best then
		return nil
	end
	if n > 1 then
		return {
			id = best.id,
			top = "¡Emblemas ganados!",
			title = string.format("¡Ganaste %d emblemas!", n),
			detail = "Por lo que ya lograste en la mina.",
			rarity = best.rarity,
		}
	end
	return {
		id = best.id,
		top = "¡Emblema ganado! · " .. AchievementConfig.RarityName[best.rarity],
		title = best.name,
		detail = best.detail,
		rarity = best.rarity,
	}
end

return AchievementQueue
