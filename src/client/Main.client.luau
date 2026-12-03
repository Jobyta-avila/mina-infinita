--!strict
-- Punto de entrada del cliente.

local Hud = require(script.Parent.Hud)
local MiningController = require(script.Parent.MiningController)
local UpgradeMenu = require(script.Parent.UpgradeMenu)

Hud.start()
UpgradeMenu.start()
MiningController.start()
