--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Goals = require(Shared.QuickGoals)
local Formulas = require(Shared.Formulas)
local Pit = require(script.Parent.PitService)
local State = require(script.Parent.PlayerState)
local rng = Random.new()
local Excavation = {}
export type Pay = {completed: number, coins: number, crystals: number, chest: number?, gem: boolean?}

local function ready(s: State.State): boolean
	return s.saveEnabled or s.loadFailed or s.testMode
end

local function finish(s: State.State, pay: Pay)
	local q = s.quests
	-- Reconocer también acciones hechas antes de llegar a su tarjeta.
	for _ = 1,#Goals.List do
		local item = Goals.List[q.step]
		if q[item.key] < item.target then break end
		pay.completed += 1
		if item.coins == 0 then pay.crystals += 1 else pay.coins += item.coins end
		q.step += 1
		if q.step == Goals.RepeatFrom or q.step > #Goals.List then
			q.step = Goals.RepeatFrom
			for _,def in Goals.List do q[def.key] = 0 end
			break
		end
	end
	s.money += pay.coins + (pay.chest or 0)
	s.roundEarned += pay.coins + (pay.chest or 0)
	s.crystals += pay.crystals + (if pay.gem then 1 else 0)
	s.permDirty = true
end

function Excavation.action(s: State.State, key: "sold" | "upgrade"): Pay?
	if not ready(s) then return nil end
	s.quests[key] = 1
	local pay: Pay = {completed=0,coins=0,crystals=0}
	finish(s,pay)
	return pay
end

-- El bloque es el único objetivo interactivo. La miniatura local nunca colisiona.
function Excavation.reveal(s: State.State, pos: Vector3): BasePart?
	local slot = s.slot
	if not slot or not s.pit or s.quests.charge < s.quests.need then return nil end
	local top = Pit.topOpenLayer(slot)
	if not top then return nil end
	local root = workspace:FindFirstChild("Pits")
	local node = root and root:FindFirstChild("Slot_"..slot)
	local blocks = node and node:FindFirstChild("Blocks")
	local layer = blocks and blocks:FindFirstChild("Layer_"..top)
	if not layer then return nil end
	local best: BasePart? = nil
	local distance = math.huge
	for _,p in layer:GetChildren() do
		if not p:IsA("BasePart") or p:GetAttribute("Owner") ~= s.userId or p:GetAttribute("Pit") ~= s.pit
			or not p:GetAttribute("Ore") or p:GetAttribute("Special") or p:GetAttribute("VeinEnds") or p:GetAttribute("MoleRock") then continue end
		if p:GetAttribute("Buried") then return p end
		local d = (p.Position-pos).Magnitude
		if d < distance then best,distance = p,d end
	end
	if best then
		best:SetAttribute("Buried",true)
		best:AddTag("CofreEnterrado")
	end
	return best
end

function Excavation.mined(s: State.State, pos: Vector3, ore: string, buried: boolean, amount: number, special: boolean): Pay?
	if not ready(s) or not s.pit then return nil end
	local q = s.quests
	local pay: Pay = {completed=0,coins=0,crystals=0}
	q.mined = math.min(15,q.mined+amount)
	if special then q.special = 1 end
	if s.fever then q.combo = math.max(q.combo,math.min(10,s.fever.count)) end
	if buried and q.charge >= q.need then
		q.opened += 1
		q.chest = 1
		q.charge = 0
		q.need = rng:NextInteger(Goals.NextMin,Goals.NextMax)
		local values = Goals.ChestValues
		local units = values[rng:NextInteger(1,#values)]
		pay.chest = Formulas.sellValue({[ore]=units},State.valueMult(s))
		pay.gem = q.opened % Goals.CrystalEvery == 0
	else
		q.charge = math.min(q.need,q.charge+amount)
	end
	finish(s,pay)
	if q.charge >= q.need then Excavation.reveal(s,pos) end
	return pay
end

return Excavation
