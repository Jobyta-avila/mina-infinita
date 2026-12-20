--!nocheck
-- Arma ServerStorage.Modelos.SalaMina (decoración de la meta del Pozo 1) con el modelo que trae insert_asset de
-- Mina_Kit.fbx, puesto en ServerStorage con el nombre MinaImportada. Centros y medidas: assets/models/Mina_Lugares.json.
-- Si ya hay una SalaMina, la reemplaza.
local SS = game:GetService("ServerStorage")
local PIEZAS = { -- centro respecto del centro de la meta, y medida
	Mina_Postes = { Vector3.new(0, 6.9372, 0.1725), Vector3.new(23.65, 13.774, 23.125) },
	Mina_Arco = { Vector3.new(0, 5.9697, 10.8925), Vector3.new(15.212, 11.839, 2.465) },
	Mina_Aro = { Vector3.new(0, 0.41, 7), Vector3.new(9.859, 0.805, 9.646) },
	Mina_Pedestal = { Vector3.new(-9.25, 0.425, 0), Vector3.new(5.44, 0.85, 5.44) },
	Mina_Borde = { Vector3.new(0, 1.2921, 0), Vector3.new(23.82, 2.524, 23.82) },
	Mina_Carga = { Vector3.new(-0.048, 1.7538, 0.0122), Vector3.new(21.477, 3.807, 22.376) },
}
local imported = SS.MinaImportada
imported:PivotTo(CFrame.new()) -- insert_asset lo gira hacia la cámara
local room = Instance.new("Model")
room.Name = "SalaMina"
local anchor = Instance.new("Part")
anchor.Name, anchor.Size, anchor.CFrame, anchor.Transparency = "Ancla", Vector3.one, CFrame.identity, 1
anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
anchor.Parent = room
room.PrimaryPart = anchor
for name, spec in PIEZAS do
	local source = imported:FindFirstChild(name, true)
	assert(source and (source.Size - spec[2]).Magnitude < 0.05 and select(2, source.CFrame:ToAxisAngle()) < 0.001, name)
	local part = source:Clone()
	part:ClearAllChildren()
	part.Name, part.CFrame, part.PivotOffset = name, CFrame.new(spec[1]), CFrame.identity
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	SS.KitVia.Via_Meta.SurfaceAppearance:Clone().Parent = part -- la misma paleta de la vía
	part.Parent = room
end
local at = Instance.new("Attachment") -- una sola luz para los dos faroles de la portada
at.Name = "Farol"
at.Position = Vector3.new(0, 7, 10.2) - PIEZAS.Mina_Arco[1]
local light = Instance.new("PointLight")
light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 225, 185), 22, 0.5
light.Parent = at
at.Parent = room.Mina_Arco
local old = SS.Modelos:FindFirstChild("SalaMina")
if old then
	old:Destroy()
end
room.Parent = SS.Modelos
for _, part in room:GetChildren() do
	if part:IsA("MeshPart") then
		part.CollisionFidelity = Enum.CollisionFidelity.Box
		part.RenderFidelity = Enum.RenderFidelity.Precise
	end
end
imported:Destroy()
return #room:GetChildren() .. " piezas en SalaMina"
