--!strict
-- Día y noche en la superficie (ver "Diseño técnico - Día y noche"). Cada cliente calcula la hora con el
-- reloj del servidor, así todos ven la misma sin red extra. Dentro de un pozo la luz queda como siempre.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DayNight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DayNight"))

local player = Players.LocalPlayer

-- Luz de noche: ambiente azulado y algo más alto para que se siga viendo bien.
local NIGHT_OUTDOOR = Color3.fromRGB(95, 105, 150)
local NIGHT_AMBIENT = Color3.fromRGB(75, 80, 115)
local NIGHT_BRIGHTNESS = 1.2
local NIGHT_EXPOSURE = 0.35
local LAMP_BRIGHTNESS = 1.4
-- Luces que solo se encienden de noche, por el nombre de su padre: las farolas y los cristales de la fuente.
local NIGHT_LIGHTS = { Env_LampPost = true, LuzFuente = true }

local HAND_LAMP_CHECK = 0.2 -- segundos entre revisiones de las lámparas de mano

local DayNightCycle = {}

-- Prende o apaga, solo en este cliente, la lámpara de mano de cada jugador: de día en la superficie lavaba
-- los colores del mapa. Se revisa seguido porque el servidor crea una lámpara nueva al reaparecer o equiparla.
local function updateHandLamps(clock: number)
	for _, other in Players:GetPlayers() do
		local lamp = other.Character and other.Character:FindFirstChild("Lampara")
		local light = lamp and lamp:FindFirstChildWhichIsA("PointLight", true) :: PointLight?
		if light then
			light.Enabled = DayNight.handLampOn(clock, other:GetAttribute("InPit") == true)
		end
	end
end

function DayNightCycle.start()
	-- Los valores de día son los que ya tiene el lugar.
	local day = {
		clock = Lighting.ClockTime,
		outdoor = Lighting.OutdoorAmbient,
		ambient = Lighting.Ambient,
		brightness = Lighting.Brightness,
		exposure = Lighting.ExposureCompensation,
	}
	local lamps: { PointLight } = {}
	local lastLamps: boolean? = nil
	-- Las farolas llegan con el streaming del mapa: se toman las que ya están y las que aparezcan después.
	-- Se buscan aparte para no frenar el arranque del cliente.
	local function addLamp(d: Instance)
		if d:IsA("PointLight") and d.Parent and NIGHT_LIGHTS[d.Parent.Name] and not table.find(lamps, d) then
			if d.Parent.Name == "Env_LampPost" then
				d.Brightness = LAMP_BRIGHTNESS
			end
			d.Enabled = lastLamps == true
			table.insert(lamps, d)
		end
	end
	task.spawn(function()
		local ambiente = workspace:WaitForChild("Spawn"):WaitForChild("Ambiente")
		ambiente.DescendantAdded:Connect(addLamp)
		for _, d in ambiente:GetDescendants() do
			addLamp(d)
		end
	end)

	local sinceHandLamps = HAND_LAMP_CHECK
	RunService.RenderStepped:Connect(function(dt: number)
		local inPit = player:GetAttribute("InPit") == true
		-- Lighting.HoraFija (número, solo en este cliente) fija la hora para revisar el cielo sin esperar.
		local fixed = Lighting:GetAttribute("HoraFija")
		local outside = if typeof(fixed) == "number" then fixed else DayNight.clockAt(workspace:GetServerTimeNow())
		local clock = if inPit then day.clock else outside
		sinceHandLamps += dt
		if sinceHandLamps >= HAND_LAMP_CHECK then
			sinceHandLamps = 0
			updateHandLamps(outside)
		end
		local f = if inPit then 0 else DayNight.nightFactor(clock)
		Lighting.ClockTime = clock
		Lighting.OutdoorAmbient = day.outdoor:Lerp(NIGHT_OUTDOOR, f)
		Lighting.Ambient = day.ambient:Lerp(NIGHT_AMBIENT, f)
		Lighting.Brightness = day.brightness + (NIGHT_BRIGHTNESS - day.brightness) * f
		Lighting.ExposureCompensation = day.exposure + (NIGHT_EXPOSURE - day.exposure) * f
		local on = DayNight.lampsOn(clock)
		if on ~= lastLamps then
			lastLamps = on
			for _, lamp in lamps do
				lamp.Enabled = on
			end
		end
	end)
end

return DayNightCycle
