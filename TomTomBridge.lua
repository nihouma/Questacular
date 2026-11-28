local _, ns = ...

local activeTomTomUID = nil

function ns:InitTomTomBridge()
    local fb = CreateFrame("Frame", "QuestacularFallbackArrow", UIParent, "BackdropTemplate")
    fb:SetSize(72, 74)
    fb:SetPoint("CENTER", UIParent, "CENTER", 0, 155)
    fb:SetMovable(true)
    fb:EnableMouse(true)
    fb:RegisterForDrag("LeftButton")
    fb:SetScript("OnDragStart", fb.StartMoving)
    fb:SetScript("OnDragStop", fb.StopMovingOrSizing)
    ns:ApplySlateBackdrop(fb, 0.05, 0.06, 0.09, 0.92, 0.80, 0.62, 0.25, 0.85)
    fb:Hide()

    fb.TopLine = fb:CreateTexture(nil, "ARTWORK")
    fb.TopLine:SetHeight(2)
    fb.TopLine:SetPoint("TOPLEFT", 1, -1)
    fb.TopLine:SetPoint("TOPRIGHT", -1, -1)
    fb.TopLine:SetColorTexture(0.98, 0.78, 0.22, 0.9)

    fb.Halo = fb:CreateTexture(nil, "BACKGROUND")
    fb.Halo:SetSize(46, 46)
    fb.Halo:SetPoint("CENTER", 0, 6)
    fb.Halo:SetTexture("Interface\\COMMON\\Indicator-Yellow")
    fb.Halo:SetVertexColor(0.85, 0.68, 0.22, 0.22)

    fb.Tex = fb:CreateTexture(nil, "ARTWORK")
    fb.Tex:SetSize(34, 34)
    fb.Tex:SetPoint("CENTER", 0, 6)
    fb.Tex:SetTexture("Interface\\MINIMAP\\MiniMap-QuestArrow")
    fb.Tex:SetVertexColor(1.0, 0.84, 0.28, 1.0)

    fb.DistText = fb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fb.DistText:SetPoint("BOTTOM", 0, 5)
    fb.DistText:SetText("--")

    local plate = CreateFrame("Frame", "QuestacularSubtextPlate", UIParent, "BackdropTemplate")
    plate:SetSize(296, 58)
    ns:ApplySlateBackdrop(plate, 0.05, 0.06, 0.09, 0.94, 0.78, 0.60, 0.24, 0.85)
    plate:Hide()

    plate.Accent = plate:CreateTexture(nil, "ARTWORK")
    plate.Accent:SetWidth(3)
    plate.Accent:SetPoint("TOPLEFT", 1, -1)
    plate.Accent:SetPoint("BOTTOMLEFT", 1, 1)
    plate.Accent:SetColorTexture(0.95, 0.76, 0.22, 1.0)

    plate.Header = plate:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    plate.Header:SetPoint("TOPLEFT", 12, -8)
    plate.Header:SetText("|cffffd100AREA OBJECTIVE|r")

    plate.QuestName = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plate.QuestName:SetPoint("TOPRIGHT", -10, -8)
    plate.QuestName:SetTextColor(0.68, 0.74, 0.84)
    plate.QuestName:SetJustifyH("RIGHT")
    plate.QuestName:SetWordWrap(false)

    plate.Text = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plate.Text:SetPoint("TOPLEFT", plate.Header, "BOTTOMLEFT", 0, -4)
    plate.Text:SetPoint("RIGHT", -10, 0)
    plate.Text:SetJustifyH("LEFT")
    plate.Text:SetTextColor(0.92, 0.94, 0.98)
    plate.Text:SetWordWrap(true)

    local elapsedAccum = 0
    plate:SetScript("OnUpdate", function(_, elapsed)
        elapsedAccum = elapsedAccum + elapsed
        if elapsedAccum < 0.05 then return end
        elapsedAccum = 0

        local q = ns.state.activeQuest
        if not q then return end

        local yards, targetAngle = 9999, 0
        if q.hasCoords then
            yards, targetAngle = ns:GetDistanceAndAngleToCoords(q.mapID, q.x, q.y)
        elseif C_Navigation and C_Navigation.GetDistance and C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID() == q.questID then
            local navDist = C_Navigation.GetDistance()
            if navDist and navDist > 0 then
                yards = math.floor(navDist + 0.5)
            end
        end

        if fb:IsShown() then
            if q.hasCoords then
                local facing = GetPlayerFacing() or 0
                fb.Tex:SetRotation(targetAngle - facing)
                fb.Tex:SetVertexColor(1.0, 0.84, 0.28, 1.0)
                fb.DistText:SetText(yards <= 30 and "|cffffd100IN AREA|r" or (yards .. " yds"))
            else
                fb.Tex:SetRotation(0)
                fb.Tex:SetVertexColor(0.60, 0.66, 0.76, 0.85)
                fb.DistText:SetText(yards < 9999 and (yards .. " yds") or "|cff8c96a8MAP|r")
            end
        end

        if not q.hasCoords and yards >= 9999 then
            plate.Header:SetText("|cff8eb8e5ACTIVE QUEST|r")
            plate.Accent:SetColorTexture(0.35, 0.62, 0.88, 0.9)
            plate:SetBackdropBorderColor(0.35, 0.50, 0.72, 0.8)
        elseif yards <= 30 then
            plate.Header:SetText("|cffffd100★ IN OBJECTIVE AREA|r")
            plate.Accent:SetColorTexture(1.0, 0.82, 0.12, 1.0)
            plate:SetBackdropBorderColor(1.0, 0.82, 0.16, 1.0)
        else
            plate.Header:SetText("|cffd6a145EN ROUTE  •  " .. yards .. " yds|r")
            plate.Accent:SetColorTexture(0.78, 0.59, 0.24, 0.9)
            plate:SetBackdropBorderColor(0.55, 0.44, 0.26, 0.85)
        end
    end)

    self.FallbackArrow = fb
    self.SubtextPlate = plate
end

function ns:ClearActiveWaypoint()
    self.state.activeQuest = nil
    if activeTomTomUID and TomTom and TomTom.RemoveWaypoint then
        pcall(TomTom.RemoveWaypoint, TomTom, activeTomTomUID)
        activeTomTomUID = nil
    end
    if self.FallbackArrow then self.FallbackArrow:Hide() end
    if self.SubtextPlate then self.SubtextPlate:Hide() end
end

function ns:SetActiveWaypoint(quest)
    if not quest then return end
    self.state.activeQuest = quest
    self.SubtextPlate.QuestName:SetText(quest.title or "")
    self.SubtextPlate.Text:SetText(quest.areaInstruction or quest.objective or "")

    if not quest.isAvailablePickup and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
        pcall(C_SuperTrack.SetSuperTrackedQuestID, quest.questID)
    end

    local canUseTomTom = (QuestacularDB.arrowEngine == "auto")
        and C_AddOns.IsAddOnLoaded("TomTom")
        and TomTom and TomTom.AddWaypoint
        and quest.hasCoords and quest.mapID and quest.x and quest.y

    local tomtomShown = false
    if canUseTomTom then
        if activeTomTomUID and TomTom.RemoveWaypoint then
            pcall(TomTom.RemoveWaypoint, TomTom, activeTomTomUID)
            activeTomTomUID = nil
        end
        local ok, uid = pcall(TomTom.AddWaypoint, TomTom, quest.mapID, quest.x, quest.y, {
            title = quest.title,
            persistent = false,
            minimap = false,
            world = false,
            crazy = true
        })
        if ok and uid then
            activeTomTomUID = uid
            if TomTom.SetCrazyArrow then
                pcall(TomTom.SetCrazyArrow, TomTom, uid, 30, quest.title)
            end
            if TomTomCrazyArrow and TomTomCrazyArrow:IsShown() then
                tomtomShown = true
            end
        end
    end

    if tomtomShown then
        self.FallbackArrow:Hide()
        self.SubtextPlate:ClearAllPoints()
        self.SubtextPlate:SetPoint("TOP", TomTomCrazyArrow, "BOTTOM", 0, -6)
        self.SubtextPlate:Show()
    else
        self.FallbackArrow:Show()
        self.SubtextPlate:ClearAllPoints()
        self.SubtextPlate:SetPoint("TOP", self.FallbackArrow, "BOTTOM", 0, -6)
        self.SubtextPlate:Show()
    end

    if self.UpdateLauncherUI then self:UpdateLauncherUI() end
    if self.UpdateMapPins then self:UpdateMapPins() end
end
