local _, ns = ...

ns.defaults = {
    pinStyle = "mist",
    pinAlpha = 0.45,
    arrowEngine = "auto",
    autoAdvance = true,
    combatAutoCollapse = true,
    inputMode = "auto"
}

function ns:InitConfigPanel()
    local panel = CreateFrame("Frame", "QuestacularConfigPanel", UIParent)
    panel.name = "Questacular"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffffd100Questacular|r — Quest Tracker & Launcher Options")

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    subtitle:SetText("Customize map pin opacity/style, directional arrow engine, and smart automation.")

    local pinStyleBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    pinStyleBtn:SetSize(240, 26)
    pinStyleBtn:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -20)

    local styles = { "mist", "diffuse", "glow", "ring" }
    local styleLabels = {
        mist = "Map Pin Style: C (Sheer Mist / Fog)",
        diffuse = "Map Pin Style: D (Diffuse Pin-Point)",
        glow = "Map Pin Style: B (Soft Glow Halo)",
        ring = "Map Pin Style: A (Thin Hollow Ring)"
    }
    pinStyleBtn:SetText(styleLabels[QuestacularDB.pinStyle] or styleLabels.mist)
    pinStyleBtn:SetScript("OnClick", function(self)
        local cur = QuestacularDB.pinStyle
        local nextIdx = 1
        for i, s in ipairs(styles) do
            if s == cur then nextIdx = (i % #styles) + 1 end
        end
        QuestacularDB.pinStyle = styles[nextIdx]
        self:SetText(styleLabels[QuestacularDB.pinStyle])
        if ns.UpdateMapPins then ns:UpdateMapPins() end
    end)

    local arrowBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    arrowBtn:SetSize(240, 26)
    arrowBtn:SetPoint("TOPLEFT", pinStyleBtn, "BOTTOMLEFT", 0, -12)
    local function refreshArrowLabel()
        arrowBtn:SetText(QuestacularDB.arrowEngine == "auto"
            and "Arrow Engine: Auto (TomTom + Fallback)"
            or "Arrow Engine: Built-In Fallback Only")
    end
    refreshArrowLabel()
    arrowBtn:SetScript("OnClick", function()
        QuestacularDB.arrowEngine = (QuestacularDB.arrowEngine == "auto") and "builtin" or "auto"
        refreshArrowLabel()
        if ns.state.activeQuest then
            ns:SetActiveWaypoint(ns.state.activeQuest)
        end
    end)

    local autoAdvCheck = CreateFrame("CheckButton", nil, panel, "InterfaceOptionsCheckButtonTemplate")
    autoAdvCheck:SetPoint("TOPLEFT", arrowBtn, "BOTTOMLEFT", 0, -16)
    autoAdvCheck.Text:SetText("Auto-advance waypoint when active step completes")
    autoAdvCheck:SetChecked(QuestacularDB.autoAdvance)
    autoAdvCheck:SetScript("OnClick", function(self)
        QuestacularDB.autoAdvance = self:GetChecked()
    end)

    local combatCheck = CreateFrame("CheckButton", nil, panel, "InterfaceOptionsCheckButtonTemplate")
    combatCheck:SetPoint("TOPLEFT", autoAdvCheck, "BOTTOMLEFT", 0, -8)
    combatCheck.Text:SetText("Auto-collapse lower tiers in combat")
    combatCheck:SetChecked(QuestacularDB.combatAutoCollapse)
    combatCheck:SetScript("OnClick", function(self)
        QuestacularDB.combatAutoCollapse = self:GetChecked()
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        ns.settingsCategory = category
    end

    SLASH_QUESTACULAR1 = "/questacular"
    SLASH_QUESTACULAR2 = "/qs"
    SlashCmdList["QUESTACULAR"] = function()
        if ns.settingsCategory and Settings.OpenToCategory then
            Settings.OpenToCategory(ns.settingsCategory:GetID())
        end
    end
end
