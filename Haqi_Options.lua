local _, ns = ...

local state = ns.state
local RELOAD_HELP_DIALOG = "HAQI_MANUAL_RELOAD_HELP"

local function ShowReloadHelp()
	if StaticPopupDialogs then
		if not StaticPopupDialogs[RELOAD_HELP_DIALOG] then
			StaticPopupDialogs[RELOAD_HELP_DIALOG] = {
				text = "Blizzard blocks addons from reloading the UI directly here. Please type /reload.",
				button1 = OKAY,
				timeout = 0,
				whileDead = true,
				hideOnEscape = true,
				preferredIndex = STATICPOPUP_NUMDIALOGS,
			}
		end

		StaticPopup_Show(RELOAD_HELP_DIALOG)
		return
	end

	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Haqi:|r Blizzard blocks direct UI reloads here. Please type /reload.")
end

local function GetSkinDescription(skin)
	if skin and skin.description ~= "" then
		return skin.description
	end

	return "No description provided."
end

local function SetDropdownText(dropdown, text)
	if not dropdown then
		return
	end

	if dropdown.OverrideText then
		dropdown:OverrideText(text)
	elseif dropdown.SetDefaultText then
		dropdown:SetDefaultText(text)
	end
end

local function RefreshOptionsPanel()
	local panel = state.optionsPanel
	if not panel then
		return
	end

	local activeSkinID = ns.GetResolvedSkinID()
	local requestedSkinID = ns.GetRequestedSkinID()
	local activeSkin = ns.skins[activeSkinID]

	panel.currentValue:SetText(activeSkin and activeSkin.name or activeSkinID)

	if requestedSkinID ~= activeSkinID then
		panel.statusText:SetText("Saved profile is unavailable. Falling back until that skin is registered.")
		panel.statusText:SetTextColor(1, 0.82, 0.3, 1)
	else
		panel.statusText:SetText("Switches apply immediately to any open Blizzard damage meter windows. Use Reload UI below if you want a full interface rebuild.")
		panel.statusText:SetTextColor(0.8, 0.82, 0.88, 1)
	end

	if panel.skinDropdown then
		SetDropdownText(panel.skinDropdown, activeSkin and activeSkin.name or activeSkinID)
	end

	if panel.selectedDescription then
		panel.selectedDescription:SetText(GetSkinDescription(activeSkin))
	end
end

local function InitializeOptionsPanel()
	if state.optionsInitialized then
		RefreshOptionsPanel()
		return
	end

	state.optionsInitialized = true

	local panel = CreateFrame("Frame", ns.addonName .. "OptionsPanel")
	panel.name = ns.addonTitle
	state.optionsPanel = panel

	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText(ns.addonTitle)

	local description = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	description:SetWidth(620)
	description:SetJustifyH("LEFT")
	description:SetText("Choose which visual profile this addon applies to the Blizzard damage meter. Other addons can register extra profiles through HaqiAPI.RegisterSkin().")

	local currentLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	currentLabel:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -18)
	currentLabel:SetText("Active profile:")

	local currentValue = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	currentValue:SetPoint("LEFT", currentLabel, "RIGHT", 8, 0)
	panel.currentValue = currentValue

	local statusText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	statusText:SetPoint("TOPLEFT", currentLabel, "BOTTOMLEFT", 0, -8)
	statusText:SetWidth(620)
	statusText:SetJustifyH("LEFT")
	panel.statusText = statusText

	local dropdownLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	dropdownLabel:SetPoint("TOPLEFT", statusText, "BOTTOMLEFT", 0, -18)
	dropdownLabel:SetText("Profile:")

	local skinDropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
	skinDropdown:SetPoint("TOPLEFT", dropdownLabel, "BOTTOMLEFT", 0, -8)
	skinDropdown:SetSize(240, 28)
	skinDropdown:SetupMenu(function(_, rootDescription)
		for _, skinID in ipairs(ns.orderedSkinIds) do
			local skin = ns.skins[skinID]
			rootDescription:CreateRadio(
				skin.name,
				function(candidateSkinID)
					return candidateSkinID == ns.GetResolvedSkinID()
				end,
				function(selectedSkinID)
					ns.SetActiveSkin(selectedSkinID)
					local selectedSkin = ns.skins[selectedSkinID]
					SetDropdownText(skinDropdown, selectedSkin and selectedSkin.name or selectedSkinID)
				end,
				skinID
			)
		end
	end)
	panel.skinDropdown = skinDropdown

	local selectedDescription = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	selectedDescription:SetPoint("TOPLEFT", skinDropdown, "BOTTOMLEFT", 16, -2)
	selectedDescription:SetWidth(560)
	selectedDescription:SetJustifyH("LEFT")
	selectedDescription:SetJustifyV("TOP")
	panel.selectedDescription = selectedDescription

	local reloadButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	reloadButton:SetSize(120, 24)
	reloadButton:SetPoint("TOPLEFT", selectedDescription, "BOTTOMLEFT", 0, -20)
	reloadButton:SetText("Reload UI")
	reloadButton:SetScript("OnClick", ShowReloadHelp)
	panel.reloadButton = reloadButton

	panel:SetScript("OnShow", RefreshOptionsPanel)

	if Settings and Settings.RegisterCanvasLayoutCategory then
		local category = Settings.RegisterCanvasLayoutCategory(panel, ns.addonTitle)
		Settings.RegisterAddOnCategory(category)
		state.settingsCategory = category
	else
		InterfaceOptions_AddCategory(panel)
		state.settingsCategory = panel
	end

	RefreshOptionsPanel()
end

ns.RefreshOptionsPanel = RefreshOptionsPanel
ns.InitializeOptionsPanel = InitializeOptionsPanel
