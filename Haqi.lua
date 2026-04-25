local addonName, ns = ...

ns.addonName = addonName
ns.addonTitle = "Haqi"

ns.DEFAULT_SKIN_ID = "hud"
ns.NATIVE_SKIN_ID = "native"
ns.BAR_TEXTURE = "Interface\\TARGETINGFRAME\\UI-StatusBar"
ns.WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"

ns.theme = {
	bg = { 0.035, 0.047, 0.074, 0.94 },
	windowFill = { 0.035, 0.047, 0.074, 0.00 },
	headerFill = { 0.055, 0.078, 0.118, 0.00 },
	popupFill = { 0.045, 0.063, 0.094, 0.00 },
	panel = { 0.074, 0.102, 0.153, 0.88 },
	panelSoft = { 0.110, 0.149, 0.220, 0.40 },
	buttonFill = { 0.070, 0.094, 0.137, 0.16 },
	buttonHover = { 0.105, 0.141, 0.204, 0.26 },
	border = { 0.231, 0.325, 0.455, 0.95 },
	borderSoft = { 0.145, 0.208, 0.298, 0.75 },
	accent = { 0.965, 0.522, 0.145, 0.95 },
	accentSoft = { 1.000, 0.706, 0.345, 0.18 },
	text = { 0.960, 0.930, 0.860, 1.00 },
	textSoft = { 0.760, 0.820, 0.920, 1.00 },
	subtle = { 0.130, 0.173, 0.251, 0.90 },
}

ns.state = {
	coreInitialized = false,
	hooksInstalled = false,
	optionsInitialized = false,
	optionsPanel = nil,
	settingsCategory = nil,
}

ns.skins = ns.skins or {}
ns.orderedSkinIds = ns.orderedSkinIds or {}
ns.optionButtons = ns.optionButtons or {}

local api = _G.HaqiAPI or {}
_G.HaqiAPI = api
_G[addonName] = api
ns.api = api
