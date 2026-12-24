--!strict
local Collection = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local Shared = game:GetService("ReplicatedStorage").Shared
local cfg = require(Shared.Config).Special
local Formulas = require(Shared.Formulas)
local HitEffects = require(script.Parent.HitEffects)
local FloatingText = require(script.Parent.FloatingText)
local View = {}
local styles = {
	Bomb = {"TNT", "Explosivo", Color3.fromRGB(255,75,43)},
	Bolt = {"ϟ", "Eléctrico", Color3.fromRGB(65,199,255)},
	Gold = {"$","Dorado", Color3.fromRGB(255,198,37)},
	Mystery = {"?", "Misterioso", Color3.fromRGB(189,101,255)},
	Crystal = {"♦", "Cristal", Color3.fromRGB(47,255,189)},
	Rainbow = {"x2", "Arcoíris", Color3.fromRGB(255,111,201)},
} :: {[string]: {any}}

-- Bloques marcados por un evento de la mina.
local eventNames: {[string]: string} = { Temblor = "Agrietado", Apagon = "Brillante", Geodas = "Geoda" }

function View.name(part: BasePart, ore: string): string
	local style = styles[part:GetAttribute("Special") or ""]
	local kind = if style then style[2] else eventNames[part:GetAttribute("Evento") or ""]
	return if kind then kind .. " · " .. ore else ore
end

local function mark(part: Instance)
	if not part:IsA("BasePart") or part:GetAttribute("Owner") ~= player.UserId then return end
	local kind = part:GetAttribute("Special")
	local style = styles[kind]
	if not style or part:FindFirstChild("SelloTop") then return end
	for _, face in {Enum.NormalId.Top, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Front, Enum.NormalId.Back} do
		local surface = Instance.new("SurfaceGui")
		surface.Name = "Sello" .. face.Name
		surface.Face = face
		surface.LightInfluence = 0
		surface.MaxDistance = 50
		surface.ZOffset = 0.11
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = Vector2.new(160,160)
		local badge = Instance.new("TextLabel")
		badge.AnchorPoint = Vector2.new(.5,.5)
		badge.Position = UDim2.fromScale(.5,.5)
		badge.Size = UDim2.fromScale(.57,.57)
		badge.Rotation = if kind == "Bomb" then 0 else 45
		badge.BackgroundColor3 = Color3.fromRGB(38,27,53)
		badge.Text = ""
		badge.Parent = surface
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(.19,0)
		corner.Parent = badge
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Thickness = 8
		edge.Color = style[3]
		edge.Parent = badge
		if kind == "Rainbow" then
			edge.Color = Color3.new(1,1,1)
			local gradient = Instance.new("UIGradient")
			local keys = {}
			for i=0,6 do table.insert(keys,ColorSequenceKeypoint.new(i/6, Color3.fromHSV(i/6,.75,1))) end
			gradient.Color = ColorSequence.new(keys)
			gradient.Parent = edge
		end
		local glyph = Instance.new("TextLabel")
		glyph.BackgroundTransparency = 1
		glyph.Size = UDim2.fromScale(.52,.52)
		glyph.Position = UDim2.fromScale(.24,.24)
		if face == Enum.NormalId.Top then glyph.Rotation = 90 end
		glyph.Text = style[1]
		glyph.Font = Enum.Font.FredokaOne
		glyph.TextScaled = true
		glyph.TextColor3 = style[3]
		glyph.Parent = surface
		surface.Parent = part
	end
end

function View.start()
	Collection:GetInstanceAddedSignal("MineralEspecial"):Connect(mark)
	for _,p in Collection:GetTagged("MineralEspecial") do mark(p) end
end

function View.show(position: Vector3, report: any)
	local kind = report.kind
	local style = styles[kind]
	if not style then return end
	local color = style[3]
	local message = if report.reward == "Gold" then Formulas.formatGain(report.bonus)
		elseif report.reward == "Crystal" then "+1 CRISTAL"
		elseif report.reward == "Rainbow" then "PODER x" .. cfg.Power .. " · " .. cfg.Seconds .. " s"
		elseif kind == "Bolt" then "RAYO" else "¡BOOM!"
	FloatingText.world(position + Vector3.yAxis*2.6, message, color, true)
	HitEffects.special(position,kind,color,report.hits)
end
return View
