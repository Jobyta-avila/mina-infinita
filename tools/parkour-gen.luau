--!strict
-- Arma el texto de src/shared/ParkourCourses.luau con shared/ParkourGen (semilla 1000 + pozo).
-- Correr con execute_luau en el datamodel Server durante Play: en Edit, Studio guarda versiones viejas de los módulos.
-- Los recorridos con handTuned = true se copian tal cual (retoques a mano). Devuelve el texto completo del módulo:
-- guardarlo en src/shared/ParkourCourses.luau y correr sync.sh.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local ParkourGen = require(Shared:WaitForChild("ParkourGen")) :: any

local old: { [number]: any } = {}
local existing = Shared:FindFirstChild("ParkourCourses")
if existing and existing:IsA("ModuleScript") then
	local ok, data = pcall(require, existing)
	if ok and typeof(data) == "table" then
		old = data
	end
end

local function num(n: number): string
	local r = math.floor(n * 100 + 0.5) / 100
	if r == math.floor(r) then
		return string.format("%d", r)
	end
	return (string.format("%.2f", r):gsub("0+$", ""))
end

local lines = {
	"--!strict",
	"-- Recorridos del parkour de la sala del fondo, uno por pozo.",
	"-- Generado por tools/parkour-gen.luau; para retocar a mano poner handTuned = true (el script ya no lo pisa).",
	"-- Coordenadas relativas al centro del pozo en la cara inferior de la capa 30 (ver shared/ParkourGen).",
	"",
	"local ParkourGen = require(script.Parent.ParkourGen)",
	"",
	"local courses: { [number]: ParkourGen.Course } = {",
}

local pits = {}
for pit in Config.Pits do
	table.insert(pits, pit)
end
table.sort(pits)

for _, pit in pits do
	local c = old[pit]
	if not (c and c.handTuned == true) then
		c = ParkourGen.generate(pit, 1000 + pit)
	end
	local ok, errs = ParkourGen.validate(c)
	assert(ok, "pozo " .. pit .. ": " .. table.concat(errs, "; "))
	table.insert(lines, string.format("\t[%d] = {", pit))
	table.insert(lines, string.format("\t\tpit = %d,", pit))
	table.insert(lines, string.format("\t\tseed = %d,", c.seed))
	table.insert(lines, string.format("\t\thandTuned = %s,", tostring(c.handTuned == true)))
	table.insert(lines, string.format("\t\tminTime = %s,", num(c.minTime)))
	if c.roof then
		table.insert(lines, string.format("\t\troof = %s,", num(c.roof)))
	end
	table.insert(lines, string.format("\t\tfinish = { x = %s, y = %s, z = %s },", num(c.finish.x), num(c.finish.y), num(c.finish.z)))
	table.insert(lines, "\t\tplatforms = {")
	for _, p in c.platforms do
		table.insert(lines, string.format(
			'\t\t\t{ x = %s, y = %s, z = %s, size = %s, kind = "%s", ax = %s, az = %s, period = %s },',
			num(p.x), num(p.y), num(p.z), num(p.size), p.kind, num(p.ax), num(p.az), num(p.period)
		))
	end
	table.insert(lines, "\t\t},")
	table.insert(lines, "\t},")
end
table.insert(lines, "}")
table.insert(lines, "")
table.insert(lines, "return courses")
table.insert(lines, "")

return table.concat(lines, "\n")
