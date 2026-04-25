do
    local BAR_TEXTURE = "Interface\\TARGETINGFRAME\\UI-StatusBar"
    local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"

    local theme = {
        windowFill  = { 0.035, 0.047, 0.074, 0.03 },
        headerFill  = { 0.055, 0.078, 0.118, 0.12 },
        popupFill   = { 0.045, 0.063, 0.094, 0.10 },
        border      = { 0.231, 0.325, 0.455, 0.95 },
        borderSoft  = { 0.145, 0.208, 0.298, 0.75 },
        accent      = { 0.965, 0.522, 0.145, 0.95 },
        text        = { 0.960, 0.930, 0.860, 1.00 },
        textSoft    = { 0.760, 0.820, 0.920, 1.00 },
    }

    local skin = _G.HaqiDamageMeterSkin
    if not skin then
        skin = {}
        _G.HaqiDamageMeterSkin = skin
    end

    skin.managedTextures = skin.managedTextures or setmetatable({}, { __mode = "k" })
    skin.nativeButtonVisuals = skin.nativeButtonVisuals or setmetatable({}, { __mode = "k" })

    local managedTextures = skin.managedTextures
    local nativeButtonVisuals = skin.nativeButtonVisuals

    local function PrintMessage(message)
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Haqi Script:|r " .. message)
        end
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
        local textures = managedTextures[parent]
        if not textures then
            textures = {}
            managedTextures[parent] = textures
        end

        local texture = textures[key]
        if not texture then
            texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, subLevel or 0)
            texture:SetTexture(WHITE_TEXTURE)
            textures[key] = texture
        end

        return texture
    end

    local function EnsureInsetFill(parent, key, anchorParent, insets, color, layer, subLevel)
        local texture = EnsureTexture(parent, key, layer or "BACKGROUND", subLevel or -8)
        local target = anchorParent or parent

        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", target, "TOPLEFT", insets.left or 0, -(insets.top or 0))
        texture:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -(insets.right or 0), insets.bottom or 0)
        SetTextureColor(texture, color)
        texture:Show()

        return texture
    end

    local function EnsureInsetBorder(parent, prefix, anchorParent, insets, color, layer, subLevel)
        local target = anchorParent or parent
        local leftInset = insets.left or 0
        local rightInset = insets.right or 0
        local topInset = insets.top or 0
        local bottomInset = insets.bottom or 0
        local drawLayer = layer or "BORDER"
        local drawSubLevel = subLevel or -7

        local top = EnsureTexture(parent, prefix .. "Top", drawLayer, drawSubLevel)
        local bottom = EnsureTexture(parent, prefix .. "Bottom", drawLayer, drawSubLevel)
        local left = EnsureTexture(parent, prefix .. "Left", drawLayer, drawSubLevel)
        local right = EnsureTexture(parent, prefix .. "Right", drawLayer, drawSubLevel)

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

    local function GetNativeButtonVisuals(button)
        local visuals = nativeButtonVisuals[button]
        if visuals then
            return visuals
        end

        visuals = {}
        local seen = {}

        local function Add(region)
            if not region or seen[region] then
                return
            end
            seen[region] = true
            table.insert(visuals, region)
        end

        Add(button.Background)
        Add(button.Arrow)
        Add(button.Icon)

        if button.GetNormalTexture then Add(button:GetNormalTexture()) end
        if button.GetPushedTexture then Add(button:GetPushedTexture()) end
        if button.GetHighlightTexture then Add(button:GetHighlightTexture()) end
        if button.GetDisabledTexture then Add(button:GetDisabledTexture()) end

        for _, region in ipairs({ button:GetRegions() }) do
            Add(region)
        end

        Add(button.Text)
        Add(button.SessionName)
        Add(button.TypeName)

        nativeButtonVisuals[button] = visuals
        return visuals
    end

    local function SetRegionVisualAlpha(region, alpha)
        if region and region.SetAlpha then
            region:SetAlpha(alpha)
        end
    end

    local function ApplyButton(button)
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

        for _, region in ipairs(GetNativeButtonVisuals(button)) do
            if region.GetObjectType and region:GetObjectType() == "FontString" then
                region:SetAlpha(textAlpha)
                region:SetTextColor(textColor[1], textColor[2], textColor[3], 1)
                region:SetShadowColor(0, 0, 0, isActive and 0.9 or 0.75)
                region:SetShadowOffset(1, -1)
            else
                SetRegionVisualAlpha(region, chromeAlpha)
            end
        end
    end

    local function RefreshSourceSideAccent(sourceWindow)
        local sideAccent = GetManagedTexture(sourceWindow, "__haqiScriptSideAccent")
        if not sideAccent then
            return
        end

        sideAccent:ClearAllPoints()
        if sourceWindow.IsRightSide and sourceWindow:IsRightSide() then
            sideAccent:SetPoint("TOPLEFT", 0, -8)
            sideAccent:SetPoint("BOTTOMLEFT", 0, 8)
        else
            sideAccent:SetPoint("TOPRIGHT", 0, -8)
            sideAccent:SetPoint("BOTTOMRIGHT", 0, 8)
        end

        sideAccent:SetWidth(2)
        sideAccent:Show()
    end

    local function ApplyEntry(frame)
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

        EnsureInsetBorder(
            frame,
            "__haqiScriptBarBorder",
            statusBar,
            { left = -1, right = -1, top = -1, bottom = -1 },
            { 0.02, 0.03, 0.05, 0.95 },
            "BORDER",
            2
        )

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

    local function ApplySourceWindow(sourceWindow)
        if not sourceWindow then
            return
        end

        if sourceWindow.Background then
            sourceWindow.Background:SetAlpha(0)
        end

        EnsureInsetFill(sourceWindow, "__haqiScriptFill", nil, { left = 0, right = 0, top = 0, bottom = 0 }, theme.windowFill, "BACKGROUND", -8)
        EnsureInsetFill(sourceWindow, "__haqiScriptInner", nil, { left = 1, right = 1, top = 1, bottom = 1 }, theme.popupFill, "BACKGROUND", -7)
        EnsureInsetBorder(sourceWindow, "__haqiScriptOuter", nil, { left = 0, right = 0, top = 0, bottom = 0 }, theme.border, "BORDER", -6)
        EnsureInsetBorder(sourceWindow, "__haqiScriptInnerBorder", nil, { left = 1, right = 1, top = 1, bottom = 1 }, theme.borderSoft, "BORDER", -5)

        local topAccent = EnsureTexture(sourceWindow, "__haqiScriptTopAccent", "BORDER", -4)
        topAccent:ClearAllPoints()
        topAccent:SetPoint("TOPLEFT", sourceWindow, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", sourceWindow, "TOPRIGHT", -1, -1)
        topAccent:SetHeight(2)
        topAccent:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 0.9)
        topAccent:Show()

        local sideAccent = EnsureTexture(sourceWindow, "__haqiScriptSideAccent", "BORDER", -4)
        sideAccent:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 0.9)
        RefreshSourceSideAccent(sourceWindow)
    end

    local function ApplySessionWindow(sessionWindow)
        if not sessionWindow then
            return
        end

        if sessionWindow.Background then
            sessionWindow.Background:SetAlpha(0)
        end

        if sessionWindow.Header then
            sessionWindow.Header:SetAlpha(0)
        end

        EnsureInsetFill(
            sessionWindow,
            "__haqiScriptHeaderFill",
            sessionWindow.Header or sessionWindow,
            { left = 8, right = 8, top = 3, bottom = -1 },
            theme.headerFill,
            "BACKGROUND",
            -8
        )

        local bodyFill = EnsureTexture(sessionWindow, "__haqiScriptBodyFill", "BACKGROUND", -7)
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

    local function GetSourceWindow(sessionWindow)
        if not sessionWindow then
            return nil
        end
        if sessionWindow.GetSourceWindow then
            return sessionWindow:GetSourceWindow()
        end
        return sessionWindow.SourceWindow
    end

    local function ApplyToSessionWindow(sessionWindow)
        if not sessionWindow then
            return
        end

        ApplySessionWindow(sessionWindow)
        ApplyButton(sessionWindow.SettingsDropdown)
        ApplyButton(sessionWindow.SessionDropdown)
        ApplyButton(sessionWindow.DamageMeterTypeDropdown)
        ApplyButton(sessionWindow.ScrollBar)

        if sessionWindow.LocalPlayerEntry then
            ApplyEntry(sessionWindow.LocalPlayerEntry)
        end

        if sessionWindow.EnumerateEntryFrames then
            for _, frame in sessionWindow:EnumerateEntryFrames() do
                ApplyEntry(frame)
            end
        end

        local sourceWindow = GetSourceWindow(sessionWindow)
        ApplySourceWindow(sourceWindow)

        if sourceWindow then
            ApplyButton(sourceWindow.ScrollBar)
            if sourceWindow.EnumerateEntryFrames then
                for _, frame in sourceWindow:EnumerateEntryFrames() do
                    ApplyEntry(frame)
                end
            end
        end
    end

    local function EnsureDamageMeterLoaded()
        if DamageMeter and DamageMeter.EnumerateSessionWindows then
            return true
        end

        if UIParentLoadAddOn and C_AddOns and C_AddOns.IsAddOnLoaded and not C_AddOns.IsAddOnLoaded("Blizzard_DamageMeter") then
            UIParentLoadAddOn("Blizzard_DamageMeter")
        end

        return DamageMeter and DamageMeter.EnumerateSessionWindows
    end

    if not EnsureDamageMeterLoaded() then
        PrintMessage("Blizzard_DamageMeter is not available yet. Open the Blizzard damage meter first, then run this script again.")
        return
    end

    skin.ApplyEntry = ApplyEntry
    skin.ApplyToSessionWindow = ApplyToSessionWindow

    local function HookEntry(frame)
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
            local s = _G.HaqiDamageMeterSkin
            if s and s.ApplyEntry then
                s.ApplyEntry(frame)
            end
        end)
    end

    local function HookSession(sessionWindow)
        if not sessionWindow then
            return
        end

        if sessionWindow.LocalPlayerEntry then
            HookEntry(sessionWindow.LocalPlayerEntry)
        end

        if sessionWindow.EnumerateEntryFrames then
            for _, frame in sessionWindow:EnumerateEntryFrames() do
                HookEntry(frame)
            end
        end

        local sourceWindow = GetSourceWindow(sessionWindow)
        if sourceWindow and sourceWindow.EnumerateEntryFrames then
            for _, frame in sourceWindow:EnumerateEntryFrames() do
                HookEntry(frame)
            end
        end
    end

    local applied = 0
    for _, sessionWindow in DamageMeter:EnumerateSessionWindows() do
        ApplyToSessionWindow(sessionWindow)
        HookSession(sessionWindow)
        applied = applied + 1
    end

    if applied == 0 then
        PrintMessage("No open damage meter windows were found. Open one first, then run the script again.")
    else
        PrintMessage("Applied the HUD skin to " .. applied .. " damage meter window(s). Hooks installed: entry bars will reapply skin when they refresh.")
    end
end
