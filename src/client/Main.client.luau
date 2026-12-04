--!strict
-- Punto de entrada del cliente.

local Hud = require(script.Parent.Hud)
local LampSlot = require(script.Parent.LampSlot)
local MiningController = require(script.Parent.MiningController)
local PrestigePanel = require(script.Parent.PrestigePanel)
local UpgradeMenu = require(script.Parent.UpgradeMenu)

Hud.start()
UpgradeMenu.start()
PrestigePanel.start()
MiningController.start()
LampSlot.start()
