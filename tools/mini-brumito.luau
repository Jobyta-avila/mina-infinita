-- Mini Brumito: la mascota, con las mismas piezas del jefe (ReplicatedStorage.KitBrumito) en pequeño. Se corre en Edit, en
-- Studio: deja ReplicatedStorage.Cosmetics.Pet_MiniBrumito. Mira hacia -Z, como las demás mascotas.
local RS = game:GetService("ReplicatedStorage")
local kit, folder = RS.KitBrumito, RS.Cosmetics
local HEIGHT = 1.75
local HEAD = 1.2 -- cabeza más grande que la del jefe: se ve bebé
local NECK = Vector3.new(0, 18, 0)
local PARTS = {
	Torso = "Body", Cabeza = "Cabeza", Brazo_D = "Brazo_D", Brazo_I = "Brazo_I", Mano_D = "Mano_D", Mano_I = "Mano_I",
	Pierna_D = "Pierna_D", Pierna_I = "Pierna_I", Nucleo = "Nucleo", Ojos_Abiertos = "Ojos", Boca_Sonrisa = "Boca",
}
local onHead = { Cabeza = true, Ojos_Abiertos = true, Boca_Sonrisa = true }

local pieces, top = {}, 0
for source, name in PARTS do
	local p = kit[source]:Clone()
	p.Name = name
	if onHead[source] then
		p.Size *= HEAD
		p.CFrame = CFrame.new(NECK + (p.Position - NECK) * HEAD) * p.CFrame.Rotation
	end
	top = math.max(top, p.Position.Y + p.Size.Y / 2)
	table.insert(pieces, p)
end

local scale = HEIGHT / top
local model = Instance.new("Model")
model.Name = "Pet_MiniBrumito"
local at = folder.Pet_LavaGolem:GetPivot() * CFrame.new(4, -HEIGHT / 2, 0) * CFrame.Angles(0, math.pi, 0)
for _, p in pieces do
	p.PivotOffset = CFrame.identity
	p.Size *= scale
	p.CFrame = at * CFrame.new(p.Position * scale) * p.CFrame.Rotation
	p.RenderFidelity = Enum.RenderFidelity.Automatic
	p.CastShadow = false
	p.Massless = true
	p.Parent = model
end
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(0, 245, 212)
light.Range = 5
light.Brightness = 0.5
light.Parent = model.Nucleo
model.PrimaryPart = model.Body
local old = folder:FindFirstChild("Pet_MiniBrumito")
if old then
	old:Destroy()
end
model.Parent = folder
game:GetService("ChangeHistoryService"):SetWaypoint("Mini Brumito")
local _, size = model:GetBoundingBox()
return tostring(size) .. " mira " .. tostring(model:GetPivot().LookVector)
