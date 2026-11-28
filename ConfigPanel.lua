local _, ns = ...

ns.defaults = {
    pinStyle = "mist",
    pinAlpha = 0.45,
    arrowEngine = "auto",
    autoAdvance = true,
    combatAutoCollapse = true,
    inputMode = "auto"
}

local function CreateOptionCheckbox(parent, anchor, offsetY, labelText, initialChecked, onClick)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, offsetY)
    check:SetChecked(initialChecked)

    local label = check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", check, "RIGHT", 6, 0)
    label:SetText(labelText)
    check.Label = label

    check:SetScript("OnClick", function(self)
        onClick(self:GetChecked())
    end)
    return check
end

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
    pinStyleBtn:SetSize(260, 26)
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

    local alphaLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    alphaLabel:SetPoint("TOPLEFT", pinStyleBtn, "BOTTOMLEFT", 0, -14)
    local function refreshAlphaLabel()
        local pct = math.floor(((QuestacularDB.pinAlpha or 0.45) * 100) + 0.5)
        alphaLabel:SetText("Map Pin Opacity: " .. pct .. "%")
    end
    refreshAlphaLabel()

    local alphaDown = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    alphaDown:SetSize(28, 22)
    alphaDown:SetPoint("LEFT", alphaLabel, "RIGHT", 12, 0)
    alphaDown:SetText("-")
    alphaDown:SetScript("OnClick", function()
        QuestacularDB.pinAlpha = math.max(0.15, (QuestacularDB.pinAlpha or 0.45) - 0.1)
        refreshAlphaLabel()
        if ns.UpdateMapPins then ns:UpdateMapPins() end
    end)

    local alphaUp = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    alphaUp:SetSize(28, 22)
    alphaUp:SetPoint("LEFT", alphaDown, "RIGHT", 6, 0)
    alphaUp:SetText("+")
    alphaUp:SetScript("OnClick", function()
        QuestacularDB.pinAlpha = math.min(1.0, (QuestacularDB.pinAlpha or 0.45) + 0.1)
        refreshAlphaLabel()
        if ns.UpdateMapPins then ns:UpdateMapPins() end
    end)

    local arrowBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    arrowBtn:SetSize(260, 26)
    arrowBtn:SetPoint("TOPLEFT", alphaLabel, "BOTTOMLEFT", 0, -14)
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

    local autoAdvCheck = CreateOptionCheckbox(
        panel, arrowBtn, -16,
        "Auto-advance waypoint when active step completes",
        QuestacularDB.autoAdvance,
        function(checked)
            QuestacularDB.autoAdvance = checked
        end
    )

    CreateOptionCheckbox(
        panel, autoAdvCheck, -8,
        "Auto-collapse lower tiers in combat",
        QuestacularDB.combatAutoCollapse,
        function(checked)
            QuestacularDB.combatAutoCollapse = checked
        end
    )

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
