--!strict
-- Mina abandonada del parkour (tema "Foso", el del Pozo 1): una vía de tren rota sobre el abismo. Viste la caverna con el
-- kit de Blender (ServerStorage.KitVia, de tools/blender-via.py). Ver "Diseño técnico - Vía rota del parkour del Pozo 1".
-- Solo agrega piezas que no chocan: las cajas donde se pisa siguen siendo las mismas, ahora invisibles.
-- El kit está hecho a la medida de un recorrido: si el recorrido cambió (o no hay kit), solo se pone la niebla.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.ParkourKit)

local F = Config.ParkourFoso

local ParkourFoso = {}

export type Box = Kit.Box

local DARK = Color3.fromRGB(11, 9, 18) -- lo que queda detrás de la roca
local FOG_COLOR = Color3.fromRGB(16, 14, 22)

-- ¿El kit calza con estas cajas? Cada pieza donde se pisa lleva "Caja" (centro de la cara de arriba, desde el origen) y
-- "Lado"; "Para" es el índice de su caja (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourFoso.fits(kit: Instance, origin: Vector3, pieces: { [number]: BasePart }): boolean
	local covered: { [number]: boolean } = {}
	for _, piece in kit:GetChildren() do
		local index = piece:GetAttribute("Para")
		if index then
			local part = pieces[index]
			local spot, side = piece:GetAttribute("Caja"), piece:GetAttribute("Lado")
			if not part or not spot or not side then
				return false
			end
			local top = part.Position + Vector3.new(0, part.Size.Y / 2, 0) - origin
			if (top - spot).Magnitude > 0.1 or math.abs(part.Size.X - side) > 0.1 then
				return false
			end
			covered[index] = true
		end
	end
	for i = 0, #pieces do
		if not covered[i] then
			return false
		end
	end
	return true
end

-- Luz de los faroles del kit (atributos "Farol1", "Farol2"... del kit: dónde está cada vidrio desde el origen).
local function lightLamps(kit: Instance, origin: Vector3, holder: BasePart)
	local i = 1
	while true do
		local spot = kit:GetAttribute("Farol" .. i)
		if not spot then
			return
		end
		local at = Instance.new("Attachment")
		at.Name = "Farol" .. i
		at.Position = holder.CFrame:PointToObjectSpace(origin + spot)
		local light = Instance.new("PointLight")
		light.Color = Config.Room.LanternColor
		light.Range = F.LampRange
		light.Brightness = F.LampBrightness
		light.Parent = at
		at.Parent = holder
		i += 1
	end
end

-- Viste la caverna: `pieces` son las cajas (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourFoso.dress(parkour: Instance, origin: Vector3, box: Box, pieces: { [number]: BasePart }, kit: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "Foso"
	Kit.fog(origin, box, F.FogHeight, FOG_COLOR, folder)
	if kit and ParkourFoso.fits(kit, origin, pieces) then
		for _, template in kit:GetChildren() do
			local spot = template:GetAttribute("Lugar")
			if template:IsA("BasePart") and spot then
				local piece = template:Clone()
				piece.CFrame = CFrame.new(origin + spot)
				piece.Parent = folder
				if piece.Name == "Via_Faroles" then
					lightLamps(kit, origin, piece)
				end
			end
		end
		Kit.settle(folder)
		for i = 0, #pieces do
			pieces[i].Transparency = 1
			-- los faroles ya alumbran el camino: solo el inicio y la meta conservan una luz suave
			local light = pieces[i]:FindFirstChildOfClass("PointLight")
			if light and (i == 0 or i == #pieces) then
				light.Brightness = F.EndBrightness
			elseif light then
				light:Destroy()
			end
		end
		Kit.paintCavern(parkour, DARK, DARK, DARK)
	end
	folder.Parent = parkour
end

return ParkourFoso
