--!strict
local player = game:GetService("Players").LocalPlayer
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local cfg = require(Shared.Config).Fever
local powerFactor = require(Shared.Config).Special.Power
local Fever = require(Shared.Fever)
local Boosts = require(Shared.Boosts)
local Art = require(script.Parent.VetaArt)
local Screen = require(script.Parent.HudScreen)
local Music = require(script.Parent.MusicPlayer)
local View = {}

local function read(): (number, number, boolean)
	local pause = player:GetAttribute("ComboPaused")
	local left = pause or ((player:GetAttribute("ComboEnds") or 0) - workspace:GetServerTimeNow())
	if left <= 0 then return 0, 0, false end
	return player:GetAttribute("ComboCount") or 0, left, pause ~= nil
end

-- Ayudas elegidas en este pozo: Racha fiera cambia la velocidad del combo y lo que dura el frenesí.
local function chosen(): { string }
	return Boosts.parse(player:GetAttribute("Boosts"))
end

function View.speed(): number
	local n = read()
	return Fever.speed(n, Boosts.comboBonus(chosen()))
end

local function rounded(parent: Instance, color: Color3): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = f
	f.Parent = parent
	return f
end

local gold = Color3.fromRGB(255, 207, 91)
local fire = Color3.fromRGB(255, 117, 48)
-- Barra de racha del HUD, colocada justo debajo de la misión rápida (a la izquierda), lejos del menú lateral.
function View.mount(parent: Frame, position: UDim2, width: number, mobile: boolean)
	local base = rounded(parent, Color3.fromRGB(40, 32, 63))
	base.Name = "FiebreMinera"
	base.Size = UDim2.fromOffset(width, Screen.Left.ComboHeight)
	base.Position = position
	base.Visible = false
	local label = Art.text(base, "Racha", 2, 12, width - 4, if mobile then 13 else 16, gold, Enum.TextXAlignment.Center)
	local fill = rounded(base, gold)
	fill.Position = UDim2.fromOffset(5, 24)
	local elapsed, previous = 0, ""
	local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.05 then return end
		elapsed = 0
		local n, left, paused = read()
		local power = math.ceil((player:GetAttribute("RainbowEnds") or 0) - workspace:GetServerTimeNow())
		base.Visible = not Screen.leftBusy and (n > 0 or power > 0)
		if not base.Visible then return end
		local hot = n >= cfg.Goal
		local caption = if hot then "FRENESÍ  ·  " .. math.ceil(left) .. " s"
			elseif n == cfg.Wave then "x" .. n .. "  ·  ¡ONDA EXPANSIVA!"
			elseif n >= cfg.First then "COMBO x" .. n .. "  ·  +" .. math.round((View.speed()-1)*100) .. "% VEL."
			else "COMBO x" .. n .. "  ·  META x" .. cfg.First
		if paused then caption = (if hot then "FRENESÍ" else "COMBO x" .. n) .. "  ·  EN PAUSA" end
		if power > 0 then
			local prefix = if hot then "FRENESÍ " .. math.ceil(left) .. "s" elseif n > 0 then "x" .. n else ""
			if paused then prefix = "PAUSA" end
			caption = prefix .. (if prefix == "" then "" else "  ·  ") .. "PODER x" .. powerFactor .. " " .. power .. "s"
		end
		if caption ~= previous then
			previous = caption
			label.Text = caption
			label.TextColor3 = if hot then Color3.fromRGB(255, 237, 158) else gold
			fill.BackgroundColor3 = if hot then fire else gold
		end
		local fraction = math.clamp(left / (if hot then Boosts.frenzy(chosen()) else cfg.Window), 0, 1)
		fill.Size = UDim2.fromOffset((width - 10)*fraction, 4)
	end)
	parent.Destroying:Once(function() connection:Disconnect() end)
end

local glow: Highlight? = nil
local lastHot = false
function View.update(): boolean
	local n, _, paused = read()
	local hot = n >= cfg.Goal and not paused and player:GetAttribute("InPit") == true
	if lastHot ~= hot then
		Music.frenzy(hot)
		lastHot = hot
	end
	local character = player.Character
	local tool = if hot and character then character:FindFirstChild("Pico") else nil
	local handle = tool and tool:FindFirstChildWhichIsA("BasePart", true)
	if glow and (not handle or glow.Parent ~= handle) then glow:Destroy() glow = nil end
	if handle and not glow then
		local h = Instance.new("Highlight")
		h.Name = "Frenesi"
		h.Adornee = handle
		h.FillColor = fire
		h.OutlineColor = gold
		h.FillTransparency = 0.32
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = handle
		glow = h
	end
	return hot
end

return View
