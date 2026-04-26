local _, ns = ...

local colors = ns.colors
local media = ns.media
local BLANK = media.blank
local BAR = media.bar
local DROPDOWN_WIDTH_OFFSET = 8
local PI = math.pi

local function SetColor(texture, color)
	if not texture or not color then
		return
	end

	if texture.SetColorTexture then
		texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	else
		texture:SetTexture(BLANK)
		texture:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
	end
end

local function SetTextureColor(texture, color)
	if not texture or not color then
		return
	end

	texture:SetTexture(BLANK)
	texture:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
end

local function AddPointOffset(frame, xOffset, yOffset, targetPoint)
	if not frame or not frame.GetNumPoints or frame:GetNumPoints() == 0 then
		return
	end

	local points = {}
	for index = 1, frame:GetNumPoints() do
		local point, relativeTo, relativePoint, x, y = frame:GetPoint(index)
		points[index] = { point, relativeTo, relativePoint, x or 0, y or 0 }
	end

	frame:ClearAllPoints()
	for _, pointInfo in ipairs(points) do
		local point, relativeTo, relativePoint, x, y = unpack(pointInfo)
		if not targetPoint or point == targetPoint then
			x = x + (xOffset or 0)
			y = y + (yOffset or 0)
		end
		frame:SetPoint(point, relativeTo, relativePoint, x, y)
	end
end

local function SetSinglePoint(frame, point, relativeTo, relativePoint, x, y)
	if not frame then
		return
	end

	frame:ClearAllPoints()
	frame:SetPoint(point, relativeTo, relativePoint or point, x or 0, y or 0)
end

local function SetSize(frame, width, height)
	if not frame then
		return
	end

	if width and height then
		frame:SetSize(width, height)
	elseif width then
		frame:SetWidth(width)
	elseif height then
		frame:SetHeight(height)
	end
end

local function ApplyNativeBackgroundTransparency()
	if not C_EditMode or not C_EditMode.GetLayouts or not C_EditMode.SaveLayouts then
		return false
	end

	if not Enum or not Enum.EditModeSystem or not Enum.EditModeDamageMeterSetting then
		return false
	end

	local layoutInfo = C_EditMode.GetLayouts()
	local activeLayout = layoutInfo and layoutInfo.activeLayout
	local activeLayoutInfo = activeLayout and layoutInfo.layouts and layoutInfo.layouts[activeLayout]
	if not activeLayoutInfo or not activeLayoutInfo.systems then
		return false
	end

	for _, systemInfo in ipairs(activeLayoutInfo.systems) do
		if systemInfo.system == Enum.EditModeSystem.DamageMeter and systemInfo.settings then
			for _, settingInfo in ipairs(systemInfo.settings) do
				if settingInfo.setting == Enum.EditModeDamageMeterSetting.BackgroundTransparency then
					if settingInfo.value ~= 0 then
						settingInfo.value = 0
						C_EditMode.SaveLayouts(layoutInfo)
					end
					return true
				end
			end

			table.insert(systemInfo.settings, { setting = Enum.EditModeDamageMeterSetting.BackgroundTransparency, value = 0 })
			C_EditMode.SaveLayouts(layoutInfo)
			return true
		end
	end

	return false
end

local function ButtonOnEnter(button)
	local normalTexture = button and button.GetNormalTexture and button:GetNormalTexture()
	if normalTexture then
		normalTexture:SetVertexColor(colors.accent[1], colors.accent[2], colors.accent[3], 1)
	end
end

local function ButtonOnLeave(button)
	local normalTexture = button and button.GetNormalTexture and button:GetNormalTexture()
	if normalTexture then
		normalTexture:SetVertexColor(1, 1, 1, 1)
	end
end

local function SkinResizeButton(button)
	if not button or button.__BlizzDamageMeterSkinSkinned then
		return
	end

	local normal = button:GetNormalTexture()
	local pushed = button:GetPushedTexture()
	local highlight = button:GetHighlightTexture()

	if highlight then
		highlight:SetTexture(nil)
	end

	if normal then
		normal:SetAtlas("UI-QuestTrackerButton-Secondary-Expand", true)
		normal:SetRotation(PI * 1.25)
		normal:SetVertexColor(1, 1, 1, 1)
	end

	if pushed then
		pushed:SetAtlas("UI-QuestTrackerButton-Secondary-Expand-Pressed", true)
		pushed:SetRotation(PI * 1.25)
		pushed:SetVertexColor(colors.accent[1], colors.accent[2], colors.accent[3], 1)
	end

	button:HookScript("OnEnter", ButtonOnEnter)
	button:HookScript("OnLeave", ButtonOnLeave)
	button.__BlizzDamageMeterSkinSkinned = true
end

local function SkinBackgroundTexture(background, left, top, right, bottom)
	if not background or background.__BlizzDamageMeterSkinSkinned then
		return
	end

	SetTextureColor(background, colors.backdrop)
	background:ClearAllPoints()
	background:SetPoint("TOPLEFT", left or 0, top or 0)
	background:SetPoint("BOTTOMRIGHT", right or 0, bottom or 0)
	background.__BlizzDamageMeterSkinSkinned = true
end

local function SkinHeader(window, header)
	if not window or not header or header.__BlizzDamageMeterSkinSkinned then
		return
	end

	SetTextureColor(header, colors.header)
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -2)
	header:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -22, -32)
	header.__BlizzDamageMeterSkinSkinned = true
end

local function SkinStatusBar(entry)
	local statusBar = entry and entry.StatusBar
	if not statusBar then
		return
	end

	if statusBar.Background then
		SetTextureColor(statusBar.Background, colors.backdropSoft)
	end

	if statusBar.BackgroundEdge then
		statusBar.BackgroundEdge:Hide()
	end

	local barTexture = statusBar:GetStatusBarTexture()
	if barTexture then
		barTexture:SetTexture(BAR)
		barTexture:SetTexCoord(0, 1, 0, 1)
	end
end

local function ScrollBoxUpdate(scrollBox)
	if not scrollBox or not scrollBox.ForEachFrame then
		return
	end

	scrollBox:ForEachFrame(SkinStatusBar)
end

local updatingScrollPoint = false
local function ScrollBoxSetPoint(scrollBox, point)
	if updatingScrollPoint or not scrollBox then
		return
	end

	updatingScrollPoint = true
	if point == "TOPLEFT" then
		AddPointOffset(scrollBox, -16, 0, "TOPLEFT")
	elseif point == "BOTTOMRIGHT" then
		AddPointOffset(scrollBox, -5, 0, "BOTTOMRIGHT")
	end
	updatingScrollPoint = false
end

local function SkinScrollBoxHost(host)
	if not host then
		return
	end

	local scrollBox = host.GetScrollBox and host:GetScrollBox()
	if scrollBox and not scrollBox.__BlizzDamageMeterSkinSkinned then
		if hooksecurefunc then
			hooksecurefunc(scrollBox, "Update", ScrollBoxUpdate)
			hooksecurefunc(scrollBox, "SetPoint", ScrollBoxSetPoint)
		end
		ScrollBoxUpdate(scrollBox)
		ScrollBoxSetPoint(scrollBox, "TOPLEFT")
		ScrollBoxSetPoint(scrollBox, "BOTTOMRIGHT")
		scrollBox.__BlizzDamageMeterSkinSkinned = true
	end
end

local function DropdownSetWidth(dropdown, width, overrideFlag)
	if overrideFlag then
		return
	end

	dropdown:SetWidth(width + DROPDOWN_WIDTH_OFFSET, true)
end

local function SkinDropdown(dropdown, kind)
	if not dropdown or dropdown.__BlizzDamageMeterSkinSkinned then
		return
	end

	local background = dropdown.Background or dropdown:GetNormalTexture()
	if background then
		background:SetAlpha(0.12)
	end

	if dropdown.Arrow then
		dropdown.Arrow:SetAlpha(0)
	end

	if kind == "type" then
		SetSize(dropdown, 20, 20)
		AddPointOffset(dropdown, 0, -2)
		if dropdown.TypeName then
			AddPointOffset(dropdown.TypeName, -4, -1)
			dropdown.TypeName:SetTextColor(colors.text[1], colors.text[2], colors.text[3], colors.text[4])
		end
	elseif kind == "session" then
		dropdown:SetHeight(20)
		dropdown:SetWidth(dropdown:GetWidth() + DROPDOWN_WIDTH_OFFSET, true)
		AddPointOffset(dropdown, 0, -3)
		if hooksecurefunc then
			hooksecurefunc(dropdown, "SetWidth", DropdownSetWidth)
		end
		if dropdown.SessionName then
			dropdown.SessionName:SetTextColor(colors.text[1], colors.text[2], colors.text[3], colors.text[4])
		end
	elseif kind == "settings" then
		SetSize(dropdown, 20, 20)
		AddPointOffset(dropdown, 2, 0)
		if dropdown.Icon then
			dropdown.Icon:SetAlpha(0)
		end
	end

	dropdown.__BlizzDamageMeterSkinSkinned = true
end

local function UpdateMinimizeButton(window)
	local button = window and window.MinimizeButton
	if not button then
		return
	end

	local normal = button:GetNormalTexture()
	local pushed = button:GetPushedTexture()
	if not normal or not pushed then
		return
	end

	if window.isMinimized then
		normal:SetAtlas("UI-QuestTrackerButton-Secondary-Expand", true)
		pushed:SetAtlas("UI-QuestTrackerButton-Secondary-Expand-Pressed", true)
	else
		normal:SetAtlas("UI-QuestTrackerButton-Secondary-Collapse", true)
		pushed:SetAtlas("UI-QuestTrackerButton-Secondary-Collapse-Pressed", true)
	end
end

local function SkinMinimizeButton(window, button)
	if not window or not button or button.__BlizzDamageMeterSkinSkinned then
		return
	end

	SetSize(button, 16, 16)
	AddPointOffset(button, 13, 0)
	if button.SetHighlightAtlas then
		button:SetHighlightAtlas("UI-QuestTrackerButton-Yellow-Highlight", "ADD")
	end

	UpdateMinimizeButton(window)
	if hooksecurefunc and window.SetMinimized then
		hooksecurefunc(window, "SetMinimized", UpdateMinimizeButton)
	end

	button.__BlizzDamageMeterSkinSkinned = true
end

local function SkinMinimizeContainer(window, container)
	if not container or container.__BlizzDamageMeterSkinSkinned then
		return
	end

	SkinBackgroundTexture(container.Background, 4, 0, -10, 0)
	SkinResizeButton(container.ResizeButton)

	local resizeButton = container.ResizeButton
	if resizeButton and container.Background then
		SetSize(resizeButton, 14, 14)
		SetSinglePoint(resizeButton, "BOTTOMRIGHT", container.Background, "BOTTOMRIGHT", -12, 2)
	end

	container.__BlizzDamageMeterSkinSkinned = true
end

local function SkinLocalPlayerEntry(window)
	local entry = window and window.LocalPlayerEntry
	if not entry then
		return
	end

	SkinStatusBar(entry)
	if entry.StatusBar and entry.StatusBar.Background then
		entry.StatusBar.Background:SetAlpha(1)
	end
end

local function SkinSessionWindow(window)
	if not window or window.__BlizzDamageMeterSkinSkinned then
		return
	end

	SkinHeader(window, window.Header)
	SkinMinimizeButton(window, window.MinimizeButton)
	SkinMinimizeContainer(window, window.MinimizeContainer)
	SkinDropdown(window.DamageMeterTypeDropdown, "type")
	SkinDropdown(window.SessionDropdown, "session")
	SkinDropdown(window.SettingsDropdown, "settings")
	SkinScrollBoxHost(window)
	SkinScrollBoxHost(window.SourceWindow)

	if window.SessionTimer then
		AddPointOffset(window.SessionTimer, -15, 0)
		window.SessionTimer:SetTextColor(colors.accent[1], colors.accent[2], colors.accent[3], 1)
	end

	if window.ShowLocalPlayerEntry and hooksecurefunc then
		hooksecurefunc(window, "ShowLocalPlayerEntry", SkinLocalPlayerEntry)
	end

	window.__BlizzDamageMeterSkinSkinned = true
end

local function SkinAllWindows()
	if not DamageMeter then
		return false
	end

	if DamageMeter.ForEachSessionWindow then
		DamageMeter:ForEachSessionWindow(SkinSessionWindow)
		return true
	end

	for index = 1, 10 do
		local window = _G["DamageMeterSessionWindow" .. index]
		if window then
			SkinSessionWindow(window)
		end
	end

	return true
end

local installed = false
local function InstallDamageMeterSkin()
	ApplyNativeBackgroundTransparency()

	if installed then
		SkinAllWindows()
		return
	end

	if not DamageMeter then
		return
	end

	installed = true
	if hooksecurefunc and DamageMeter.SetupSessionWindow then
		hooksecurefunc(DamageMeter, "SetupSessionWindow", function()
			SkinAllWindows()
		end)
	end

	SkinAllWindows()
end

SLASH_BLIZZDMETERSKIN1 = "/bdms"
SLASH_BLIZZDMETERSKIN2 = "/blizzdm"
SlashCmdList.BLIZZDMETERSKIN = function(message)
	local command = (message or ""):match("^%s*(.-)%s*$"):lower()
	if command == "refresh" or command == "" then
		InstallDamageMeterSkin()
		if ns.Print then
			ns.Print("Damage meter skin refreshed.")
		end
	end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:SetScript("OnEvent", function(_, event, loadedAddon)
	if event == "ADDON_LOADED" and loadedAddon ~= ns.addonName and loadedAddon ~= "Blizzard_DamageMeter" then
		return
	end

	InstallDamageMeterSkin()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, InstallDamageMeterSkin)
		C_Timer.After(0.1, InstallDamageMeterSkin)
		C_Timer.After(1, InstallDamageMeterSkin)
	end
end)

ns.InstallDamageMeterSkin = InstallDamageMeterSkin
