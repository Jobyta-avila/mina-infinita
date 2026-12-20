--!strict
-- Barrita de tiempo sobre la Veta Sobrecargada del jugador. Solo dibuja: el servidor decide cuándo
-- vence (atributo VeinEnds, hora del servidor) y quita la etiqueta al romperse o agotarse.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local TAG = "VetaSobrecargada"
local player = Players.LocalPlayer

local VeinIndicator = {}

local shown: { [Instance]: () -> () } = {} -- bloque -> limpieza

local function show(block: Instance)
	if shown[block] or not block:IsA("BasePart") or block:GetAttribute("Owner") ~= player.UserId then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "VetaTiempo"
	gui.Adornee = block
	gui.Size = UDim2.fromOffset(64, 8)
	gui.StudsOffsetWorldSpace = Vector3.new(0, block.Size.Y / 2 + 1.5, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 80
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	back.BackgroundTransparency = 0.35
	back.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Config.Vein.OutlineColor
	fill.BorderSizePixel = 0
	corner:Clone().Parent = fill
	fill.Parent = back
	back.Parent = gui
	local hint = Instance.new("TextLabel")
	hint.Name = "Premio"
	hint.BackgroundTransparency = 1
	hint.Size = UDim2.fromOffset(146, 22)
	hint.Position = UDim2.new(0.5, -73, 0, -23)
	hint.Font = Enum.Font.FredokaOne
	hint.TextSize = 17
	hint.TextColor3 = Config.Vein.OutlineColor
	hint.TextStrokeTransparency = 0.1
	hint.Text = "¡VETA x" .. Config.Vein.Multiplier .. "!"
	hint.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local step = RunService.RenderStepped:Connect(function()
		local ends = block:GetAttribute("VeinEnds")
		if typeof(ends) ~= "number" then
			return
		end
		local left = math.clamp((ends - workspace:GetServerTimeNow()) / Config.Vein.Duration, 0, 1)
		fill.Size = UDim2.fromScale(left, 1)
	end)
	local function cleanup()
		shown[block] = nil
		step:Disconnect()
		gui:Destroy()
	end
	shown[block] = cleanup
end

local function hide(block: Instance)
	local cleanup = shown[block]
	if cleanup then
		cleanup()
	end
end

function VeinIndicator.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(show)
	-- Se quita la etiqueta al romperse, al agotarse y al destruirse el bloque.
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(hide)
	for _, block in CollectionService:GetTagged(TAG) do
		show(block)
	end
end

return VeinIndicator
