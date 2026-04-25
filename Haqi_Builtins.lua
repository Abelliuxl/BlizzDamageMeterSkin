local _, ns = ...

local BAR_TEXTURE = ns.BAR_TEXTURE
local theme = ns.theme

local function GetMinimizeContainer(sessionWindow)
	if not sessionWindow then
		return nil
	end

	if sessionWindow.MinimizeContainer then
		return sessionWindow.MinimizeContainer
	end

	local windowName = sessionWindow.GetName and sessionWindow:GetName()
	if windowName then
		return _G[windowName .. "MinimizeContainer"] or _G[windowName .. ".MinimizeContainer"]
	end

	return nil
end

local function HideRegion(region)
	if not region then
		return
	end

	region.__HaqiForceHidden = true

	if hooksecurefunc and region.Show and not region.__HaqiShowHooked then
		region.__HaqiShowHooked = true
		hooksecurefunc(region, "Show", function(self)
			if self.__HaqiForceHidden then
				if self.SetAlpha then
					self:SetAlpha(0)
				end
				self:Hide()
			end
		end)
	end

	if region.SetAlpha then
		region:SetAlpha(0)
	end

	if region.Hide then
		region:Hide()
	end
end

local function HideMinimizeContainerBackground(sessionWindow)
	local container = GetMinimizeContainer(sessionWindow)
	if not container then
		return
	end

	ns.HideNativeWindowTextures(container)
	HideRegion(container.Background)
	HideRegion(container.NineSlice)
	HideRegion(container.Border)

	if not container.__HaqiBackgroundHooked then
		container.__HaqiBackgroundHooked = true

		if container.HookScript and container.HasScript and container:HasScript("OnShow") then
			container:HookScript("OnShow", function()
				HideMinimizeContainerBackground(sessionWindow)
			end)
		end
	end
end

local function ApplyHudButton(button)
	if not button then
		return
	end

	local chromeAlpha = 0.10
	local textAlpha = 0.78
	local textColor = theme.textSoft
	local isActive = false

	if button.IsEnabled and not button:IsEnabled() then
		chromeAlpha = 0.04
		textAlpha = 0.35
		textColor = theme.borderSoft
	else
		local isMenuOpen = button.IsMenuOpen and button:IsMenuOpen()
		local isMouseOver = button.IsMouseOver and button:IsMouseOver()
		local isPressed = button.IsDown and button:IsDown()

		if isMenuOpen or isMouseOver or isPressed then
			chromeAlpha = 1
			textAlpha = 1
			textColor = theme.text
			isActive = true
		end
	end

	for _, region in ipairs(ns.GetNativeButtonVisuals(button)) do
		if region:GetObjectType() == "FontString" then
			region:SetAlpha(textAlpha)
			region:SetTextColor(textColor[1], textColor[2], textColor[3], 1)
			region:SetShadowColor(0, 0, 0, isActive and 0.9 or 0.75)
			region:SetShadowOffset(1, -1)
		else
			ns.SetRegionVisualAlpha(region, chromeAlpha)
		end
	end
end

local function ApplyHudEntry(frame)
	if not frame or not frame.GetStatusBar then
		return
	end

	local statusBar = frame:GetStatusBar()
	if not statusBar then
		return
	end

	local background = frame.GetBackground and frame:GetBackground()
	if background then
		background:SetAlpha(0)
	end

	local backgroundEdge = frame.GetBackgroundEdge and frame:GetBackgroundEdge()
	if backgroundEdge then
		backgroundEdge:SetAlpha(0)
		backgroundEdge:Hide()
	end

	statusBar:SetStatusBarTexture(BAR_TEXTURE)

	local barTexture = statusBar:GetStatusBarTexture()
	if barTexture then
		barTexture:SetDrawLayer("ARTWORK", 1)
	end

	ns.EnsureInsetBorder(frame, "__bdmsBarBorder", statusBar, { left = -1, right = -1, top = -1, bottom = -1 }, { 0.02, 0.03, 0.05, 0.95 }, "BORDER", 2)

	local name = frame.GetName and frame:GetName()
	if name then
		name:SetShadowColor(0, 0, 0, 0.9)
		name:SetShadowOffset(1, -1)
		name:SetTextColor(theme.text[1], theme.text[2], theme.text[3], theme.text[4])
	end

	local value = frame.GetValue and frame:GetValue()
	if value then
		value:SetShadowColor(0, 0, 0, 0.9)
		value:SetShadowOffset(1, -1)
		value:SetTextColor(theme.textSoft[1], theme.textSoft[2], theme.textSoft[3], theme.textSoft[4])
	end
end

local function ApplyHudSourceWindow(sourceWindow)
	if not sourceWindow then
		return
	end

	ns.HideNativeWindowTextures(sourceWindow)

	if sourceWindow.Background then
		sourceWindow.Background:SetAlpha(0)
	end

	ns.EnsureInsetFill(sourceWindow, "__bdmsFill", nil, { left = 0, right = 0, top = 0, bottom = 0 }, theme.windowFill, "BACKGROUND", -8)
	ns.EnsureInsetFill(sourceWindow, "__bdmsInner", nil, { left = 1, right = 1, top = 1, bottom = 1 }, theme.popupFill, "BACKGROUND", -7)
	ns.EnsureInsetBorder(sourceWindow, "__bdmsOuter", nil, { left = 0, right = 0, top = 0, bottom = 0 }, theme.border, "BORDER", -6)
	ns.EnsureInsetBorder(sourceWindow, "__bdmsInnerBorder", nil, { left = 1, right = 1, top = 1, bottom = 1 }, theme.borderSoft, "BORDER", -5)

	local topAccent = ns.EnsureTexture(sourceWindow, "__bdmsTopAccent", "BORDER", -4)
	topAccent:ClearAllPoints()
	topAccent:SetPoint("TOPLEFT", sourceWindow, "TOPLEFT", 1, -1)
	topAccent:SetPoint("TOPRIGHT", sourceWindow, "TOPRIGHT", -1, -1)
	topAccent:SetHeight(2)
	topAccent:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 0.9)
	topAccent:Show()

	local sideAccent = ns.EnsureTexture(sourceWindow, "__bdmsSideAccent", "BORDER", -4)
	sideAccent:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 0.9)
	ns.RefreshSourceSideAccent(sourceWindow)
end

local function ApplyHudSessionWindow(sessionWindow)
	if not sessionWindow then
		return
	end

	ns.HideNativeWindowTextures(sessionWindow)
	ns.ForceSessionBackgroundTransparent(sessionWindow)
	HideMinimizeContainerBackground(sessionWindow)

	if sessionWindow.Background then
		sessionWindow.Background:SetAlpha(0)
	end

	if sessionWindow.Header then
		sessionWindow.Header:SetAlpha(0)
	end

	ns.EnsureInsetFill(sessionWindow, "__bdmsHeaderFill", sessionWindow.Header or sessionWindow, { left = 8, right = 8, top = 3, bottom = -1 }, theme.headerFill, "BACKGROUND", -8)

	local bodyFill = ns.EnsureTexture(sessionWindow, "__bdmsBodyFill", "BACKGROUND", -7)
	bodyFill:ClearAllPoints()
	bodyFill:SetPoint("TOPLEFT", sessionWindow.Header or sessionWindow, "BOTTOMLEFT", 10, -1)
	bodyFill:SetPoint("BOTTOMRIGHT", sessionWindow, "BOTTOMRIGHT", -10, 10)
	bodyFill:SetColorTexture(theme.windowFill[1], theme.windowFill[2], theme.windowFill[3], theme.windowFill[4])
	bodyFill:Show()

	if sessionWindow.GetSessionTimerFontString then
		local timer = sessionWindow:GetSessionTimerFontString()
		if timer then
			timer:SetTextColor(theme.accent[1], theme.accent[2], theme.accent[3], 1)
			timer:SetShadowColor(0, 0, 0, 0.85)
			timer:SetShadowOffset(1, -1)
		end
	end

	if sessionWindow.GetNotActiveFontString then
		local note = sessionWindow:GetNotActiveFontString()
		if note then
			note:SetTextColor(theme.textSoft[1], theme.textSoft[2], theme.textSoft[3], 1)
			note:SetShadowColor(0, 0, 0, 0.85)
			note:SetShadowOffset(1, -1)
		end
	end

	if sessionWindow.GetDamageMeterTypeName then
		local typeName = sessionWindow:GetDamageMeterTypeName()
		if typeName then
			typeName:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
		end
	end

	if sessionWindow.GetSessionName then
		local sessionName = sessionWindow:GetSessionName()
		if sessionName then
			sessionName:SetTextColor(theme.textSoft[1], theme.textSoft[2], theme.textSoft[3], 1)
		end
	end
end

local function RegisterBuiltInSkins()
	ns.RegisterSkin(ns.NATIVE_SKIN_ID, {
		name = "Blizzard Default",
		description = "Uses Blizzard's native damage meter visuals with no custom skin applied.",
		order = 10,
		isBuiltin = true,
	})

	ns.RegisterSkin(ns.DEFAULT_SKIN_ID, {
		name = "Codex HUD",
		description = "The current addon look: darker chrome, accented header, and cleaner meter rows.",
		order = 20,
		isBuiltin = true,
		applyButton = ApplyHudButton,
		applyEntry = ApplyHudEntry,
		applySourceWindow = ApplyHudSourceWindow,
		applySessionWindow = ApplyHudSessionWindow,
	})
end

ns.ApplyHudButton = ApplyHudButton
ns.ApplyHudEntry = ApplyHudEntry
ns.ApplyHudSourceWindow = ApplyHudSourceWindow
ns.ApplyHudSessionWindow = ApplyHudSessionWindow
ns.RegisterBuiltInSkins = RegisterBuiltInSkins
