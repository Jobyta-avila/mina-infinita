--!strict
local player = game:GetService("Players").LocalPlayer
local Storage = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")
local Shared = Storage.Shared
local Config = require(Shared.Config)
local Goals = require(Shared.QuickGoals)
local Mole = require(Shared.MoleProgress)
local Rescue = require(script.Parent.MoleView)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local Art = require(script.Parent.VetaArt)
local Screen = require(script.Parent.HudScreen)
local Floating = require(script.Parent.FloatingText)
local Effects = require(script.Parent.HitEffects)
local ChestAnim = require(script.Parent.ChestAnim)
local PitAccent = require(Shared.PitAccent)
local View = {}
local gold = Color3.fromRGB(255,207,94)
local mint = Color3.fromRGB(109,255,209)
local notice, untilTime = "",0
local buriedPit: number? = nil -- pozo del último cofre que asomó, para el color de su gema

local function chest(parent: Instance, pos: Vector3, pit: number?): Model?
	local template = Storage:FindFirstChild("BuriedArt")
	if not template or not template:IsA("Model") then return nil end
	local model = template:Clone()
	model.Name = "TesoroLocal"
	model:ScaleTo(.82)
	for _,p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow = false,false,false,false
		end
	end
	local jewel = model:FindFirstChild("Gema")
	if jewel and jewel:IsA("BasePart") then jewel.Color = PitAccent.gem(pit) or jewel.Color end
	local box = model:GetBoundingBox()
	-- medio stud más arriba que la mitad, para que la gema asome de la roca
	model:PivotTo(CFrame.new(pos+Vector3.yAxis*.5)*box:ToObjectSpace(model:GetPivot()))
	local light = Instance.new("PointLight")
	light.Color,light.Range,light.Brightness = gold,8,.6
	light.Parent = model:FindFirstChild("Tapa")
	model.Parent = parent
	return model
end

local function reveal(p: Instance)
	if not p:IsA("BasePart") or p:GetAttribute("Owner") ~= player.UserId or p:FindFirstChild("PistaCofre") then return end
	local pos = p.Position + Vector3.yAxis*(p.Size.Y/2)
	buriedPit = p:GetAttribute("Pit") :: number?
	local model = chest(p,pos,buriedPit)
	if model then
		local glow = Instance.new("Highlight")
		glow.Adornee,glow.FillTransparency,glow.OutlineColor = model,.82,gold
		glow.FillColor = gold
		glow.Parent = model
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PistaCofre"
	gui.Size = UDim2.fromOffset(162,30)
	gui.StudsOffsetWorldSpace = Vector3.yAxis*(p.Size.Y/2+2)
	gui.AlwaysOnTop,gui.MaxDistance = true,48
	local text = Art.text(gui,"Pista",0,15,162,16,gold)
	text.Text = "¡Pica aquí!"
	text.TextStrokeTransparency = .05
	gui.Parent = p
end

local function open(position: Vector3, coins: number, gem: boolean?)
	local pos = position + Vector3.yAxis*(Config.Pit.BlockSize/2)
	local function celebrate()
		Effects.special(pos,"Chest",gold,{})
		Floating.world(pos+Vector3.yAxis*2.2,Formulas.formatGain(coins)..(if gem then "  +1 CRISTAL" else ""),gold,true)
	end
	local model = chest(workspace,pos,buriedPit)
	if model then
		ChestAnim.playBuried(model,gem == true,celebrate)
	else
		celebrate()
	end
end

function View.start()
	Rescue.start()
	Tags:GetInstanceAddedSignal("CofreEnterrado"):Connect(reveal)
	for _,p in Tags:GetTagged("CofreEnterrado") do reveal(p) end
	Remotes.get("Notify").OnClientEvent:Connect(function(code, pay, pos)
		if code=="MoleFreed" then
			Rescue.free(pos)
			notice = if pay then "¡El topo te sigue!" else "¡Topo en tu colección!"
			untilTime = os.clock()+4
			return
		end
		if code ~= "QuickReward" then return end
		if pay.chest and typeof(pos) == "Vector3" then open(pos,pay.chest,pay.gem) end
		if pay.completed > 0 then
			local prize = if pay.coins > 0 then Formulas.formatGain(pay.coins) else ""
			if pay.crystals > 0 then prize ..= " +1 cristal" end
			notice = (if pay.completed > 1 then "¡"..pay.completed.." misiones! " else "¡Misión lista! ")..prize
			untilTime = os.clock()+2.1
		end
	end)
end

local function panel(parent: Instance,color: Color3): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3,f.BorderSizePixel = color,0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,9)
	corner.Parent = f
	f.Parent = parent
	return f
end

-- Devuelve el recuadro para que otras piezas (la Fiebre minera) se coloquen debajo.
function View.mount(root: Frame, compact: boolean, margin: number): Frame
	local box = panel(root,Color3.fromHex("312947"))
	box.Name = "MisionRapida"
	box.Visible = false
	box.Size = UDim2.fromOffset(Screen.Phone.QuestWidth,Screen.Left.QuestHeight)
	box.Position = UDim2.fromOffset(if compact then Screen.Phone.QuestLeft else 28+margin,if compact then Screen.Phone.QuestTop else Screen.Left.QuestTop+margin)
	local scale = Instance.new("UIScale")
	scale.Scale = if compact then Screen.Phone.QuestScale else 1
	scale.Parent = box
	local border = Instance.new("UIStroke")
	border.Thickness,border.Color = 2,Color3.fromHex("19142B")
	border.Parent = box
	local title = Art.text(box,"Mision",12,15,131,14,gold,Enum.TextXAlignment.Left)
	local reward = Art.text(box,"Premio",140,15,85,14,mint,Enum.TextXAlignment.Right)
	local label = Art.text(box,"Objetivo",12,38,214,17,Color3.fromHex("FFF6DD"),Enum.TextXAlignment.Left)
	local track = panel(box,Color3.fromHex("181327"))
	track.Position,track.Size = UDim2.fromOffset(12,55),UDim2.fromOffset(214,6)
	local fill = panel(track,gold)
	local last = ""
	local elapsed = 1
	local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
		elapsed+=dt
		if elapsed < .1 then return end
		elapsed=0
		local step = player:GetAttribute("QuickStep")
		local item = step and Goals.List[step]
		if not item then return end
		local win = os.clock()<untilTime
		local n = player:GetAttribute("QuickProgress") or 0
		local left = player:GetAttribute("BuriedLeft") or 0
		local inside = player:GetAttribute("InPit")==true
		box.Visible = not Screen.leftBusy and (win or inside or item.key=="sold" or item.key=="upgrade")
		local progress = player:GetAttribute("MoleProgress") or Mole.Done
		if inside and progress>=Mole.Start and progress<Mole.Done and not win then
			local done = progress-Mole.Start
			local key = "Topo"..done
			if last ~= key then
				last = key
				title.Text = "¡SALVA AL TOPO!"
				reward.Text = done.."/"..Mole.Rocks
				label.Text = "Pica las rocas verdes"
				fill.BackgroundColor3 = mint
				fill.Size = UDim2.fromScale(done/Mole.Rocks,1)
			end
			return
		end
		local objective = item.text
		if item.key=="chest" then
			if left>0 then objective = "Cofre en "..left.." bloques"
			elseif inside then objective = "Pica la roca del cofre" end
		elseif item.target>1 then objective ..= "  "..n.."/"..item.target end
		local key = if win then notice else tostring(step)..objective
		if key == last then return end
		last=key
		title.Text = if win then "COMPLETADA" else "MISIÓN RÁPIDA"
		reward.Text = if win then "✓" elseif item.coins==0 then "+1 cristal" else "+$"..item.coins
		label.Text = if win then notice else objective
		fill.BackgroundColor3 = if win then mint else gold
		fill.Size = UDim2.fromScale(if win then 1 else math.clamp(n/item.target,0,1),1)
	end)
	root.Destroying:Once(function() connection:Disconnect() end)
	return box
end
return View
