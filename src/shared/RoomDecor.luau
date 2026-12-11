--!strict
-- Colores de la decoración de la sala del fondo (ver "Diseño técnico - Decoración sala del fondo").
-- Las piezas del kit de Blender se llaman *_Cristal, *_Cristal2, *_Grieta, *_Piedra y *_PiedraOscura.

local Config = require(script.Parent.Config)

local RoomDecor = {}

RoomDecor.DEFAULT_CRYSTAL = Color3.fromRGB(168, 85, 247)
local STONE_SHADE = 0.25
local DARK_STONE_SHADE = 0.5

-- Nombre de la plantilla del pozo en ServerStorage.Modelos.
function RoomDecor.templateName(def: Config.PitDef): string
	return def.decorTemplate or "SalaDecor"
end

-- Color i de los dos del pozo, alternando; sin decorColors, morado.
function RoomDecor.crystalColor(def: Config.PitDef, i: number): Color3
	local colors = def.decorColors
	if not colors or #colors == 0 then
		return RoomDecor.DEFAULT_CRYSTAL
	end
	return colors[(i - 1) % #colors + 1]
end

-- Pinta una copia de la plantilla: cada pieza de primer nivel alterna el color de arranque.
function RoomDecor.paint(root: Instance, def: Config.PitDef)
	local stone = def.wallColor:Lerp(Color3.new(0, 0, 0), STONE_SHADE)
	local dark = def.wallColor:Lerp(Color3.new(0, 0, 0), DARK_STONE_SHADE)
	for i, item in root:GetChildren() do
		local parts: { Instance } = item:GetDescendants()
		table.insert(parts, item)
		for _, p in parts do
			if p:IsA("BasePart") then
				local name = p.Name
				if name:find("Cristal2") then
					p.Color = RoomDecor.crystalColor(def, i + 1)
				elseif name:find("Cristal") or name:find("Grieta") then
					p.Color = RoomDecor.crystalColor(def, i)
				elseif name:find("PiedraOscura") then
					p.Color = dark
				elseif name:find("Piedra") then
					p.Color = stone
				end
			end
		end
	end
end

return RoomDecor
