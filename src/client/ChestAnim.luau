--!strict
-- Abre los cofres con animación, solo en este cliente. ChestTiming dice la pose de cada instante.
-- El cofre de la sala lo abre el servidor de golpe: aquí se esconde, se anima una copia y al final vuelve el real.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local ChestTiming = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").ChestTiming)
local ChestEffects = require(script.Parent.ChestEffects)

local ChestAnim = {}

local GOLD = Color3.fromRGB(255, 205, 110)
local COIN = Color3.fromRGB(255, 200, 60)
local CRYSTAL = Color3.fromRGB(200, 150, 255)
local COINS = 7
local GRAVITY = 26

type Piece = { part: BasePart, size: Vector3, rel: CFrame }
type Rig = { root: CFrame, base: Piece, lid: Piece, gem: Piece? }
type Loose = { part: BasePart, velocity: Vector3, spin: number, size: Vector3 }

-- La bisagra: borde trasero inferior de la tapa, en el espacio de la tapa.
local function hingeOf(size: Vector3): CFrame
	return CFrame.new(0, -size.Y / 2, size.Z / 2)
end

-- Toma las medidas del cofre. Si la tapa ya está abierta, calcula dónde queda cerrada.
local function rigOf(model: Instance): Rig?
	local base, lid = model:FindFirstChild("Base"), model:FindFirstChild("Tapa")
	if not base or not base:IsA("BasePart") or not lid or not lid:IsA("BasePart") then
		return nil
	end
	local root = base.CFrame * CFrame.new(0, -base.Size.Y / 2, 0)
	local closed = lid.CFrame
	local tilt = math.acos(math.clamp(closed.UpVector:Dot(base.CFrame.UpVector), -1, 1))
	if tilt > 0.1 then
		local hinge = hingeOf(lid.Size)
		closed = closed * hinge * CFrame.Angles(-tilt, 0, 0) * hinge:Inverse()
	end
	local function piece(part: BasePart, cframe: CFrame): Piece
		return { part = part, size = part.Size, rel = root:ToObjectSpace(cframe) }
	end
	local gem = model:FindFirstChild("Gema")
	return {
		root = root,
		base = piece(base, base.CFrame),
		lid = piece(lid, closed),
		gem = if gem and gem:IsA("BasePart") then piece(gem, gem.CFrame) else nil,
	}
end

local function apply(rig: Rig, pose: ChestTiming.Pose, root: CFrame, clock: number)
	local shake = pose.shake
	local body = root
		* CFrame.new(math.sin(clock * 70) * 0.06 * shake, pose.lift, 0)
		* CFrame.Angles(0, 0, math.sin(clock * 55) * 0.05 * shake)
	local function place(piece: Piece): CFrame
		piece.part.Size = piece.size * pose.scale
		return body * CFrame.new(piece.rel.Position * pose.scale) * piece.rel.Rotation
	end
	rig.base.part.CFrame = place(rig.base)
	if rig.gem then
		rig.gem.part.CFrame = place(rig.gem)
	end
	local lid = place(rig.lid)
	local hinge = hingeOf(rig.lid.part.Size)
	rig.lid.part.CFrame = lid * hinge * CFrame.Angles(math.rad(pose.lid), 0, 0) * hinge:Inverse()
end

local function ghost(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

local function lightUp(rig: Rig)
	if rig.gem then
		rig.gem.part.Material = Enum.Material.Neon
	end
end

local function glowIn(part: BasePart, color: Color3, range: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 0
	light.Parent = part
	return light
end

-- Llama a step con los segundos que lleva hasta que devuelva false; cleanup corre siempre, una sola vez.
local function run(step: (number) -> boolean, cleanup: () -> ())
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		local ok, again = pcall(step, os.clock() - start)
		if not ok then
			warn("ChestAnim: " .. tostring(again))
		end
		if not ok or not again then
			connection:Disconnect()
			cleanup()
		end
	end)
end

-- Cofre del pico. base es la pieza real, que el servidor ya abrió.
function ChestAnim.playReward(base: BasePart)
	local chest = base.Parent
	local rig: Rig? = nil
	local copy: Instance? = nil
	if chest and chest:IsA("Model") and base:IsDescendantOf(workspace) then
		copy = chest:Clone()
		rig = if copy then rigOf(copy) else nil
	end
	if not chest or not copy or not rig then
		if copy then
			copy:Destroy()
		end
		ChestEffects.play(base)
		return
	end
	local rig = rig :: Rig
	local copy = copy :: Instance
	copy.Name = "CofreLocal"
	local prize = copy:FindFirstChild("PicoPremio") :: BasePart?
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			ghost(d)
			for _, tag in CollectionService:GetTags(d) do
				d:RemoveTag(tag)
			end
		elseif not d:IsA("SurfaceAppearance") then
			d:Destroy() -- luces, chispas y el botón de abrir son del cofre real
		end
	end
	local hidden: { BasePart } = {}
	for _, d in chest:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			table.insert(hidden, d)
		end
	end
	local reduced = GuiService.ReducedMotionEnabled
	local color = if rig.gem then rig.gem.part.Color else GOLD
	local light = glowIn(rig.base.part, color, 12)
	local prizeSize = if prize then prize.Size else Vector3.one
	local opened = false
	apply(rig, ChestTiming.reward(0, reduced), rig.root, 0)
	copy.Parent = workspace
	run(function(t)
		if not base:IsDescendantOf(workspace) then
			return false -- el pozo se borró a media animación
		end
		local pose = ChestTiming.reward(t, reduced)
		if pose.done then
			return false
		end
		apply(rig, pose, rig.root, t)
		if pose.gem > 0.3 then
			lightUp(rig)
		end
		light.Brightness = 0.7 * pose.gem * (1 - pose.fade)
		if not opened and t >= ChestTiming.RewardOpenAt then
			opened = true
			light.Color = GOLD
			ChestEffects.play(base)
		end
		if prize and pose.prize > 0 then
			local rise = if reduced then 1 else pose.prize
			local turn = if reduced then 0 else pose.prize * math.pi * 3
			prize.Size = prizeSize * (0.35 + 0.55 * math.min(rise * 1.6, 1))
			prize.CFrame = rig.root * CFrame.new(0, 1.3 + 2.6 * rise, 0) * CFrame.Angles(0, turn, 0)
			prize.Transparency = if reduced then math.max(1 - pose.prize * 2, pose.fade) else pose.fade
		end
		return true
	end, function()
		for _, part in hidden do
			part.LocalTransparencyModifier = 0
		end
		copy:Destroy()
	end)
end

local function coin(size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	ghost(part)
	return part
end

-- Monedas que saltan de la boca del cofre y, si toca, un cristal.
local function burst(rig: Rig, from: Vector3, withCrystal: boolean): { Loose }
	local all: { Loose } = {}
	local function throw(part: BasePart, out: number, up: number, angle: number)
		part.Position = from
		part.Parent = rig.base.part.Parent
		table.insert(all, {
			part = part,
			velocity = Vector3.new(math.cos(angle) * out, up, math.sin(angle) * out),
			spin = math.random() * 6 + 6,
			size = part.Size,
		})
	end
	for i = 1, COINS do
		throw(coin(Vector3.new(0.12, 0.6, 0.6), COIN), 3 + math.random() * 2.5, 9 + math.random() * 4,
			(i + math.random() * 0.5) / COINS * math.pi * 2)
	end
	if withCrystal then
		local gem = if rig.gem then rig.gem.part:Clone() else coin(Vector3.new(0.3, 0.8, 0.8), CRYSTAL)
		gem:ClearAllChildren()
		gem.Name = "Cristal"
		gem.Size = (if rig.gem then rig.gem.size else gem.Size) * 1.7
		gem.Color = CRYSTAL
		gem.Material = Enum.Material.Neon
		throw(gem, 0, 13, 0)
	end
	return all
end

-- Cofre enterrado. Se queda con el modelo (ya puesto en su lugar) y lo borra al terminar.
-- onOpen corre cuando salta la tapa.
function ChestAnim.playBuried(model: Model, withCrystal: boolean, onOpen: () -> ())
	local rig = rigOf(model)
	if not rig then
		model:Destroy()
		onOpen()
		return
	end
	local rig = rig :: Rig
	local reduced = GuiService.ReducedMotionEnabled
	-- En el brinco gira hasta mirar a la cámara, para que se vea lo que trae.
	local yaw = 0
	local camera = workspace.CurrentCamera
	if camera and not reduced then
		local look = rig.root:PointToObjectSpace(camera.CFrame.Position)
		yaw = math.atan2(-look.X, -look.Z)
	end
	local light = glowIn(rig.base.part, GOLD, 9)
	local coins: { Loose }? = nil
	local opened = false
	lightUp(rig)
	run(function(t)
		if not model.Parent then
			return false
		end
		local pose = if reduced then ChestTiming.buried(t, true) else ChestTiming.buried(t, false)
		if pose.done then
			return false
		end
		local root = rig.root * CFrame.Angles(0, yaw * math.min(t / ChestTiming.BuriedOpenAt, 1), 0)
		apply(rig, pose, root, t)
		if pose.fade > 0 then
			rig.base.part.Transparency = pose.fade
			rig.lid.part.Transparency = pose.fade
			if rig.gem then
				rig.gem.part.Transparency = pose.fade
			end
		end
		if not opened and t >= ChestTiming.BuriedOpenAt then
			opened = true
			onOpen()
		end
		light.Brightness = if opened then 0.8 * (1 - pose.prize) else 0.3
		if not reduced and t >= ChestTiming.CoinsAt then
			local loose = coins
			if not loose then
				loose = burst(rig, (root * CFrame.new(0, pose.lift + rig.base.size.Y, 0)).Position, withCrystal)
				coins = loose
			end
			local age = t - ChestTiming.CoinsAt
			local from = (root * CFrame.new(0, ChestTiming.buried(ChestTiming.CoinsAt, false).lift + rig.base.size.Y, 0)).Position
			for _, item in loose :: { Loose } do
				local at = from + item.velocity * age - Vector3.yAxis * (GRAVITY / 2 * age * age)
				item.part.CFrame = CFrame.new(at) * CFrame.Angles(age * item.spin, age * item.spin * 0.7, 0)
				item.part.Size = item.size * math.max(1 - pose.prize ^ 4, 0.05)
				item.part.Transparency = if pose.prize >= 1 then 1 else 0
			end
		end
		return true
	end, function()
		model:Destroy()
		if not opened then
			onOpen()
		end
	end)
end

return ChestAnim
