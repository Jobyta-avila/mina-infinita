-- La carga replicada por el servidor es la unica fuente del estado de la tapa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lid = require(script.Parent:WaitForChild("CosmicLid"))
local watchers = {}

local function watch(player)
	if watchers[player] then return end
	local links = {}
	watchers[player] = links
	local bag, fraction, animation
	local function stop()
		if animation then animation:Disconnect() animation = nil end
	end
	local function refresh()
		if watchers[player] ~= links then return end
		local character = player.Character
		local current = character and character:FindFirstChild("Acc_Backpack_CosmicCore")
		if current ~= bag then
			stop()
			bag, fraction = current, nil
		end
		if not bag or bag:GetAttribute("Revision") ~= "V2" then return end
		local function tickLid(dt)
			if not bag or not bag.Parent then stop() return end
			fraction = Lid.step(bag, player, fraction, dt)
			if fraction == (Lid.full(player) and 1 or 0) then stop() end
		end
		tickLid(0)
		if fraction ~= (Lid.full(player) and 1 or 0) and not animation then
			animation = RunService.Heartbeat:Connect(tickLid)
		end
	end
	local function attach(character)
		stop()
		bag, fraction = nil, nil
		if links.add then links.add:Disconnect() links.remove:Disconnect() end
		links.add = character.DescendantAdded:Connect(function(item)
			if item.Name == "Acc_Backpack_CosmicCore" or item.Name == "PiezaWeld" then
				if item.Name == "PiezaWeld" and bag and item:IsDescendantOf(bag) and fraction ~= nil then
					Lid.pose(bag, fraction)
				end
				task.defer(refresh)
			end
		end)
		links.remove = character.ChildRemoved:Connect(function(item)
			if item == bag then task.defer(refresh) end
		end)
		refresh()
	end
	links.stop = stop
	links.spawn = player.CharacterAdded:Connect(attach)
	links.used = player:GetAttributeChangedSignal("BackpackUsed"):Connect(refresh)
	links.capacity = player:GetAttributeChangedSignal("BackpackCapacity"):Connect(refresh)
	if player.Character then attach(player.Character) end
end

Players.PlayerRemoving:Connect(function(player)
	local links = watchers[player]
	if not links then return end
	watchers[player] = nil
	links.stop()
	for key, connection in links do
		if key ~= "stop" then connection:Disconnect() end
	end
end)
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do watch(player) end
