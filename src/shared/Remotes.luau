--!strict
-- Acceso a los RemoteEvents. El servidor los crea; el cliente los espera.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = { HitBlock = true, Travel = true, BuyUpgrade = true, BuyLamp = true, ToggleLamp = true, Notify = true, Prestige = true, BuyPerk = true, Admin = true, RelicFound = true, MythicAnnounce = true, EquipTitle = true, DepositMuseum = true, EquipCosmetic = true, OreMined = true, ToggleMusic = true, ClaimDaily = true, RegenPit = true, Landing = true, Feedback = true, Boss = true, HitCore = true, Achievement = true, ChooseBoost = true, BuildRelic = true, SellBag = true, PassOffer = true }

local Remotes = {}

local function folder(): Instance
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild("Remotes")
		if existing then
			return existing
		end
		local created = Instance.new("Folder")
		created.Name = "Remotes"
		created.Parent = ReplicatedStorage
		return created
	end
	return ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.get(name: string): RemoteEvent
	assert(NAMES[name], "remote desconocido: " .. tostring(name))
	local parent = folder()
	if RunService:IsServer() then
		local existing = parent:FindFirstChild(name)
		if existing then
			return existing :: RemoteEvent
		end
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = parent
		return remote
	end
	return parent:WaitForChild(name) :: RemoteEvent
end

return Remotes
