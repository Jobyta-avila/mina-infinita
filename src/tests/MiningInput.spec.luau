local MiningInput = require(game:GetService("ReplicatedStorage").Shared.MiningInput)

local TOUCH = Enum.UserInputType.Touch
local MOUSE = Enum.UserInputType.MouseButton1

-- Imita un InputObject: cada dedo es un objeto propio que dura todo el toque.
local function touch(x: number, y: number): any
	return { UserInputType = TOUCH, Position = Vector3.new(x, y, 0) }
end

return {
	["el dedo del joystick no mueve la mira"] = function(t)
		local m = MiningInput.new()
		local stick = touch(20, 300)
		local mine = touch(100, 100)
		MiningInput.began(m, stick, true) -- lo toma el joystick
		MiningInput.began(m, mine, false)
		stick.Position = Vector3.new(40, 320, 0)
		MiningInput.changed(m, stick)
		t.eq(m.holding, true)
		t.eq(m.pointer, Vector2.new(100, 100))
	end,
	["el dedo que pica mueve la mira"] = function(t)
		local m = MiningInput.new()
		local mine = touch(100, 100)
		MiningInput.began(m, mine, false)
		mine.Position = Vector3.new(120, 90, 0)
		MiningInput.changed(m, mine)
		t.eq(m.pointer, Vector2.new(120, 90))
	end,
	["soltar otro dedo no deja de picar"] = function(t)
		local m = MiningInput.new()
		local mine = touch(100, 100)
		local jump = touch(500, 300)
		MiningInput.began(m, mine, false)
		MiningInput.began(m, jump, true)
		MiningInput.ended(m, jump)
		t.eq(m.holding, true)
	end,
	["soltar el dedo que pica deja de picar"] = function(t)
		local m = MiningInput.new()
		local mine = touch(100, 100)
		MiningInput.began(m, mine, false)
		MiningInput.ended(m, mine)
		t.eq(m.holding, false)
	end,
	["el ratón pica mientras se mantiene el clic"] = function(t)
		local m = MiningInput.new()
		MiningInput.began(m, { UserInputType = MOUSE, Position = Vector3.zero }, false)
		t.eq(m.holding, true)
		t.eq(m.pointer, nil)
		MiningInput.ended(m, { UserInputType = MOUSE, Position = Vector3.zero })
		t.eq(m.holding, false)
	end,
}
