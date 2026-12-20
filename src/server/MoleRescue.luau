--!strict
local Mole = require(game:GetService("ReplicatedStorage").Shared.MoleProgress)
local State = require(script.Parent.PlayerState)
local Pit = require(script.Parent.PitService)
local Cosmetics = require(script.Parent.CosmeticService)
local Rescue = {}

function Rescue.mark(s: State.State, pos: Vector3)
	local slot = s.slot
	if not s.saveEnabled or not slot or not s.pit or s.moleProgress < Mole.Start or s.moleProgress >= Mole.Done then return end
	local top = Pit.topOpenLayer(slot)
	if not top then return end
	local pits = workspace:FindFirstChild("Pits")
	local node = pits and pits:FindFirstChild("Slot_"..slot)
	local blocks = node and node:FindFirstChild("Blocks")
	local layer = blocks and blocks:FindFirstChild("Layer_"..top)
	if not layer then return end
	local candidates: {BasePart} = {}
	local left = Mole.Done-s.moleProgress
	for _,p in layer:GetChildren() do
		if not p:IsA("BasePart") or p:GetAttribute("Owner") ~= s.userId or p:GetAttribute("Pit") ~= s.pit
			or not p:GetAttribute("Ore") or p:GetAttribute("Special") or p:GetAttribute("VeinEnds") or p:GetAttribute("Buried") then continue end
		if p:GetAttribute("MoleRock") then
			left -= 1
		else
			table.insert(candidates,p)
		end
	end
	if left <= 0 then return end
	table.sort(candidates,function(a,b) return (a.Position-pos).Magnitude < (b.Position-pos).Magnitude end)
	for i=1,math.min(left,#candidates) do
		local p = candidates[i]
		p:SetAttribute("MoleRock",true)
		p:AddTag("RescateTopo")
	end
end

-- Se invoca solo después de una extracción aceptada. El área cuenta para descubrirlo, nunca para liberarlo.
function Rescue.mined(s: State.State, pos: Vector3, marked: boolean, amount: number): boolean
	if not s.saveEnabled or not s.pit or s.moleProgress >= Mole.Done then return false end
	if s.moleProgress < Mole.Start then
		s.moleProgress = math.min(Mole.Start,s.moleProgress+amount)
	elseif marked then
		s.moleProgress += 1
	end
	s.permDirty = true
	if s.moleProgress == Mole.Done then
		if s.equippedPet == "" then Cosmetics.equip(s,"Pet",Mole.Id) end
		return true
	end
	Rescue.mark(s,pos)
	return false
end
return Rescue
