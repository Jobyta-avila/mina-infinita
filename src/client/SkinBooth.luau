--!strict
-- Probador del stand de skins: una copia del personaje del jugador, dentro del menú, con la pieza elegida puesta y
-- su mascota al lado. Es solo una imagen de este cliente: no cambia lo que lleva el personaje ni lo que ven los demás.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

export type Worn = { Hat: string, Back: string, Pet: string }

local SkinBooth = {}
SkinBooth.__index = SkinBooth

local FOV = 14
local SPIN = math.rad(28) -- por segundo
local FRONT, BACK = math.rad(180 - 25), math.rad(-28) -- de frente, o de espaldas para ver la mochila
local TURN_TIME, HOP_TIME = 0.24, 0.32

-- Accesorios propios del avatar que tapan la pieza: los mismos que esconde el servidor (CosmeticService).
local HIDES = { HatAttachment = "Hat", HairAttachment = "Hat", BodyBackAttachment = "Back" }
local DROP = { "LuaSourceContainer", "BillboardGui", "Light", "ParticleEmitter", "Trail", "Beam", "Sound", "ForceField", "Highlight" }

-- Copia del personaje como es sin nuestras piezas, o nil si todavía no apareció.
local function copyCharacter(): Model?
	local character = Players.LocalPlayer.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") or not character:FindFirstChildOfClass("Humanoid") then
		return nil
	end
	local before = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = before
	for _, child in copy:GetChildren() do
		if child:IsA("Tool") or child:IsA("Model") or (child:IsA("Accessory") and child:GetAttribute("Cosmetic") == true) then
			child:Destroy()
		end
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.LocalTransparencyModifier = 0
		else
			for _, class in DROP do
				if d:IsA(class) then
					d:Destroy()
					break
				end
			end
		end
	end
	for _, child in copy:GetChildren() do
		if child:IsA("Accessory") and child:GetAttribute("HiddenBySkin") == true then
			local handle = child:FindFirstChild("Handle")
			local shown = child:GetAttribute("SkinPrevTransparency")
			if handle and handle:IsA("BasePart") then
				handle.Transparency = if typeof(shown) == "number" then shown else 0
			end
		end
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	return copy
end

local function template(id: string): Instance?
	local folder = ReplicatedStorage:FindFirstChild("Cosmetics")
	return if id ~= "" and folder then folder:FindFirstChild(id) else nil
end

local function ownSlot(accessory: Accessory): string?
	local handle = accessory:FindFirstChild("Handle")
	if handle then
		for _, child in handle:GetChildren() do
			if child:IsA("Attachment") and HIDES[child.Name] then
				return HIDES[child.Name]
			end
		end
	end
	return nil
end

-- Cuánto se separa la mochila para no atravesar el pelo: la misma cuenta que hace el servidor.
local function hairRoom(piece: Instance, body: Model, hatId: string): number
	local clearance = piece:GetAttribute("HairClearance")
	if hatId ~= "" or piece:GetAttribute("Revision") ~= "V2" or typeof(clearance) ~= "number" then
		return 0
	end
	for _, own in body:GetChildren() do
		local hair = own:IsA("Accessory") and own:FindFirstChild("Handle")
		if hair and hair:IsA("BasePart") and hair:FindFirstChild("HairAttachment") then
			return clearance * math.clamp((hair.Size.Z - 1.1) / 1.5, 0, 1)
		end
	end
	return 0
end

-- Coloca una pieza sobre el cuerpo haciendo coincidir su Attachment con el del cuerpo.
local function wear(body: Model, id: string, attachment: string, hatId: string)
	local source = template(id)
	if not source then
		return
	end
	local piece = source:Clone()
	local handle = piece:FindFirstChild("Handle")
	local mount = handle and handle:FindFirstChild(attachment)
	local target: Attachment? = nil
	for _, part in body:GetChildren() do
		local found = part:IsA("BasePart") and part:FindFirstChild(attachment)
		if found and found:IsA("Attachment") then
			target = found
		end
	end
	if handle and handle:IsA("BasePart") and mount and mount:IsA("Attachment") and target then
		local offset = mount.CFrame - Vector3.new(0, 0, hairRoom(piece, body, hatId))
		local goal = target.WorldCFrame * offset:Inverse()
		local from = handle.CFrame
		local group = Instance.new("Model")
		group.Name = "Pieza"
		for _, d in piece:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CFrame = goal * from:ToObjectSpace(d.CFrame)
			end
		end
		for _, child in piece:GetChildren() do
			child.Parent = group
		end
		group.Parent = body
	end
	piece:Destroy()
end

-- Caja de lo que se ve, medida desde `origin`.
local function bounds(model: Model, origin: CFrame): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local at, half = origin:ToObjectSpace(d.CFrame), d.Size / 2
			local reach = at.RightVector:Abs() * half.X + at.UpVector:Abs() * half.Y + at.LookVector:Abs() * half.Z
			low, high = low:Min(at.Position - reach), high:Max(at.Position + reach)
		end
	end
	return low, high
end

-- `x, y, w, h` es el hueco del menú: los pies quedan en su borde de abajo, menos `foot` px.
function SkinBooth.new(parent: Instance, x: number, y: number, w: number, h: number, foot: number, z: number): any
	local self: any = setmetatable({}, SkinBooth)
	local view = Instance.new("ViewportFrame")
	view.Name = "Probador"
	view.BackgroundTransparency = 1
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(w, h)
	view.Ambient = Color3.fromRGB(165, 160, 178)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(0.5, -0.65, -0.6)
	view.ZIndex = z
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	self.view, self.camera = view, camera
	self.w, self.h, self.foot = w, h, foot
	self.signature = ""
	self.angle, self.age = FRONT, math.huge
	self.hopAge = math.huge
	self.time = 0
	return self
end

-- Viste la copia. `slot` es la ranura que se está probando: decide hacia dónde mira y el tamaño de la mascota.
function SkinBooth.dress(self: any, worn: Worn, slot: string)
	local signature = table.concat({ worn.Hat, worn.Back, worn.Pet, slot }, "|")
	if signature == self.signature and self.body then
		return
	end
	local first = self.signature == ""
	if self.slot ~= slot or first then
		self.angle = if slot == "Back" then BACK else FRONT
	end
	self.signature, self.slot = signature, slot
	if self.body then
		self.body:Destroy()
		self.body = nil
	end
	if self.pet then
		self.pet:Destroy()
		self.pet = nil
	end
	local body = copyCharacter()
	if not body then
		return
	end
	for _, child in body:GetChildren() do
		if child:IsA("Accessory") then
			local mine = ownSlot(child)
			local handle = child:FindFirstChild("Handle")
			if mine and (worn :: any)[mine] ~= "" and template((worn :: any)[mine]) and handle and handle:IsA("BasePart") then
				handle.Transparency = 1
			end
		end
	end
	wear(body, worn.Hat, "HatAttachment", worn.Hat)
	wear(body, worn.Back, "BodyBackAttachment", worn.Hat)

	local root = body:FindFirstChild("HumanoidRootPart") :: BasePart
	body.PrimaryPart = root
	-- Solo cuenta hacia dónde mira: si el personaje está inclinado, la copia queda derecha igual.
	local _, yaw = root.CFrame:ToOrientation()
	local origin = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	local low, high = bounds(body, origin)
	local tall = math.max(high.Y - low.Y, 3)
	self.rest = origin:ToObjectSpace(root.CFrame) - Vector3.new(0, low.Y, 0)
	local studs = tall * 1.1 -- alto que se ve
	local petTemplate = template(worn.Pet)
	self.center = if petTemplate then -0.1 * studs * self.w / self.h else 0
	body.Parent = self.view
	self.body = body

	if petTemplate and petTemplate:IsA("Model") then
		local pet = petTemplate:Clone()
		for _, d in pet:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		local trying = slot == "Pet"
		local size = pet:GetExtentsSize()
		local goal = tall * (if trying then 0.4 else 0.29)
		pet:ScaleTo(pet:GetScale() * goal / math.max(size.X, size.Y, 0.1))
		local box, extents = pet:GetBoundingBox()
		self.petOffset = box:ToObjectSpace(pet:GetPivot())
		local half = studs * self.w / self.h / 2
		self.petAt = Vector3.new(half - extents.X / 2 - half * 0.13, extents.Y / 2 + (if trying then tall * 0.1 else 0.02 * tall), 1.2)
		pet.Parent = self.view
		self.pet = pet
	end

	local distance = studs / 2 / math.tan(math.rad(FOV / 2))
	local middle = studs / 2 - studs * self.foot / self.h
	self.camera.CFrame = CFrame.lookAt(Vector3.new(0, middle + distance * 0.05, distance), Vector3.new(0, middle, 0))
	if not first then
		self.age = 0
	end
	self:step(0, true)
end

-- Equipada de verdad: un saltito.
function SkinBooth.hop(self: any)
	self.hopAge = 0
end

-- Cada cuadro: gira despacio. Con `still` (movimiento reducido) se queda quieto.
function SkinBooth.step(self: any, dt: number, still: boolean)
	local body = self.body
	if not body then
		return
	end
	self.time += dt
	self.age += dt
	self.hopAge += dt
	local turn, hop, bob = 0, 0, 0
	if not still then
		self.angle += SPIN * dt
		if self.age < TURN_TIME then
			turn = -math.pi * (1 - self.age / TURN_TIME) ^ 2
		end
		if self.hopAge < HOP_TIME then
			hop = math.sin(self.hopAge / HOP_TIME * math.pi) * 0.45
		end
		bob = math.sin(self.time * 2.4) * 0.06
	end
	body:PivotTo(CFrame.new(self.center, hop, 0) * CFrame.Angles(0, self.angle + turn, 0) * self.rest)
	if self.pet then
		local sway = if still then 0 else math.sin(self.time * 0.9) * 0.3
		self.pet:PivotTo(CFrame.new(self.petAt + Vector3.new(0, bob + 0.06, 0)) * CFrame.Angles(0, FRONT + sway, 0) * self.petOffset)
	end
end

return SkinBooth
