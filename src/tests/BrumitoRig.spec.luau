local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BossConfig = require(Shared.BossConfig)
local BrumitoRig = require(Shared.BrumitoRig)

local S = BossConfig.Brumito
local REST = CFrame.new(0, S.coreHeight, S.coreRadius)

local function posed(name: string, at: number)
	return BrumitoRig.solve(BrumitoRig.sample(name, at))
end

return {
	-- el golpe de cada animación cae justo cuando el servidor juzga el ataque
	impactMatchesWarning = function(t)
		for kind, clip in BrumitoRig.AttackClip do
			t.eq(BrumitoRig.Clips[clip].hit, S.warnSeconds[kind], kind)
		end
		t.eq(BrumitoRig.length("Despertar"), S.wakeSeconds)
		t.eq(BrumitoRig.length("Sacudida"), S.staggerSeconds)
		t.truthy(BrumitoRig.length("GolpeNucleo") <= S.hitInterval, "queja")
	end,
	-- después del impacto le da tiempo a volver a la guardia antes del aviso siguiente
	recoversBeforeNext = function(t)
		for _, clip in BrumitoRig.AttackClip do
			t.truthy(BrumitoRig.length(clip) - (BrumitoRig.Clips[clip].hit :: number) <= S.pauseSeconds, clip)
		end
		t.truthy(BrumitoRig.length("Recuperar") <= S.pauseSeconds, "Recuperar")
	end,
	restPose = function(t)
		local bones = posed("Reposo", 0)
		t.near((bones.Nucleo.Position - REST.Position).Magnitude, 0, 1e-3)
		t.near((bones.Mano_D.Position - Vector3.new(-10.6, 8.6, 0.7)).Magnitude, 0, 1e-3)
		t.near((bones.Cabeza.Position - Vector3.new(0, 18, 0)).Magnitude, 0, 1e-3)
	end,
	-- cansado, el cristal no se aleja de donde el servidor cuenta los golpes
	coreStaysWhileTired = function(t)
		for _, clip in { "Cansado", "GolpeNucleo" } do
			for i = 0, 40 do
				local bones = posed(clip, BrumitoRig.length(clip) * i / 40)
				t.truthy((bones.Nucleo.Position - REST.Position).Magnitude < 0.5, clip .. " " .. i)
			end
		end
	end,
	-- los ejes de Blender llegaron bien: el puño derecho sube y baja adelante; la protección se abre hacia afuera
	directions = function(t)
		t.truthy(posed("Golpe", 1.3).Mano_D.Position.Y > 18, "puño arriba")
		local down = posed("Golpe", 1.4).Mano_D.Position
		t.truthy(down.Z > 5 and down.Y < 18, "puño adelante")
		local hands = posed("Cansado", 0)
		t.truthy(hands.Mano_I.Position.Z > 1 and hands.Mano_I.Position.X < 10.6, "manos en la barriga")
		t.near(hands.Mano_I.Position.X, -hands.Mano_D.Position.X, 0.01)
		-- la punta de una placa: cerrada mira al centro; abierta queda más afuera que su bisagra
		local function tip(b): number
			local hinge = b.Proteccion_1
			local p = hinge * Vector3.new(-1.1, -1.1, 1.3)
			return math.sqrt(p.X ^ 2 + (p.Y - S.coreHeight) ^ 2)
		end
		t.truthy(tip(posed("Reposo", 0)) < 2, "cerrada")
		t.truthy(tip(posed("Cansado", 0)) > 4, "abierta")
	end,
	loopsAreSeamless = function(t)
		for name, clip in BrumitoRig.Clips do
			if clip.loop then
				for i, v in clip.keys[1].pose do
					t.near(v, clip.keys[#clip.keys].pose[i], 1e-6, name .. " canal " .. i)
				end
			end
		end
	end,
	-- cada animación sin repetición empalma con la siguiente
	chains = function(t)
		for name, clip in BrumitoRig.Clips do
			local after = BrumitoRig.After[name]
			t.eq(after == nil, clip.loop, name)
			if after then
				for i, v in BrumitoRig.sample(name, BrumitoRig.length(name)) do
					t.near(v, BrumitoRig.sample(after, 0)[i], 1e-6, name .. " canal " .. i)
				end
			end
		end
	end,
	-- entre dos claves no se pasa de ellas
	noOvershoot = function(t)
		for name, clip in BrumitoRig.Clips do
			for k = 2, #clip.keys do
				local a, b = clip.keys[k - 1], clip.keys[k]
				local mid = BrumitoRig.sample(name, a.t + (b.t - a.t) * 0.37)
				for i, v in mid do
					t.truthy(v >= math.min(a.pose[i], b.pose[i]) - 1e-6 and v <= math.max(a.pose[i], b.pose[i]) + 1e-6, name .. " canal " .. i)
				end
			end
		end
	end,
	blends = function(t)
		local a, b = BrumitoRig.sample("Reposo", 0), BrumitoRig.sample("Cansado", 0)
		t.eq(BrumitoRig.mix(a, b, 0)[28], a[28])
		t.eq(BrumitoRig.mix(a, b, 1)[28], b[28])
		t.near(BrumitoRig.mix(a, b, 0.5)[28], 56, 1e-6)
	end,
	-- toda expresión existe y todas las piezas están en el lugar
	faces = function(t)
		t.eq(BrumitoRig.face("Reposo", 0), "despierto")
		t.eq(BrumitoRig.face("Reposo", 2.6), "dormido")
		t.eq(BrumitoRig.face("Vencido", 1), "feliz")
		for name, clip in BrumitoRig.Clips do
			for _, f in clip.faces do
				t.truthy(BrumitoRig.Faces[f.face], name .. ": " .. f.face)
			end
		end
		local kit = ReplicatedStorage:FindFirstChild("KitBrumito")
		t.truthy(kit, "ReplicatedStorage.KitBrumito")
		for _, parts in BrumitoRig.Faces do
			for _, part in parts do
				t.truthy(kit:FindFirstChild(part), part)
				t.eq(BrumitoRig.boneOf(part), "Cabeza")
			end
		end
		for bone in BrumitoRig.Joints do
			t.truthy(kit:FindFirstChild(bone) or bone == "Raiz", bone)
		end
	end,
}
