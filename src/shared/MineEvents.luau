--!strict
-- Eventos en la mina (ver "Diseño técnico - Eventos en la mina"): cuentas puras. Con la hora del servidor dicen qué
-- evento toca y cuánto falta; servidor y cliente usan las mismas. Los bloques marcados los lleva MineEventService.

local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local cfg = Config.MineEvents

export type Event = {
	kind: string, -- "Temblor" | "Apagon" | "Geodas"
	id: number, -- número del evento desde siempre: dos eventos nunca lo repiten
	phase: "Before" | "During",
	left: number, -- segundos para que empiece o para que termine
	elapsed: number, -- segundos desde que empezó (0 antes)
}

-- Lo que lleva un jugador en un evento. pit = 0: ese evento ya se cerró para él.
export type Progress = { id: number, pit: number, broken: number, total: number, shakes: number }

-- Lo que hace falta saber del jugador para decidir qué se le enseña.
export type View = {
	pit: number?, -- pozo donde está; nil en la superficie
	unlocked: number, -- pozo más hondo abierto en la ronda
	hold: boolean, -- en la caverna del fondo o eligiendo una ayuda: no se le interrumpe
	progress: Progress?,
}

export type Sign = { title: string, text: string, right: string, fraction: number, during: boolean, hurry: boolean, done: boolean }

local MineEvents = {}

MineEvents.TAG = "EventoMina" -- etiqueta de los bloques marcados
MineEvents.MARK = "Evento" -- atributo del bloque: de qué evento es

local TITLE: { [string]: string } = { Temblor = "Temblor", Apagon = "Apagón", Geodas = "Lluvia de geodas" }
local TASK: { [string]: string } = { Temblor = "Rompe lo agrietado", Apagon = "Pica lo que brilla", Geodas = "Rompe las geodas" }

-- Hora de los eventos. En Studio, workspace.EventoDesfase (segundos) la adelanta para probar sin esperar.
function MineEvents.now(): number
	local shift = if RunService:IsStudio() then workspace:GetAttribute("EventoDesfase") else nil
	return workspace:GetServerTimeNow() + (if typeof(shift) == "number" then shift else 0)
end

function MineEvents.at(t: number): Event?
	local n = math.floor(t / cfg.Every)
	local into = t - n * cfg.Every
	local before = into >= cfg.Every - cfg.Warn
	if not before and into >= cfg.Length then
		return nil
	end
	local id = if before then n + 1 else n
	return {
		kind = cfg.Order[id % #cfg.Order + 1],
		id = id,
		phase = if before then "Before" else "During",
		left = if before then cfg.Every - into else cfg.Length - into,
		elapsed = if before then 0 else into,
	}
end

-- Sacudidas del temblor que ya tocaron.
function MineEvents.shakesDue(elapsed: number): number
	local due = 0
	for _, at in cfg.Shakes do
		if elapsed >= at then
			due += 1
		end
	end
	return due
end

function MineEvents.encode(p: Progress?): string
	return if p then table.concat({ p.id, p.pit, p.broken, p.total, p.shakes }, ":") else ""
end

function MineEvents.decode(text: any): Progress?
	if type(text) ~= "string" then
		return nil
	end
	local n = {}
	for part in string.gmatch(text, "[^:]+") do
		table.insert(n, tonumber(part))
	end
	return if #n == 5 then { id = n[1], pit = n[2], broken = n[3], total = n[4], shakes = n[5] } else nil
end

-- ¿A este jugador le tocan los eventos ahora?
function MineEvents.eligible(view: View): boolean
	return view.unlocked >= cfg.FromPit and (view.pit == nil or (view.pit >= cfg.FromPit and not view.hold))
end

local function own(event: Event, view: View): Progress?
	local p = view.progress
	return if p and p.id == event.id then p else nil
end

-- Qué dice el letrero, o nil si no se enseña.
function MineEvents.sign(event: Event?, view: View): Sign?
	if not event or not MineEvents.eligible(view) then
		return nil
	end
	local title = TITLE[event.kind]
	if event.phase == "Before" then
		return {
			title = title,
			text = if view.pit then "Ya casi empieza" else "¡Vuelve a tu pozo!",
			right = math.ceil(event.left) .. " s",
			fraction = event.left / cfg.Warn,
			during = false,
			hurry = false,
			done = false,
		}
	end
	local p = own(event, view)
	local done = p ~= nil and p.total > 0 and p.broken >= p.total
	if view.pit then
		if not p or p.pit ~= view.pit then
			return nil
		end
	elseif done or (p and p.pit == 0) or (not p and event.left < cfg.LateLimit) then
		return nil
	end
	return {
		title = title,
		text = if done then "¡Completo!"
			elseif view.pit then TASK[event.kind]
			elseif p then string.format("¡Vuelve al Pozo %d!", p.pit)
			else "¡Vuelve a tu pozo!",
		right = if p then p.broken .. " / " .. p.total else math.ceil(event.left) .. " s",
		fraction = event.left / cfg.Length,
		during = true,
		hurry = event.left <= cfg.LateLimit,
		done = done,
	}
end

-- ¿Está a oscuras el pozo de este jugador?
function MineEvents.dark(event: Event?, view: View): boolean
	if not event or event.kind ~= "Apagon" or event.phase ~= "During" or not view.pit or not MineEvents.eligible(view) then
		return false
	end
	local p = own(event, view)
	return p ~= nil and p.pit == view.pit
end

return MineEvents
