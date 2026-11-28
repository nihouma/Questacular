local _, ns = ...

local activeTomTomUID = nil

function ns:InitTomTomBridge()
    local fb = CreateFrame("Frame", "QuestacularFallbackArrow", UIParent, "BackdropTemplate")
    fb:SetSize(58, 58)
    fb:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
    fb:SetMovable(true)
    fb:EnableMouse(true)
    fb:RegisterForDrag("LeftButton")
    fb:SetScript("OnDragStart", fb.StartMoving)
    fb:SetScript("OnDragStop", fb.StopMovingOrSizing)
    fb:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    fb:Hide()

    fb.Tex = fb:CreateTexture(nil, "ARTWORK")
    fb.Tex:SetSize(34, 34)
    fb.Tex:SetPoint("CENTER", 0, 4)
    fb.Tex:SetTexture("Interface\\MINIMAP\\MiniMap-QuestArrow")

    fb.DistText = fb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fb.DistText:SetPoint("BOTTOM", 0, 4)
    fb.DistText:SetText("0 yds")

    local plate = CreateFrame("Frame", "QuestacularSubtextPlate", UIParent, "BackdropTemplate")
    plate:SetSize(270, 52)
    plate:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    plate:SetBackdropBorderColor(0.78, 0.59, 0.24, 1)
    plate:Hide()

    plate.Header = plate:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    plate.Header:SetPoint("TOPLEFT", 10, -7)
    plate.Header:SetText("|cffffd100AREA OBJECTIVE|r")

    plate.Text = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plate.Text:SetPoint("TOPLEFT", plate.Header, "BOTTOMLEFT", 0, -3)
    plate.Text:SetPoint("RIGHT", -10, 0)
    plate.Text:SetJustifyH("LEFT")
    plate.Text:SetWordWrap(true)

    local elapsedAccum = 0
    plate:SetScript("OnUpdate", function(_, elapsed)
        elapsedAccum = elapsedAccum + elapsed
        if elapsedAccum < 0.05 then return end
        elapsedAccum = 0

        local q = ns.state.activeQuest
        if not q then return end
        local yards, targetAngle = ns:GetDistanceAndAngleToCoords(q.mapID, q.x, q.y)

        if fb:IsShown() then
            local facing = GetPlayerFacing() or 0
            fb.Tex:SetRotation(targetAngle - facing)
            fb.DistText:SetText(yards <= 30 and "|cffffd100IN AREA|r" or (yards .. " yds"))
        end

        if yards <= 30 then
            plate.Header:SetText("|cffffd100★ ARRIVED — DO THIS NOW|r")
            plate:SetBackdropBorderColor(1.0, 0.82, 0.0, 1)
        else
            plate.Header:SetText("|cffc9973eEN ROUTE (" .. yards .. " yds)|r")
            plate:SetBackdropBorderColor(0.45, 0.36, 0.24, 1)
        end
    end)

    self.FallbackArrow = fb
    self.SubtextPlate = plate
end

function ns:SetActiveWaypoint(quest)
    if not quest then return end
    self.state.activeQuest = quest
    self.SubtextPlate.Text:SetText(quest.areaInstruction or quest.objective)

    local useTomTom = (QuestacularDB.arrowEngine == "auto")
        and C_AddOns.IsAddOnLoaded("TomTom")
        and TomTom and TomTom.AddWaypoint

    if useTomTom then
        self.FallbackArrow:Hide()
        if activeTomTomUID and TomTom.RemoveWaypoint then
            TomTom:RemoveWaypoint(activeTomTomUID)
        end
        activeTomTomUID = TomTom:AddWaypoint(quest.mapID, quest.x, quest.y, {
            title = quest.title,
            persistent = false,
            minimap = false,
            world = false,
            crazy = true
        })
        if TomTomCrazyArrow then
            self.SubtextPlate:ClearAllPoints()
            self.SubtextPlate:SetPoint("TOP", TomTomCrazyArrow, "BOTTOM", 0, -6)
            self.SubtextPlate:Show()
        else
            self.FallbackArrow:Show()
            self.SubtextPlate:ClearAllPoints()
            self.SubtextPlate:SetPoint("TOP", self.FallbackArrow, "BOTTOM", 0, -6)
            self.SubtextPlate:Show()
        end
    else
        self.FallbackArrow:Show()
        self.SubtextPlate:ClearAllPoints()
        self.SubtextPlate:SetPoint("TOP", self.FallbackArrow, "BOTTOM", 0, -6)
        self.SubtextPlate:Show()
    end

    if self.UpdateLauncherUI then self:UpdateLauncherUI() end
    if self.UpdateMapPins then self:UpdateMapPins() end
end
