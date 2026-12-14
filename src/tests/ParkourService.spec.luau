local ServerScriptService = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local ParkourCourses = require(Shared.ParkourCourses)
local PitService = require(ServerScriptService.Server.PitService)
local ParkourService = require(ServerScriptService.Server.ParkourService)

local SLOT = 12

local function parkourOf(slot: number): Instance?
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	return folder and folder:FindFirstChild("Parkour")
end

-- Arma el Pozo `pit` en el espacio de prueba, corre fn(parkour) y borra el espacio.
local function withPit(pit: number, fn: (Instance) -> ())
	PitService.clear(SLOT)
	PitService.build(SLOT, 1, pit, 1, 1, nil)
	local parkour = parkourOf(SLOT)
	local ok, err = pcall(fn, parkour :: Instance)
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

return {
	["la caverna tiene inicio, todas las plataformas y la meta"] = function(t)
		withPit(2, function(parkour)
			t.truthy(parkour, "falta Parkour")
			t.eq(#parkour.Plataformas:GetChildren(), #ParkourCourses[2].platforms)
			t.truthy(parkour:FindFirstChild("Meta"), "falta la meta")
			t.truthy(parkour:FindFirstChild("Inicio"), "falta el inicio")
			for _, d in parkour:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					t.eq(d:GetAttribute("Unbreakable"), true, d:GetFullName())
				end
			end
		end)
	end,
	["la meta y el inicio miden 24"] = function(t)
		withPit(2, function(parkour)
			t.eq(parkour.Inicio.Size.X, 24)
			t.eq(parkour.Meta.Size.Z, 24)
			t.near((parkour.Meta.Position + Vector3.new(0, parkour.Meta.Size.Y / 2, 0) - PitLayout.finishCenter(SLOT, 2)).Magnitude, 0, 0.01)
		end)
	end,
	["el cofre y el portal quedan en la meta"] = function(t)
		t.truthy((PitLayout.chestSpot(SLOT, 2) - PitLayout.finishCenter(SLOT, 2)).Magnitude < 13)
		t.truthy((PitLayout.portalSpot(SLOT, 2) - PitLayout.finishCenter(SLOT, 2)).Magnitude < 13)
		withPit(2, function()
			local chest = PitService.chest(SLOT)
			t.truthy(chest, "falta el cofre")
			local d = chest.Position - PitLayout.finishCenter(SLOT, 2)
			t.truthy(math.abs(d.X) < 12 and math.abs(d.Z) < 12, "el cofre no está sobre la meta")
		end)
	end,
	["no se sale del espacio"] = function(t)
		for _, pit in { 1, 2, 5, 10 } do
			withPit(pit, function(parkour)
				local x0 = PitLayout.slotOrigin(SLOT).X
				for _, d in parkour:GetDescendants() do
					if d:IsA("BasePart") then
						-- medio ancho en X del mundo, también para piezas giradas (paredes del foso)
						local r = d.CFrame
						local half = (math.abs(r.XVector.X) * d.Size.X + math.abs(r.YVector.X) * d.Size.Y + math.abs(r.ZVector.X) * d.Size.Z) / 2
						local reach = math.abs(d.Position.X - x0) + half
						t.truthy(reach <= Config.Parkour.HalfWidthX + 16 + 0.01, "pozo " .. pit .. ": " .. d:GetFullName())
					end
				end
			end)
		end
	end,
	["el Pozo 10 arma su caverna sin cofre ni portal"] = function(t)
		withPit(10, function(parkour)
			t.truthy(parkour:FindFirstChild("Meta"), "falta la meta")
			t.eq(PitService.chest(SLOT), nil)
			t.eq(workspace.Pits["Slot_" .. SLOT]:FindFirstChild("Prop_Chest", true), nil)
		end)
	end,
	["el atajo y el reinicio llevan dueño y su etiqueta"] = function(t)
		local CollectionService = game:GetService("CollectionService")
		withPit(2, function(parkour)
			t.eq(parkour.Atajo:GetAttribute("Owner"), 1)
			t.truthy(CollectionService:HasTag(parkour.Atajo, "ParkourShortcut"))
			t.eq(parkour.Reinicio:GetAttribute("Owner"), 1)
			t.truthy(CollectionService:HasTag(parkour.Reinicio, "ParkourRestart"))
		end)
	end,
	["boxOf da el inicio, las plataformas y la meta"] = function(t)
		withPit(2, function()
			local boxOf = ParkourService.boxOf(SLOT)
			local start = boxOf(0)
			t.near((start.center - (PitLayout.startStand(SLOT) - Vector3.new(0, 3, 0))).Magnitude, 0, 0.01)
			local n = #ParkourCourses[2].platforms
			t.near((boxOf(n + 1).center - PitLayout.finishCenter(SLOT, 2)).Magnitude, 0, 0.01)
			local p1 = ParkourCourses[2].platforms[1]
			t.near((boxOf(1).center - (PitLayout.courseOrigin(SLOT) + Vector3.new(p1.x, p1.y, p1.z))).Magnitude, 0, 0.05)
		end)
	end,
	["clear borra la caverna"] = function(t)
		PitService.build(SLOT, 1, 2, 1, 1, nil)
		t.truthy(parkourOf(SLOT))
		PitService.clear(SLOT)
		t.eq(parkourOf(SLOT), nil)
	end,
	["record: primera vez, mejora y peor"] = function(t)
		local PlayerState = require(ServerScriptService.Server.PlayerState)
		local s = PlayerState.new(1)
		s.saveEnabled = true
		local first, best = ParkourService.record(s, 2, 50000)
		t.eq(first, true)
		t.eq(best, true)
		t.eq(s.parkour[2], 50000)
		t.eq(s.permDirty, true)
		first, best = ParkourService.record(s, 2, 42000)
		t.eq(first, false)
		t.eq(best, true)
		t.eq(s.parkour[2], 42000)
		first, best = ParkourService.record(s, 2, 60000)
		t.eq(first, false)
		t.eq(best, false)
		t.eq(s.parkour[2], 42000)
	end,
	["record no cuenta mientras carga"] = function(t)
		local PlayerState = require(ServerScriptService.Server.PlayerState)
		local s = PlayerState.new(1)
		local first = ParkourService.record(s, 2, 50000)
		t.eq(first, nil)
		t.eq(s.parkour[2], nil)
	end,
	["rearmar el espacio borra el intento"] = function(t)
		PitService.build(SLOT, 1, 2, 1, 1, nil)
		local run = ParkourService.runFor(SLOT)
		PitService.build(SLOT, 1, 3, 1, 1, nil)
		local run2 = ParkourService.runFor(SLOT)
		PitService.clear(SLOT)
		t.truthy(run, "sin intento con la caverna armada")
		t.truthy(run2 ~= run, "el intento viejo sigue vivo")
		t.eq(ParkourService.runFor(SLOT), nil)
	end,
	["el atajo de otro jugador no hace nada"] = function(t)
		local PlayerState = require(ServerScriptService.Server.PlayerState)
		withPit(2, function(parkour)
			local other = PlayerState.new(2)
			other.slot, other.pit = SLOT, 2
			other.parkour[2] = 30000
			t.eq(ParkourService.shortcutTarget(other, parkour.Atajo), nil)
			local owner = PlayerState.new(1)
			owner.slot, owner.pit = SLOT, 2
			t.eq(ParkourService.shortcutTarget(owner, parkour.Atajo), nil, "sin vencer no abre")
			owner.parkour[2] = 30000
			t.eq(ParkourService.shortcutTarget(owner, parkour.Atajo), PitLayout.finishStand(SLOT, 2))
			t.eq(ParkourService.shortcutTarget(owner, Instance.new("Part")), nil)
		end)
	end,
	["el atajo y volver al inicio usan el marco de la entrada de la mina, mirando a la plataforma"] = function(t)
		local ServerStorage = game:GetService("ServerStorage")
		local models = ServerStorage:FindFirstChild("Modelos")
		local created = models == nil
		if not models then
			models = Instance.new("Folder")
			models.Name = "Modelos"
			models.Parent = ServerStorage
		end
		local fake = nil
		if not models:FindFirstChild("Prop_MineEntrance") then
			fake = Instance.new("MeshPart")
			fake.Name = "Prop_MineEntrance"
			fake.Size = Vector3.new(12.8, 11.25, 3.2)
			fake.Parent = models
		end
		local ok, err = pcall(withPit, 2, function(parkour)
			local starts = { Atajo = parkour.Inicio, Reinicio = parkour.Meta }
			for name, platform in starts do
				local door = parkour:FindFirstChild(name) :: BasePart
				t.truthy(door:IsA("MeshPart"), name .. " no es el modelo")
				t.eq(door.CanCollide, false, name .. " estorba el paso")
				t.near(door.Size.Y, 8, 0.01, name .. " alto")
				local top = platform.Position.Y + platform.Size.Y / 2
				t.near(door.Position.Y - door.Size.Y / 2, top, 0.01, name .. " apoyado en la plataforma")
				local toCenter = (platform.Position - door.Position) * Vector3.new(1, 0, 1)
				t.truthy(door.CFrame.LookVector:Dot(toCenter.Unit) > 0.99, name .. " no mira a la plataforma")
			end
		end)
		if fake then
			fake:Destroy()
		end
		if created then
			models:Destroy()
		end
		if not ok then
			error(err, 0)
		end
	end,
	["sin modelo de la entrada, el atajo y volver al inicio son bloques"] = function(t)
		local models = game:GetService("ServerStorage"):FindFirstChild("Modelos")
		local real = models and models:FindFirstChild("Prop_MineEntrance")
		if real then
			real.Parent = nil
		end
		local ok, err = pcall(withPit, 2, function(parkour)
			t.truthy(parkour.Atajo:IsA("Part"))
			t.truthy(parkour.Reinicio:IsA("Part"))
		end)
		if real then
			real.Parent = models
		end
		if not ok then
			error(err, 0)
		end
	end,
}
