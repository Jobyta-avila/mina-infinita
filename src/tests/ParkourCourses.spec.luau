local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local ParkourGen = require(Shared.ParkourGen)
local ParkourCourses = require(Shared.ParkourCourses)

return {
	["hay recorrido válido para cada pozo"] = function(t)
		for pit in Config.Pits do
			local c = ParkourCourses[pit]
			t.truthy(c, "falta el pozo " .. pit)
			t.eq(c.pit, pit)
			local ok, errs = ParkourGen.validate(c)
			t.truthy(ok, "pozo " .. pit .. ": " .. table.concat(errs, "; "))
		end
	end,
	["los no retocados son iguales a lo que da el generador"] = function(t)
		for pit, c in ParkourCourses do
			if not c.handTuned then
				local g = ParkourGen.generate(pit, c.seed)
				t.eq(#c.platforms, #g.platforms, "pozo " .. pit)
				t.eq(c.finish.z, g.finish.z, "meta del pozo " .. pit)
			end
		end
	end,
}
