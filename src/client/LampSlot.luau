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
	slot.BackgroundTransparency = 0.5 -- igual que la casilla nativa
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
	number.Position = UDim2.fromScale(0, 0) -- como el número de la casilla nativa
	number.Size = UDim2.fromScale(0.15, 0.15)
	number.Text = "2"
	number.TextColor3 = Color3.new(1, 1, 1)
	number.TextSize = 14
	number.Font = Enum.Font.SourceSans
	number.Parent = slot

	-- Marco azul por dentro cuando está en la mano: el mismo que pone Roblox al pico equipado.
	local equipped = Instance.new("Frame")
	equipped.Name = "Equipada"
	equipped.BackgroundTransparency = 1
	equipped.Size = UDim2.fromScale(1, 1)
	equipped.Parent = slot
	for _, edge in {
		{ UDim2.fromScale(0, 0), UDim2.fromScale(0.1, 1) },
		{ UDim2.fromScale(0.1, 0), UDim2.fromScale(0.8, 0.1) },
		{ UDim2.fromScale(0.9, 0), UDim2.fromScale(0.1, 1) },
		{ UDim2.fromScale(0.1, 0.9), UDim2.fromScale(0.8, 0.1) },
	} do
		local frame = Instance.new("Frame")
		frame.Name = "Borde"
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = Color3.fromRGB(90, 142, 233)
		frame.Position = edge[1]
		frame.Size = edge[2]
		frame.Parent = equipped
	end

	local function refresh()
		slot.Visible = player:GetAttribute("HasLamp") == true
		equipped.Visible = player:GetAttribute("LampOn") == true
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
