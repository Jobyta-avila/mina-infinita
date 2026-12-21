local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local MineralFx = require(Shared.MineralFx)
local FxQuality = require(Shared.FxQuality)

local function run(state, fps, seconds)
	local lite = state.lite
	for _ = 1, math.ceil(fps * seconds) do
		lite = FxQuality.step(state, 1 / fps)
	end
	return lite
end

return {
	["los 30 minerales tienen aspecto propio y una familia que existe"] = function(t)
		local count = 0
		for _, pit in Config.Pits do
			for _, ore in pit.ores do
				local look = MineralFx.Looks[ore.id]
				t.truthy(look, ore.id)
				t.truthy(MineralFx.Families[look.family], ore.id .. " familia")
				count += 1
			end
		end
		t.eq(count, 30)
	end,
	["un mineral desconocido usa piedra con el color del bloque"] = function(t)
		local color = Color3.fromRGB(10, 200, 30)
		local look = MineralFx.look("NoExiste", color)
		t.eq(look.family, "Piedra")
		t.eq(look.main, color)
		t.eq(MineralFx.look(nil, color).family, "Piedra")
	end,
	["un golpe nunca pasa de 6 partículas, ni de 3 en modo ligero"] = function(t)
		for _, progress in { -1, 0, 0.5, 1, 5 } do
			local chips, dust = MineralFx.hitCount(progress, false)
			t.truthy(chips >= 1 and chips + dust <= 6, "normal " .. progress)
			chips, dust = MineralFx.hitCount(progress, true)
			t.truthy(chips >= 1 and chips + dust <= 3, "ligero " .. progress)
		end
		t.truthy(MineralFx.hitCount(1, false) > MineralFx.hitCount(0, false), "crece al romperse")
	end,
	["cada familia tiene tres golpes distintos y una rotura"] = function(t)
		for name in MineralFx.Families do
			local sound = MineralFx.Sounds[name]
			t.truthy(sound, name)
			t.eq(#sound.hits, 3, name)
			local seen = {}
			for _, clip in { sound.hits[1], sound.hits[2], sound.hits[3], sound.broken } do
				t.truthy(string.match(clip.id, "^rbxassetid://%d+$"), name)
				t.truthy(not seen[clip.id], name .. " repetido")
				t.truthy(clip.volume > 0 and clip.volume <= 2, name .. " volumen")
				t.truthy(clip.start >= 0 and clip.start < 0.5, name .. " inicio")
				seen[clip.id] = true
			end
		end
	end,
	["la variación del golpe nunca se repite seguida y usa las tres"] = function(t)
		for last = 1, 3 do
			local seen = {}
			for step = 0, 19 do
				local pick = MineralFx.nextHit(last, 3, step / 20)
				t.truthy(pick >= 1 and pick <= 3 and pick ~= last, "tras " .. last)
				seen[pick] = true
			end
			for other = 1, 3 do
				t.eq(seen[other] == true, other ~= last)
			end
		end
		t.eq(MineralFx.nextHit(0, 3, 0), 1)
		t.eq(MineralFx.nextHit(0, 3, 0.999), 3)
		t.eq(MineralFx.nextHit(1, 1, 0.5), 1)
	end,
	["el progreso va de 0 a 1"] = function(t)
		t.eq(MineralFx.progress(50, 50), 0)
		t.eq(MineralFx.progress(0, 50), 1)
		t.eq(MineralFx.progress(nil, 50), 0)
		t.eq(MineralFx.progress(5, 0), 0)
		t.near(MineralFx.progress(25, 100), 0.75, 1e-6)
	end,
	["el modo ligero entra tras 3 s lentos y sale tras 10 s fluidos"] = function(t)
		local state = FxQuality.new()
		t.eq(run(state, 60, 5), false)
		t.eq(run(state, 25, 2), false, "dos segundos no bastan")
		t.eq(run(state, 25, 3), true)
		t.eq(run(state, 60, 5), true, "todavía no sale")
		t.eq(run(state, 60, 8), false)
	end,
	["un tirón suelto no activa el modo ligero"] = function(t)
		local state = FxQuality.new()
		run(state, 60, 2)
		t.eq(FxQuality.step(state, 4), false)
		t.eq(run(state, 60, 5), false)
	end,
}
