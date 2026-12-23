--!strict
-- Stand de skins en el servidor: qué piezas tiene cada jugador, equiparlas y los pases de juego.
-- Lo que se tiene no se guarda (sale de Cosmetics.owned); solo se guarda lo puesto (equippedHat, equippedBack).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CosmeticConfig = require(Shared.CosmeticConfig)
local Cosmetics = require(Shared.Cosmetics)
local PlayerState = require(script.Parent.PlayerState)

export type Worn = { Hat: string, Back: string, Pet: string }

local CosmeticService = {}

function CosmeticService.owned(state: PlayerState.State): { [string]: boolean }
	return Cosmetics.owned(state.prestiges, state.bestPit, state.passes, state.moleProgress, state.boss)
end

-- Pone una mascota recién ganada, solo si no lleva otra. Devuelve si la puso.
function CosmeticService.wearNewPet(state: PlayerState.State, id: string): boolean
	return CosmeticService.worn(state).Pet == "" and CosmeticService.equip(state, "Pet", id)
end

-- Equipa (o quita, con id "") una pieza en su ranura. Acepta cualquier valor; devuelve si cambió algo válido.
function CosmeticService.equip(state: PlayerState.State, slot: any, id: any): boolean
	if not Cosmetics.validEquip(slot, id) then
		return false
	end
	if id ~= "" and not CosmeticService.owned(state)[id] then
		return false
	end
	if slot == "Hat" then
		state.equippedHat = id
	elseif slot == "Back" then
		state.equippedBack = id
	else
		state.equippedPet = id
	end
	state.permDirty = true
	return true
end

-- Pregunta a Roblox por cada pase con id (query devuelve si lo tiene; puede fallar). Cada consulta se reintenta
-- como el guardado. Lo que no se pudo confirmar queda fuera de state.passes. Devuelve false si alguna falló.
function CosmeticService.checkPasses(state: PlayerState.State, query: (passId: number) -> boolean,
	wait: ((seconds: number) -> ())?): boolean
	local pause = wait or task.wait
	local allOk = true
	for _, item in CosmeticConfig.items do
		if item.unlock == "Pass" and item.gamePassId > 0 and not state.passes[item.id] then
			local answered, has = false, false
			for n = 1, Config.Save.Retries do
				local ok, result = pcall(query, item.gamePassId)
				if ok then
					answered, has = true, result == true
					break
				end
				if n < Config.Save.Retries then
					pause(Config.Save.RetryBaseSeconds * 2 ^ (n - 1))
				end
			end
			if not answered then
				allOk = false
			elseif has then
				state.passes[item.id] = true
			end
		end
	end
	return allOk
end

-- Anota un pase recién comprado. Devuelve el id de su pieza, o nil si el pase no es de ninguna.
function CosmeticService.grantPass(state: PlayerState.State, passId: number): string?
	if typeof(passId) ~= "number" or passId <= 0 then
		return nil
	end
	for _, item in CosmeticConfig.items do
		if item.unlock == "Pass" and item.gamePassId == passId then
			state.passes[item.id] = true
			return item.id
		end
	end
	return nil
end

-- Lo que se pone de verdad: lo guardado, si lo tiene. Lo guardado no se toca (un pase puede confirmarse después).
function CosmeticService.worn(state: PlayerState.State): Worn
	local owned = CosmeticService.owned(state)
	return {
		Hat = if owned[state.equippedHat] then state.equippedHat else "",
		Back = if owned[state.equippedBack] then state.equippedBack else "",
		Pet = if owned[state.equippedPet] then state.equippedPet else "",
	}
end

-- Attachment del Handle -> ranura que ocupa. Los nombres son los del cuerpo de Roblox (R15 y R6).
-- El pelo cuenta como "Hat": si no, atraviesa el casco y lo tapa.
local ATTACHMENT_SLOT = { HatAttachment = "Hat", HairAttachment = "Hat", BodyBackAttachment = "Back" }

-- Ranura de un accesorio según el Attachment de su Handle, o nil.
local function slotOf(accessory: Accessory): string?
	local handle = accessory:FindFirstChild("Handle")
	if not handle then
		return nil
	end
	for _, child in handle:GetChildren() do
		if child:IsA("Attachment") and ATTACHMENT_SLOT[child.Name] then
			return ATTACHMENT_SLOT[child.Name]
		end
	end
	return nil
end

-- Oculta (o devuelve) un accesorio propio del avatar, recordando su transparencia de antes.
local function setHidden(accessory: Accessory, hidden: boolean)
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return
	end
	if hidden and accessory:GetAttribute("HiddenBySkin") ~= true then
		accessory:SetAttribute("HiddenBySkin", true)
		accessory:SetAttribute("SkinPrevTransparency", handle.Transparency)
		handle.Transparency = 1
	elseif not hidden and accessory:GetAttribute("HiddenBySkin") == true then
		handle.Transparency = accessory:GetAttribute("SkinPrevTransparency") or 0
		accessory:SetAttribute("HiddenBySkin", nil)
		accessory:SetAttribute("SkinPrevTransparency", nil)
	end
end

-- Pone en el personaje lo que lleva puesto: quita las piezas nuestras de antes, agrega las de `worn` desde
-- `source` (ReplicatedStorage.Cosmetics) y oculta los accesorios propios del avatar en las ranuras ocupadas.
-- Se puede llamar las veces que haga falta (al aparecer, al cargar la apariencia, al equipar).
function CosmeticService.apply(character: Model, worn: Worn, source: Instance?)
	local folder = source or ReplicatedStorage:FindFirstChild("Cosmetics")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child:GetAttribute("Cosmetic") == true then
			child:Destroy()
		end
	end
	local used = { Hat = false, Back = false }
	for _, slot in CosmeticConfig.Slots do
		local id = if slot == "Pet" then "" else worn[slot] -- la mascota la dibuja cada cliente
		local template = if id ~= "" and folder then folder:FindFirstChild(id) else nil
		if template and template:IsA("Accessory") then
			local clone = template:Clone()
			clone:SetAttribute("Cosmetic", true)
			-- Deja espacio al cabello visible sin separar la mochila al llevar casco.
			if slot == "Back" and worn.Hat == "" and clone:GetAttribute("Revision") == "V2" then
				local handle = clone:FindFirstChild("Handle")
				local mount = handle and handle:FindFirstChild("BodyBackAttachment")
				local clearance = clone:GetAttribute("HairClearance")
				if mount and mount:IsA("Attachment") and typeof(clearance) == "number" then
					for _, own in character:GetChildren() do
						if own:IsA("Accessory") and own:GetAttribute("Cosmetic") ~= true then
							local hair = own:FindFirstChild("Handle")
							if hair and hair:IsA("BasePart") and hair:FindFirstChild("HairAttachment") then
								local depth = math.clamp((hair.Size.Z - 1.1) / 1.5, 0, 1)
								mount.Position -= Vector3.new(0, 0, clearance * depth)
								break
							end
						end
					end
				end
			end
			humanoid:AddAccessory(clone)
			used[slot] = true
		end
	end
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child:GetAttribute("Cosmetic") ~= true then
			local slot = slotOf(child)
			if slot then
				setHidden(child, used[slot] == true)
			end
		end
	end
end

return CosmeticService
