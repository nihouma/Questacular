local _, ns = ...

local activePins = {}

function ns:InitMapPins()
    self.pinTextures = {
        mist    = "Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64",
        diffuse = "Interface\\GLUES\\Models\\UI_BloodElf\\BloodElf_Glow64",
        glow    = "Interface\\Cooldown\\star4",
        ring    = "Interface\\COMMON\\Indicator-Yellow"
    }

    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function()
            ns:UpdateMapPins()
        end)
        if WorldMapFrame.OnMapChanged then
            hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
                ns:UpdateMapPins()
            end)
        end
    end
end

function ns:ApplyPinVisualStyle(pin, isActive)
    local style = QuestacularDB.pinStyle or "mist"
    local alpha = QuestacularDB.pinAlpha or 0.45

    pin.Tex:SetTexture(self.pinTextures[style] or self.pinTextures.mist)
    pin.Tex:SetBlendMode(style == "ring" and "BLEND" or "ADD")
    local finalAlpha = isActive and math.min(1.0, alpha + 0.25) or alpha
    pin.Tex:SetVertexColor(1.0, 0.82, 0.22, finalAlpha)
end

function ns:UpdateMapPins()
    for _, pin in ipairs(activePins) do
        pin:Hide()
    end

    if not WorldMapFrame or not WorldMapFrame:GetCanvas() then return end
    local canvas = WorldMapFrame:GetCanvas()
    local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID() or nil

    local items = {}
    for _, q in ipairs(self.state.primeQuests) do
        if q.hasCoords and (not mapID or q.mapID == mapID) then table.insert(items, q) end
    end
    for _, q in ipairs(self.state.nearestObjectives) do
        if q.hasCoords and (not mapID or q.mapID == mapID) then table.insert(items, q) end
    end

    local w, h = canvas:GetWidth(), canvas:GetHeight()
    if w <= 0 or h <= 0 then return end

    for idx, q in ipairs(items) do
        local pin = activePins[idx]
        if not pin then
            pin = CreateFrame("Button", nil, canvas)
            pin:SetSize(26, 26)
            pin.Tex = pin:CreateTexture(nil, "OVERLAY")
            pin.Tex:SetAllPoints()
            activePins[idx] = pin
        end

        local isActive = self.state.activeQuest and (self.state.activeQuest.questID == q.questID)
        self:ApplyPinVisualStyle(pin, isActive)

        pin:ClearAllPoints()
        pin:SetPoint("CENTER", canvas, "TOPLEFT", q.x * w, -q.y * h)
        pin:SetScript("OnClick", function()
            ns:SetActiveWaypoint(q)
        end)
        pin:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(q.title, 1.0, 0.82, 0.15)
            GameTooltip:AddLine(q.objective, 0.9, 0.92, 0.95, true)
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        pin:Show()
    end
end
