--!strict
-- Medidas de la pantalla para el HUD: si va en modo teléfono, a qué escala y dónde caben los avisos.
-- El HUD se dibuja en medidas de diseño (1920×1080 en computadora, 844×390 en teléfono) y se escala entero.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

export type Metrics = {
	compact: boolean, -- teléfono, tableta o ventana bajita
	stacked: boolean, -- teléfono de pie: la ubicación baja a una segunda fila
	tenFoot: boolean, -- consola (se ve desde lejos)
	scale: number,
	noticeTop: number, -- px desde arriba (bajo la barra de Roblox) donde empieza el aviso central
	belowNotice: number, -- px donde ya no estorba el aviso (tutorial, reloj del parkour)
}

local HudScreen = {}

-- La tarjeta de opinión ocupa el lado izquierdo: la misión rápida y la barra de combo se esconden mientras esté.
HudScreen.leftBusy = false

-- Columna izquierda en computadora y consola, en medidas de diseño: misión rápida, barra de combo y medidor de capas.
HudScreen.Left = { QuestTop = 190, QuestHeight = 70, Gap = 8, ComboHeight = 31, ShaftTop = 316 }

-- Teléfono, en medidas de diseño: la misión rápida va bajo el dinero y el cartel del pozo no puede taparla.
HudScreen.Phone = { QuestLeft = 12, QuestTop = 51, QuestWidth = 238, QuestScale = 0.69, SignWidth = 226 }

local COMPACT_HEIGHT = 500 -- pantallas más bajitas que esto usan el modo teléfono
local COMPACT_WIDTH = 600 -- y las más estrechas que esto, también

-- Cuenta pura, para poder probarla sin pantalla.
function HudScreen.measure(size: Vector2, touch: boolean, keyboard: boolean, tenFoot: boolean): Metrics
	local compact = size.Y < COMPACT_HEIGHT or size.X < COMPACT_WIDTH or (touch and not keyboard)
	if compact then
		local stacked = size.X < 700 and size.X < size.Y
		local scale = if stacked
			then math.clamp(size.X / 470, 0.65, 1.3)
			else math.clamp(math.min(size.X / 844, size.Y / 390), 0.75, 1.45)
		local top = if stacked then 124 else 70
		return {
			compact = true,
			stacked = stacked,
			tenFoot = false,
			scale = scale,
			noticeTop = top * scale,
			belowNotice = (top + 56) * scale,
		}
	end
	local scale = math.clamp(math.min(size.X / 1920, size.Y / 1080), 0.8, 1.5) * (if tenFoot then 1.18 else 1)
	local margin = if tenFoot then 40 else 0
	return {
		compact = false,
		stacked = false,
		tenFoot = tenFoot,
		scale = scale,
		noticeTop = 108 * scale + margin,
		belowNotice = 182 * scale + margin,
	}
end

-- Cuánto se corre el cartel del pozo (y el de los eventos) del centro de la pantalla.
-- De pie comparte fila con la misión rápida: va en medio del hueco que queda a su derecha.
function HudScreen.signShift(metrics: Metrics): number
	if metrics.stacked then
		return 82
	end
	return if metrics.compact then 11 else 0
end

function HudScreen.current(): Metrics
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	return HudScreen.measure(
		size,
		UserInputService.TouchEnabled,
		UserInputService.KeyboardEnabled,
		GuiService:IsTenFootInterface()
	)
end

-- Llama a fn ahora y cada vez que cambie la pantalla o el tipo de control.
local listeners: { (Metrics) -> () } = {}
function HudScreen.onChange(fn: (Metrics) -> ())
	table.insert(listeners, fn)
	fn(HudScreen.current())
end

local function fire()
	local metrics = HudScreen.current()
	for _, fn in listeners do
		task.spawn(fn, metrics)
	end
end

local watching: RBXScriptConnection? = nil
local function watchCamera()
	if watching then
		watching:Disconnect()
		watching = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		watching = camera:GetPropertyChangedSignal("ViewportSize"):Connect(fire)
	end
	fire()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(fire)
UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(fire)
watchCamera()

return HudScreen
