-- Mascotas (ver "Diseño técnico - Mascotas"): tercera ranura del stand, solo estética.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = game:GetService("ServerScriptService").Server
local CosmeticService = require(Server.CosmeticService)
local PlayerState = require(Server.PlayerState)
local AdminService = require(Server.AdminService)
local SaveService = require(Server.SaveService)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local CosmeticConfig = require(ReplicatedStorage.Shared.CosmeticConfig)

local PETS = { "Pet_Mole", "Pet_QuartzBat", "Pet_LavaGolem", "Pet_IceFox", "Pet_CosmicSpirit", "Pet_MiniBrumito" }

local function loaded(): PlayerState.State
	local s = PlayerState.new(1)
	s.saveEnabled = true
	return s
end

return {
	["las 6 mascotas están en la ranura Pet"] = function(t)
		for _, id in PETS do
			local item = CosmeticConfig.byId[id]
			t.truthy(item, "falta " .. id)
			t.eq(item.slot, "Pet")
		end
		t.eq(table.find(CosmeticConfig.Slots, "Pet") ~= nil, true)
	end,
	["cuáles se tienen"] = function(t)
		local none = Cosmetics.owned(0, 1, {})
		t.eq(none.Pet_Mole, true)
		t.eq(none.Pet_QuartzBat, nil)
		t.eq(none.Pet_CosmicSpirit, nil)
		t.eq(none.Pet_LavaGolem, nil)
		local all = Cosmetics.owned(1, 10, { Pet_LavaGolem = true })
		t.eq(all.Pet_QuartzBat, true)
		t.eq(all.Pet_CosmicSpirit, true)
		t.eq(all.Pet_LavaGolem, true)
		t.eq(all.Pet_IceFox, nil)
	end,
	["solo una mascota va en la ranura Pet"] = function(t)
		t.eq(Cosmetics.validEquip("Pet", "Pet_Mole"), true)
		t.eq(Cosmetics.validEquip("Pet", ""), true)
		t.eq(Cosmetics.validEquip("Pet", "Acc_Hat_ClassicMiner"), false)
		t.eq(Cosmetics.validEquip("Hat", "Pet_Mole"), false)
	end,
	["equipar y quitar la mascota"] = function(t)
		local s = loaded()
		t.eq(s.equippedPet, "")
		t.eq(CosmeticService.equip(s, "Pet", "Pet_QuartzBat"), false, "sin prestigio no se tiene")
		t.eq(CosmeticService.equip(s, "Pet", "Pet_Mole"), true)
		t.eq(s.equippedPet, "Pet_Mole")
		t.eq(s.permDirty, true)
		t.eq(CosmeticService.worn(s).Pet, "Pet_Mole")
		t.eq(CosmeticService.equip(s, "Pet", ""), true)
		t.eq(s.equippedPet, "")
		s.equippedPet = "Pet_IceFox" -- de pase, sin el pase
		t.eq(CosmeticService.worn(s).Pet, "")
	end,
	["la mascota se guarda"] = function(t)
		t.eq(SaveService.clean({ equippedPet = "Pet_Mole" }).equippedPet, "Pet_Mole")
		t.eq(SaveService.clean({ equippedPet = "Acc_Hat_ClassicMiner" }).equippedPet, "")
		t.eq(SaveService.clean({ equippedPet = 7 }).equippedPet, "")
		t.eq(SaveService.clean({}).equippedPet, "")
		local s = loaded()
		s.equippedPet = "Pet_CosmicSpirit"
		t.eq(SaveService.snapshot(s).equippedPet, "Pet_CosmicSpirit")
	end,
	["apagar el modo prueba restaura la mascota"] = function(t)
		local s = loaded()
		s.equippedPet = "Pet_Mole"
		AdminService.enable(s)
		s.equippedPet = "Pet_CosmicSpirit"
		AdminService.disable(s)
		t.eq(s.equippedPet, "Pet_Mole")
	end,
	["las mascotas del place están completas"] = function(t)
		local folder = ReplicatedStorage:FindFirstChild("Cosmetics")
		t.truthy(folder, "falta ReplicatedStorage.Cosmetics")
		for _, id in PETS do
			local model = (folder :: Instance):FindFirstChild(id)
			t.truthy(model and model:IsA("Model"), "falta el modelo " .. id)
			t.truthy((model :: Model).PrimaryPart, id .. " sin PrimaryPart")
			-- El importador deja el Body girado 180°: con eso la mascota caminaría de espaldas.
			t.eq(((model :: Model).PrimaryPart :: BasePart).PivotOffset, CFrame.new(), id .. " con el pivote girado")
			for _, part in (model :: Model):GetDescendants() do
				if part:IsA("BasePart") then
					t.eq(part.CanCollide, false, id .. "." .. part.Name .. " choca")
					t.eq(part.CanQuery, false, id .. "." .. part.Name .. " se puede apuntar")
				end
			end
		end
	end,
	["la mascota va junto al hombro y mira hacia donde mira el jugador"] = function(t)
		local PetFollow = require(ReplicatedStorage.Shared.PetFollow)
		local root = CFrame.lookAt(Vector3.new(10, 5, 0), Vector3.new(10, 5, -10)) -- mira a -Z
		local target = PetFollow.target(root, 0)
		t.near(target.Position.X, 10 + PetFollow.Offset.X, 1e-4)
		t.near(target.Position.Y, 5 + PetFollow.Offset.Y, 1e-4)
		t.near(target.Position.Z, PetFollow.Offset.Z, 1e-4)
		t.near(target.LookVector.Z, -1, 1e-4)
		local far = CFrame.new(0, 0, 500)
		t.eq(PetFollow.step(far, target, 1 / 60), target, "lejos aparece de golpe")
		local near = target * CFrame.new(1, 0, 0)
		local moved = PetFollow.step(near, target, 1 / 60)
		t.truthy((moved.Position - target.Position).Magnitude < 1, "se acerca")
		t.truthy((moved.Position - target.Position).Magnitude > 0.5, "sin saltos")
	end,
}
