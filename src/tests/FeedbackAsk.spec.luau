-- Pedir opinión: cuándo sale la tarjeta (FeedbackAsk) y qué acepta el servidor (FeedbackService).
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local FeedbackAsk = require(Shared.FeedbackAsk)
local FeedbackService = require(Server.FeedbackService)
local PlayerState = require(Server.PlayerState)

local function info(change)
	local base = { asked = false, upgraded = true, played = 60, inPit = false, covered = false }
	for key, value in change or {} do
		base[key] = value
	end
	return base
end

return {
	["sale tras la mejora, con un minuto jugado, arriba y sin menús"] = function(t)
		t.eq(FeedbackAsk.ready(info()), true)
	end,
	["no sale si falta cualquiera de las condiciones"] = function(t)
		t.eq(FeedbackAsk.ready(info({ asked = true })), false, "ya se pidió")
		t.eq(FeedbackAsk.ready(info({ upgraded = false })), false, "sin mejora")
		t.eq(FeedbackAsk.ready(info({ played = 59 })), false, "menos de un minuto")
		t.eq(FeedbackAsk.ready(info({ inPit = true })), false, "en un pozo")
		t.eq(FeedbackAsk.ready(info({ covered = true })), false, "con un menú abierto")
	end,
	["no sale si el perfil no llegó"] = function(t)
		local i = info()
		i.asked = nil
		t.eq(FeedbackAsk.ready(i), false)
	end,
	["ver la tarjeta queda marcado para guardarse"] = function(t)
		local s, sent = PlayerState.new(1), {}
		t.eq(s.feedbackAsked, false)
		t.eq(FeedbackService.record(s, sent, "shown"), true)
		t.eq(s.feedbackAsked, true)
		t.eq(s.permDirty, true)
	end,
	["los demás botones no marcan la tarjeta como vista"] = function(t)
		local s, sent = PlayerState.new(1), {}
		t.eq(FeedbackService.record(s, sent, "menu"), true)
		t.eq(s.feedbackAsked, false)
		t.eq(s.permDirty, false)
	end,
	["cada acción cuenta una vez por sesión y lo raro se ignora"] = function(t)
		local s, sent = PlayerState.new(1), {}
		t.eq(FeedbackService.record(s, sent, "open"), true)
		t.eq(FeedbackService.record(s, sent, "open"), false)
		t.eq(FeedbackService.record(s, sent, "later"), true)
		for _, bad in { "otra", 7, {}, true } do
			t.eq(FeedbackService.record(s, sent, bad), false)
		end
		t.eq(FeedbackService.record(s, sent, nil), false)
		t.eq(s.feedbackAsked, false)
	end,
}
