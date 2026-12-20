--!strict
-- Bancas de la plaza: se sientan con el botón "Sentarse" (ver Prompts), no al tocarlas. Saltar levanta, como siempre.

local CollectionService = game:GetService("CollectionService")

local BenchService = {}

BenchService.Tag = "BenchSeat"

-- Un asiento normal de Roblox sienta a quien lo toca, y cruzar la plaza caminando bastaba para quedar sentado.
function BenchService.prepare(seat: Instance)
	if not seat:IsA("Seat") then
		return
	end
	seat.CanTouch = false
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local prompt = seat:FindFirstChild("Prompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = seat.Occupant == nil
		end
	end)
end

-- Recibe un Humanoid y un Seat (o tablas iguales, en las pruebas).
function BenchService.canSit(humanoid: any, seat: any): boolean
	return humanoid.Health > 0 and not humanoid.Sit and seat.Occupant == nil
end

function BenchService.sit(player: Player, seat: BasePart)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and seat:IsA("Seat") and BenchService.canSit(humanoid, seat) then
		seat:Sit(humanoid)
	end
end

function BenchService.start()
	CollectionService:GetInstanceAddedSignal(BenchService.Tag):Connect(BenchService.prepare)
	for _, seat in CollectionService:GetTagged(BenchService.Tag) do
		BenchService.prepare(seat)
	end
end

return BenchService
