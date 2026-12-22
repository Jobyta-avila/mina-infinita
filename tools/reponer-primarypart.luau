-- Repone el PrimaryPart de los modelos de ServerStorage.Modelos. Rojo lo borra al sincronizar un Modelos.rbxm nuevo
-- (pasó el 2026-12-21) y sin él la decoración de las salas del fondo sale fuera de lugar. Se corre en Edit; no lo sincroniza Rojo.
-- Debe reponer 91; Prop_Chest no lleva.
local PIECE = {
	Sala_Pillar = "Piedra", Sala_Beam = "MaderaOscura", Sala_Baseboard = "PiedraOscura", Sala_ChestPedestal = "Piedra",
	Sala_CrystalCluster = "PiedraOscura", Sala_Stalagmite = "Piedra", Sala_Crate = "Madera", Sala_FloorLantern = "Metal",
	Sala_OldPickaxe = "MaderaOscura", Sala_PortalFrame = "PiedraOscura", Sala_Barrel = "Madera",
}
local root = game:GetService("ServerStorage").Modelos
local count = 0
for _, d in root:GetDescendants() do
	if d:IsA("Model") then
		local want = if d.Parent == root and d.Name:find("^Sala") then "Ancla" elseif PIECE[d.Name] then d.Name .. "_" .. PIECE[d.Name] else nil
		local part = want and d:FindFirstChild(want)
		if part then
			d.PrimaryPart = part
			count += 1
		end
	end
end
return count
