-- Bosque encantado alrededor del altar de prestigio. Se corre UNA vez, con los árboles en su lugar de antes.
-- `kit` es el modelo importado de Bosque_Kit.fbx. Ver "Diseño técnico - Bosque encantado".
local function placeBosque(kit)
	local spawnF, SS = workspace.Spawn, game:GetService("ServerStorage")
	local arboles, veg = spawnF.Arboles, workspace.Environment.CanyonWalls.Vegetacion
	local trees = SS.KitArboles
	assert(not spawnF:FindFirstChild("BosqueEncantado"), "el bosque ya está puesto")
	local bosque = Instance.new("Folder")
	bosque.Name = "BosqueEncantado"
	local ALTAR = Vector3.new(29.725, 0.5, 44.88)
	local function at(x, z, y, turn)
		return CFrame.new(x, y or 0.5, z) * CFrame.Angles(0, math.rad(turn or 0), 0)
	end

	-- los árboles mágicos que ya existen: de dónde salen (x, z) -> a dónde van (x, z, giro, escala)
	local MOVE = {
		{ 32.8, 100.7, 43, 57, 69 }, -- el gigante, detrás del altar
		{ 43.8, 14.8, 22, 23.8, -25, 2 }, { -46.2, 75.6, 18.5, 49.5, 100, 2 }, -- los dos de la entrada, al doble para que la cámara pase por debajo
		{ -38.9, 104.6, 37.5, 79, -10 }, { -22.1, -32.6, 28, 61, 15 },
		{ -47.3, 44.9, 46.3, 36, 50 }, { 43.1, -22.9, 46.5, 45, 85 },
		{ 41.4, 66.2, 42, 39.5, 123 }, { -37.1, -27.8, 41, 50.5, 90 }, { -34.9, 56.9, 22.5, 55, -29 }, { -46, 37, 34, 57, 17 },
	}
	local MOVE_VEG = { { -29.8, 130, 36, 69, 10 }, { 47.2, -68, 46, 72, 60 }, { -68, -4.9, 27.5, 70, -40 } }
	local LIGHT = { { 0.55, 30 }, { 0.45, 20 }, { 0.45, 20 }, [8] = { 0.5, 11 }, [9] = { 0.5, 11 } } -- solo 5 luces: con todas se lava de rosa
	local function take(folder, x, z)
		local best, d = nil, 3
		for _, t in folder:GetChildren() do
			if t.Name == "Env_EnchantedTree" or t.Name == "Env_CrystalTree" then
				local p = t:GetPivot().Position
				local q = (Vector2.new(p.X, p.Z) - Vector2.new(x, z)).Magnitude
				if q < d then
					best, d = t, q
				end
			end
		end
		return assert(best, "falta el árbol de " .. x .. ", " .. z)
	end
	local picked, tops = {}, {}
	for i, m in MOVE do
		picked[i] = take(arboles, m[1], m[2])
	end
	for i, m in MOVE_VEG do
		local t = take(veg, m[1], m[2])
		tops[i] = t:GetPivot()
		table.insert(picked, t)
	end
	for i, t in picked do
		local m = MOVE[i] or MOVE_VEG[i - #MOVE]
		if MOVE[i] and m[6] then
			t:ScaleTo(t:GetScale() * m[6])
		end
		t:PivotTo(at(m[3], m[4], 0.45, m[5]))
		local light, l = LIGHT[i], t:FindFirstChildWhichIsA("PointLight", true)
		l.Enabled = light ~= nil
		if light then
			l.Brightness, l.Range = light[1], light[2]
		end
		t.Parent = bosque
	end

	-- árboles normales en los huecos
	local function natural(name, cf, k, parent)
		local t = trees[name]:Clone()
		t.Size *= k
		t.PivotOffset = CFrame.new(t.PivotOffset.Position * k)
		t:PivotTo(cf)
		t.Parent = parent
		return t
	end
	for _, o in arboles:GetChildren() do -- los dos robles que estaban donde ahora va el bosque
		local p = o:GetPivot().Position
		if o.Name == "Env_OakTree" and p.X > 20 and p.X < 40 and p.Z > 55 and p.Z < 80 then
			o:PivotTo(p.Z < 65 and at(33, 100, 0.5, 40) or at(42, 88, 0.5, 130))
		end
	end
	natural("Env_OakTree", at(43.5, 14.5, 0.5, 70), 1.05, arboles)
	natural("Env_OakTree", at(-45.5, 74, 0.5, 20), 1.12, arboles)
	natural("Env_OakTree", at(-22.1, -32.6, 0.5, 110), 1, arboles)
	natural("Env_OakTree", at(42, -25, 0.5, 200), 1.08, arboles)
	natural("Env_PineTree", at(-45, 42, 0.5, 60), 0.95, arboles)
	natural("Env_PineTree", at(-39, 104, 0.5, 15), 0.9, arboles)
	natural("Env_PineTree", at(-37.5, 58, 0.5, 200), 0.75, arboles)
	natural("Env_PineTree", at(30, 88, 0.5, 100), 0.8, arboles)
	for i, cf in tops do
		natural("Env_PineTree", cf, 0.8, veg)
	end

	-- claro, hongos y helechos
	local stone, leaf = spawnF.CaminosLosas.Cam_Museo, trees:FindFirstChild("Env_EnchantedTree", true):FindFirstChildWhichIsA("SurfaceAppearance", true)
	local function piece(name, k)
		local p = kit:FindFirstChild(name, true):Clone()
		p:ClearAllChildren()
		p.Size *= k or 1
		p.PivotOffset = CFrame.new(p.PivotOffset.Position * (k or 1))
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Material, p.Color = Enum.Material.Plastic, Color3.new(1, 1, 1)
		return p
	end
	local claro = piece("Bos_Claro")
	stone:FindFirstChildWhichIsA("SurfaceAppearance"):Clone().Parent = claro
	claro.CFrame = CFrame.new(29.725, 0.6, 44.88) * CFrame.Angles(0, math.pi, 0)
	claro.CastShadow = false
	claro.Parent = bosque
	local floor = Instance.new("Part") -- piso invisible, como el de los caminos
	floor.Name, floor.Shape, floor.Size = "PisoClaro", Enum.PartType.Cylinder, Vector3.new(0.2, 17, 17)
	floor.CFrame = CFrame.new(29.725, 0.5, 44.88) * CFrame.Angles(0, 0, math.pi / 2)
	floor.Anchored, floor.Transparency, floor.CanTouch, floor.CanQuery, floor.CastShadow = true, 1, false, false, false
	floor.Parent = bosque
	local DECOR = {
		{ "Bos_Hongos_A", 25, 33.6, 1, 20 }, { "Bos_Hongos_A", 24.6, 57.6, 1.1, 200 }, { "Bos_Hongos_A", 40.6, 44.2, 1.15, 100 },
		{ "Bos_Hongos_A", 38, 62.5, 1.2, 300 }, { "Bos_Hongos_B", 17, 44.8, 1, 60 }, { "Bos_Hongos_B", 35.8, 28.2, 1, 10 },
		{ "Bos_Hongos_B", 38.6, 54.2, 1, 170 }, { "Bos_Hongos_B", 46.6, 38.6, 1.1, 250 }, { "Bos_Hongos_B", 31.5, 65.5, 1.1, 90 },
		{ "Bos_Helecho_A", 18.4, 33.2, 1.15, 0 }, { "Bos_Helecho_B", 28, 33.6, 1.1, 50 }, { "Bos_Helecho_A", 33.6, 34.6, 1.1, 80 },
		{ "Bos_Helecho_B", 39.6, 38.4, 1.2, 130 }, { "Bos_Helecho_A", 43.6, 47.4, 1.2, 10 }, { "Bos_Helecho_B", 39.8, 47.4, 1, 190 },
		{ "Bos_Helecho_A", 36.6, 53.6, 1.1, 240 }, { "Bos_Helecho_B", 30.8, 55.2, 1.2, 300 }, { "Bos_Helecho_A", 26, 54.8, 1.1, 30 },
		{ "Bos_Helecho_B", 20.2, 51.6, 1.2, 75 }, { "Bos_Helecho_A", 15.6, 46.6, 1, 160 }, { "Bos_Helecho_A", 33, 63, 1.3, 210 },
		{ "Bos_Helecho_B", 41.5, 67, 1.3, 20 }, { "Bos_Helecho_A", 47.4, 49.6, 1.2, 140 }, { "Bos_Helecho_B", 24, 64.6, 1.2, 280 },
	}
	for _, d in DECOR do
		local p = piece(d[1], d[4])
		leaf:Clone().Parent = p
		p:PivotTo(at(d[2], d[3], 0.5, d[5]))
		p.Parent = bosque
	end

	-- el pasto que quedó sobre el claro sale hacia afuera
	for _, g in spawnF.Foliage:GetChildren() do
		local v = g:GetPivot().Position - ALTAR
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude < 9.3 then
			g:PivotTo(g:GetPivot() + flat.Unit * (9.3 + flat.Magnitude * 0.25 - flat.Magnitude))
		end
	end

	-- luciérnagas
	local air = Instance.new("Part")
	air.Name, air.Size, air.CFrame = "Luciernagas", Vector3.new(30, 8, 34), CFrame.new(32, 5.5, 49)
	air.Anchored, air.CanCollide, air.CanTouch, air.CanQuery, air.CastShadow, air.Transparency = true, false, false, false, false, 1
	local fx = Instance.new("ParticleEmitter")
	fx.Name, fx.Rate, fx.Lifetime, fx.Speed = "Luces", 7, NumberRange.new(4, 7), NumberRange.new(0.3, 0.9)
	fx.SpreadAngle, fx.LightEmission, fx.LightInfluence = Vector2.new(180, 180), 1, 0
	fx.Color = ColorSequence.new(Color3.fromRGB(150, 255, 214), Color3.fromRGB(226, 160, 255))
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.32), NumberSequenceKeypoint.new(0.7, 0.28), NumberSequenceKeypoint.new(1, 0) })
	fx.Parent = air
	air.Parent = bosque
	bosque.Parent = spawnF
	return bosque
end
return placeBosque
