local Server = game:GetService("ServerScriptService").Server
local BossArena = require(Server.BossArena)
local BossRoom = require(Server.BossRoom)
local Shared = game:GetService("ReplicatedStorage").Shared
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)

local S = BossConfig.Brumito
local AT = Vector3.new(0, 3000, 0)
local NAMES = {
	"Arena", "Anillo", "Arco", "Marco", "Repisa", "Lateral", "Fondo",
	"Pared_1", "Pared_2", "Pared_3", "Pared_4", "Techo_1", "Techo_2", "Techo_3", "Techo_4",
	"Racimos_1", "Racimos_2", "Racimos_3", "Racimos_4",
	"Plataforma_Fija", "Plataforma_Movil", "Plataforma_Final",
}

-- Un kit de mentira con los mismos nombres: las plataformas, de 2 de ancho y con el origen en la cara de arriba.
local function fakeKit()
	local kit = Instance.new("Folder")
	for _, name in NAMES do
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.new(2, 1.3, 2)
		p.PivotOffset = CFrame.new(0, 0.65, 0)
		p.Parent = kit
	end
	return kit
end

local function build(kit)
	local folder = Instance.new("Folder")
	folder.Parent = workspace
	return BossArena.build(S, AT, 1, folder, kit), folder
end

return {
	-- Sin el kit (solo existe en el lugar guardado) queda la sala sencilla.
	withoutKit = function(t)
		local folder = Instance.new("Folder")
		t.eq(BossRoom.dress(folder, AT, nil), 0)
		t.eq(#folder:GetChildren(), 0)
	end,
	-- El arte no cambia lo que se pisa ni lo que se apunta.
	artIsOnlyArt = function(t)
		local kit = fakeKit()
		local _, folder = build(kit)
		local art = folder:FindFirstChild("Sala")
		t.truthy(art, "falta la sala")
		if art then
			t.eq(#art:GetChildren(), 23)
			for _, p in art:GetChildren() do
				t.truthy(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch, p.Name)
			end
		end
		folder:Destroy()
	end,
	-- El suelo se pisa a la misma altura, invisible; debajo, un fondo opaco para los surcos que además frena la cámara.
	groovedFloor = function(t)
		local _, folder = build(fakeKit())
		local floor, bed = folder:FindFirstChild("Suelo"), folder:FindFirstChild("SueloFondo")
		t.eq(floor.Transparency, 1)
		t.eq(floor.CanCollide, true)
		t.near(floor.Position.Y + floor.Size.X / 2 - AT.Y, 0, 0.001)
		t.truthy(bed, "sin fondo")
		if bed then
			t.eq(bed.Transparency, 0)
			t.eq(bed.CanCollide, true)
			t.near(bed.Position.Y + bed.Size.X / 2 - AT.Y, -0.6, 0.001)
		end
		folder:Destroy()
	end,
	-- Sombra bajo cada témpano: en la arena, justo debajo y del mismo ancho. Solo se ve.
	shadows = function(t)
		local arena, folder = build(fakeKit())
		local steps = BossClimb.steps(S, 3, 0.5)
		BossArena.showClimb(arena, steps, 0.5)
		for i, s in steps do
			local p = arena.steps:FindFirstChild("P" .. i)
			local shade = p:FindFirstChild("Sombra")
			t.truthy(shade, "sin sombra " .. i)
			if shade then
				t.near(shade.Position.X, p.Position.X, 0.01)
				t.near(shade.Position.Z, p.Position.Z, 0.01)
				t.near(shade.Position.Y - AT.Y, 0.07, 0.03)
				t.near(shade.Size.Y, s.size, 0.01)
				t.eq(shade.Anchored, false)
				t.truthy(shade.Massless and not shade.CanCollide and not shade.CanQuery and not shade.CanTouch)
				t.truthy(shade:FindFirstChildOfClass("WeldConstraint"))
			end
		end
		folder:Destroy()
	end,
	-- Cada témpano tapa su plataforma justa: mismo ancho y misma cara de arriba, y se mueve con ella.
	floes = function(t)
		local kit = fakeKit()
		local arena, folder = build(kit)
		local steps = BossClimb.steps(S, 3, 0.5)
		BossArena.showClimb(arena, steps, 0.5)
		for i, s in steps do
			local p = arena.steps:FindFirstChild("P" .. i)
			local skin = p:FindFirstChild("Piel")
			t.truthy(skin, "sin piel " .. i)
			if skin then
				t.eq(p.Transparency, 1)
				t.near(skin.Size.X, s.size, 0.01)
				t.near(skin:GetPivot().Position.Y - AT.Y, s.y, 0.01, "cara de arriba")
				t.eq(skin.Anchored, false)
				t.truthy(skin.Massless and not skin.CanCollide and not skin.CanQuery)
				t.truthy(skin:FindFirstChildOfClass("WeldConstraint"))
				t.eq(skin:GetAttribute("Kind"), if i == #steps then "Final" elseif s.moving then "Movil" else "Fija")
			end
		end
		folder:Destroy()
	end,
	-- Avisar que se hunden: parpadea el témpano, no la caja escondida.
	blinkFloes = function(t)
		local kit = fakeKit()
		local arena, folder = build(kit)
		BossArena.showClimb(arena, BossClimb.steps(S, 1, 0), 0)
		BossArena.blink(arena)
		local p = arena.steps:FindFirstChild("P1")
		local skin = p:FindFirstChild("Piel")
		t.eq(p.Transparency, 1)
		t.near(if skin then skin.Transparency else 0, 0.7, 0.01)
		BossArena.hideClimb(arena)
		folder:Destroy()
	end,
}
