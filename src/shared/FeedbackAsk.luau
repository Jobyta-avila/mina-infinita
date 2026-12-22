--!strict
-- Pedir opinión (ver "Diseño técnico - Pedir opinión" en el vault): cuándo sale la tarjeta. Función pura.

local FeedbackAsk = {}

FeedbackAsk.MinPlayed = 60 -- segundos de partida antes de pedirla
FeedbackAsk.Breather = 3 -- segundos seguidos con todo cumplido antes de mostrarla
FeedbackAsk.Visible = 25 -- segundos en pantalla si nadie la toca

export type Info = {
	asked: boolean?, -- ya se pidió alguna vez; nil = el perfil no llegó
	upgraded: boolean, -- compró una mejora en esta partida
	played: number, -- segundos desde que entró
	inPit: boolean,
	covered: boolean, -- hay un menú abierto
}

function FeedbackAsk.ready(info: Info): boolean
	return info.asked == false
		and info.upgraded
		and info.played >= FeedbackAsk.MinPlayed
		and not info.inPit
		and not info.covered
end

return FeedbackAsk
