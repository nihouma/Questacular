local _, ns = ...

local rowPool = {}

function ns:TriggerNextBestAction()
    for _, q in ipairs(self.state.primeQuests) do
        if not q.skipped and not q.isComplete then
            self:SetActiveWaypoint(q)
            return
        end
    end
    for _, q in ipairs(self.state.nearestObjectives) do
        if not q.skipped then
            self:SetActiveWaypoint(q)
            return
        end
    end
    for _, q in ipairs(self.state.nearestAvailable) do
        if not q.skipped then
            self:SetActiveWaypoint(q)
            return
        end
    end
end

function ns:InitLauncherFrame()
    local frame = CreateFrame("Frame", "QuestacularTrackerFrame", UIParent, "BackdropTemplate")
    frame:SetSize(330, 480)
    frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -36, -210)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    frame:SetBackdropBorderColor(0.45, 0.36, 0.24, 1)

    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", 12, -10)
    header:SetText("|cffffd100Questacular|r Quest Launcher")

    local padBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    padBtn:SetSize(72, 20)
    padBtn:SetPoint("TOPRIGHT", -10, -8)
    padBtn:SetText("Pad Focus")
    padBtn:SetScript("OnClick", function()
        ns:SetGamepadTrackerFocus(not ns.gamepad.focusActive)
    end)

    local nextBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    nextBtn:SetSize(136, 24)
    nextBtn:SetPoint("TOPLEFT", 10, -32)
    nextBtn:SetText("Next Best Action")
    nextBtn:SetScript("OnClick", function()
        ns:TriggerNextBestAction()
    end)

    local skipBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    skipBtn:SetSize(52, 24)
    skipBtn:SetPoint("LEFT", nextBtn, "RIGHT", 4, 0)
    skipBtn:SetText("Skip")
    skipBtn:SetScript("OnClick", function()
        if ns.state.activeQuest then
            ns.state.skippedIDs[ns.state.activeQuest.questID] = true
            ns:RefreshQuestTiers()
            ns:TriggerNextBestAction()
        end
    end)

    local profileBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    profileBtn:SetSize(64, 24)
    profileBtn:SetPoint("LEFT", skipBtn, "RIGHT", 4, 0)
    profileBtn:SetText("Solo")
    profileBtn:SetScript("OnClick", function(self)
        ns.state.currentProfileIndex = (ns.state.currentProfileIndex % #ns.state.profiles) + 1
        local pName = ns.state.profiles[ns.state.currentProfileIndex]
        self:SetText(pName:match("^(%S+)") or pName)
        ns:RefreshQuestTiers()
    end)

    local foldBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    foldBtn:SetSize(50, 24)
    foldBtn:SetPoint("LEFT", profileBtn, "RIGHT", 4, 0)
    foldBtn:SetText("Fold")
    foldBtn:SetScript("OnClick", function(self)
        local anyExpanded = not (ns.state.collapsedTiers.prime
            and ns.state.collapsedTiers.nearestObjectives
            and ns.state.collapsedTiers.nearestAvailable
            and ns.state.collapsedTiers.remaining)
        for k in pairs(ns.state.collapsedTiers) do
            ns.state.collapsedTiers[k] = anyExpanded
        end
        self:SetText(anyExpanded and "Open" or "Fold")
        ns:UpdateLauncherUI()
    end)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -64)
    scroll:SetPoint("BOTTOMRIGHT", -28, 10)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(290, 600)
    scroll:SetScrollChild(content)

    self.LauncherFrame = frame
    self.ScrollContent = content
end

function ns:UpdateLauncherUI()
    if not self.ScrollContent then return end
    for _, r in ipairs(rowPool) do r:Hide() end

    self.visibleFlatRows = {}
    local yOffset = -4
    local rowIdx = 0

    local tiers = {
        { key = "prime", title = "PRIME QUESTS", items = self.state.primeQuests },
        { key = "nearestObjectives", title = "5 NEAREST OBJECTIVES", items = self.state.nearestObjectives },
        { key = "nearestAvailable", title = "3 NEAREST AVAILABLE", items = self.state.nearestAvailable },
        { key = "remaining", title = "REMAINING TRACKED", items = self.state.remainingQuests }
    }

    for _, tier in ipairs(tiers) do
        rowIdx = rowIdx + 1
        local hdr = rowPool[rowIdx]
        if not hdr then
            hdr = CreateFrame("Button", nil, self.ScrollContent)
            hdr:SetSize(285, 20)
            hdr.Text = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            hdr.Text:SetPoint("LEFT", 4, 0)
            rowPool[rowIdx] = hdr
        end

        local collapsed = self.state.collapsedTiers[tier.key]
        hdr.Text:SetText(string.format("%s |cffffd100%s (%d)|r", collapsed and "[+]" or "[-]", tier.title, #tier.items))
        hdr:ClearAllPoints()
        hdr:SetPoint("TOPLEFT", 2, yOffset)
        hdr:SetScript("OnClick", function()
            ns.state.collapsedTiers[tier.key] = not ns.state.collapsedTiers[tier.key]
            ns:UpdateLauncherUI()
        end)
        hdr:Show()
        yOffset = yOffset - 22

        if not collapsed then
            for _, q in ipairs(tier.items) do
                table.insert(self.visibleFlatRows, q)
                local flatPos = #self.visibleFlatRows
                rowIdx = rowIdx + 1
                local row = rowPool[rowIdx]
                if not row then
                    row = CreateFrame("Button", nil, self.ScrollContent, "BackdropTemplate")
                    row:SetSize(285, 36)
                    row:SetBackdrop({
                        bgFile = "Interface\\Buttons\\WHITE8X8",
                        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                        edgeSize = 8
                    })
                    row.Arrow = row:CreateTexture(nil, "ARTWORK")
                    row.Arrow:SetSize(14, 14)
                    row.Arrow:SetPoint("TOPLEFT", 8, -4)
                    row.Arrow:SetTexture("Interface\\MINIMAP\\MiniMap-QuestArrow")

                    row.Dist = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.Dist:SetPoint("BOTTOMLEFT", 4, 4)

                    row.Title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    row.Title:SetPoint("TOPLEFT", 36, -4)
                    row.Title:SetPoint("RIGHT", -6, 0)
                    row.Title:SetJustifyH("LEFT")

                    row.Obj = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.Obj:SetPoint("BOTTOMLEFT", 36, 4)
                    row.Obj:SetPoint("RIGHT", -6, 0)
                    row.Obj:SetJustifyH("LEFT")

                    rowPool[rowIdx] = row
                end

                local isActive = self.state.activeQuest and (self.state.activeQuest.questID == q.questID)
                local isPadSel = self.gamepad.focusActive and (self.gamepad.selectedIndex == flatPos)

                row:SetBackdropColor(isActive and 0.22 or 0.08, isActive and 0.17 or 0.07, 0.05, q.skipped and 0.45 or 0.9)
                if isPadSel or isActive then
                    row:SetBackdropBorderColor(1.0, 0.82, 0.0, 1)
                else
                    row:SetBackdropBorderColor(0.35, 0.28, 0.18, 0.9)
                end

                local facing = GetPlayerFacing() or 0
                row.Arrow:SetRotation((q.angle or 0) - facing)
                row.Dist:SetText((q.yards < 9999) and (q.yards .. "y") or "--")
                row.Title:SetText(q.title)
                row.Obj:SetText(q.objective)

                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", 2, yOffset)
                row:SetScript("OnClick", function(_, button)
                    if button == "RightButton" then
                        ns.state.primeIDs[q.questID] = not ns.state.primeIDs[q.questID]
                        ns:RefreshQuestTiers()
                    else
                        ns:SetActiveWaypoint(q)
                    end
                end)
                row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                row:Show()
                yOffset = yOffset - 39
            end
        end
    end
end
