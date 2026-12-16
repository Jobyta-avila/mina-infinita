--!strict
-- Vida del puesto de Skins (ver "Diseño técnico - Puesto de Skins nuevo"): el maniquí gira, cambia de casco y mochila, y
-- al ponerte una skin da una vuelta con destellos. Solo en este cliente; el puesto viene del lugar
-- (tools/place-puesto-skins.luau) y la ropa son copias de los accesorios de ReplicatedStorage.Cosmetics.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticConfig = require(Shared.CosmeticConfig)
local DayNight = require(Shared.DayNight)
local StandFx = require(Shared.StandFx)
local StandEffects = require(script.Parent.StandEffects)

-- Medidas de tools/blender-puesto-skins.py (CABEZA y ESPALDA), respecto del eje del maniquí.
local HEAD = CFrame.new(0, 3.72, 0)
local BACK = CFrame.new(0, 1.5, 0.46)
local WARM_NIGHT, LILAC_DAY, LILAC_NIGHT = 1.3, 0.3, 1.6
local GLITTER_CHANGE, GLITTER_USE = 6, 30
local PANEL = "StandSkins" -- el ScreenGui de SkinStand

type Piece = { parts: { BasePart }, offsets: { CFrame } }

local SkinStandEffects = {}

-- Copia quieta de un accesorio; offsets: dónde va cada parte respecto del punto donde se engancha.
local function build(id: string): Piece?
	local folder = ReplicatedStorage:FindFirstChild("Cosmetics")
	local template = folder and folder:FindFirstChild(id)
	local handle = template and template:FindFirstChild("Handle")
	local hook = handle and handle:FindFirstChildWhichIsA("Attachment")
	if not (template and handle and handle:IsA("BasePart") and hook) then
		return nil
	end
	local piece: Piece = { parts = {}, offsets = {} }
	for _, source in template:GetDescendants() do
		if source:IsA("BasePart") then
			local part = source:Clone()
			for _, d in part:GetDescendants() do
				if d:IsA("JointInstance") or d:IsA("Attachment") or d:IsA("BasePart") then
					d:Destroy()
				end
			end
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			table.insert(piece.parts, part)
			table.insert(piece.offsets, hook.CFrame:Inverse() * handle.CFrame:ToObjectSpace(source.CFrame))
		end
	end
	return piece
end

local function buildSlot(slot: string): { Piece }
	local list = {}
	for _, item in CosmeticConfig.items do
		local piece = if item.slot == slot then build(item.id) else nil
		if piece then
			table.insert(list, piece)
		end
	end
	return list
end

local function place(piece: Piece?, at: CFrame)
	if piece then
		for i, part in piece.parts do
			part.CFrame = at * piece.offsets[i]
		end
	end
end

function SkinStandEffects.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "RopaManiqui"
	folder.Parent = workspace

	local hats, backs = buildSlot("Hat"), buildSlot("Back")
	local hat: Piece?, back: Piece? = nil, nil
	local usedAt = -math.huge

	local function glitter(count: number)
		for _, stand in CollectionService:GetTagged("SkinStand") do
			local at = stand:FindFirstChild("Brillos")
			local emitter = at and at:FindFirstChildOfClass("ParticleEmitter")
			if emitter then
				emitter:Emit(count)
			end
		end
	end

	-- Solo con el panel abierto: al entrar al juego también se pone lo guardado, y eso no se celebra.
	local function worn(attr: string)
		local value = player:GetAttribute(attr)
		local gui = player:FindFirstChildOfClass("PlayerGui")
		local panel = gui and gui:FindFirstChild(PANEL)
		if typeof(value) == "string" and value ~= "" and panel and panel:IsA("ScreenGui") and panel.Enabled then
			usedAt = os.clock()
			glitter(GLITTER_USE)
		end
	end
	for _, attr in { "EquippedHat", "EquippedBack", "EquippedPet" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			worn(attr)
		end)
	end

	local function wear(current: Piece?, new: Piece?): Piece?
		if current ~= new then
			for _, part in if current then current.parts else {} do
				part.Parent = nil
			end
			for _, part in if new then new.parts else {} do
				part.Parent = folder
			end
		end
		return new
	end

	-- El maniquí del puesto que está en el mapa y cerca, si ya llegó (streaming).
	local function find(eye: Vector3): (BasePart?, BasePart?, Attachment?)
		for _, stand in CollectionService:GetTagged("SkinStand") do
			if stand:IsA("BasePart") and stand:IsDescendantOf(workspace) and (stand.Position - eye).Magnitude <= StandEffects.ActiveDistance then
				local dummy = stand:FindFirstChild("Maniqui")
				local axis = stand:FindFirstChild("EjeManiqui")
				if dummy and dummy:IsA("BasePart") and axis and axis:IsA("Attachment") then
					return stand, dummy, axis
				end
			end
		end
		return nil, nil, nil
	end

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local stand, dummy, axis = find(camera.CFrame.Position)
		if not (stand and dummy and axis) then
			hat, back = wear(hat, nil), wear(back, nil)
			return
		end
		local night = DayNight.nightFactor(Lighting.ClockTime)
		StandEffects.setLight(stand, "LuzNoche", StandFx.mix(0, WARM_NIGHT, night))
		StandEffects.setLight(stand, "LuzLila", StandFx.mix(LILAC_DAY, LILAC_NIGHT, night))

		local t = os.clock()
		local newHat, newBack = hats[StandFx.outfit(t, #hats)], backs[StandFx.outfit(t, #backs)]
		if hat and newHat ~= hat then
			glitter(GLITTER_CHANGE)
		end
		hat, back = wear(hat, newHat), wear(back, newBack)

		local pivot = axis.WorldCFrame * CFrame.Angles(0, StandFx.turn(t, t - usedAt), 0)
		dummy:PivotTo(pivot)
		place(hat, pivot * HEAD)
		place(back, pivot * BACK)
	end)
end

return SkinStandEffects
