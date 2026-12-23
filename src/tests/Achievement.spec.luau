local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Service = require(Server.AchievementService)
local SaveService = require(Server.SaveService)
local PlayerState = require(Server.PlayerState)
local AchievementConfig = require(Shared.AchievementConfig)
local Queue = require(Shared.AchievementQueue)

local ALL = "Inicio_Entrar,Inicio_Mina,Inicio_Mineral,Inicio_Venta,Inicio_Mejora"

local function loaded(): PlayerState.State
	local s = PlayerState.new(7)
	s.saveEnabled = true
	return s
end

local function fake(id: string, badgeId: number)
	return { id = id, name = id, detail = "", rarity = "Comun", badgeId = badgeId, icon = "" }
end
local PAIR = { fake("Inicio_Entrar", 11), fake("Inicio_Mina", 22) }

return {
	["el catálogo tiene los 5 de iniciación, en orden y completos"] = function(t)
		local ids = {}
		for _, a in AchievementConfig.List do
			table.insert(ids, a.id)
			t.truthy(a.name ~= "" and a.detail ~= "", a.id)
			t.truthy(AchievementConfig.RarityName[a.rarity] and AchievementConfig.RarityColor[a.rarity], a.id)
			t.eq(AchievementConfig.byId[a.id], a)
		end
		t.eq(table.concat(ids, ","), ALL)
	end,
	["un emblema se gana una sola vez y queda por guardar"] = function(t)
		local s = loaded()
		t.eq(Service.earn(s, "Inicio_Mina"), true)
		t.eq(s.achievements.Inicio_Mina, 1)
		t.eq(s.permDirty, true)
		s.permDirty = false
		t.eq(Service.earn(s, "Inicio_Mina"), false)
		t.eq(s.permDirty, false)
	end,
	["sin partida cargada o en modo prueba no se gana nada"] = function(t)
		local s = PlayerState.new(7)
		t.eq(Service.earn(s, "Inicio_Mina"), false)
		t.eq(#Service.catchUp(s), 0)
		s.saveEnabled, s.testMode = true, true
		t.eq(Service.earn(s, "Inicio_Mina"), false)
		t.eq(#Service.catchUp(s), 0)
		t.eq(next(s.achievements), nil)
	end,
	["un id que no existe no se gana"] = function(t)
		local s = loaded()
		t.eq(Service.earn(s, "Otro"), false)
		t.eq(next(s.achievements), nil)
	end,
	["el jugador nuevo solo recibe el de entrar"] = function(t)
		local s = loaded()
		t.eq(table.concat(Service.catchUp(s), ","), "Inicio_Entrar")
		t.eq(#Service.catchUp(s), 0)
	end,
	["quien ya picó recibe también la mina y el mineral"] = function(t)
		local s = loaded()
		s.blocksMined = 3
		t.eq(table.concat(Service.catchUp(s), ","), "Inicio_Entrar,Inicio_Mina,Inicio_Mineral")
	end,
	["quien tiene una mejora, un prestigio o el Pozo 2 recibe los cinco"] = function(t)
		local a = loaded()
		a.blocksMined, a.levels.Power = 9, 1
		t.eq(table.concat(Service.catchUp(a), ","), ALL)
		local b = loaded()
		b.prestiges = 1
		t.eq(table.concat(Service.catchUp(b), ","), ALL)
		local c = loaded()
		c.bestPit = 2
		t.eq(table.concat(Service.catchUp(c), ","), ALL)
	end,
	["entregar manda solo los ganados y los marca"] = function(t)
		local s = loaded()
		s.achievements = { Inicio_Mina = 1 }
		local sent = {}
		t.eq(Service.deliver(s, function(id)
			table.insert(sent, id)
			return true
		end, PAIR), 1)
		t.eq(table.concat(sent, ","), "22")
		t.eq(s.achievements.Inicio_Mina, 2)
		t.eq(s.permDirty, true)
		t.eq(Service.deliver(s, function()
			error("no debe repetir")
		end, PAIR), 0)
	end,
	["si Roblox falla, queda ganado y se reintenta"] = function(t)
		local s = loaded()
		s.achievements = { Inicio_Entrar = 1, Inicio_Mina = 1 }
		t.eq(Service.deliver(s, function(id)
			if id == 11 then
				error("caído")
			end
			return false
		end, PAIR), 0)
		t.eq(s.achievements.Inicio_Entrar, 1)
		t.eq(s.achievements.Inicio_Mina, 1)
		t.eq(Service.deliver(s, function()
			return true
		end, PAIR), 2)
	end,
	["sin número de Roblox o en modo prueba no se entrega"] = function(t)
		local s = loaded()
		s.achievements = { Inicio_Entrar = 1 }
		local function never()
			error("no debe llamar")
		end
		t.eq(Service.deliver(s, never, { fake("Inicio_Entrar", 0) }), 0)
		s.testMode = true
		t.eq(Service.deliver(s, never, PAIR), 0)
		t.eq(s.achievements.Inicio_Entrar, 1)
	end,
	["dos entregas a la vez no mandan el mismo dos veces"] = function(t)
		local s = loaded()
		s.achievements = { Inicio_Entrar = 1 }
		local calls = 0
		local function award()
			calls += 1
			if calls == 1 then
				s.achievements.Inicio_Mina = 1 -- gana otro mientras Roblox responde
				t.eq(Service.deliver(s, function()
					error("ya hay una entrega en curso")
				end, PAIR), 0)
			end
			return true
		end
		t.eq(Service.deliver(s, award, PAIR), 2)
		t.eq(calls, 2)
	end,
	["se guardan y vuelven al cargar"] = function(t)
		local s = loaded()
		s.achievements = { Inicio_Entrar = 2, Inicio_Mina = 1 }
		local data = SaveService.snapshot(s)
		t.eq(data.achievements.Inicio_Entrar, 2)
		t.eq(data.achievements.Inicio_Mina, 1)
		local store = { data = { u_7 = data :: any } }
		function store:UpdateAsync(key, fn)
			self.data[key] = fn(self.data[key]) or self.data[key]
		end
		local s2 = PlayerState.new(7)
		t.eq(SaveService.loadInto(store :: any, s2, function() end), true)
		t.eq(s2.achievements.Inicio_Entrar, 2)
		t.eq(s2.achievements.Inicio_Mina, 1)
	end,
	["un guardado viejo o raro no rompe la carga"] = function(t)
		t.eq(next(SaveService.clean({ version = 10 }).achievements), nil)
		t.eq(next(SaveService.clean({ achievements = "x" }).achievements), nil)
		local clean = SaveService.clean({ achievements = { Inicio_Mina = 7, Inicio_Venta = "2", Otro = 1, Inicio_Entrar = 2 } }).achievements
		t.eq(clean.Inicio_Mina, nil)
		t.eq(clean.Inicio_Venta, nil)
		t.eq(clean.Otro, nil)
		t.eq(clean.Inicio_Entrar, 2)
	end,
	["aviso de un emblema: su nombre, su frase y su rareza"] = function(t)
		local item = Queue.item({ "Inicio_Mejora" }) :: any
		t.eq(item.top, "¡Emblema ganado! · Poco común")
		t.eq(item.title, "¡Más poder!")
		t.eq(item.detail, "Compraste tu primera mejora.")
		t.eq(item.rarity, "PocoComun")
	end,
	["varios de golpe salen en un solo aviso"] = function(t)
		local item = Queue.item({ "Inicio_Entrar", "Inicio_Mina", "Inicio_Mejora" }) :: any
		t.eq(item.title, "¡Ganaste 3 emblemas!")
		t.eq(item.detail, "Por lo que ya lograste en la mina.")
		t.eq(item.rarity, "PocoComun", "el más raro")
	end,
	["un aviso con datos raros no sale"] = function(t)
		t.eq(Queue.item(nil), nil)
		t.eq(Queue.item({}), nil)
		t.eq(Queue.item({ "Otro", 5 }), nil)
		t.eq((Queue.item({ "Otro", "Inicio_Mina" }) :: any).title, "Hacia las profundidades")
	end,
}
