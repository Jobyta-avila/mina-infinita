--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PlayerState = require(script.Parent.PlayerState)
local cfg = Config.Special
local Special = {}
export type Report = {kind: string?, bonus: number?, reward: string?, hits: {Vector3}, wave: Vector3?, offer: number?}

-- La misma memoria siempre recupera el mismo tablero, sin guardar nuevos datos por bloque.
function Special.layout(owner: number, pit: number, layer: number): {[number]: string}
	local n = Config.Pit.Width
	local seed = (owner % 2147483647) * 131 + pit * 7919
	local rng = Random.new(seed + layer * 104729)
	local x, z = rng:NextInteger(2, n-1), rng:NextInteger(2, n-1)
	local a = (x-1)*n + z
	local b = rng:NextInteger(1,n*n)
	while math.max(math.abs(math.floor((b-1)/n)+1-x), math.abs((b-1)%n+1-z)) < 2 do
		b = rng:NextInteger(1,n*n)
	end
	local first = if layer == 1 then "Bomb" elseif layer == 2 then "Bolt" elseif rng:NextNumber() < .6 then "Bomb" else "Bolt"
	local pool = {"Gold","Gold","Mystery","Rainbow"}
	local second = if layer == 1 then "Gold" elseif layer == 2 then "Mystery" elseif layer == 3 then "Rainbow" else pool[rng:NextInteger(1,#pool)]
	if layer == Random.new(seed):NextInteger(cfg.CrystalFrom,cfg.CrystalTo) then second = "Crystal" end
	return {[a]=first, [b]=second}
end

-- La bomba abarca el cuadrado 3x3. El rayo salta entre vecinos unidos por un lado.
function Special.targets(block: BasePart, kind: string, limit: number): {BasePart}
	local result: {BasePart} = {}
	local folder = block.Parent
	if not folder or limit <= 0 or (kind ~= "Bomb" and kind ~= "Bolt") then return result end
	local candidates: {BasePart} = {}
	for _, p in folder:GetChildren() do
		if p == block or not p:IsA("BasePart") or p:GetAttribute("Special") or p:GetAttribute("VeinEnds") or p:GetAttribute("Buried") or p:GetAttribute("MoleRock") then continue end
		if p:GetAttribute("Owner") ~= block:GetAttribute("Owner") or p:GetAttribute("Pit") ~= block:GetAttribute("Pit")
			or p:GetAttribute("Slot") ~= block:GetAttribute("Slot") or p:GetAttribute("Layer") ~= block:GetAttribute("Layer")
			or p:GetAttribute("Ore") ~= block:GetAttribute("Ore") or not p:GetAttribute("HP") then continue end
		table.insert(candidates,p)
	end
	local origin = block
	for _ = 1, math.min(limit, if kind == "Bomb" then 8 else cfg.ChainLength) do
		local best, distance = 0, math.huge
		for index, p in candidates do
			local dx = math.abs(p:GetAttribute("X") - origin:GetAttribute("X"))
			local dz = math.abs(p:GetAttribute("Z") - origin:GetAttribute("Z"))
			if math.max(dx,dz) == 1 and (kind == "Bomb" or dx+dz == 1) and dx+dz < distance then
				best, distance = index, dx+dz
			end
		end
		if best == 0 then break end
		local nextBlock = table.remove(candidates,best) :: BasePart
		table.insert(result,nextBlock)
		if kind == "Bolt" then origin = nextBlock end
	end
	return result
end

local rng = Random.new()
function Special.reward(state: PlayerState.State, ore: string, kind: string, now: number, report: Report)
	report.kind = kind
	local reward = kind
	if kind == "Mystery" then reward = if rng:NextNumber() < .5 then "Gold" else "Rainbow" end
	report.reward = reward
	if reward == "Gold" then
		local amount = Formulas.sellValue({[ore]=cfg.GoldBonus},PlayerState.valueMult(state))
		state.money += amount
		state.roundEarned += amount
		report.bonus = amount
	elseif reward == "Crystal" then
		state.crystals += 1
		state.permDirty = true
	elseif reward == "Rainbow" then
		state.rainbowUntil = now + cfg.Seconds
	end
end

return Special
