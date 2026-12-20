--!nocheck
-- Arma ServerStorage.Modelos.SalaDecor (decoración de la sala del fondo) con las piezas de ServerStorage.KitSala.
-- Correr en Studio (modo edición) con la barra de comandos o execute_luau. Si ya existe SalaDecor, no hace nada.
-- Coordenadas locales: el origen es el centro del suelo de la sala; la sala mide 24 x 24 y 16 de alto.
-- Norte = -Z (portal en z = -7), sur = +Z (cofre en z = 10.3), oeste = -X.
-- En KitSala el frente de cada pieza es +Z local de su pivote; la pivote está en la base (las vigas, en el centro).
-- Ver "Diseño técnico - Decoración sala del fondo".

local CHS = game:GetService("ChangeHistoryService")
local SS = game:GetService("ServerStorage")
local kit = SS.KitSala
local modelos = SS.Modelos
if modelos:FindFirstChild("SalaDecor") then
	return "ya existe SalaDecor"
end
local rec = CHS:TryBeginRecording("Armar SalaDecor")

local H = 12 -- media sala
local TOP = 16
local deco = Instance.new("Model")
deco.Name = "SalaDecor"

local anchor = Instance.new("Part")
anchor.Name = "Ancla"
anchor.Size = Vector3.new(1, 1, 1)
anchor.Transparency = 1
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.CFrame = CFrame.new()
anchor.Parent = deco
deco.PrimaryPart = anchor

local count = 0
-- yaw: hacia dónde mira el +Z local de la pieza
local function put(kind: string, pos: Vector3, yaw: number?, extra: CFrame?)
	local m = kit[kind]:Clone()
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0)
	if extra then
		cf *= extra
	end
	m:PivotTo(cf)
	m.Parent = deco
	count += 1
	return m
end
local function face(dx: number, dz: number): number
	return math.atan2(dx, dz)
end

-- Pilares: 4 en las esquinas (contra las paredes este y oeste) y 2 a los lados del cofre (pared sur)
local PB = 0.62 -- de la pivote a la cara de atrás del pilar
for _, sx in { -1, 1 } do
	for _, sz in { -1, 1 } do
		put("Sala_Pillar", Vector3.new(sx * (H - PB), 0, sz * (H - 1.4)), face(-sx, 0))
	end
end
for _, sx in { -1, 1 } do
	put("Sala_Pillar", Vector3.new(sx * 4.4, 0, H - PB), face(0, -1))
end

-- Vigas: marco en los 4 bordes y 2 que se cruzan (las de eje Z van 0.1 más abajo para que no parpadeen)
put("Sala_Beam", Vector3.new(0, TOP - 0.5, -(H - 0.5)), 0)
put("Sala_Beam", Vector3.new(0, TOP - 0.5, H - 0.5), 0)
put("Sala_Beam", Vector3.new(-(H - 0.5), TOP - 0.6, 0), math.pi / 2)
put("Sala_Beam", Vector3.new(H - 0.5, TOP - 0.6, 0), math.pi / 2)
put("Sala_Beam", Vector3.new(0, TOP - 0.5, 0), 0)
put("Sala_Beam", Vector3.new(0, TOP - 0.6, 0), math.pi / 2)

-- Zócalo: 4 tramos de 6 por pared, mirando hacia adentro
local BB = 0.02
for i = 0, 3 do
	local t = -H + 3 + i * 6
	put("Sala_Baseboard", Vector3.new(t, 0, -(H - BB)), face(0, 1)) -- norte
	put("Sala_Baseboard", Vector3.new(t, 0, H - BB), face(0, -1)) -- sur
	put("Sala_Baseboard", Vector3.new(-(H - BB), 0, t), face(1, 0)) -- oeste
	put("Sala_Baseboard", Vector3.new(H - BB, 0, t), face(-1, 0)) -- este
end

-- Pedestal del cofre: pegado a la pared sur, bajo el cofre
put("Sala_ChestPedestal", Vector3.new(0, 0, H - 5.54 / 2), 0)

-- Cristales en las esquinas, mirando al centro
for _, sx in { -1, 1 } do
	for _, sz in { -1, 1 } do
		put("Sala_CrystalCluster", Vector3.new(sx * 9.1, 0, sz * 8.0), face(-sx, -sz))
	end
end
-- A los lados del portal (radio 4): un cúmulo y una estalagmita por lado
for _, sx in { -1, 1 } do
	put("Sala_CrystalCluster", Vector3.new(sx * 5.9, 0, -8.4), face(-sx, 1))
	put("Sala_Stalagmite", Vector3.new(sx * 7.6, 0, -10.0), face(-sx, 1))
end

-- Expedición contra la pared oeste
put("Sala_Crate", Vector3.new(-(H - 1.0), 0, -2.6), face(1, 0))
put("Sala_Crate", Vector3.new(-(H - 1.05), 0, -0.75), face(1, 0.25))
put("Sala_FloorLantern", Vector3.new(-(H - 1.0), 0, 1.0), face(1, 0))
put("Sala_OldPickaxe", Vector3.new(-(H - 0.9), 0, 2.7), 0, CFrame.Angles(0, 0, 0.25) * CFrame.Angles(0, math.pi / 2, 0))

-- Colisión: nada choca ni se consulta, salvo las piezas sólidas del pedestal
for _, d in deco:GetDescendants() do
	if d:IsA("BasePart") and d ~= anchor then
		d.Anchored = true
		local inPedestal = d.Parent ~= nil and d.Parent.Name == "Sala_ChestPedestal"
		d.CanCollide = inPedestal and not d.Name:find("Cristal")
		d.CanQuery = false
	end
end

deco.Parent = modelos
if rec then
	CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
end
return "SalaDecor: " .. count .. " piezas"
