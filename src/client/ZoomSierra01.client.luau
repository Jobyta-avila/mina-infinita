-- Limita el zoom solo en la boca de la Mina Superficial.
local player = game:GetService("Players").LocalPlayer
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local pit = Config.Pit
local previous
local function atEntrance()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local offset = root.Position - pit.Origin
	local index = math.round(offset.X / pit.SlotSpacing)
	if index < 0 or math.abs(offset.X - index * pit.SlotSpacing) > 25
		or math.abs(offset.Z) > 25 or offset.Y > pit.PlatformHeight + 30
		or offset.Y < -15 then return false end
	local pits = workspace:FindFirstChild("Pits")
	local slot = pits and pits:FindFirstChild("Slot_" .. (index + 1))
	local structure = slot and slot:FindFirstChild("Structure")
	local room = structure and structure:FindFirstChild("Recinto")
	return room and (room:GetAttribute("Sierra01") or room:GetAttribute("Cristalina02") or room:GetAttribute("Aurea03") or room:GetAttribute("Volcan04") or room:GetAttribute("Glaciar05") or room:GetAttribute("Ruinas06"))
end
RunService:BindToRenderStep("ZoomSierra01", Enum.RenderPriority.Camera.Value - 1, function()
	if atEntrance() then
		if not previous then
			previous = player.CameraMaxZoomDistance
			player.CameraMaxZoomDistance = math.min(previous, 22)
		end
	elseif previous then
		player.CameraMaxZoomDistance = previous
		previous = nil
	end
end)
