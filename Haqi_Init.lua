local addonName, ns = ...

local state = ns.state
local api = ns.api

local function PrintMessage(message)
	if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Haqi:|r " .. message)
	end
end

local function GetDamageMeterWindowCount()
	if not ns.EnumerateSessionWindows then
		return 0
	end

	local count = 0
	ns.EnumerateSessionWindows(function()
		count = count + 1
	end)
	return count
end

local function InitializeAddon()
	if state.coreInitialized then
		return
	end

	state.coreInitialized = true
	ns.GetDatabase()
	ns.RegisterBuiltInSkins()
	ns.InitializeOptionsPanel()
end

api.RegisterSkin = ns.RegisterSkin
api.UnregisterSkin = ns.UnregisterSkin
api.SetActiveSkin = ns.SetActiveSkin
api.GetActiveSkinID = ns.GetResolvedSkinID
api.GetRequestedSkinID = ns.GetRequestedSkinID
api.GetSkins = function()
	local list = {}
	for index, skinID in ipairs(ns.orderedSkinIds) do
		list[index] = ns.skins[skinID]
	end
	return list
end
api.Refresh = ns.RefreshActiveSkin
api.GetDebugStatus = function()
	return {
		activeSkinID = ns.GetResolvedSkinID(),
		requestedSkinID = ns.GetRequestedSkinID(),
		damageMeterLoaded = ns.IsBlizzardDamageMeterLoaded(),
		hooksInstalled = state.hooksInstalled and true or false,
		windowCount = GetDamageMeterWindowCount(),
	}
end

SLASH_HAQI1 = "/haqi"
SlashCmdList.HAQI = function(message)
	local command = (message or ""):match("^%s*(.-)%s*$"):lower()

	if command == "refresh" then
		ns.TryInitializeDamageMeter()
		ns.RefreshActiveSkin()
		PrintMessage("Refreshed damage meter skin.")
		return
	end

	if command == "bg" then
		local count = 0
		if ns.EnumerateSessionWindows then
			ns.EnumerateSessionWindows(function(window)
				count = count + 1
				if ns.ForceSessionBackgroundTransparent then
					ns.ForceSessionBackgroundTransparent(window)
				end

				local background = window.GetBackground and window:GetBackground() or window.Background
				local alpha = background and background.GetAlpha and background:GetAlpha() or "nil"
				local configuredAlpha = window.GetBackgroundAlpha and window:GetBackgroundAlpha() or "nil"
				PrintMessage((window.GetName and window:GetName() or "unknown") .. " backgroundAlpha=" .. tostring(alpha) .. ", configured=" .. tostring(configuredAlpha))
			end)
		end

		if count == 0 then
			PrintMessage("No DamageMeterSessionWindow frames found.")
		end
		return
	end

	local status = api.GetDebugStatus()
	PrintMessage(
		"skin=" .. tostring(status.activeSkinID)
		.. ", requested=" .. tostring(status.requestedSkinID)
		.. ", damageMeterLoaded=" .. tostring(status.damageMeterLoaded)
		.. ", hooksInstalled=" .. tostring(status.hooksInstalled)
		.. ", windows=" .. tostring(status.windowCount)
	)
	PrintMessage("Use /haqi refresh to reapply, /haqi bg to inspect background alpha.")
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, loadedAddon)
	if loadedAddon == addonName then
		InitializeAddon()
		ns.TryInitializeDamageMeter()
	elseif loadedAddon == "Blizzard_DamageMeter" then
		ns.TryInitializeDamageMeter()
	elseif loadedAddon == "Blizzard_EditMode" and ns.InstallEditModeHooks then
		ns.InstallEditModeHooks()
	end
end)

ns.InitializeAddon = InitializeAddon
