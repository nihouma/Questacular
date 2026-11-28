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
    check:SetSize(22, 22)
    check:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, offsetY)
    check:SetChecked(initialChecked)

    local label = check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", check, "RIGHT", 8, 0)
    label:SetText(labelText)
    label:SetTextColor(0.90, 0.92, 0.96)
    check.Label = label

    check:SetScript("OnClick", function(self)
        onClick(self:GetChecked())
    end)
    return check
end

function ns:InitConfigPanel()
    local panel = CreateFrame("Frame", "QuestacularConfigPanel", UIParent)
    panel.name = "Questacular"

    local card = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    card:SetPoint("TOPLEFT", 14, -14)
    card:SetPoint("BOTTOMRIGHT", -14, 14)
    ns:ApplySlateBackdrop(card, 0.05, 0.06, 0.09, 0.92, 0.72, 0.56, 0.25, 0.55)

    local topBar = card:CreateTexture(nil, "ARTWORK")
    topBar:SetHeight(2)
    topBar:SetPoint("TOPLEFT", 1, -1)
    topBar:SetPoint("TOPRIGHT", -1, -1)
    topBar:SetColorTexture(0.95, 0.76, 0.22, 0.85)

    local title = card:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -16)
    title:SetText("|cffffd100Questacular|r  |cff8c96a8Options|r")

    local subtitle = card:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    subtitle:SetTextColor(0.70, 0.75, 0.82)
    subtitle:SetText("Configure map pins, directional arrow engine, and combat automation.")

    local styles = { "mist", "diffuse", "glow", "ring" }
    local styleLabels = {
        mist = "Pin Style: C — Sheer Mist / Fog",
        diffuse = "Pin Style: D — Diffuse Pin-Point",
        glow = "Pin Style: B — Soft Glow Halo",
        ring = "Pin Style: A — Thin Hollow Ring"
    }

    local pinStyleBtn = ns:CreateSlateButton(card, 270, 28, styleLabels[QuestacularDB.pinStyle] or styleLabels.mist, true)
    pinStyleBtn:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -18)
    pinStyleBtn:SetScript("OnClick", function(self)
        local cur = QuestacularDB.pinStyle
        local nextIdx = 1
        for i, s in ipairs(styles) do
            if s == cur then nextIdx = (i % #styles) + 1 end
        end
        QuestacularDB.pinStyle = styles[nextIdx]
        self:SetButtonText(styleLabels[QuestacularDB.pinStyle])
        if ns.UpdateMapPins then ns:UpdateMapPins() end
    end)

    local alphaLabel = card:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    alphaLabel:SetPoint("TOPLEFT", pinStyleBtn, "BOTTOMLEFT", 0, -16)
    local function refreshAlphaLabel()
        local pct = math.floor(((QuestacularDB.pinAlpha or 0.45) * 100) + 0.5)
        alphaLabel:SetText("Map Pin Opacity: |cffffd100" .. pct .. "%|r")
    end
    refreshAlphaLabel()

    local alphaDown = ns:CreateSlateButton(card, 30, 22, "-", false)
    alphaDown:SetPoint("LEFT", alphaLabel, "RIGHT", 14, 0)
    alphaDown:SetScript("OnClick", function()
        QuestacularDB.pinAlpha = math.max(0.15, (QuestacularDB.pinAlpha or 0.45) - 0.1)
        refreshAlphaLabel()
        if ns.UpdateMapPins then ns:UpdateMapPins() end
    end)

    local alphaUp = ns:CreateSlateButton(card, 30, 22, "+", false)
    alphaUp:SetPoint("LEFT", alphaDown, "RIGHT", 6, 0)
    alphaUp:SetScript("OnClick", function()
        QuestacularDB.pinAlpha = math.min(1.0, (QuestacularDB.pinAlpha or 0.45) + 0.1)
        refreshAlphaLabel()
        if ns.UpdateMapPins then ns:UpdateMapPins() end
    end)

    local arrowBtn = ns:CreateSlateButton(card, 270, 28, "", false)
    arrowBtn:SetPoint("TOPLEFT", alphaLabel, "BOTTOMLEFT", 0, -16)
    local function refreshArrowLabel()
        arrowBtn:SetButtonText(QuestacularDB.arrowEngine == "auto"
            and "Arrow Engine: Auto (TomTom + Built-In)"
            or "Arrow Engine: Built-In HUD Only")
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
        card, arrowBtn, -18,
        "Auto-advance waypoint when active step completes",
        QuestacularDB.autoAdvance,
        function(checked)
            QuestacularDB.autoAdvance = checked
        end
    )

    local combatCheck = CreateOptionCheckbox(
        card, autoAdvCheck, -10,
        "Auto-collapse lower tiers in combat",
        QuestacularDB.combatAutoCollapse,
        function(checked)
            QuestacularDB.combatAutoCollapse = checked
        end
    )

    local testBtn = ns:CreateSlateButton(card, 160, 26, "Refresh & Focus Arrow", true)
    testBtn:SetPoint("TOPLEFT", combatCheck, "BOTTOMLEFT", 0, -20)
    testBtn:SetScript("OnClick", function()
        ns:RefreshQuestTiers()
        ns:TriggerNextBestAction()
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        ns.settingsCategory = category
    end

    SLASH_QUESTACULAR1 = "/questacular"
    SLASH_QUESTACULAR2 = "/qs"
    SlashCmdList["QUESTACULAR"] = function(msg)
        local cmd = (msg or ""):lower():match("^%s*(.-)%s*$")
        if cmd == "toggle" or cmd == "show" then
            if ns.LauncherFrame then
                ns.LauncherFrame:SetShown(not ns.LauncherFrame:IsShown())
            end
            return
        elseif cmd == "refresh" then
            ns:RefreshQuestTiers()
            return
        end
        if ns.settingsCategory and Settings.OpenToCategory then
            Settings.OpenToCategory(ns.settingsCategory:GetID())
        end
    end
end
