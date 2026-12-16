--!strict
-- Carteles de los puestos del spawn: el título escrito sobre el panel del cartel (SurfaceGui con la letra de títulos)
-- y un aviso flotante arriba que dice qué se hace ahí. Lo usan los puestos de Vender, Mejoras y Skins (modelos de
-- tools/blender-props.py y blender-stand-skins.py) y el puesto del Taller del Museo (MuseumStation).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UiStyle = require(Shared.UiStyle)

local StandSigns = {}

-- nominal: tamaño del modelo en Blender (si el puesto está escalado, el cartel también).
-- face: centro de la cara del panel del cartel, respecto del centro de la pieza (el frente del puesto es -Z).
-- panel: ancho y alto del panel del cartel.
-- hintAbove: cuánto sube el aviso sobre el panel, si el puesto tiene adornos encima del cartel.
export type Spec = { title: string, hint: string, nominal: Vector3, face: Vector3, panel: Vector2, hintAbove: number? }

-- Vender y Mejoras: medidas de tools/blender-puestos.py (LETRERO y PANEL). El alto de la pieza va de 0 a nominal.Y.
StandSigns.Specs = {
	SellPoint = {
		title = "VENDER",
		hint = "Vende los minerales de tu mochila",
		nominal = Vector3.new(8.8, 8.977, 5.4),
		face = Vector3.new(0, 7.35 - 8.977 / 2, -1.62),
		panel = Vector2.new(5.6, 1.3),
		hintAbove = 3.1,
	},
	UpgradeStand = {
		title = "MEJORAS",
		hint = "Mejora tu poder, velocidad y mochila",
		nominal = Vector3.new(9, 9.412, 5.4),
		face = Vector3.new(0, 7.35 - 9.412 / 2, -1.62),
		panel = Vector2.new(5.6, 1.3),
		hintAbove = 3.1,
	},
	-- stand_skins (tools/blender-stand-skins.py): framed_sign(0, 1.65, 5.2, 6.8, 1.5); la pieza va de 0 a 7.4 de alto y de
	-- -2.25 a 2.2 de fondo (centro en -0.025)
	SkinStand = {
		title = "SKINS",
		hint = "Cascos y mochilas para tu minero",
		nominal = Vector3.new(8.4, 7.4, 4.45),
		face = Vector3.new(0, 5.95 - 3.7, 1.575 + 0.025),
		panel = Vector2.new(6.6, 1.3),
	},
} :: { [string]: Spec }

local BOARD = "Letrero"
local LIFT = 0.03 -- delante del panel, para que el texto no se pierda en él
local GOLD = Color3.fromRGB(255, 206, 110)
local CREAM = Color3.fromRGB(255, 240, 200)

-- Escribe `text` en la cara (Front o Back) de `board` que mira hacia `front`.
function StandSigns.title(board: BasePart, front: Vector3, text: string)
	local face, best = Enum.NormalId.Front, -math.huge
	for _, id in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local dot = board.CFrame:VectorToWorldSpace(Vector3.FromNormalId(id)):Dot(front)
		if dot > best then
			face, best = id, dot
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Titulo"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.2
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, 0.8)
	label.Position = UDim2.fromScale(0.04, 0.1)
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = CREAM
	UiStyle.title(label, 4)
	label.Parent = gui
	gui.Parent = board
end

-- Aviso flotante, legible de lejos, `above` studs por encima de `board`.
function StandSigns.hint(board: BasePart, text: string, above: number?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Aviso"
	gui.Size = UDim2.fromScale(16, 1.4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, above or 2.4, 0)
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = GOLD
	UiStyle.title(label, 3)
	label.Parent = gui
	gui.Parent = board
end

-- Pone el título sobre el panel del puesto `part` y cambia su cartel flotante por el aviso. Se puede repetir.
function StandSigns.apply(part: BasePart, spec: Spec)
	for _, c in part:GetChildren() do
		if c:IsA("BillboardGui") or c.Name == BOARD then
			c:Destroy()
		end
	end
	local scale = part.Size / spec.nominal
	local board = Instance.new("Part")
	board.Name = BOARD
	board.Anchored = true
	board.CanCollide = false
	board.CanQuery = false
	board.CanTouch = false
	board.CastShadow = false
	board.Transparency = 1
	board.Size = Vector3.new(spec.panel.X * scale.X, spec.panel.Y * scale.Y, 0.05)
	board.CFrame = part.CFrame * CFrame.new(spec.face * scale - Vector3.new(0, 0, LIFT))
	StandSigns.title(board, part.CFrame.LookVector, spec.title)
	StandSigns.hint(board, spec.hint, spec.hintAbove)
	board.Parent = part
end

return StandSigns
