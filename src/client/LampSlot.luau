--!strict
-- Casilla «2 · Lámpara» junto a la del pico, con el aspecto de la barra nativa de Roblox.
-- Tocarla o pulsar 2 guarda o saca la lámpara; el servidor decide y lo publica en el atributo LampOn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local player = Players.LocalPlayer

-- Medidas de la barra nativa: casillas de 60 px separadas 5 px, pegadas al borde de abajo.
-- Con un solo Tool (el pico) su casilla queda centrada; esta va justo a su derecha.
local SLOT = 60
local GAP = 5
local BOTTOM = 5

local LampSlot = {}

function LampSlot.start()
	local ToggleLamp = Remotes.get("ToggleLamp")

	local gui = Instance.new("ScreenGui")
	gui.Name = "CasillaLampara"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local slot = Instance.new("TextButton")
	slot.Name = "Lampara"
	slot.AutoButtonColor = false
	slot.AnchorPoint = Vector2.new(0, 1)
	slot.Position = UDim2.new(0.5, SLOT / 2 + GAP, 1, -BOTTOM)
	slot.Size = UDim2.fromOffset(SLOT, SLOT)
	slot.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
	slot.BackgroundTransparency = 0.3
	slot.BorderSizePixel = 0
	slot.Text = "Lámpara"
	slot.TextColor3 = Color3.new(1, 1, 1)
	slot.TextSize = 14
	slot.TextWrapped = true
	slot.Font = Enum.Font.SourceSans
	slot.Parent = gui

	local number = Instance.new("TextLabel")
	number.Name = "Numero"
	number.BackgroundTransparency = 1
	number.Position = UDim2.fromOffset(4, 2)
	number.Size = UDim2.fromOffset(12, 14)
	number.Text = "2"
	number.TextColor3 = Color3.new(1, 1, 1)
	number.TextSize = 14
	number.TextXAlignment = Enum.TextXAlignment.Left
	number.Font = Enum.Font.SourceSans
	number.Parent = slot

	-- Borde blanco cuando está en la mano, como el pico equipado.
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 2
	stroke.Parent = slot

	local function refresh()
		slot.Visible = player:GetAttribute("HasLamp") == true
		stroke.Enabled = player:GetAttribute("LampOn") == true
	end
	refresh()
	player:GetAttributeChangedSignal("HasLamp"):Connect(refresh)
	player:GetAttributeChangedSignal("LampOn"):Connect(refresh)

	local function toggle()
		if player:GetAttribute("HasLamp") then
			ToggleLamp:FireServer(not player:GetAttribute("LampOn"))
		end
	end
	slot.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Two then
			toggle()
		end
	end)
end

return LampSlot
