--!strict
local Tags = game:GetService("CollectionService")
local Storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Mole = require(Storage.Shared.MoleProgress)
local parts = require(script.Parent.MoleCage)
local Art = require(script.Parent.VetaArt)
local Effects = require(script.Parent.HitEffects)
local View = {}
local mint = Color3.fromRGB(67,255,193)
local cage: Model? = nil
local hint: TextLabel? = nil
local marks: {[BasePart]: Highlight} = {}
local function clear()
	if cage then cage:Destroy() end
	cage,hint=nil,nil
	for p,h in marks do h:Destroy() marks[p]=nil end
end

local function make(at: Vector3)
	local pets = Storage:FindFirstChild("Cosmetics")
	local pet = pets and pets:FindFirstChild(Mole.Id)
	if not pet or not pet:IsA("Model") then return end
	local model = Instance.new("Model")
	model.Name = "JaulaTopoLocal"
	local anchor = CFrame.new(at)
	for _,row in parts do
		local p = Instance.new("Part")
		p.Size = Vector3.new(row[5],row[6],row[7])
		p.CFrame = anchor*CFrame.new(row[2],row[3],row[4])
		p.Color = Color3.fromHex(row[1])
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
	end
	local mole = pet:Clone()
	local box = mole:GetBoundingBox()
	mole:PivotTo(anchor*CFrame.new(0,1.05,0)*CFrame.Angles(0,math.pi,0)*box:ToObjectSpace(mole:GetPivot()))
	mole.Parent = model
	for _,p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow = false,false,false,false
		end
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Ayuda"
	gui.Size = UDim2.fromOffset(200,34)
	gui.Adornee = mole.PrimaryPart
	gui.StudsOffsetWorldSpace = Vector3.yAxis*2
	gui.MaxDistance,gui.AlwaysOnTop = 52,true
	local text = Art.text(gui,"Pista",0,17,200,17,mint)
	text.TextStrokeTransparency = .05
	gui.Parent = model
	hint = text
	model.Parent = workspace
	cage = model
end

local function refresh()
	local n = player:GetAttribute("MoleProgress") or Mole.Done
	if n<Mole.Start or n>=Mole.Done or not player:GetAttribute("InPit") then clear() return end
	local found: {[BasePart]: boolean} = {}
	local center = Vector3.zero
	local count = 0
	for _,p in Tags:GetTagged("RescateTopo") do
		if not p:IsA("BasePart") or not p:IsDescendantOf(workspace) or p:GetAttribute("Owner")~=player.UserId then continue end
		center += p.Position + Vector3.yAxis*(p.Size.Y/2)
		count+=1
		found[p]=true
		if not marks[p] then
			local h=Instance.new("Highlight")
			h.Adornee,h.FillColor,h.OutlineColor = p,mint,mint
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.FillTransparency = .53
			h.Parent = p
			marks[p]=h
		end
	end
	for p,h in marks do if not found[p] then h:Destroy() marks[p]=nil end end
	if count==0 then clear() return end
	if not cage then make(center/count) end
	if hint then hint.Text = "¡Ayúdame!  "..(n-Mole.Start).."/"..Mole.Rocks end
end

function View.start()
	local function changed() task.defer(refresh) end
	Tags:GetInstanceAddedSignal("RescateTopo"):Connect(changed)
	Tags:GetInstanceRemovedSignal("RescateTopo"):Connect(changed)
	player:GetAttributeChangedSignal("MoleProgress"):Connect(changed)
	player:GetAttributeChangedSignal("InPit"):Connect(changed)
	refresh()
end

function View.free(pos: Vector3)
	local point = if cage then cage:GetPivot().Position else pos+Vector3.yAxis*2
	clear()
	Effects.special(point,"Rescue",mint,{})
end
return View
