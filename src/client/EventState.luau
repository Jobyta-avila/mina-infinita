--!strict
-- Lo que comparten el letrero, los efectos y la luz de los eventos en la mina: qué evento toca y qué se le enseña
-- a este jugador (MineEvents), leído de sus atributos. El servidor decide; aquí solo se mira.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MineEvents = require(ReplicatedStorage:WaitForChild("Shared").MineEvents)

local player = Players.LocalPlayer

local EventState = {}

-- Color y dibujo de cada evento (los del diseño aprobado en assets/ui/propuestas-eventos).
EventState.Color = {
	Temblor = Color3.fromHex("FF9A57"),
	Apagon = Color3.fromHex("BBA8FF"),
	Geodas = Color3.fromHex("7FE9E0"),
} :: { [string]: Color3 }
EventState.Icon = { Temblor = "ev_temblor", Apagon = "ev_apagon", Geodas = "ev_geodas" } :: { [string]: string }

function EventState.event(): MineEvents.Event?
	return MineEvents.at(MineEvents.now())
end

function EventState.progress(): MineEvents.Progress?
	return MineEvents.decode(player:GetAttribute("MineEvent"))
end

function EventState.view(): MineEvents.View
	local pit, unlocked = player:GetAttribute("Pit"), player:GetAttribute("UnlockedPit")
	return {
		pit = if player:GetAttribute("InPit") == true and typeof(pit) == "number" and pit > 0 then pit else nil,
		unlocked = if typeof(unlocked) == "number" then unlocked else 1,
		hold = player:GetAttribute("MineEventHold") == true,
		progress = EventState.progress(),
	}
end

return EventState
