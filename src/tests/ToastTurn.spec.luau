-- Turno de los avisos grandes: la reliquia (arriba) y el emblema (abajo) no salen a la vez.
local ToastTurn = require(game:GetService("ReplicatedStorage").Shared.ToastTurn)

return {
	["el segundo aviso espera a que termine el primero"] = function(t)
		local turn = ToastTurn.new()
		t.eq(turn:take("Emblema"), true)
		t.eq(turn:take("Reliquia"), false)
		turn:release("Emblema")
		t.eq(turn:take("Reliquia"), true)
	end,
	["quien ya tiene el turno lo conserva"] = function(t)
		local turn = ToastTurn.new()
		t.eq(turn:take("Reliquia"), true)
		t.eq(turn:take("Reliquia"), true)
	end,
	["solo quien tiene el turno puede soltarlo"] = function(t)
		local turn = ToastTurn.new()
		turn:take("Reliquia")
		turn:release("Emblema")
		t.eq(turn:take("Emblema"), false)
	end,
}
