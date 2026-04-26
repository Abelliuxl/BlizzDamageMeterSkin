local addonName, ns = ...

ns.addonName = addonName
ns.addonTitle = "BlizzDamageMeterSkin"

ns.media = {
	blank = "Interface\\Buttons\\WHITE8X8",
	bar = "Interface\\TargetingFrame\\UI-StatusBar",
}

ns.colors = {
	backdrop = { 0.035, 0.047, 0.074, 0.72 },
	header = { 0.035, 0.047, 0.074, 0.00 },
	backdropSoft = { 0.035, 0.047, 0.074, 0.38 },
	border = { 0.145, 0.208, 0.298, 0.85 },
	accent = { 0.965, 0.522, 0.145, 0.95 },
	text = { 0.960, 0.930, 0.860, 1.00 },
}

local function Print(message)
	if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BlizzDamageMeterSkin:|r " .. tostring(message))
	end
end

ns.Print = Print