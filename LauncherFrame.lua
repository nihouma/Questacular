local _, ns = ...

local rowPool = {}
local visibleRowWidgets = {}

local TIER_COLORS = {
    prime             = { 1.00, 0.82, 0.18 },
    nearestObjectives = { 0.92, 0.72, 0.28 },
    nearestAvailable  = { 0.30, 0.85, 0.65 },
    remaining         = { 0.62, 0.68, 0.78 }
}

function ns:TriggerNextBestAction()
    local tiers = { self.state.primeQuests, self.state.nearestObjectives, self.state.nearestAvailable, self.state.remainingQuests }
    for _, list in ipairs(tiers) do
        for _, q in ipairs(list) do
            if not q.skipped then
                self:SetActiveWaypoint(q)
                return
            end
        end
    end
    if self.ClearActiveWaypoint then
        self:ClearActiveWaypoint()
    end
end

function ns:InitLauncherFrame()
    local frame = CreateFrame("Frame", "QuestacularTrackerFrame", UIParent, "BackdropTemplate")
    frame:SetSize(344, 496)
    frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -36, -200)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ns:ApplySlateBackdrop(frame, 0.04, 0.05, 0.08, 0.90, 0.72, 0.56, 0.25, 0.55)

    -- Top gold hairline accent
    local topAccent = frame:CreateTexture(nil, "ARTWORK")
    topAccent:SetHeight(2)
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetColorTexture(0.95, 0.76, 0.22, 0.90)

    -- Header band
    local headerBg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    headerBg:SetHeight(68)
    headerBg:SetPoint("TOPLEFT", 1, -3)
    headerBg:SetPoint("TOPRIGHT", -1, -3)
    headerBg:SetColorTexture(0.08, 0.10, 0.15, 0.95)

    local brandIcon = frame:CreateTexture(nil, "ARTWORK")
    brandIcon:SetSize(16, 16)
    brandIcon:SetPoint("TOPLEFT", 10, -10)
    brandIcon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")

    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("LEFT", brandIcon, "RIGHT", 6, 0)
    header:SetText("|cffffd100Questacular|r")

    local subCount = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subCount:SetPoint("LEFT", header, "RIGHT", 6, 0)
    subCount:SetTextColor(0.58, 0.64, 0.74)
    subCount:SetText("0 tracked")
    self.TrackerCountText = subCount

    local cfgBtn = ns:CreateSlateButton(frame, 44, 19, "Opts", false)
    cfgBtn:SetPoint("TOPRIGHT", -8, -8)
    cfgBtn:SetScript("OnClick", function()
        if ns.settingsCategory and Settings and Settings.OpenToCategory then
            Settings.OpenToCategory(ns.settingsCategory:GetID())
        end
    end)

    local padBtn = ns:CreateSlateButton(frame, 46, 19, "Pad", false)
    padBtn:SetPoint("RIGHT", cfgBtn, "LEFT", -4, 0)
    padBtn:SetScript("OnClick", function()
        ns:SetGamepadTrackerFocus(not ns.gamepad.focusActive)
    end)
    self.PadFocusBtn = padBtn

    local foldBtn = ns:CreateSlateButton(frame, 44, 19, "Fold", false)
    foldBtn:SetPoint("RIGHT", padBtn, "LEFT", -4, 0)
    foldBtn:SetScript("OnClick", function(self)
        local anyExpanded = not (ns.state.collapsedTiers.prime
            and ns.state.collapsedTiers.nearestObjectives
            and ns.state.collapsedTiers.nearestAvailable
            and ns.state.collapsedTiers.remaining)
        for k in pairs(ns.state.collapsedTiers) do
            ns.state.collapsedTiers[k] = anyExpanded
        end
        self:SetButtonText(anyExpanded and "Open" or "Fold")
        ns:UpdateLauncherUI()
    end)

    -- Action toolbar
    local nextBtn = ns:CreateSlateButton(frame, 178, 24, "Next Best Action", true)
    nextBtn:SetPoint("TOPLEFT", 10, -35)
    nextBtn:SetScript("OnClick", function()
        ns:TriggerNextBestAction()
    end)

    local skipBtn = ns:CreateSlateButton(frame, 64, 24, "Skip", false)
    skipBtn:SetPoint("LEFT", nextBtn, "RIGHT", 6, 0)
    skipBtn:SetScript("OnClick", function()
        if ns.state.activeQuest then
            ns.state.skippedIDs[ns.state.activeQuest.questID] = true
            ns:RefreshQuestTiers()
            ns:TriggerNextBestAction()
        end
    end)

    local profileBtn = ns:CreateSlateButton(frame, 70, 24, "Solo", false)
    profileBtn:SetPoint("LEFT", skipBtn, "RIGHT", 6, 0)
    profileBtn:SetScript("OnClick", function(self)
        ns.state.currentProfileIndex = (ns.state.currentProfileIndex % #ns.state.profiles) + 1
        local pName = ns.state.profiles[ns.state.currentProfileIndex]
        self:SetButtonText(pName:match("^(%S+)") or pName)
        ns:RefreshQuestTiers()
    end)

    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", 1, -70)
    divider:SetPoint("TOPRIGHT", -1, -70)
    divider:SetColorTexture(0.72, 0.56, 0.25, 0.35)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -76)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(304, 100)
    scroll:SetScrollChild(content)

    local emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    emptyText:SetPoint("TOP", content, "TOP", 0, -28)
    emptyText:SetWidth(276)
    emptyText:SetTextColor(0.62, 0.68, 0.78)
    emptyText:SetText("No active quests found in your Quest Log.\nAccept a quest or click Refresh in /qs.")
    emptyText:Hide()

    -- Real-time arrow rotation for visible quest rows
    local arrowAccum = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        arrowAccum = arrowAccum + elapsed
        if arrowAccum < 0.06 then return end
        arrowAccum = 0
        local facing = GetPlayerFacing() or 0
        for _, item in ipairs(visibleRowWidgets) do
            if item.row:IsShown() and item.quest.hasCoords then
                local yards, angle = ns:GetDistanceAndAngleToCoords(item.quest.mapID, item.quest.x, item.quest.y)
                item.row.Arrow:SetRotation(angle - facing)
                if yards <= 30 then
                    item.row.Dist:SetText("|cffffd100HERE|r")
                elseif yards < 9999 then
                    item.row.Dist:SetText(yards .. "y")
                else
                    item.row.Dist:SetText("--")
                end
            end
        end
    end)

    self.LauncherFrame = frame
    self.ScrollContent = content
    self.EmptyText = emptyText
end

function ns:UpdateLauncherUI()
    if not self.ScrollContent then return end
    for _, r in ipairs(rowPool) do r:Hide() end
    wipe(visibleRowWidgets)

    self.visibleFlatRows = {}
    local yOffset = -4
    local rowIdx = 0

    local totalQuests = #self.state.primeQuests
        + #self.state.nearestObjectives
        + #self.state.nearestAvailable
        + #self.state.remainingQuests

    if self.TrackerCountText then
        self.TrackerCountText:SetText(totalQuests .. " active")
    end

    if totalQuests == 0 then
        if self.EmptyText then self.EmptyText:Show() end
        self.ScrollContent:SetHeight(120)
        return
    elseif self.EmptyText then
        self.EmptyText:Hide()
    end

    local tiers = {
        { key = "prime", title = "PRIME QUESTS", items = self.state.primeQuests },
        { key = "nearestObjectives", title = "NEAREST OBJECTIVES", items = self.state.nearestObjectives },
        { key = "nearestAvailable", title = "NEAREST AVAILABLE", items = self.state.nearestAvailable },
        { key = "remaining", title = "REMAINING TRACKED", items = self.state.remainingQuests }
    }

    for _, tier in ipairs(tiers) do
        local tc = TIER_COLORS[tier.key]
        rowIdx = rowIdx + 1
        local hdr = rowPool[rowIdx]
        if not hdr or not hdr._isHeader then
            hdr = CreateFrame("Button", nil, self.ScrollContent, "BackdropTemplate")
            hdr._isHeader = true
            hdr:SetSize(300, 22)
            ns:ApplySlateBackdrop(hdr, 0.08, 0.10, 0.15, 0.92, 0.22, 0.26, 0.34, 0.65)
            hdr.Chevron = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            hdr.Chevron:SetPoint("LEFT", 7, 0)
            hdr.Text = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            hdr.Text:SetPoint("LEFT", 20, 0)
            hdr.Count = hdr:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            hdr.Count:SetPoint("RIGHT", -8, 0)
            rowPool[rowIdx] = hdr
        end

        local collapsed = self.state.collapsedTiers[tier.key]
        hdr.Chevron:SetText(collapsed and "+" or "–")
        hdr.Chevron:SetTextColor(tc[1], tc[2], tc[3])
        hdr.Text:SetText(tier.title)
        hdr.Text:SetTextColor(tc[1], tc[2], tc[3])
        hdr.Count:SetText(#tier.items)
        hdr.Count:SetTextColor(0.66, 0.72, 0.82)
        hdr:ClearAllPoints()
        hdr:SetPoint("TOPLEFT", 2, yOffset)
        hdr:SetScript("OnClick", function()
            ns.state.collapsedTiers[tier.key] = not ns.state.collapsedTiers[tier.key]
            ns:UpdateLauncherUI()
        end)
        hdr:Show()
        yOffset = yOffset - 25

        if not collapsed then
            for _, q in ipairs(tier.items) do
                table.insert(self.visibleFlatRows, q)
                local flatPos = #self.visibleFlatRows
                rowIdx = rowIdx + 1
                local row = rowPool[rowIdx]
                if not row or row._isHeader then
                    row = CreateFrame("Button", nil, self.ScrollContent, "BackdropTemplate")
                    row._isHeader = false
                    row:SetSize(300, 42)
                    ns:ApplySlateBackdrop(row, 0.07, 0.09, 0.13, 0.88, 0.20, 0.24, 0.32, 0.70)

                    row.Stripe = row:CreateTexture(nil, "ARTWORK")
                    row.Stripe:SetWidth(3)
                    row.Stripe:SetPoint("TOPLEFT", 1, -1)
                    row.Stripe:SetPoint("BOTTOMLEFT", 1, 1)

                    row.Dial = row:CreateTexture(nil, "BACKGROUND", nil, 2)
                    row.Dial:SetSize(28, 32)
                    row.Dial:SetPoint("LEFT", 8, 0)
                    row.Dial:SetColorTexture(0.04, 0.05, 0.08, 0.75)

                    row.Arrow = row:CreateTexture(nil, "ARTWORK")
                    row.Arrow:SetSize(14, 14)
                    row.Arrow:SetPoint("TOP", row.Dial, "TOP", 0, -2)
                    row.Arrow:SetTexture("Interface\\MINIMAP\\MiniMap-QuestArrow")

                    row.Dist = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.Dist:SetPoint("BOTTOM", row.Dial, "BOTTOM", 0, 2)

                    row.Title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    row.Title:SetPoint("TOPLEFT", 42, -5)
                    row.Title:SetPoint("RIGHT", -8, 0)
                    row.Title:SetJustifyH("LEFT")
                    row.Title:SetWordWrap(false)

                    row.Obj = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.Obj:SetPoint("TOPLEFT", row.Title, "BOTTOMLEFT", 0, -3)
                    row.Obj:SetPoint("RIGHT", -8, 0)
                    row.Obj:SetJustifyH("LEFT")
                    row.Obj:SetWordWrap(false)

                    row.ProgBg = row:CreateTexture(nil, "BACKGROUND", nil, 2)
                    row.ProgBg:SetHeight(2)
                    row.ProgBg:SetPoint("BOTTOMLEFT", 42, 3)
                    row.ProgBg:SetPoint("BOTTOMRIGHT", -8, 3)
                    row.ProgBg:SetColorTexture(0.14, 0.17, 0.23, 0.9)

                    row.ProgFill = row:CreateTexture(nil, "ARTWORK")
                    row.ProgFill:SetHeight(2)
                    row.ProgFill:SetPoint("BOTTOMLEFT", 42, 3)
                    row.ProgFill:SetColorTexture(0.95, 0.76, 0.22, 0.95)

                    rowPool[rowIdx] = row
                end

                local isActive = self.state.activeQuest and (self.state.activeQuest.questID == q.questID)
                local isPadSel = self.gamepad.focusActive and (self.gamepad.selectedIndex == flatPos)

                local bgAlpha = q.skipped and 0.45 or 0.90
                if isActive then
                    row:SetBackdropColor(0.16, 0.13, 0.06, bgAlpha)
                    row:SetBackdropBorderColor(1.0, 0.82, 0.20, 0.95)
                    row.Stripe:SetColorTexture(1.0, 0.82, 0.18, 1.0)
                elseif isPadSel then
                    row:SetBackdropColor(0.11, 0.14, 0.20, bgAlpha)
                    row:SetBackdropBorderColor(0.85, 0.72, 0.30, 0.95)
                    row.Stripe:SetColorTexture(0.85, 0.72, 0.30, 0.9)
                else
                    row:SetBackdropColor(0.07, 0.09, 0.13, bgAlpha)
                    row:SetBackdropBorderColor(0.20, 0.24, 0.32, 0.70)
                    if q.isComplete then
                        row.Stripe:SetColorTexture(0.28, 0.85, 0.52, 0.9)
                    elseif q.isAvailablePickup then
                        row.Stripe:SetColorTexture(0.30, 0.85, 0.65, 0.9)
                    else
                        row.Stripe:SetColorTexture(0.34, 0.40, 0.52, 0.7)
                    end
                end

                if q.hasCoords then
                    local facing = GetPlayerFacing() or 0
                    row.Arrow:SetRotation((q.angle or 0) - facing)
                    row.Arrow:SetVertexColor(isActive and 1.0 or 0.85, isActive and 0.84 or 0.88, isActive and 0.25 or 0.95, 1.0)
                    row.Dist:SetText((q.yards <= 30) and "|cffffd100HERE|r" or ((q.yards < 9999) and (q.yards .. "y") or "--"))
                else
                    row.Arrow:SetRotation(0)
                    row.Arrow:SetVertexColor(0.45, 0.50, 0.60, 0.65)
                    row.Dist:SetText((q.yards < 9999) and (q.yards .. "y") or "|cff6d7686--|r")
                end

                local prefix = self.state.primeIDs[q.questID] and "|cffffd100★ |r" or ""
                local suffix = q.isComplete and " |cff48d984[Turn-In]|r" or (q.skipped and " |cff7b8394[Skipped]|r" or "")
                row.Title:SetText(prefix .. (q.title or "") .. suffix)
                row.Title:SetTextColor(isActive and 1.0 or 0.95, isActive and 0.86 or 0.96, isActive and 0.35 or 0.98)

                row.Obj:SetText(q.objective or "")
                row.Obj:SetTextColor(q.isComplete and 0.45 or 0.72, q.isComplete and 0.88 or 0.77, q.isComplete and 0.62 or 0.85)

                if q.progressRatio then
                    row.ProgBg:Show()
                    row.ProgFill:Show()
                    row.ProgFill:SetWidth(math.max(2, 250 * q.progressRatio))
                    if q.isComplete then
                        row.ProgFill:SetColorTexture(0.28, 0.85, 0.52, 0.95)
                    else
                        row.ProgFill:SetColorTexture(0.95, 0.76, 0.22, 0.95)
                    end
                else
                    row.ProgBg:Hide()
                    row.ProgFill:Hide()
                end

                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", 2, yOffset)
                row:SetScript("OnClick", function(_, button)
                    if IsShiftKeyDown() then
                        ns.state.skippedIDs[q.questID] = not ns.state.skippedIDs[q.questID]
                        ns:RefreshQuestTiers()
                    elseif button == "RightButton" then
                        ns.state.primeIDs[q.questID] = not ns.state.primeIDs[q.questID]
                        ns:RefreshQuestTiers()
                    else
                        ns:SetActiveWaypoint(q)
                    end
                end)
                row:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                    GameTooltip:AddLine(q.title or "Quest", 1.0, 0.82, 0.18)
                    if q.objectives and #q.objectives > 0 then
                        for _, o in ipairs(q.objectives) do
                            if o.text then
                                GameTooltip:AddLine("• " .. o.text, o.finished and 0.35 or 0.90, o.finished and 0.88 or 0.92, o.finished and 0.55 or 0.96, true)
                            end
                        end
                    else
                        GameTooltip:AddLine(q.objective or "", 0.90, 0.92, 0.96, true)
                    end
                    if q.notes and #q.notes > 0 then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine("TipsDB Notes:", 0.85, 0.70, 0.28)
                        for _, note in ipairs(q.notes) do
                            GameTooltip:AddLine("  " .. note, 0.72, 0.77, 0.84, true)
                        end
                    end
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Left-Click: Track & Arrow  |  Right-Click: Pin Prime  |  Shift-Click: Skip", 0.55, 0.62, 0.72, true)
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function()
                    GameTooltip:Hide()
                end)
                row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                row:Show()

                table.insert(visibleRowWidgets, { row = row, quest = q })
                yOffset = yOffset - 45
            end
        end
    end

    self.ScrollContent:SetHeight(math.max(120, -yOffset + 8))
end
