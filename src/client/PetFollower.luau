--!strict
-- Dibuja la mascota de cada jugador (atributo EquippedPet) y la hace flotar junto a él. Solo en este cliente:
-- no usa red ni servidor, y todos ven las de todos porque el atributo se replica. Ver "Diseño técnico - Mascotas".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetFollow = require(ReplicatedStorage:WaitForChild("Shared").PetFollow)

type Pet = { id: string, model: Model, cframe: CFrame? }

local PetFollower = {}

local pets: { [Player]: Pet } = {}
local folder: Folder

local function remove(player: Player)
	local pet = pets[player]
	if pet then
		pet.model:Destroy()
		pets[player] = nil
	end
end

local function refresh(player: Player)
	local id = player:GetAttribute("EquippedPet")
	local current = pets[player]
	if current and current.id == id then
		return
	end
	remove(player)
	if typeof(id) ~= "string" or id == "" then
		return
	end
	local source = ReplicatedStorage:FindFirstChild("Cosmetics")
	local template = source and source:FindFirstChild(id)
	if not template or not template:IsA("Model") then
		return
	end
	local model = template:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- no estorba al apuntar a los bloques
			part.CanTouch = false
			part.Massless = true
		end
	end
	model.Name = player.Name
	model.Parent = folder
	pets[player] = { id = id, model = model, cframe = nil }
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("EquippedPet"):Connect(function()
		refresh(player)
	end)
	refresh(player)
end

function PetFollower.start()
	folder = Instance.new("Folder")
	folder.Name = "PetsLocal"
	folder.Parent = workspace

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(remove)

	RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock()
		for player, pet in pets do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local target = PetFollow.target(root.CFrame, t + player.UserId % 7)
				local cframe = if pet.cframe then PetFollow.step(pet.cframe, target, dt) else target
				pet.cframe = cframe
				pet.model:PivotTo(cframe)
				if pet.model.Parent ~= folder then
					pet.model.Parent = folder
				end
			else
				pet.model.Parent = nil -- sin personaje (cargando o muerto) no se ve
				pet.cframe = nil
			end
		end
	end)
end

return PetFollower
