--!strict
-- Lo que un bloque puede llevar encima: especial, veta, cofre enterrado, roca del topo o evento de la mina.
-- Nunca se juntan dos: quien va a marcar un bloque pregunta aquí primero.
-- No requiere PitService: lo usan los servicios que él llama.

local MineEvents = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MineEvents)

local MARKS = { "Special", "VeinEnds", "Buried", "MoleRock", MineEvents.MARK }

local BlockMarks = {}

-- ¿Es un mineral normal, sin nada encima?
function BlockMarks.free(block: Instance): boolean
	if not block:IsA("BasePart") or block:GetAttribute("Ore") == nil then
		return false
	end
	for _, name in MARKS do
		if block:GetAttribute(name) then
			return false
		end
	end
	return true
end

return BlockMarks
