--!strict
-- Corona del altar de prestigio (ver "Diseño técnico - Altar de prestigio nuevo"): gira, sube y baja y brilla.
-- Cuando ya se puede prestigiar gira más rápido y suelta más destellos. La luz "Brillo" la prende PrestigePanel.
-- Solo en este cliente; el servidor no la mueve.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AltarFx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AltarFx"))

local ALTAR_TAG = "PrestigeAltar"
local ACTIVE_DISTANCE = 150 -- más lejos no se anima (por ejemplo, dentro de un pozo)
local GLOW_IDLE, GLOW_READY = 1.2, 2.4 -- brillo propio de la textura
local GLOW_PULSE = 0.25 -- cuánto late, como parte del brillo
local SPARKS_IDLE, SPARKS_READY = 4, 22 -- destellos por segundo

local player = Players.LocalPlayer

local AltarEffects = {}

function AltarEffects.start()
	local state = AltarFx.new()
	RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		AltarFx.step(state, dt, player:GetAttribute("CanPrestige") == true)
		local t = os.clock()
		for _, altar in CollectionService:GetTagged(ALTAR_TAG) do
			-- Con el streaming, la corona o su centro pueden faltar un momento: se buscan en cada cuadro.
			local crown = altar:FindFirstChild("Corona")
			local center = altar:FindFirstChild("CentroCorona")
			if not crown or not crown:IsA("BasePart") or not center or not center:IsA("Attachment") then
				continue
			end
			local rest = center.WorldCFrame
			local near = (camera.CFrame.Position - rest.Position).Magnitude <= ACTIVE_DISTANCE
			local sparks = crown:FindFirstChildOfClass("ParticleEmitter")
			if sparks then
				sparks.Enabled = near
				sparks.Rate = AltarFx.mix(SPARKS_IDLE, SPARKS_READY, state.level)
			end
			if near then
				crown:PivotTo(rest * CFrame.new(0, AltarFx.bob(t), 0) * CFrame.Angles(0, state.angle, 0))
				local surface = crown:FindFirstChildOfClass("SurfaceAppearance")
				if surface then
					local pulse = 1 + GLOW_PULSE * AltarFx.bob(t) / AltarFx.BobHeight
					surface.EmissiveStrength = AltarFx.mix(GLOW_IDLE, GLOW_READY, state.level) * pulse
				end
			end
		end
	end)
end

return AltarEffects
