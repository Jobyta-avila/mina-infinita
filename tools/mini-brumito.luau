-- Mini Brumito provisional (figuras simples), mientras llega el modelo de Blender. Se corre en Edit, en Studio:
-- deja ReplicatedStorage.Cosmetics.Pet_MiniBrumito. Mira hacia -Z, como las demás mascotas.
local folder = game:GetService("ReplicatedStorage").Cosmetics
local old = folder:FindFirstChild("Pet_MiniBrumito")
if old then
	old:Destroy()
end
local model = Instance.new("Model")
model.Name = "Pet_MiniBrumito"
local at = folder.Pet_LavaGolem:GetPivot() * CFrame.new(4, 0, 0)

local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, round: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Size = size
	p.CFrame = at * offset
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if round ~= false then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = model
	return p
end

local ICE = Color3.fromRGB(165, 210, 238)
local PALE = Color3.fromRGB(205, 230, 245)
local SAPPHIRE = Color3.fromRGB(40, 100, 200)
local DARK = Color3.fromRGB(20, 26, 44)
local body = piece("Body", Vector3.new(1, 1.05, 0.9), CFrame.new(0, -0.15, 0), ICE)
piece("Cabeza", Vector3.new(0.8, 0.68, 0.74), CFrame.new(0, 0.52, -0.04), PALE)
for _, x in { -1, 1 } do
	piece("Brazo", Vector3.new(0.34, 0.68, 0.34), CFrame.new(x * 0.56, -0.2, -0.04) * CFrame.Angles(0, 0, math.rad(x * 14)), ICE)
	piece("Pie", Vector3.new(0.4, 0.26, 0.46), CFrame.new(x * 0.24, -0.66, -0.06), PALE)
	piece("Ojo", Vector3.new(0.13, 0.19, 0.08), CFrame.new(x * 0.17, 0.54, -0.39), DARK)
	piece("Cristal", Vector3.new(0.16, 0.42, 0.16), CFrame.new(x * 0.34, 0.68, 0.2) * CFrame.Angles(math.rad(20), math.rad(45), math.rad(-x * 22)), SAPPHIRE, nil, false)
end
local core = piece("Nucleo", Vector3.new(0.3, 0.3, 0.16), CFrame.new(0, -0.08, -0.42), Color3.fromRGB(0, 245, 212), Enum.Material.Neon)
local light = Instance.new("PointLight")
light.Color = core.Color
light.Range = 6
light.Brightness = 0.8
light.Parent = core
model.PrimaryPart = body
model.Parent = folder
