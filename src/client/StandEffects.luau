--!strict
-- Vida de los puestos de Vender y Mejoras (ver "Diseño técnico - Puestos de Vender y Mejoras nuevos"): la balanza se mece,
-- las brasas laten, y al vender o mejorar saltan monedas o chispas. Solo en este cliente; las piezas vienen del lugar
-- (tools/place-puestos.luau).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayNight = require(Shared.DayNight)
local Remotes = require(Shared.Remotes)
local StandFx = require(Shared.StandFx)

local LAMP_DAY, LAMP_NIGHT = 0, 1.4 -- luz del puesto de Vender
local OVEN_DAY, OVEN_NIGHT = 0.35, 1.8 -- luz del horno
local EMBER_GLOW = 1.3 -- brillo propio de las brasas
local SPARKS = 26
local COIN_LIFE = 1.1
local MAX_COINS_ALIVE = 48 -- si vende varias veces seguidas, no se acumulan
local GOLD = Color3.fromRGB(255, 190, 60)

local StandEffects = {}

StandEffects.ActiveDistance = 150 -- más lejos no se anima (por ejemplo, dentro de un pozo)

function StandEffects.setLight(stand: Instance, at: string, brightness: number)
	local point = stand:FindFirstChild(at)
	local light = point and point:FindFirstChildOfClass("PointLight")
	if light then
		light.Brightness = brightness
		light.Enabled = brightness > 0.01
	end
end

local function throwCoins(from: Attachment, front: Vector3, count: number, folder: Folder)
	for _ = 1, math.min(count, MAX_COINS_ALIVE - #folder:GetChildren()) do
		local coin = Instance.new("Part")
		coin.Name = "Moneda"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.12, 0.5, 0.5)
		coin.Color = GOLD
		coin.Material = Enum.Material.SmoothPlastic
		coin.CanCollide = false
		coin.CanQuery = false
		coin.CanTouch = false
		coin.CastShadow = false
		coin.CFrame = CFrame.new(from.WorldPosition) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		local side = front:Cross(Vector3.yAxis) * (math.random() - 0.5) * 10
		coin.AssemblyLinearVelocity = front * (2 + math.random() * 5) + side + Vector3.new(0, 32 + math.random() * 14, 0)
		coin.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
		coin.Parent = folder
		TweenService:Create(
			coin,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, COIN_LIFE - 0.3),
			{ Transparency = 1 }
		):Play()
		Debris:AddItem(coin, COIN_LIFE)
	end
end

function StandEffects.start()
	local soldAt = -math.huge
	local folder = Instance.new("Folder")
	folder.Name = "MonedasVenta"
	folder.Parent = workspace

	Remotes.get("Notify").OnClientEvent:Connect(function(code: string, amount: any)
		if code == "Sold" and typeof(amount) == "number" then
			local count = StandFx.coins(amount)
			if count == 0 then
				return -- mochila vacía
			end
			soldAt = os.clock()
			for _, stand in CollectionService:GetTagged("SellPoint") do
				local from = stand:FindFirstChild("Monedas")
				if stand:IsA("BasePart") and from and from:IsA("Attachment") then
					throwCoins(from, stand.CFrame.LookVector, count, folder)
				end
			end
		elseif code == "Upgraded" then
			for _, stand in CollectionService:GetTagged("UpgradeStand") do
				local anvil = stand:FindFirstChild("Yunque")
				local sparks = anvil and anvil:FindFirstChildOfClass("ParticleEmitter")
				if sparks then
					sparks:Emit(SPARKS)
				end
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local t = os.clock()
		local night = DayNight.nightFactor(Lighting.ClockTime)
		-- Con el streaming, la balanza o las brasas pueden faltar un momento: se buscan en cada cuadro.
		for _, stand in CollectionService:GetTagged("SellPoint") do
			if not stand:IsA("BasePart") or (stand.Position - eye).Magnitude > StandEffects.ActiveDistance then
				continue
			end
			StandEffects.setLight(stand, "LuzNoche", StandFx.mix(LAMP_DAY, LAMP_NIGHT, night))
			local scale = stand:FindFirstChild("Balanza")
			local center = stand:FindFirstChild("CentroBalanza")
			if scale and scale:IsA("BasePart") and center and center:IsA("Attachment") then
				scale:PivotTo(center.WorldCFrame * CFrame.Angles(0, 0, StandFx.tilt(t, t - soldAt)))
			end
		end
		for _, stand in CollectionService:GetTagged("UpgradeStand") do
			if not stand:IsA("BasePart") then
				continue
			end
			local near = (stand.Position - eye).Magnitude <= StandEffects.ActiveDistance
			local chimney = stand:FindFirstChild("Chimenea")
			local smoke = chimney and chimney:FindFirstChildOfClass("ParticleEmitter")
			if smoke then
				smoke.Enabled = near
			end
			if near then
				local glow = StandFx.glow(t)
				StandEffects.setLight(stand, "Horno", StandFx.mix(OVEN_DAY, OVEN_NIGHT, night) * glow)
				local embers = stand:FindFirstChild("Brasas")
				local surface = embers and embers:FindFirstChildOfClass("SurfaceAppearance")
				if surface then
					surface.EmissiveStrength = EMBER_GLOW * glow
				end
			end
		end
	end)
end

return StandEffects
