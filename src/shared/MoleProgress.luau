--!strict
-- Solo la creación atómica de un perfil nuevo escribe el cero inicial.
local Mole = {Start=10, Rocks=4, Id="Pet_Mole"}
Mole.Done = Mole.Start + Mole.Rocks
function Mole.read(raw: any): number
	if typeof(raw) ~= "table" or raw.equippedPet == Mole.Id then return Mole.Done end
	local n = raw.moleProgress
	if typeof(n) ~= "number" or not (n >= 0 and n <= Mole.Done) then return Mole.Done end
	return math.floor(n)
end
return Mole
