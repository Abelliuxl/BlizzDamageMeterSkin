local _, ns = ...

local state = ns.state
local skins = ns.skins
local orderedSkinIds = ns.orderedSkinIds
local EDIT_MODE_SETTLE_SECONDS = 1
local RELOAD_PROMPT_DIALOG = "HAQI_RELOAD_AFTER_EDIT_MODE"
local HookEntryValue
local HookButtonUpdates

local function ShowEditModeReloadPrompt()
	if StaticPopupDialogs then
		if not StaticPopupDialogs[RELOAD_PROMPT_DIALOG] then
			StaticPopupDialogs[RELOAD_PROMPT_DIALOG] = {
				text = "Edit Mode changes were saved. Please type /reload after closing Edit Mode to safely reapply Haqi.",
				button1 = OKAY,
				timeout = 0,
				whileDead = true,
				hideOnEscape = true,
				preferredIndex = STATICPOPUP_NUMDIALOGS,
			}
		end

		StaticPopup_Show(RELOAD_PROMPT_DIALOG)
		return
	end

	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Haqi:|r Edit Mode changes were saved. Please type /reload to reapply the selected skin.")
end

local function SortSkinIds()
	wipe(orderedSkinIds)

	for skinID in pairs(skins) do
		table.insert(orderedSkinIds, skinID)
	end

	table.sort(orderedSkinIds, function(leftID, rightID)
		local left = skins[leftID]
		local right = skins[rightID]
		if left.order ~= right.order then
			return left.order < right.order
		end
		return left.name < right.name
	end)
end

local function GetRequestedSkinID()
	return ns.GetDatabase().activeSkin or ns.DEFAULT_SKIN_ID
end

local function GetResolvedSkinID()
	local requestedSkinID = GetRequestedSkinID()
	if skins[requestedSkinID] then
		return requestedSkinID
	end

	if skins[ns.DEFAULT_SKIN_ID] then
		return ns.DEFAULT_SKIN_ID
	end

	return ns.NATIVE_SKIN_ID
end

local function GetActiveSkin()
	return skins[GetResolvedSkinID()]
end

local function IsEditModeActive()
	if not EditModeManagerFrame then
		return false
	end

	if EditModeManagerFrame.IsEditModeActive then
		return EditModeManagerFrame:IsEditModeActive()
	end

	return EditModeManagerFrame:IsShown()
end

local function IsEditModeSuspended()
	if IsEditModeActive() then
		return true
	end

	local resumeAt = state.editModeResumeAt
	if not resumeAt then
		return false
	end

	return GetTime and GetTime() < resumeAt
end

local function IsNativeSkinActive()
	return GetResolvedSkinID() == ns.NATIVE_SKIN_ID
end

local function CleanupEntryArtifacts(frame)
	if not frame then
		return
	end

	ns.HideInsetBorder(frame, "__bdmsBarBorder")
end

local function CleanupSourceWindowArtifacts(sourceWindow)
	if not sourceWindow then
		return
	end

	ns.HideInsetFill(sourceWindow, "__bdmsFill")
	ns.HideInsetFill(sourceWindow, "__bdmsInner")
	ns.HideInsetBorder(sourceWindow, "__bdmsOuter")
	ns.HideInsetBorder(sourceWindow, "__bdmsInnerBorder")
	ns.HideManagedTexture(sourceWindow, "__bdmsTopAccent")
	ns.HideManagedTexture(sourceWindow, "__bdmsSideAccent")
end

local function CleanupSessionWindowArtifacts(sessionWindow)
	if not sessionWindow then
		return
	end

	ns.HideInsetFill(sessionWindow, "__bdmsHeaderFill")
	ns.HideManagedTexture(sessionWindow, "__bdmsBodyFill")
end

local function GetSourceWindow(sessionWindow)
	if not sessionWindow then
		return nil
	end

	if sessionWindow.GetSourceWindow then
		return sessionWindow:GetSourceWindow()
	end

	return sessionWindow.SourceWindow
end

local function ResetSourceWindowToNative(sourceWindow)
	if not sourceWindow then
		return
	end

	ns.RestoreSourceWindow(sourceWindow)
	ns.RestoreButtonVisuals(sourceWindow.ScrollBar)

	if sourceWindow.EnumerateEntryFrames then
		for _, frame in sourceWindow:EnumerateEntryFrames() do
			ns.RestoreEntry(frame)
		end
	end
end

local function ResetSessionWindowToNative(sessionWindow)
	if not sessionWindow then
		return
	end

	ns.RestoreSessionWindow(sessionWindow)
	ns.RestoreButtonVisuals(sessionWindow.SettingsDropdown)
	ns.RestoreButtonVisuals(sessionWindow.SessionDropdown)
	ns.RestoreButtonVisuals(sessionWindow.DamageMeterTypeDropdown)
	ns.RestoreButtonVisuals(sessionWindow.ScrollBar)

	if sessionWindow.LocalPlayerEntry then
		ns.RestoreEntry(sessionWindow.LocalPlayerEntry)
	end

	if sessionWindow.EnumerateEntryFrames then
		for _, frame in sessionWindow:EnumerateEntryFrames() do
			ns.RestoreEntry(frame)
		end
	end

	ResetSourceWindowToNative(GetSourceWindow(sessionWindow))
end

local function EnumerateSessionWindows(callback)
	if type(callback) ~= "function" then
		return 0
	end

	local count = 0

	if DamageMeter and DamageMeter.EnumerateSessionWindows then
		for _, sessionWindow in DamageMeter:EnumerateSessionWindows() do
			count = count + 1
			callback(sessionWindow)
		end
		return count
	end

	if DamageMeter and DamageMeter.windowDataList then
		for _, windowData in ipairs(DamageMeter.windowDataList) do
			local sessionWindow = windowData and windowData.sessionWindow
			if sessionWindow then
				count = count + 1
				callback(sessionWindow)
			end
		end
		return count
	end

	for index = 1, 10 do
		local sessionWindow = _G["DamageMeterSessionWindow" .. index]
		if sessionWindow then
			count = count + 1
			callback(sessionWindow)
		end
	end

	return count
end

local function RefreshAllWindows()
	if IsEditModeSuspended() then
		return
	end

	local useNativeRefresh = IsNativeSkinActive()

	EnumerateSessionWindows(function(sessionWindow)
		if useNativeRefresh then
			ResetSessionWindowToNative(sessionWindow)

			if sessionWindow.Refresh then
				sessionWindow:Refresh()
			else
				ns.ApplySessionWindowSkin(sessionWindow)
			end
		else
			ns.ApplySessionWindowSkin(sessionWindow)
		end
	end)
end

local function RefreshActiveSkin()
	RefreshAllWindows()
	if ns.RefreshOptionsPanel then
		ns.RefreshOptionsPanel()
	end
end

local function SetActiveSkin(skinID)
	if not skins[skinID] then
		return false
	end

	ns.GetDatabase().activeSkin = skinID
	RefreshActiveSkin()
	return true
end

local function RegisterSkin(skinID, definition)
	if type(skinID) ~= "string" or skinID == "" or type(definition) ~= "table" then
		return false
	end

	local skin = {}
	for key, value in pairs(definition) do
		skin[key] = value
	end

	skin.id = skinID
	skin.name = skin.name or skinID
	skin.description = skin.description or ""
	skin.order = skin.order or 100
	skin.isBuiltin = definition.isBuiltin and true or false

	skins[skinID] = skin
	SortSkinIds()
	RefreshActiveSkin()
	return true
end

local function UnregisterSkin(skinID)
	local skin = skins[skinID]
	if not skin or skin.isBuiltin then
		return false
	end

	skins[skinID] = nil
	SortSkinIds()
	RefreshActiveSkin()
	return true
end

local function RefreshSourceSideAccent(sourceWindow)
	if not sourceWindow then
		return
	end

	local sideAccent = ns.GetManagedTexture(sourceWindow, "__bdmsSideAccent")
	if not sideAccent then
		return
	end

	sideAccent:ClearAllPoints()
	if sourceWindow.IsRightSide and sourceWindow:IsRightSide() then
		sideAccent:SetPoint("TOPLEFT", 0, -8)
		sideAccent:SetPoint("BOTTOMLEFT", 0, 8)
		sideAccent:SetWidth(2)
	else
		sideAccent:SetPoint("TOPRIGHT", 0, -8)
		sideAccent:SetPoint("BOTTOMRIGHT", 0, 8)
		sideAccent:SetWidth(2)
	end

	sideAccent:Show()
end

local function ApplyButtonSkin(button)
	if not button then
		return
	end

	HookButtonUpdates(button)

	if IsEditModeSuspended() then
		return
	end

	if IsNativeSkinActive() then
		ns.RestoreButtonVisuals(button)
		return
	end

	local skin = GetActiveSkin()
	if skin and skin.applyButton then
		skin.applyButton(button)
	end
end

local function ApplyEntrySkin(frame)
	if not frame or not frame.GetStatusBar then
		return
	end

	if IsEditModeSuspended() then
		return
	end

	if IsNativeSkinActive() then
		ns.RestoreEntry(frame)
		return
	end

	local skin = GetActiveSkin()
	if skin and skin.applyEntry then
		skin.applyEntry(frame)
	end

	HookEntryValue(frame)
end

HookEntryValue = function(frame)
	if not frame or frame.__HaqiScriptEntryHooked then
		return
	end

	local statusBar = frame.GetStatusBar and frame:GetStatusBar()
	if not statusBar or statusBar.__HaqiScriptStatusHooked then
		frame.__HaqiScriptEntryHooked = true
		return
	end

	statusBar.__HaqiScriptStatusHooked = true
	frame.__HaqiScriptEntryHooked = true

	hooksecurefunc(statusBar, "SetValue", function()
		if IsEditModeSuspended() or IsNativeSkinActive() then
			return
		end

		local skin = GetActiveSkin()
		if skin and skin.applyEntry then
			skin.applyEntry(frame)
		end
	end)
end

local function ApplySourceWindowSkin(sourceWindow)
	if not sourceWindow then
		return
	end

	if IsEditModeSuspended() then
		return
	end

	if IsNativeSkinActive() then
		ns.RestoreSourceWindow(sourceWindow)
		ns.RestoreButtonVisuals(sourceWindow.ScrollBar)

		if sourceWindow.EnumerateEntryFrames then
			for _, frame in sourceWindow:EnumerateEntryFrames() do
				ns.RestoreEntry(frame)
			end
		end

		return
	end

	local skin = GetActiveSkin()
	if skin and skin.applySourceWindow then
		skin.applySourceWindow(sourceWindow)
	end

	ApplyButtonSkin(sourceWindow.ScrollBar)

	if sourceWindow.EnumerateEntryFrames then
		for _, frame in sourceWindow:EnumerateEntryFrames() do
			ApplyEntrySkin(frame)
		end
	end
end

local function ApplySessionWindowSkin(sessionWindow)
	if not sessionWindow then
		return
	end

	if IsEditModeSuspended() then
		return
	end

	if IsNativeSkinActive() then
		ns.RestoreSessionWindow(sessionWindow)
		ns.RestoreButtonVisuals(sessionWindow.SettingsDropdown)
		ns.RestoreButtonVisuals(sessionWindow.SessionDropdown)
		ns.RestoreButtonVisuals(sessionWindow.DamageMeterTypeDropdown)
		ns.RestoreButtonVisuals(sessionWindow.ScrollBar)

		if sessionWindow.LocalPlayerEntry then
			ns.RestoreEntry(sessionWindow.LocalPlayerEntry)
		end

		if sessionWindow.EnumerateEntryFrames then
			for _, frame in sessionWindow:EnumerateEntryFrames() do
				ns.RestoreEntry(frame)
			end
		end

		ApplySourceWindowSkin(GetSourceWindow(sessionWindow))
		return
	end

	local skin = GetActiveSkin()
	if skin and skin.applySessionWindow then
		skin.applySessionWindow(sessionWindow)
	end

	ApplyButtonSkin(sessionWindow.SettingsDropdown)
	ApplyButtonSkin(sessionWindow.SessionDropdown)
	ApplyButtonSkin(sessionWindow.DamageMeterTypeDropdown)
	ApplyButtonSkin(sessionWindow.ScrollBar)

	if sessionWindow.LocalPlayerEntry then
		ApplyEntrySkin(sessionWindow.LocalPlayerEntry)
	end

	if sessionWindow.EnumerateEntryFrames then
		for _, frame in sessionWindow:EnumerateEntryFrames() do
			ApplyEntrySkin(frame)
		end
	end

	ApplySourceWindowSkin(GetSourceWindow(sessionWindow))
end

local function InstallEditModeHooks()
	if state.editModeHooksInstalled or not EditModeManagerFrame then
		return
	end

	state.editModeHooksInstalled = true

	if EventRegistry and EventRegistry.RegisterCallback then
		EventRegistry:RegisterCallback("EditMode.Enter", function()
			state.editModeResumeAt = nil
			state.editModeReloadPending = nil
		end, ns)

		EventRegistry:RegisterCallback("EditMode.SavedLayouts", function()
			state.editModeReloadPending = true
		end, ns)

		EventRegistry:RegisterCallback("EditMode.Exit", function()
			if GetTime then
				state.editModeResumeAt = GetTime() + EDIT_MODE_SETTLE_SECONDS
			end

			if not state.editModeReloadPending then
				return
			end

			state.editModeReloadPending = nil

			if C_Timer and C_Timer.After then
				C_Timer.After(0, ShowEditModeReloadPrompt)
			else
				ShowEditModeReloadPrompt()
			end
		end, ns)
	end
end

HookButtonUpdates = function(button)
	if not button or button.__HaqiButtonStateHooked then
		return
	end

	button.__HaqiButtonStateHooked = true

	local function RefreshButton()
		ApplyButtonSkin(button)
	end

	local function HookFrameScript(scriptName)
		if button.HasScript and button:HasScript(scriptName) then
			button:HookScript(scriptName, RefreshButton)
		end
	end

	HookFrameScript("OnEnter")
	HookFrameScript("OnLeave")
	HookFrameScript("OnMouseDown")
	HookFrameScript("OnMouseUp")
	HookFrameScript("OnShow")
	HookFrameScript("OnEnable")
	HookFrameScript("OnDisable")

	if button.OnMenuOpened then
		hooksecurefunc(button, "OnMenuOpened", RefreshButton)
	end

	if button.OnMenuClosed then
		hooksecurefunc(button, "OnMenuClosed", RefreshButton)
	end
end

local function InstallHooks()
	InstallEditModeHooks()

	if state.hooksInstalled then
		return
	end

	local installedHook = false

	local function HookMethod(object, methodName, callback)
		if object and object[methodName] then
			hooksecurefunc(object, methodName, callback)
			installedHook = true
		end
	end

	HookMethod(DamageMeterMixin, "SetupSessionWindow", function(_, windowData)
		if windowData and windowData.sessionWindow then
			ApplySessionWindowSkin(windowData.sessionWindow)
		else
			RefreshAllWindows()
		end
	end)

	HookMethod(DamageMeterEntryMixin, "Init", function(frame)
		ApplyEntrySkin(frame)
	end)

	HookMethod(DamageMeterEntryMixin, "SetStatusBarColor", function(frame)
		ApplyEntrySkin(frame)
	end)

	HookMethod(DamageMeterSessionWindowMixin, "SetupEntry", function(_, frame)
		ApplyEntrySkin(frame)
	end)

	HookMethod(DamageMeterSessionWindowMixin, "Refresh", function(sessionWindow)
		ApplySessionWindowSkin(sessionWindow)
	end)

	HookMethod(DamageMeterSessionWindowMixin, "UpdateBackground", function(sessionWindow)
		if IsEditModeSuspended() or IsNativeSkinActive() then
			return
		end

		if ns.ForceSessionBackgroundTransparent then
			ns.ForceSessionBackgroundTransparent(sessionWindow)
		end
	end)

	HookMethod(DamageMeterSourceWindowMixin, "Refresh", function(sourceWindow)
		ApplySourceWindowSkin(sourceWindow)
	end)

	HookMethod(DamageMeterSourceWindowMixin, "AnchorToSessionWindow", function(sourceWindow)
		ApplySourceWindowSkin(sourceWindow)
		RefreshSourceSideAccent(sourceWindow)
	end)

	HookMethod(DamageMeterSessionWindowMixin, "ShowSourceWindow", function(sessionWindow)
		ApplySourceWindowSkin(GetSourceWindow(sessionWindow))
	end)

	state.hooksInstalled = installedHook
end

local function IsBlizzardDamageMeterLoaded()
	if C_AddOns and C_AddOns.IsAddOnLoaded then
		return C_AddOns.IsAddOnLoaded("Blizzard_DamageMeter")
	end

	if IsAddOnLoaded then
		return IsAddOnLoaded("Blizzard_DamageMeter")
	end

	return DamageMeter ~= nil or _G.DamageMeterSessionWindow1 ~= nil or _G.DamageMeterSessionWindow2 ~= nil
end

local function TryInitializeDamageMeter()
	if not IsBlizzardDamageMeterLoaded() then
		return
	end

	InstallHooks()
	RefreshAllWindows()
end

ns.SortSkinIds = SortSkinIds
ns.GetRequestedSkinID = GetRequestedSkinID
ns.GetResolvedSkinID = GetResolvedSkinID
ns.GetActiveSkin = GetActiveSkin
ns.EnumerateSessionWindows = EnumerateSessionWindows
ns.RefreshAllWindows = RefreshAllWindows
ns.RefreshActiveSkin = RefreshActiveSkin
ns.SetActiveSkin = SetActiveSkin
ns.RegisterSkin = RegisterSkin
ns.UnregisterSkin = UnregisterSkin
ns.RefreshSourceSideAccent = RefreshSourceSideAccent
ns.ApplyButtonSkin = ApplyButtonSkin
ns.ApplyEntrySkin = ApplyEntrySkin
ns.ApplySourceWindowSkin = ApplySourceWindowSkin
ns.ApplySessionWindowSkin = ApplySessionWindowSkin
ns.InstallEditModeHooks = InstallEditModeHooks
ns.InstallHooks = InstallHooks
ns.IsBlizzardDamageMeterLoaded = IsBlizzardDamageMeterLoaded
ns.TryInitializeDamageMeter = TryInitializeDamageMeter
