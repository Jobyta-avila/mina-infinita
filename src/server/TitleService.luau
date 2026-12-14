--!strict
-- Título equipado: validarlo y mostrarlo (billboard en la cabeza, leaderstats y atributos para el chat y el álbum).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)
local UiStyle = require(Shared.UiStyle)
local PlayerState = require(script.Parent.PlayerState)

local TitleService = {}

-- Colores por estilo (diseño: Bronce, Gélido con degradado, Dorado con borde oscuro, Leyenda con borde brillante).
local STYLES = {
	Bronce = { color = Color3.fromHex("94A3B8"), stroke = Color3.fromHex("1E293B") },
	Gelido = { color = Color3.new(1, 1, 1), gradient = { Color3.fromHex("38BDF8"), Color3.fromHex("34D399") }, stroke = Color3.fromHex("0F172A") },
	Dorado = { color = Color3.new(1, 1, 1), gradient = { Color3.fromHex("FDE68A"), Color3.fromHex("FBBF24") }, stroke = Color3.fromHex("451A03") },
	Leyenda = { color = Color3.fromHex("C084FC"), stroke = Color3.fromHex("F5D0FE") },
}

-- "" quita el título; cualquier otro valor tiene que ser un título ganado.
function TitleService.equip(state: PlayerState.State, titleId: any): boolean
	if titleId ~= "" and (typeof(titleId) ~= "string" or not state.titles[titleId]) then
		return false
	end
	if state.equippedTitle ~= titleId then
		state.equippedTitle = titleId
		state.permDirty = true
	end
	return true
end

local function billboard(head: Instance, title: RelicConfig.Title)
	local style = STYLES[title.style] or STYLES.Bronce
	local gui = Instance.new("BillboardGui")
	gui.Name = "Titulo"
	gui.Size = UDim2.fromOffset(220, 28)
	gui.StudsOffset = Vector3.new(0, 2.8, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = UiStyle.TitleFont
	label.TextScaled = true
	label.Text = "[" .. title.name .. "]"
	label.TextColor3 = style.color
	local stroke = Instance.new("UIStroke")
	stroke.Color = style.stroke
	stroke.Thickness = 1.5
	stroke.Parent = label
	if style.gradient then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(style.gradient[1], style.gradient[2])
		g.Parent = label
	end
	label.Parent = gui
	gui.Parent = head
end

-- Escribe todo lo visible del título. Acepta cualquier Instance con hijo "Character" (las pruebas usan un Folder).
function TitleService.apply(player: Player, state: PlayerState.State)
	local title = RelicConfig.titleById[state.equippedTitle]
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end
	local value = stats:FindFirstChild("Título")
	if not value then
		value = Instance.new("StringValue")
		value.Name = "Título"
		value.Parent = stats
	end
	(value :: StringValue).Value = if title then "[" .. title.name .. "]" else ""

	local owned = {}
	for _, r in RelicConfig.Relics do
		if state.relics[r.id] then
			table.insert(owned, r.id)
		end
	end
	player:SetAttribute("Title", state.equippedTitle)
	player:SetAttribute("RelicCount", Relics.count(state.relics))
	player:SetAttribute("Relics", table.concat(owned, ","))

	local character = player:FindFirstChild("Character") or (if player:IsA("Player") then player.Character else nil)
	local head = character and character:FindFirstChild("Head")
	if head then
		local old = head:FindFirstChild("Titulo")
		if old then
			old:Destroy()
		end
		if title then
			billboard(head, title)
		end
	end
end

return TitleService
