--!strict
-- Ejecuta todos los módulos *.spec de ServerStorage.Tests e imprime el resultado.

local TestKit = require(script.Parent.TestKit)
local VeinService = require(game:GetService("ServerScriptService").Server.VeinService)

local RunAll = {}

function RunAll.run(): (number, number)
	local passed, total = 0, 0
	-- Durante las pruebas no salen vetas al azar: las que las necesitan las fuerzan.
	local savedRoll = VeinService.roll
	VeinService.roll = function()
		return 1
	end
	local specs = {}
	for _, child in script.Parent:GetChildren() do
		if child:IsA("ModuleScript") and string.sub(child.Name, -5) == ".spec" then
			table.insert(specs, child)
		end
	end
	table.sort(specs, function(a, b)
		return a.Name < b.Name
	end)

	for _, spec in specs do
		local okLoad, tests = pcall(require, spec)
		if not okLoad or typeof(tests) ~= "table" then
			total += 1
			print("TEST FAIL " .. spec.Name .. " (carga): " .. tostring(tests))
			continue
		end
		local names = {}
		for name in tests do
			table.insert(names, name)
		end
		table.sort(names)
		for _, name in names do
			total += 1
			local ok, err = pcall(tests[name], TestKit)
			if ok then
				passed += 1
			else
				print("TEST FAIL " .. spec.Name .. " " .. name .. ": " .. tostring(err))
			end
		end
		-- una pausa por archivo: sin ella, la corrida entera pasa el límite de tiempo de Studio y corta Main al arrancar
		task.wait()
	end

	if passed == total then
		print("TESTS OK " .. total)
	else
		print("TESTS FAILED " .. (total - passed) .. "/" .. total)
	end
	VeinService.roll = savedRoll
	return passed, total
end

return RunAll
