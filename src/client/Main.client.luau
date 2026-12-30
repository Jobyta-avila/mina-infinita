--!strict
-- Punto de entrada del cliente.

local Hud = require(script.Parent.Hud)
local LampSlot = require(script.Parent.LampSlot)
local MiningController = require(script.Parent.MiningController)
local PrestigePanel = require(script.Parent.PrestigePanel)
local UpgradeMenu = require(script.Parent.UpgradeMenu)
local RelicAlbum = require(script.Parent.RelicAlbum)
local RelicToast = require(script.Parent.RelicToast)
local TitleChat = require(script.Parent.TitleChat)

require(script.Parent.Landing).start() -- primero: sin él, cada viaje espera de más
Hud.start()
UpgradeMenu.start()
PrestigePanel.start()
require(script.Parent.SkinStand).start()
MiningController.start()
LampSlot.start()
RelicAlbum.start()
require(script.Parent.DailyPanel).start()
require(script.Parent.FeedbackCard).start()
require(script.Parent.BoostPanel).start()
require(script.Parent.AchievementToast).start()
require(script.Parent.RescueCelebration).start()
RelicToast.start(RelicAlbum.markUnseen)
TitleChat.start()
require(script.Parent.SpawnView).start()
require(script.Parent.MineGlow).start()
require(script.Parent.Tutorial).start()
require(script.Parent.PortalEffects).start()
require(script.Parent.AltarEffects).start()
require(script.Parent.StandEffects).start()
require(script.Parent.SkinStandEffects).start()
require(script.Parent.BenchView).start()
require(script.Parent.DayNightCycle).start()
require(script.Parent.PetFollower).start()
require(script.Parent.VeinIndicator).start()
require(script.Parent.EventView).start()
require(script.Parent.ParkourHud).start()
require(script.Parent.BossView).start()
task.spawn(require(script.Parent.MuseumHall).start)
task.spawn(require(script.Parent.MuseumWorkshop).start)
task.spawn(require(script.Parent.Leaderboard).start)

-- El menú de admin (modo prueba) solo existe en Studio; el servidor tampoco crea su remote fuera de Studio.
if game:GetService("RunService"):IsStudio() then
	require(script.Parent.AdminPanel).start()
end
