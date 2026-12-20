--!strict
-- Un recorrido inicial y expediciones repetibles. El progreso no depende del número de capa.
local Goals = {}
Goals.FirstChest = 5
Goals.NextMin, Goals.NextMax = 32, 48
Goals.ChestValues = {5, 8, 12}
Goals.CrystalEvery = 4
Goals.List = {
	{key="mined", text="Rompe 5 bloques", target=5, coins=15},
	{key="chest", text="Desentierra el cofre", target=1, coins=10},
	{key="special", text="Rompe un especial", target=1, coins=15},
	{key="sold", text="Vende minerales", target=1, coins=25},
	{key="upgrade", text="Compra una mejora", target=1, coins=15},
	{key="combo", text="Logra un combo x10", target=10, coins=0},
	{key="mined", text="Rompe 15 bloques", target=15, coins=25},
	{key="special", text="Rompe un especial", target=1, coins=25},
	{key="chest", text="Desentierra el cofre", target=1, coins=40},
	{key="sold", text="Vende minerales", target=1, coins=30},
}
Goals.RepeatFrom = 7
export type Progress = {[string]: number}

local function integer(v: any, default: number, limit: number): number
	if typeof(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return default end
	return math.clamp(math.floor(v),0,limit)
end

function Goals.clean(raw: any): Progress
	local r = if typeof(raw) == "table" then raw else {}
	local goal = math.max(1,integer(r.step,1,#Goals.List))
	local opened = integer(r.opened,0,1e9)
	local need = if opened == 0 then Goals.FirstChest else math.max(Goals.NextMin,integer(r.need,Goals.NextMin,Goals.NextMax))
	local result: Progress = {step=goal, opened=opened, need=need, charge=integer(r.charge,0,need)}
	for _, item in Goals.List do result[item.key] = integer(r[item.key],0,item.target) end
	return result
end

return Goals
