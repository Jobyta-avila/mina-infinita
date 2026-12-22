--!strict
-- Color propio de cada pozo: vetas del HUD, gema del cofre y números de los menús.

local COLORS = {
	Color3.fromHex("C68A58"),
	Color3.fromHex("B08BFA"),
	Color3.fromHex("F5C45C"),
	Color3.fromHex("FF9A57"),
	Color3.fromHex("74DEF4"),
	Color3.fromHex("7CD3A4"),
	Color3.fromHex("AFE85C"),
	Color3.fromHex("BB93FF"),
	Color3.fromHex("FFC767"),
	Color3.fromHex("83DCEB"),
}

local PitAccent = {}

-- nil en el spawn o si el pozo no tiene color.
function PitAccent.of(pit: number?): Color3?
	return if pit then COLORS[pit] else nil
end

-- Más oscuro y saturado: con la luz de la sala encima, el color normal se ve casi blanco.
function PitAccent.gem(pit: number?): Color3?
	local color = PitAccent.of(pit)
	if not color then
		return nil
	end
	local h, s, v = color:ToHSV()
	-- fromHex redondea igual que una pieza al guardar su color.
	return Color3.fromHex(Color3.fromHSV(h, math.min(s * 1.35, 1), v * 0.8):ToHex())
end

return PitAccent
