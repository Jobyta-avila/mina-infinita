--!strict
-- Aserciones mínimas para las pruebas que corren dentro de Studio.

local TestKit = {}

local function describe(value: any): string
	if typeof(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function fail(message: string, label: string?)
	if label then
		error(label .. ": " .. message, 3)
	end
	error(message, 3)
end

function TestKit.eq(actual: any, expected: any, label: string?)
	if actual ~= expected then
		fail("se esperaba " .. describe(expected) .. ", se obtuvo " .. describe(actual), label)
	end
end

function TestKit.near(actual: number, expected: number, eps: number, label: string?)
	if typeof(actual) ~= "number" or math.abs(actual - expected) > eps then
		fail("se esperaba ~" .. describe(expected) .. " (±" .. eps .. "), se obtuvo " .. describe(actual), label)
	end
end

function TestKit.truthy(value: any, label: string?)
	if not value then
		fail("se esperaba un valor verdadero, se obtuvo " .. describe(value), label)
	end
end

return TestKit
