--!strict
-- Mientras el jugador está sentado en una banca se esconden los botones flotantes (el del asiento de al lado estorba).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer

local BenchView = {}

local function watch(character: Model)
	ProximityPromptService.Enabled = true -- al reaparecer ya no está sentado
	local humanoid = character:WaitForChild("Humanoid", 30)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid:GetPropertyChangedSignal("Sit"):Connect(function()
			if player.Character == character then
				ProximityPromptService.Enabled = not humanoid.Sit
			end
		end)
	end
end

function BenchView.start()
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return BenchView
