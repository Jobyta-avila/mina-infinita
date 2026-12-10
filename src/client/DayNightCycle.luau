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

local DayNightCycle = {}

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
		if d:IsA("PointLight") and d.Parent and d.Parent.Name == "Env_LampPost" and not table.find(lamps, d) then
			d.Brightness = LAMP_BRIGHTNESS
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

	RunService.RenderStepped:Connect(function()
		local inPit = player:GetAttribute("InPit") == true
		-- Lighting.HoraFija (número, solo en este cliente) fija la hora para revisar el cielo sin esperar.
		local fixed = Lighting:GetAttribute("HoraFija")
		local clock = if inPit
			then day.clock
			elseif typeof(fixed) == "number" then fixed
			else DayNight.clockAt(workspace:GetServerTimeNow())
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
