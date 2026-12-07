--!strict
-- Chat: antepone el título equipado (atributo "Title" del autor) con su color, y muestra las míticas como
-- mensaje del sistema. DisplaySystemMessage solo existe en el cliente, por eso el servidor manda MythicAnnounce.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RelicConfig = require(Shared.RelicConfig)
local Remotes = require(Shared.Remotes)
local UiStyle = require(Shared.UiStyle)

local TitleChat = {}

local function escape(s: string): string
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function TitleChat.start()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		local author = source and Players:GetPlayerByUserId(source.UserId)
		local title = author and RelicConfig.titleById[author:GetAttribute("Title") :: any]
		if not title then
			return nil
		end
		local props = Instance.new("TextChatMessageProperties")
		local color = UiStyle.TitleColor[title.style]
		props.PrefixText = string.format('<font color="#%s">[%s]</font> %s', color:ToHex(), escape(title.name), message.PrefixText)
		return props
	end

	Remotes.get("MythicAnnounce").OnClientEvent:Connect(function(name: any, relicId: any)
		local relic = RelicConfig.byId[relicId]
		if typeof(name) ~= "string" or not relic then
			return
		end
		local channels = TextChatService:FindFirstChild("TextChannels")
		local system = channels and channels:FindFirstChild("RBXSystem")
		if system and system:IsA("TextChannel") then
			local color = UiStyle.RarityColor.Mitica:ToHex()
			system:DisplaySystemMessage(string.format(
				'<font color="#%s">¡El jugador %s ha desenterrado la reliquia mítica: %s en el Pozo %d!</font>',
				color, escape(name), escape(relic.name), relic.pit
			))
		end
	end)
end

return TitleChat
