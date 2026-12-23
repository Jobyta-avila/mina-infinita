-- Una sola ventana a la vez: abrir otra cierra la que estaba (Mejoras quedaba encima de la recompensa diaria).
local OpenWindow = require(game:GetService("ReplicatedStorage").Shared.OpenWindow)

return {
	["abrir otra ventana cierra la que estaba"] = function(t)
		local slot, closed = OpenWindow.new(), {}
		local function daily()
			table.insert(closed, "Diario")
			slot:clear() -- como los menús: al cerrarse sueltan el lugar
		end
		local function upgrades()
			table.insert(closed, "Mejoras")
			slot:clear()
		end
		slot:take(daily)
		t.eq(#closed, 0)
		slot:take(upgrades)
		t.eq(table.concat(closed, ","), "Diario")
		slot:take(daily)
		t.eq(table.concat(closed, ","), "Diario,Mejoras", "la segunda conserva el lugar")
	end,
	["una ventana ya cerrada no se vuelve a cerrar"] = function(t)
		local slot, times = OpenWindow.new(), 0
		slot:take(function()
			times += 1
		end)
		slot:clear()
		slot:take(function() end)
		t.eq(times, 0)
	end,
	["volver a abrir la misma ventana no la cierra"] = function(t)
		local slot, times = OpenWindow.new(), 0
		local function close()
			times += 1
		end
		slot:take(close)
		slot:take(close)
		t.eq(times, 0)
	end,
}
