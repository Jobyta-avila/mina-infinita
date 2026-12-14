-- Títulos en los carteles de los puestos de Vender, Mejoras y Skins, con un aviso flotante arriba
-- (el mismo arreglo que el puesto del Taller del Museo).
local ServerScriptService = game:GetService("ServerScriptService")
local StandSigns = require(ServerScriptService.Server.StandSigns)

-- Corre fn(part) con una pieza de prueba del tamaño del puesto, girada como en el spawn y con un cartel flotante viejo.
local function withStand(tag: string, scale: number, fn: (BasePart) -> ())
	local spec = StandSigns.Specs[tag]
	local part = Instance.new("Part")
	part.Name = "PuestoPrueba"
	part.Anchored = true
	part.Size = spec.nominal * scale
	part.CFrame = CFrame.new(500, 4, 500) * CFrame.Angles(0, math.rad(58), 0)
	local old = Instance.new("BillboardGui")
	old.Name = "BillboardGui"
	local oldLabel = Instance.new("TextLabel")
	oldLabel.Text = "Viejo"
	oldLabel.Parent = old
	old.Parent = part
	part.Parent = workspace
	local ok, err = pcall(fn, part)
	part:Destroy()
	if not ok then
		error(err, 0)
	end
end

local function boards(part: BasePart): { BasePart }
	local list = {}
	for _, c in part:GetChildren() do
		if c.Name == "Letrero" and c:IsA("BasePart") then
			table.insert(list, c)
		end
	end
	return list
end

local function billboards(part: BasePart): { BillboardGui }
	local list = {}
	for _, d in part:GetDescendants() do
		if d:IsA("BillboardGui") then
			table.insert(list, d)
		end
	end
	return list
end

local tests = {
	["hay cartel para Vender, Mejoras y Skins"] = function(t)
		t.eq(StandSigns.Specs.SellPoint.title, "VENDER")
		t.eq(StandSigns.Specs.UpgradeStand.title, "MEJORAS")
		t.eq((StandSigns.Specs.SkinStand :: any).title, "SKINS")
	end,
}

for _, tag in { "SellPoint", "UpgradeStand", "SkinStand" } do
	tests[tag .. ": el título va sobre el panel del cartel, mirando al frente del puesto"] = function(t)
		withStand(tag, 1, function(part)
			local spec = StandSigns.Specs[tag]
			StandSigns.apply(part, spec)
			local list = boards(part)
			t.eq(#list, 1)
			local board = list[1]
			local gui = board:FindFirstChildWhichIsA("SurfaceGui") :: SurfaceGui
			t.truthy(gui, "sin SurfaceGui")
			t.eq((gui:FindFirstChildWhichIsA("TextLabel") :: TextLabel).Text, spec.title)
			local normal = board.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face))
			t.truthy(normal:Dot(part.CFrame.LookVector) > 0.99, "el texto no mira al frente")
			-- delante del panel, a poca distancia, y del tamaño del panel
			local cara = part.CFrame:PointToWorldSpace(spec.face)
			local delante = (board.Position - cara):Dot(part.CFrame.LookVector)
			t.truthy(delante > 0 and delante < 0.1, "no está justo delante del panel: " .. delante)
			local lateral = (board.Position - cara) - part.CFrame.LookVector * delante
			t.near(lateral.Magnitude, 0, 0.001)
			t.near(board.Size.X, spec.panel.X, 0.001)
			t.near(board.Size.Y, spec.panel.Y, 0.001)
			t.eq(board.Transparency, 1)
			t.eq(board.CanCollide, false)
			t.eq(board.CanQuery, false)
			t.eq(board.Anchored, true)
		end)
	end
	tests[tag .. ": el cartel flotante pasa a ser un aviso (uno solo)"] = function(t)
		withStand(tag, 1, function(part)
			StandSigns.apply(part, StandSigns.Specs[tag])
			local list = billboards(part)
			t.eq(#list, 1)
			t.eq((list[1]:FindFirstChildWhichIsA("TextLabel") :: TextLabel).Text, StandSigns.Specs[tag].hint)
		end)
	end
	tests[tag .. ": aplicar dos veces no duplica"] = function(t)
		withStand(tag, 1, function(part)
			StandSigns.apply(part, StandSigns.Specs[tag])
			StandSigns.apply(part, StandSigns.Specs[tag])
			t.eq(#boards(part), 1)
			t.eq(#billboards(part), 1)
		end)
	end
	tests[tag .. ": si el puesto está escalado, el cartel también"] = function(t)
		withStand(tag, 1.5, function(part)
			local spec = StandSigns.Specs[tag]
			StandSigns.apply(part, spec)
			local board = boards(part)[1]
			t.near(board.Size.X, spec.panel.X * 1.5, 0.001)
			local cara = part.CFrame:PointToWorldSpace(spec.face * 1.5)
			local d = board.Position - cara
			t.near((d - part.CFrame.LookVector * d:Dot(part.CFrame.LookVector)).Magnitude, 0, 0.001)
		end)
	end
end

return tests
