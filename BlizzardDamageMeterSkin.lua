local addonName = ...

local theme = {
	bg = { 0.035, 0.047, 0.074, 0.94 },
	windowFill = { 0.035, 0.047, 0.074, 0.03 },
	headerFill = { 0.055, 0.078, 0.118, 0.12 },
	popupFill = { 0.045, 0.063, 0.094, 0.10 },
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

local BAR_TEXTURE = "Interface\\TARGETINGFRAME\\UI-StatusBar"
local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"

local state = {
	initialized = false,
	hooksInstalled = false,
}

local function SetTextureColor(texture, color)
	if not texture or not color then
		return
	end

	texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
end

local function SetAlphaColor(texture, color, alpha)
	if not texture or not color then
		return
	end

	texture:SetColorTexture(color[1], color[2], color[3], alpha or color[4] or 1)
end

local function EnsureInsetFill(parent, key, anchorParent, insets, color, layer, subLevel)
	local texture = parent[key]
	if not texture then
		texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, subLevel or -8)
		parent[key] = texture
	end

	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", anchorParent or parent, "TOPLEFT", insets.left or 0, -(insets.top or 0))
	texture:SetPoint("BOTTOMRIGHT", anchorParent or parent, "BOTTOMRIGHT", -(insets.right or 0), insets.bottom or 0)
	SetTextureColor(texture, color)
	return texture
end

local function EnsureInsetBorder(parent, prefix, anchorParent, insets, color, layer, subLevel)
	local top = parent[prefix .. "Top"]
	if not top then
		top = parent:CreateTexture(nil, layer or "BORDER", nil, subLevel or -7)
		parent[prefix .. "Top"] = top

		local bottom = parent:CreateTexture(nil, layer or "BORDER", nil, subLevel or -7)
		local left = parent:CreateTexture(nil, layer or "BORDER", nil, subLevel or -7)
		local right = parent:CreateTexture(nil, layer or "BORDER", nil, subLevel or -7)

		parent[prefix .. "Bottom"] = bottom
		parent[prefix .. "Left"] = left
		parent[prefix .. "Right"] = right
	end

	local bottom = parent[prefix .. "Bottom"]
	local left = parent[prefix .. "Left"]
	local right = parent[prefix .. "Right"]
	local target = anchorParent or parent
	local leftInset = insets.left or 0
	local rightInset = insets.right or 0
	local topInset = insets.top or 0
	local bottomInset = insets.bottom or 0

	top:ClearAllPoints()
	top:SetTexture(WHITE_TEXTURE)
	top:SetPoint("TOPLEFT", target, "TOPLEFT", leftInset, -topInset)
	top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -rightInset, -topInset)
	top:SetHeight(1)
	SetTextureColor(top, color)

	bottom:ClearAllPoints()
	bottom:SetTexture(WHITE_TEXTURE)
	bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", leftInset, bottomInset)
	bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -rightInset, bottomInset)
	bottom:SetHeight(1)
	SetTextureColor(bottom, color)

	left:ClearAllPoints()
	left:SetTexture(WHITE_TEXTURE)
	left:SetPoint("TOPLEFT", target, "TOPLEFT", leftInset, -topInset)
	left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", leftInset, bottomInset)
	left:SetWidth(1)
	SetTextureColor(left, color)

	right:ClearAllPoints()
	right:SetTexture(WHITE_TEXTURE)
	right:SetPoint("TOPRIGHT", target, "TOPRIGHT", -rightInset, -topInset)
	right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -rightInset, bottomInset)
	right:SetWidth(1)
	SetTextureColor(right, color)
end

local function SetRegionVisualAlpha(region, alpha)
	if not region then
		return
	end

	if region.Show then
		region:Show()
	end

	if region.SetAlpha then
		region:SetAlpha(alpha)
	end
end

local function EnsureNativeButtonVisuals(button)
	if not button or button.__bdmsNativeVisuals then
		return
	end

	local visuals = {}
	local visualSet = {}

	local function AddVisual(region)
		if not region or visualSet[region] then
			return
		end

		visualSet[region] = true
		table.insert(visuals, region)
	end

	local function AddText(fontString)
		if not fontString or visualSet[fontString] then
			return
		end

		visualSet[fontString] = true
		table.insert(visuals, fontString)
	end

	AddVisual(button.Background)
	AddVisual(button.Arrow)
	AddVisual(button.Icon)

	if button.GetNormalTexture then
		AddVisual(button:GetNormalTexture())
	end

	if button.GetPushedTexture then
		AddVisual(button:GetPushedTexture())
	end

	if button.GetHighlightTexture then
		AddVisual(button:GetHighlightTexture())
	end

	if button.GetDisabledTexture then
		AddVisual(button:GetDisabledTexture())
	end

	for _, region in ipairs({ button:GetRegions() }) do
		if region:GetObjectType() == "Texture" then
			AddVisual(region)
		end
	end

	AddText(button.Text)
	AddText(button.SessionName)
	AddText(button.TypeName)

	button.__bdmsNativeVisuals = visuals
end

local function UpdateSimpleButtonState(button)
	if not button then
		return
	end

	EnsureNativeButtonVisuals(button)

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

	for _, region in ipairs(button.__bdmsNativeVisuals) do
		local objectType = region:GetObjectType()
		if objectType == "Texture" then
			SetRegionVisualAlpha(region, chromeAlpha)
		elseif objectType == "FontString" then
			SetRegionVisualAlpha(region, textAlpha)
			region:SetTextColor(textColor[1], textColor[2], textColor[3], 1)
			region:SetShadowColor(0, 0, 0, isActive and 0.9 or 0.75)
			region:SetShadowOffset(1, -1)
		end
	end
end

local function EnsureDropdownSkin(button)
	if not button or button.__bdmsDropdownSkin then
		return
	end

	button.__bdmsDropdownSkin = true
	EnsureNativeButtonVisuals(button)

	if not button.__bdmsStateHooked then
		button.__bdmsStateHooked = true
		button:HookScript("OnEnter", UpdateSimpleButtonState)
		button:HookScript("OnLeave", UpdateSimpleButtonState)
		button:HookScript("OnMouseDown", UpdateSimpleButtonState)
		button:HookScript("OnMouseUp", UpdateSimpleButtonState)
		button:HookScript("OnShow", UpdateSimpleButtonState)
		if button:HasScript("OnEnable") then
			button:HookScript("OnEnable", UpdateSimpleButtonState)
		end
		if button:HasScript("OnDisable") then
			button:HookScript("OnDisable", UpdateSimpleButtonState)
		end
	end

	if not button.__bdmsMenuStateHooked then
		button.__bdmsMenuStateHooked = true

		if button.OnMenuOpened then
			hooksecurefunc(button, "OnMenuOpened", function()
				UpdateSimpleButtonState(button)
			end)
		end

		if button.OnMenuClosed then
			hooksecurefunc(button, "OnMenuClosed", function()
				UpdateSimpleButtonState(button)
			end)
		end
	end

	UpdateSimpleButtonState(button)
end

local function RefreshSourceSideAccent(sourceWindow)
	if not sourceWindow or not sourceWindow.__bdmsSideAccent then
		return
	end

	sourceWindow.__bdmsSideAccent:ClearAllPoints()
	if sourceWindow:IsRightSide() then
		sourceWindow.__bdmsSideAccent:SetPoint("TOPLEFT", 0, -8)
		sourceWindow.__bdmsSideAccent:SetPoint("BOTTOMLEFT", 0, 8)
		sourceWindow.__bdmsSideAccent:SetWidth(2)
	else
		sourceWindow.__bdmsSideAccent:SetPoint("TOPRIGHT", 0, -8)
		sourceWindow.__bdmsSideAccent:SetPoint("BOTTOMRIGHT", 0, 8)
		sourceWindow.__bdmsSideAccent:SetWidth(2)
	end
end

local function RefreshEntryAccent(frame, color)
	if not frame or not frame.__bdmsAccent or not frame.__bdmsGlow or not frame.__bdmsActiveFill then
		return
	end

	local r, g, b
	if color then
		r, g, b = color:GetRGB()
	else
		local statusBar = frame.GetStatusBar and frame:GetStatusBar()
		local texture = statusBar and statusBar:GetStatusBarTexture()
		if texture then
			r, g, b = texture:GetVertexColor()
		end
	end

	r = r or theme.accent[1]
	g = g or theme.accent[2]
	b = b or theme.accent[3]

	local strong = frame.isLocalPlayer and 0.95 or 0.42
	local soft = frame.isLocalPlayer and 0.20 or 0.08
	frame.__bdmsAccent:SetColorTexture(r, g, b, strong)
	frame.__bdmsGlow:SetColorTexture(r, g, b, soft)
	frame.__bdmsActiveFill:SetColorTexture(r, g, b, frame.isLocalPlayer and 0.08 or 0.03)
end

local function SkinEntry(frame)
	if not frame or not frame.GetStatusBar or not frame.GetBackground or not frame.GetBackgroundEdge then
		return
	end

	local statusBar = frame:GetStatusBar()
	if not statusBar then
		return
	end

	if not frame.__bdmsSkinned then
		frame.__bdmsSkinned = true

		local borderTop = frame:CreateTexture(nil, "BORDER", nil, 2)
		borderTop:SetTexture(WHITE_TEXTURE)
		frame.__bdmsBarBorderTop = borderTop

		local borderBottom = frame:CreateTexture(nil, "BORDER", nil, 2)
		borderBottom:SetTexture(WHITE_TEXTURE)
		frame.__bdmsBarBorderBottom = borderBottom

		local borderLeft = frame:CreateTexture(nil, "BORDER", nil, 2)
		borderLeft:SetTexture(WHITE_TEXTURE)
		frame.__bdmsBarBorderLeft = borderLeft

		local borderRight = frame:CreateTexture(nil, "BORDER", nil, 2)
		borderRight:SetTexture(WHITE_TEXTURE)
		frame.__bdmsBarBorderRight = borderRight
	end

	local background = frame:GetBackground()
	if background then
		background:SetAlpha(0)
	end

	local backgroundEdge = frame:GetBackgroundEdge()
	if backgroundEdge then
		backgroundEdge:SetAlpha(0)
		backgroundEdge:Hide()
	end

	statusBar:SetStatusBarTexture(BAR_TEXTURE)

	local barTexture = statusBar:GetStatusBarTexture()
	if barTexture then
		barTexture:SetDrawLayer("ARTWORK", 1)
	end

	if frame.__bdmsGlow then
		frame.__bdmsGlow:Hide()
	end

	if frame.__bdmsActiveFill then
		frame.__bdmsActiveFill:Hide()
	end

	if frame.__bdmsBackdrop then
		frame.__bdmsBackdrop:Hide()
	end

	if frame.__bdmsShade then
		frame.__bdmsShade:Hide()
	end

	if frame.__bdmsAccent then
		frame.__bdmsAccent:Hide()
	end

	if frame.__bdmsTopLine then
		frame.__bdmsTopLine:Hide()
	end

	if frame.__bdmsBottomLine then
		frame.__bdmsBottomLine:Hide()
	end

	if frame.__bdmsIconBg then
		frame.__bdmsIconBg:Hide()
	end

	if frame.__bdmsIconBorder then
		frame.__bdmsIconBorder:Hide()
	end

	local borderColor = { 0.02, 0.03, 0.05, 0.95 }

	if frame.__bdmsBarBorderTop then
		frame.__bdmsBarBorderTop:ClearAllPoints()
		frame.__bdmsBarBorderTop:SetPoint("TOPLEFT", statusBar, "TOPLEFT", -1, 1)
		frame.__bdmsBarBorderTop:SetPoint("TOPRIGHT", statusBar, "TOPRIGHT", 1, 1)
		frame.__bdmsBarBorderTop:SetHeight(1)
		SetTextureColor(frame.__bdmsBarBorderTop, borderColor)
		frame.__bdmsBarBorderTop:Show()
	end

	if frame.__bdmsBarBorderBottom then
		frame.__bdmsBarBorderBottom:ClearAllPoints()
		frame.__bdmsBarBorderBottom:SetPoint("BOTTOMLEFT", statusBar, "BOTTOMLEFT", -1, -1)
		frame.__bdmsBarBorderBottom:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", 1, -1)
		frame.__bdmsBarBorderBottom:SetHeight(1)
		SetTextureColor(frame.__bdmsBarBorderBottom, borderColor)
		frame.__bdmsBarBorderBottom:Show()
	end

	if frame.__bdmsBarBorderLeft then
		frame.__bdmsBarBorderLeft:ClearAllPoints()
		frame.__bdmsBarBorderLeft:SetPoint("TOPLEFT", statusBar, "TOPLEFT", -1, 1)
		frame.__bdmsBarBorderLeft:SetPoint("BOTTOMLEFT", statusBar, "BOTTOMLEFT", -1, -1)
		frame.__bdmsBarBorderLeft:SetWidth(1)
		SetTextureColor(frame.__bdmsBarBorderLeft, borderColor)
		frame.__bdmsBarBorderLeft:Show()
	end

	if frame.__bdmsBarBorderRight then
		frame.__bdmsBarBorderRight:ClearAllPoints()
		frame.__bdmsBarBorderRight:SetPoint("TOPRIGHT", statusBar, "TOPRIGHT", 1, 1)
		frame.__bdmsBarBorderRight:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", 1, -1)
		frame.__bdmsBarBorderRight:SetWidth(1)
		SetTextureColor(frame.__bdmsBarBorderRight, borderColor)
		frame.__bdmsBarBorderRight:Show()
	end

	local name = frame:GetName()
	if name then
		name:SetShadowColor(0, 0, 0, 0.9)
		name:SetShadowOffset(1, -1)
		name:SetTextColor(theme.text[1], theme.text[2], theme.text[3], theme.text[4])
	end

	local value = frame:GetValue()
	if value then
		value:SetShadowColor(0, 0, 0, 0.9)
		value:SetShadowOffset(1, -1)
		value:SetTextColor(theme.textSoft[1], theme.textSoft[2], theme.textSoft[3], theme.textSoft[4])
	end

	RefreshEntryAccent(frame)
end

local function SkinSourceWindow(sourceWindow)
	if not sourceWindow or sourceWindow.__bdmsSkinned then
		if sourceWindow then
			RefreshSourceSideAccent(sourceWindow)
		end
		return
	end

	sourceWindow.__bdmsSkinned = true

	if sourceWindow.Background then
		sourceWindow.Background:SetAlpha(0)
	end

	EnsureInsetFill(sourceWindow, "__bdmsFill", nil, { left = 0, right = 0, top = 0, bottom = 0 }, theme.windowFill, "BACKGROUND", -8)
	EnsureInsetFill(sourceWindow, "__bdmsInner", nil, { left = 1, right = 1, top = 1, bottom = 1 }, theme.popupFill, "BACKGROUND", -7)
	EnsureInsetBorder(sourceWindow, "__bdmsOuter", nil, { left = 0, right = 0, top = 0, bottom = 0 }, theme.border, "BORDER", -6)
	EnsureInsetBorder(sourceWindow, "__bdmsInnerBorder", nil, { left = 1, right = 1, top = 1, bottom = 1 }, theme.borderSoft, "BORDER", -5)

	local topAccent = sourceWindow:CreateTexture(nil, "BORDER", nil, -4)
	topAccent:SetTexture(WHITE_TEXTURE)
	topAccent:SetPoint("TOPLEFT", sourceWindow, "TOPLEFT", 1, -1)
	topAccent:SetPoint("TOPRIGHT", sourceWindow, "TOPRIGHT", -1, -1)
	topAccent:SetHeight(2)
	topAccent:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 0.9)
	sourceWindow.__bdmsTopAccent = topAccent

	local sideAccent = sourceWindow:CreateTexture(nil, "BORDER", nil, -4)
	sideAccent:SetTexture(WHITE_TEXTURE)
	sideAccent:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 0.9)
	sourceWindow.__bdmsSideAccent = sideAccent

	EnsureDropdownSkin(sourceWindow.ScrollBar)
	if sourceWindow.ScrollBar then
		sourceWindow.ScrollBar:SetAlpha(0.9)
	end

	RefreshSourceSideAccent(sourceWindow)

	if sourceWindow.EnumerateEntryFrames then
		for _, frame in sourceWindow:EnumerateEntryFrames() do
			SkinEntry(frame)
		end
	end
end

local function SkinSessionWindow(sessionWindow)
	if not sessionWindow then
		return
	end

	if not sessionWindow.__bdmsSkinned then
		sessionWindow.__bdmsSkinned = true

		if sessionWindow.Background then
			sessionWindow.Background:SetAlpha(0)
		end

		if sessionWindow.Header then
			sessionWindow.Header:SetAlpha(0)
		end

		EnsureInsetFill(sessionWindow, "__bdmsHeaderFill", sessionWindow.Header or sessionWindow, { left = 8, right = 8, top = 3, bottom = -1 }, theme.headerFill, "BACKGROUND", -8)

		local bodyFill = sessionWindow:CreateTexture(nil, "BACKGROUND", nil, -7)
		bodyFill:SetPoint("TOPLEFT", sessionWindow.Header or sessionWindow, "BOTTOMLEFT", 10, -1)
		bodyFill:SetPoint("BOTTOMRIGHT", sessionWindow, "BOTTOMRIGHT", -10, 10)
		bodyFill:SetColorTexture(theme.windowFill[1], theme.windowFill[2], theme.windowFill[3], theme.windowFill[4])
		sessionWindow.__bdmsBodyFill = bodyFill
	end

	if sessionWindow.__bdmsAccent then
		sessionWindow.__bdmsAccent:Hide()
	end

	EnsureDropdownSkin(sessionWindow.SettingsDropdown)
	EnsureDropdownSkin(sessionWindow.SessionDropdown)
	EnsureDropdownSkin(sessionWindow.DamageMeterTypeDropdown)
	EnsureDropdownSkin(sessionWindow.ScrollBar)

	if sessionWindow.ScrollBar then
		sessionWindow.ScrollBar:SetAlpha(0.9)
	end

	if sessionWindow.GetSessionTimerFontString then
		local timer = sessionWindow:GetSessionTimerFontString()
		timer:SetTextColor(theme.accent[1], theme.accent[2], theme.accent[3], 1)
		timer:SetShadowColor(0, 0, 0, 0.85)
		timer:SetShadowOffset(1, -1)
	end

	if sessionWindow.GetNotActiveFontString then
		local note = sessionWindow:GetNotActiveFontString()
		note:SetTextColor(theme.textSoft[1], theme.textSoft[2], theme.textSoft[3], 1)
		note:SetShadowColor(0, 0, 0, 0.85)
		note:SetShadowOffset(1, -1)
	end

	if sessionWindow.GetDamageMeterTypeName then
		local typeName = sessionWindow:GetDamageMeterTypeName()
		typeName:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
	end

	if sessionWindow.GetSessionName then
		local sessionName = sessionWindow:GetSessionName()
		sessionName:SetTextColor(theme.textSoft[1], theme.textSoft[2], theme.textSoft[3], 1)
	end

	if sessionWindow.LocalPlayerEntry then
		SkinEntry(sessionWindow.LocalPlayerEntry)
	end

	if sessionWindow.EnumerateEntryFrames then
		for _, frame in sessionWindow:EnumerateEntryFrames() do
			SkinEntry(frame)
		end
	end

	if sessionWindow.SourceWindow then
		SkinSourceWindow(sessionWindow.SourceWindow)
	end
end

local function SkinAllWindows()
	if not DamageMeter or not DamageMeter.EnumerateSessionWindows then
		return
	end

	for _, sessionWindow in DamageMeter:EnumerateSessionWindows() do
		SkinSessionWindow(sessionWindow)
	end
end

local function InstallHooks()
	if state.hooksInstalled then
		return
	end

	if not DamageMeterMixin or not DamageMeterSessionWindowMixin or not DamageMeterEntryMixin or not DamageMeterSourceWindowMixin then
		return
	end

	state.hooksInstalled = true

	hooksecurefunc(DamageMeterMixin, "SetupSessionWindow", function(_, windowData)
		if windowData and windowData.sessionWindow then
			SkinSessionWindow(windowData.sessionWindow)
		end
	end)

	hooksecurefunc(DamageMeterEntryMixin, "Init", function(frame)
		SkinEntry(frame)
	end)

	hooksecurefunc(DamageMeterEntryMixin, "SetStatusBarColor", function(frame, color)
		RefreshEntryAccent(frame, color)
	end)

	hooksecurefunc(DamageMeterSessionWindowMixin, "SetupEntry", function(_, frame)
		SkinEntry(frame)
	end)

	hooksecurefunc(DamageMeterSessionWindowMixin, "Refresh", function(self)
		SkinSessionWindow(self)
	end)

	hooksecurefunc(DamageMeterSourceWindowMixin, "Refresh", function(self)
		SkinSourceWindow(self)
	end)

	hooksecurefunc(DamageMeterSourceWindowMixin, "AnchorToSessionWindow", function(self)
		SkinSourceWindow(self)
		RefreshSourceSideAccent(self)
	end)

	hooksecurefunc(DamageMeterSessionWindowMixin, "ShowSourceWindow", function(self)
		if self and self.GetSourceWindow then
			SkinSourceWindow(self:GetSourceWindow())
		end
	end)
end

local function IsBlizzardDamageMeterLoaded()
	if C_AddOns and C_AddOns.IsAddOnLoaded then
		return C_AddOns.IsAddOnLoaded("Blizzard_DamageMeter")
	end

	if IsAddOnLoaded then
		return IsAddOnLoaded("Blizzard_DamageMeter")
	end

	return DamageMeter ~= nil
end

local function TryInitialize()
	if state.initialized then
		SkinAllWindows()
		return
	end

	if not IsBlizzardDamageMeterLoaded() then
		return
	end

	InstallHooks()
	SkinAllWindows()
	state.initialized = state.hooksInstalled
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, loadedAddon)
	if loadedAddon == addonName or loadedAddon == "Blizzard_DamageMeter" then
		TryInitialize()
	end
end)

TryInitialize()
