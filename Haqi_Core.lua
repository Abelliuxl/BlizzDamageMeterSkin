local _, ns = ...

local WHITE_TEXTURE = ns.WHITE_TEXTURE
local managedTextures = setmetatable({}, { __mode = "k" })
local alphaStates = setmetatable({}, { __mode = "k" })
local shownStates = setmetatable({}, { __mode = "k" })
local fontStates = setmetatable({}, { __mode = "k" })
local nativeButtonVisuals = setmetatable({}, { __mode = "k" })
local entryStates = setmetatable({}, { __mode = "k" })
local sourceWindowStates = setmetatable({}, { __mode = "k" })
local sessionWindowStates = setmetatable({}, { __mode = "k" })
local nativeWindowTextures = setmetatable({}, { __mode = "k" })
local EnsureAlphaState
local RestoreAlpha
local EnsureShownState
local RestoreShown

local function ForceSessionBackgroundTransparent(sessionWindow)
	if not sessionWindow then
		return
	end

	if not sessionWindow.__HaqiOriginalGetBackgroundAlpha then
		sessionWindow.__HaqiOriginalGetBackgroundAlpha = sessionWindow.GetBackgroundAlpha
	end

	sessionWindow.GetBackgroundAlpha = function()
		return 0
	end

	if sessionWindow.ShowBackground and sessionWindow.ShowBackground.Stop then
		sessionWindow.ShowBackground:Stop()
	end

	local background = sessionWindow.GetBackground and sessionWindow:GetBackground() or sessionWindow.Background
	if background then
		background:SetAlpha(0)
	end
end

local function RestoreSessionBackgroundBehavior(sessionWindow)
	if not sessionWindow then
		return
	end

	if sessionWindow.__HaqiOriginalGetBackgroundAlpha then
		sessionWindow.GetBackgroundAlpha = sessionWindow.__HaqiOriginalGetBackgroundAlpha
		sessionWindow.__HaqiOriginalGetBackgroundAlpha = nil
	end

	if sessionWindow.UpdateBackground then
		sessionWindow:UpdateBackground()
	end
end

local function GetDatabase()
	HaqiDB = HaqiDB or {}
	if not HaqiDB.activeSkin then
		HaqiDB.activeSkin = ns.DEFAULT_SKIN_ID
	end
	return HaqiDB
end

local function SetTextureColor(texture, color)
	if not texture or not color then
		return
	end

	texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
end

local function GetManagedTexture(parent, key)
	local textures = parent and managedTextures[parent]
	return textures and textures[key] or nil
end

local function EnsureTexture(parent, key, layer, subLevel)
	local texture = GetManagedTexture(parent, key)
	if not texture then
		texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, subLevel or 0)
		texture:SetTexture(WHITE_TEXTURE)

		local textures = managedTextures[parent]
		if not textures then
			textures = {}
			managedTextures[parent] = textures
		end

		textures[key] = texture
	end
	return texture
end

local function EnsureInsetFill(parent, key, anchorParent, insets, color, layer, subLevel)
	local texture = EnsureTexture(parent, key, layer or "BACKGROUND", subLevel or -8)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", anchorParent or parent, "TOPLEFT", insets.left or 0, -(insets.top or 0))
	texture:SetPoint("BOTTOMRIGHT", anchorParent or parent, "BOTTOMRIGHT", -(insets.right or 0), insets.bottom or 0)
	SetTextureColor(texture, color)
	texture:Show()
	return texture
end

local function HideInsetFill(parent, key)
	local texture = GetManagedTexture(parent, key)
	if texture then
		texture:Hide()
	end
end

local function EnsureInsetBorder(parent, prefix, anchorParent, insets, color, layer, subLevel)
	local top = EnsureTexture(parent, prefix .. "Top", layer or "BORDER", subLevel or -7)
	local bottom = EnsureTexture(parent, prefix .. "Bottom", layer or "BORDER", subLevel or -7)
	local left = EnsureTexture(parent, prefix .. "Left", layer or "BORDER", subLevel or -7)
	local right = EnsureTexture(parent, prefix .. "Right", layer or "BORDER", subLevel or -7)
	local target = anchorParent or parent
	local leftInset = insets.left or 0
	local rightInset = insets.right or 0
	local topInset = insets.top or 0
	local bottomInset = insets.bottom or 0

	top:ClearAllPoints()
	top:SetPoint("TOPLEFT", target, "TOPLEFT", leftInset, -topInset)
	top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -rightInset, -topInset)
	top:SetHeight(1)
	SetTextureColor(top, color)
	top:Show()

	bottom:ClearAllPoints()
	bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", leftInset, bottomInset)
	bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -rightInset, bottomInset)
	bottom:SetHeight(1)
	SetTextureColor(bottom, color)
	bottom:Show()

	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", target, "TOPLEFT", leftInset, -topInset)
	left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", leftInset, bottomInset)
	left:SetWidth(1)
	SetTextureColor(left, color)
	left:Show()

	right:ClearAllPoints()
	right:SetPoint("TOPRIGHT", target, "TOPRIGHT", -rightInset, -topInset)
	right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -rightInset, bottomInset)
	right:SetWidth(1)
	SetTextureColor(right, color)
	right:Show()
end

local function HideInsetBorder(parent, prefix)
	if not parent then
		return
	end

	for _, suffix in ipairs({ "Top", "Bottom", "Left", "Right" }) do
		local texture = GetManagedTexture(parent, prefix .. suffix)
		if texture then
			texture:Hide()
		end
	end
end

local function HideManagedTexture(parent, key)
	local texture = GetManagedTexture(parent, key)
	if texture then
		texture:Hide()
	end
end

local function IsManagedTexture(parent, region)
	local textures = parent and managedTextures[parent]
	if not textures then
		return false
	end

	for _, texture in pairs(textures) do
		if texture == region then
			return true
		end
	end

	return false
end

local function CaptureNativeWindowTextures(frame)
	if not frame or nativeWindowTextures[frame] then
		return
	end

	local textures = {}
	nativeWindowTextures[frame] = textures

	if not frame.GetRegions then
		return
	end

	for _, region in ipairs({ frame:GetRegions() }) do
		if region and region.GetObjectType and region:GetObjectType() == "Texture" and not IsManagedTexture(frame, region) then
			EnsureAlphaState(region)
			EnsureShownState(region)
			table.insert(textures, region)
		end
	end
end

local function HideNativeWindowTextures(frame)
	if not frame then
		return
	end

	CaptureNativeWindowTextures(frame)

	for _, texture in ipairs(nativeWindowTextures[frame] or {}) do
		texture:SetAlpha(0)
		texture:Hide()
	end
end

local function RestoreNativeWindowTextures(frame)
	if not frame then
		return
	end

	CaptureNativeWindowTextures(frame)

	for _, texture in ipairs(nativeWindowTextures[frame] or {}) do
		texture.__HaqiForceHidden = nil
		RestoreAlpha(texture)
		RestoreShown(texture)
	end
end

local function HideTexture(texture)
	if texture then
		texture:Hide()
	end
end

EnsureAlphaState = function(region)
	if region and alphaStates[region] == nil and region.GetAlpha then
		alphaStates[region] = region:GetAlpha()
	end
end

RestoreAlpha = function(region)
	local alpha = region and alphaStates[region]
	if alpha ~= nil and region.SetAlpha then
		region:SetAlpha(alpha)
	end
end

EnsureShownState = function(region)
	if region and shownStates[region] == nil and region.IsShown then
		shownStates[region] = region:IsShown()
	end
end

RestoreShown = function(region)
	local shown = region and shownStates[region]
	if shown == nil then
		return
	end

	if shown then
		region:Show()
	else
		region:Hide()
	end
end

local function EnsureFontState(fontString)
	if not fontString or fontStates[fontString] then
		return
	end

	local r, g, b, a = fontString:GetTextColor()
	local sr, sg, sb, sa = fontString:GetShadowColor()
	local x, y = fontString:GetShadowOffset()

	fontStates[fontString] = {
		textR = r,
		textG = g,
		textB = b,
		textA = a,
		shadowR = sr,
		shadowG = sg,
		shadowB = sb,
		shadowA = sa,
		shadowX = x,
		shadowY = y,
		alpha = fontString:GetAlpha(),
	}
end

local function RestoreFontString(fontString)
	if not fontString then
		return
	end

	EnsureFontState(fontString)

	local fontState = fontStates[fontString]
	if not fontState then
		return
	end

	fontString:SetAlpha(fontState.alpha or 1)
	fontString:SetTextColor(fontState.textR, fontState.textG, fontState.textB, fontState.textA)
	fontString:SetShadowColor(fontState.shadowR, fontState.shadowG, fontState.shadowB, fontState.shadowA)
	fontString:SetShadowOffset(fontState.shadowX, fontState.shadowY)
end

local function SetRegionVisualAlpha(region, alpha)
	if region and region.SetAlpha then
		region:SetAlpha(alpha)
	end
end

local function EnsureNativeButtonVisuals(button)
	if not button or nativeButtonVisuals[button] then
		return
	end

	local visuals = {}
	local visualSet = {}

	local function AddVisual(region)
		if not region or visualSet[region] then
			return
		end

		visualSet[region] = true

		local objectType = region.GetObjectType and region:GetObjectType()
		if objectType == "FontString" then
			EnsureFontState(region)
		else
			EnsureAlphaState(region)
		end

		table.insert(visuals, region)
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
		AddVisual(region)
	end

	AddVisual(button.Text)
	AddVisual(button.SessionName)
	AddVisual(button.TypeName)

	nativeButtonVisuals[button] = visuals
end

local function GetNativeButtonVisuals(button)
	EnsureNativeButtonVisuals(button)
	return nativeButtonVisuals[button] or {}
end

local function RestoreButtonVisuals(button)
	if not button then
		return
	end

	for _, region in ipairs(GetNativeButtonVisuals(button)) do
		if region:GetObjectType() == "FontString" then
			RestoreFontString(region)
		else
			RestoreAlpha(region)
		end
	end
end

local function EnsureEntryState(frame)
	if not frame or entryStates[frame] then
		return
	end

	local entryState = {}
	entryStates[frame] = entryState

	local background = frame.GetBackground and frame:GetBackground()
	entryState.background = background
	EnsureAlphaState(background)

	local backgroundEdge = frame.GetBackgroundEdge and frame:GetBackgroundEdge()
	entryState.backgroundEdge = backgroundEdge
	EnsureAlphaState(backgroundEdge)
	EnsureShownState(backgroundEdge)

	local statusBar = frame.GetStatusBar and frame:GetStatusBar()
	entryState.statusBar = statusBar
	if statusBar then
		local barTexture = statusBar:GetStatusBarTexture()
		if barTexture then
			entryState.statusBarTexture = barTexture:GetTexture()
			entryState.statusBarTextureAtlas = barTexture.GetAtlas and barTexture:GetAtlas() or nil
			entryState.barDrawLayer, entryState.barDrawSubLevel = barTexture:GetDrawLayer()
			entryState.barAlpha = barTexture:GetAlpha()
			entryState.barBlendMode = barTexture.GetBlendMode and barTexture:GetBlendMode() or nil
			entryState.barHorizTile = barTexture.GetHorizTile and barTexture:GetHorizTile() or nil
			entryState.barVertTile = barTexture.GetVertTile and barTexture:GetVertTile() or nil
			entryState.barDesaturated = barTexture.IsDesaturated and barTexture:IsDesaturated() or nil

			local left, right, top, bottom = barTexture:GetTexCoord()
			entryState.barTexCoordLeft = left
			entryState.barTexCoordRight = right
			entryState.barTexCoordTop = top
			entryState.barTexCoordBottom = bottom
		end
	end

	EnsureFontState(frame.GetName and frame:GetName())
	EnsureFontState(frame.GetValue and frame:GetValue())
end

local function RestoreEntry(frame)
	if not frame then
		return
	end

	EnsureEntryState(frame)

	local entryState = entryStates[frame]
	if not entryState then
		return
	end

	RestoreAlpha(entryState.background)
	RestoreAlpha(entryState.backgroundEdge)
	RestoreShown(entryState.backgroundEdge)

	local statusBar = entryState.statusBar
	if statusBar then
		local currentR, currentG, currentB, currentA = statusBar:GetStatusBarColor()

		if entryState.statusBarTexture then
			statusBar:SetStatusBarTexture(entryState.statusBarTexture)
		end

		local barTexture = statusBar:GetStatusBarTexture()
		if barTexture then
			if entryState.statusBarTextureAtlas and barTexture.SetAtlas then
				barTexture:SetAtlas(entryState.statusBarTextureAtlas)
			elseif entryState.statusBarTexture then
				barTexture:SetTexture(entryState.statusBarTexture)
			end

			if entryState.barDrawLayer then
				barTexture:SetDrawLayer(entryState.barDrawLayer, entryState.barDrawSubLevel or 0)
			end

			if entryState.barAlpha ~= nil then
				barTexture:SetAlpha(entryState.barAlpha)
			end

			if entryState.barBlendMode and barTexture.SetBlendMode then
				barTexture:SetBlendMode(entryState.barBlendMode)
			end

			if entryState.barHorizTile ~= nil and barTexture.SetHorizTile then
				barTexture:SetHorizTile(entryState.barHorizTile)
			end

			if entryState.barVertTile ~= nil and barTexture.SetVertTile then
				barTexture:SetVertTile(entryState.barVertTile)
			end

			if entryState.barDesaturated ~= nil and barTexture.SetDesaturated then
				barTexture:SetDesaturated(entryState.barDesaturated)
			end

			if entryState.barTexCoordLeft ~= nil then
				barTexture:SetTexCoord(
					entryState.barTexCoordLeft,
					entryState.barTexCoordRight,
					entryState.barTexCoordTop,
					entryState.barTexCoordBottom
				)
			end
		end

		if currentR ~= nil then
			statusBar:SetStatusBarColor(currentR, currentG, currentB, currentA or 1)
		end
	end

	HideInsetBorder(frame, "__bdmsBarBorder")
	RestoreFontString(frame.GetName and frame:GetName())
	RestoreFontString(frame.GetValue and frame:GetValue())
end

local function EnsureSourceWindowState(sourceWindow)
	if not sourceWindow or sourceWindowStates[sourceWindow] then
		return
	end

	sourceWindowStates[sourceWindow] = {
		background = sourceWindow.Background,
	}

	EnsureAlphaState(sourceWindow.Background)
end

local function RestoreSourceWindow(sourceWindow)
	if not sourceWindow then
		return
	end

	EnsureSourceWindowState(sourceWindow)
	RestoreNativeWindowTextures(sourceWindow)
	RestoreAlpha(sourceWindow.Background)
	HideInsetFill(sourceWindow, "__bdmsFill")
	HideInsetFill(sourceWindow, "__bdmsInner")
	HideInsetBorder(sourceWindow, "__bdmsOuter")
	HideInsetBorder(sourceWindow, "__bdmsInnerBorder")
	HideManagedTexture(sourceWindow, "__bdmsTopAccent")
	HideManagedTexture(sourceWindow, "__bdmsSideAccent")
end

local function CaptureSessionFontRegions(sessionWindow)
	if sessionWindow.GetSessionTimerFontString then
		EnsureFontState(sessionWindow:GetSessionTimerFontString())
	end

	if sessionWindow.GetNotActiveFontString then
		EnsureFontState(sessionWindow:GetNotActiveFontString())
	end

	if sessionWindow.GetDamageMeterTypeName then
		EnsureFontState(sessionWindow:GetDamageMeterTypeName())
	end

	if sessionWindow.GetSessionName then
		EnsureFontState(sessionWindow:GetSessionName())
	end
end

local function EnsureSessionWindowState(sessionWindow)
	if not sessionWindow or sessionWindowStates[sessionWindow] then
		return
	end

	sessionWindowStates[sessionWindow] = {
		background = sessionWindow.Background,
		header = sessionWindow.Header,
	}

	EnsureAlphaState(sessionWindow.Background)
	EnsureAlphaState(sessionWindow.Header)
	CaptureSessionFontRegions(sessionWindow)
end

local function RestoreSessionFontRegions(sessionWindow)
	if sessionWindow.GetSessionTimerFontString then
		RestoreFontString(sessionWindow:GetSessionTimerFontString())
	end

	if sessionWindow.GetNotActiveFontString then
		RestoreFontString(sessionWindow:GetNotActiveFontString())
	end

	if sessionWindow.GetDamageMeterTypeName then
		RestoreFontString(sessionWindow:GetDamageMeterTypeName())
	end

	if sessionWindow.GetSessionName then
		RestoreFontString(sessionWindow:GetSessionName())
	end
end

local function RestoreSessionWindow(sessionWindow)
	if not sessionWindow then
		return
	end

	EnsureSessionWindowState(sessionWindow)
	RestoreSessionBackgroundBehavior(sessionWindow)
	RestoreNativeWindowTextures(sessionWindow)
	if sessionWindow.MinimizeContainer then
		RestoreNativeWindowTextures(sessionWindow.MinimizeContainer)
	end
	RestoreAlpha(sessionWindow.Background)
	RestoreAlpha(sessionWindow.Header)
	HideInsetFill(sessionWindow, "__bdmsHeaderFill")
	HideManagedTexture(sessionWindow, "__bdmsBodyFill")
	RestoreSessionFontRegions(sessionWindow)
end

ns.GetDatabase = GetDatabase
ns.SetTextureColor = SetTextureColor
ns.GetManagedTexture = GetManagedTexture
ns.EnsureTexture = EnsureTexture
ns.EnsureInsetFill = EnsureInsetFill
ns.HideInsetFill = HideInsetFill
ns.EnsureInsetBorder = EnsureInsetBorder
ns.HideInsetBorder = HideInsetBorder
ns.HideManagedTexture = HideManagedTexture
ns.HideNativeWindowTextures = HideNativeWindowTextures
ns.RestoreNativeWindowTextures = RestoreNativeWindowTextures
ns.ForceSessionBackgroundTransparent = ForceSessionBackgroundTransparent
ns.HideTexture = HideTexture
ns.EnsureAlphaState = EnsureAlphaState
ns.RestoreAlpha = RestoreAlpha
ns.EnsureShownState = EnsureShownState
ns.RestoreShown = RestoreShown
ns.EnsureFontState = EnsureFontState
ns.RestoreFontString = RestoreFontString
ns.SetRegionVisualAlpha = SetRegionVisualAlpha
ns.EnsureNativeButtonVisuals = EnsureNativeButtonVisuals
ns.GetNativeButtonVisuals = GetNativeButtonVisuals
ns.RestoreButtonVisuals = RestoreButtonVisuals
ns.EnsureEntryState = EnsureEntryState
ns.RestoreEntry = RestoreEntry
ns.EnsureSourceWindowState = EnsureSourceWindowState
ns.RestoreSourceWindow = RestoreSourceWindow
ns.CaptureSessionFontRegions = CaptureSessionFontRegions
ns.EnsureSessionWindowState = EnsureSessionWindowState
ns.RestoreSessionFontRegions = RestoreSessionFontRegions
ns.RestoreSessionWindow = RestoreSessionWindow
