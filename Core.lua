local addonName, ns = ...

ns.state = {
    primeQuests = {},
    nearestObjectives = {},
    nearestAvailable = {},
    remainingQuests = {},
    skippedIDs = {},
    primeIDs = {},
    activeQuest = nil,
    collapsedTiers = {
        prime = false,
        nearestObjectives = false,
        nearestAvailable = false,
        remaining = false
    },
    profiles = { "Solo Questing", "Dungeon / Group", "Gathering & Travel" },
    currentProfileIndex = 1
}

-- Shared dark-slate & burnished-gold UI helpers
function ns:ApplySlateBackdrop(frame, bgR, bgG, bgB, bgA, borderR, borderG, borderB, borderA)
    if not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    frame:SetBackdropColor(bgR or 0.05, bgG or 0.06, bgB or 0.09, bgA or 0.92)
    frame:SetBackdropBorderColor(borderR or 0.72, borderG or 0.56, borderB or 0.25, borderA or 0.6)
end

function ns:CreateSlateButton(parent, width, height, text, isAccent)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, height)

    local baseBg = isAccent and { 0.20, 0.15, 0.05, 0.96 } or { 0.10, 0.12, 0.17, 0.94 }
    local hoverBg = isAccent and { 0.29, 0.22, 0.07, 1.0 } or { 0.16, 0.19, 0.27, 1.0 }
    local baseBorder = isAccent and { 0.95, 0.76, 0.22, 0.95 } or { 0.36, 0.41, 0.52, 0.75 }
    local hoverBorder = { 1.0, 0.82, 0.28, 1.0 }

    ns:ApplySlateBackdrop(btn, baseBg[1], baseBg[2], baseBg[3], baseBg[4], baseBorder[1], baseBorder[2], baseBorder[3], baseBorder[4])

    btn.Label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.Label:SetPoint("CENTER", 0, 0)
    btn.Label:SetText(text or "")
    btn.Label:SetTextColor(isAccent and 1.0 or 0.92, isAccent and 0.86 or 0.93, isAccent and 0.35 or 0.96)

    btn._baseBg = baseBg
    btn._baseBorder = baseBorder

    btn:SetScript("OnEnter", function(self)
        self:SetBackdropColor(hoverBg[1], hoverBg[2], hoverBg[3], hoverBg[4])
        self:SetBackdropBorderColor(hoverBorder[1], hoverBorder[2], hoverBorder[3], hoverBorder[4])
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetBackdropColor(self._baseBg[1], self._baseBg[2], self._baseBg[3], self._baseBg[4])
        self:SetBackdropBorderColor(self._baseBorder[1], self._baseBorder[2], self._baseBorder[3], self._baseBorder[4])
    end)

    function btn:SetButtonText(newText)
        self.Label:SetText(newText or "")
    end

    function btn:SetActiveState(active)
        if active then
            self._baseBg = { 0.24, 0.18, 0.05, 0.98 }
            self._baseBorder = { 1.0, 0.82, 0.20, 1.0 }
            self.Label:SetTextColor(1.0, 0.86, 0.28)
        else
            self._baseBg = baseBg
            self._baseBorder = baseBorder
            self.Label:SetTextColor(isAccent and 1.0 or 0.92, isAccent and 0.86 or 0.93, isAccent and 0.35 or 0.96)
        end
        self:SetBackdropColor(self._baseBg[1], self._baseBg[2], self._baseBg[3], self._baseBg[4])
        self:SetBackdropBorderColor(self._baseBorder[1], self._baseBorder[2], self._baseBorder[3], self._baseBorder[4])
    end

    return btn
end

local CoreFrame = CreateFrame("Frame", "QuestacularCoreFrame", UIParent)
CoreFrame:RegisterEvent("ADDON_LOADED")
CoreFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
CoreFrame:RegisterEvent("QUEST_LOG_UPDATE")
CoreFrame:RegisterEvent("QUEST_WATCH_UPDATE")
CoreFrame:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
CoreFrame:RegisterEvent("QUEST_ACCEPTED")
CoreFrame:RegisterEvent("QUEST_REMOVED")
CoreFrame:RegisterEvent("QUEST_TURNED_IN")
CoreFrame:RegisterEvent("QUEST_POI_UPDATE")
CoreFrame:RegisterEvent("QUESTLINE_UPDATE")
CoreFrame:RegisterEvent("SUPER_TRACKING_CHANGED")
CoreFrame:RegisterEvent("WAYPOINT_UPDATE")
CoreFrame:RegisterEvent("PLAYER_MAP_CHANGED")
CoreFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
CoreFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
CoreFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

function ns:HideDefaultTracker()
    if ObjectiveTrackerFrame and not InCombatLockdown() then
        ObjectiveTrackerFrame:Hide()
        if not self.trackerHiddenHooked then
            self.trackerHiddenHooked = true
            ObjectiveTrackerFrame:HookScript("OnShow", function(frame)
                if not InCombatLockdown() then
                    frame:Hide()
                end
            end)
        end
    end
end

function ns:GetDistanceAndAngleToCoords(targetMapID, targetX, targetY)
    local playerMapID = C_Map.GetBestMapForUnit("player")
    if not playerMapID or not targetMapID or not targetX or not targetY then
        return 9999, 0
    end

    local pos = C_Map.GetPlayerMapPosition(playerMapID, "player")
    if not pos then
        return 9999, 0
    end

    local px, py = pos:GetXY()

    if playerMapID == targetMapID then
        local mapW, mapH = 1000, 667
        if C_Map.GetMapWorldSize then
            local w, h = C_Map.GetMapWorldSize(playerMapID)
            if w and h and w > 0 and h > 0 then
                mapW, mapH = w, h
            end
        end
        local dx = (targetX - px) * mapW
        local dy = (targetY - py) * mapH
        local yards = math.floor(math.sqrt(dx * dx + dy * dy) + 0.5)
        local angle = math.atan2(-dx, -dy)
        return yards, angle
    end

    if C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local pCont, pWorld = C_Map.GetWorldPosFromMapPos(playerMapID, pos)
        local tCont, tWorld = C_Map.GetWorldPosFromMapPos(targetMapID, CreateVector2D(targetX, targetY))
        if pCont and tCont and pCont == tCont and pWorld and tWorld then
            -- World coordinates: x increases North, y increases West
            local dNorth = tWorld.x - pWorld.x
            local dWest = tWorld.y - pWorld.y
            local yards = math.floor(math.sqrt(dNorth * dNorth + dWest * dWest) + 0.5)
            local angle = math.atan2(dWest, dNorth)
            return yards, angle
        end
    end

    return 9999, 0
end

function ns:ResolveQuestCoords(questID, playerMapID, mapQuestCoords)
    if C_QuestLog.GetNextWaypoint then
        local wMapID, wx, wy = C_QuestLog.GetNextWaypoint(questID)
        if wMapID and wx and wy and (wx > 0 or wy > 0) then
            return wMapID, wx, wy, true
        end
    end

    if playerMapID and C_QuestLog.GetNextWaypointForMap then
        local wx, wy = C_QuestLog.GetNextWaypointForMap(questID, playerMapID)
        if wx and wy and (wx > 0 or wy > 0) then
            return playerMapID, wx, wy, true
        end
    end

    if mapQuestCoords and mapQuestCoords[questID] then
        local c = mapQuestCoords[questID]
        return playerMapID, c.x, c.y, true
    end

    if playerMapID and C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID() == questID then
        if C_Navigation and C_Navigation.GetNextWaypointForMap then
            local nx, ny = C_Navigation.GetNextWaypointForMap(playerMapID)
            if nx and ny and (nx > 0 or ny > 0) then
                return playerMapID, nx, ny, true
            end
        end
    end

    return playerMapID, nil, nil, false
end

function ns:RefreshQuestTiers()
    wipe(self.state.primeQuests)
    wipe(self.state.nearestObjectives)
    wipe(self.state.nearestAvailable)
    wipe(self.state.remainingQuests)

    local playerMapID = C_Map.GetBestMapForUnit("player")
    if playerMapID and C_QuestLog.SetMapForQuestPOIs then
        C_QuestLog.SetMapForQuestPOIs(playerMapID)
    end

    local mapQuestCoords = {}
    if playerMapID and C_QuestLog.GetQuestsOnMap then
        for _, qInfo in ipairs(C_QuestLog.GetQuestsOnMap(playerMapID) or {}) do
            if qInfo.questID and qInfo.x and qInfo.y then
                mapQuestCoords[qInfo.questID] = { x = qInfo.x, y = qInfo.y }
            end
        end
    end

    local numEntries = C_QuestLog.GetNumQuestLogEntries()
    local candidates = {}
    local activeByID = {}

    for i = 1, numEntries do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and not info.isHidden and info.questID and info.questID > 0 then
            local isWatched = C_QuestLog.GetQuestWatchType(info.questID) ~= nil
            local isComplete = C_QuestLog.IsComplete(info.questID)
            local objectives = C_QuestLog.GetQuestObjectives(info.questID) or {}

            local objText = isComplete and "Ready for Turn-In" or "Check quest log details"
            local progressRatio = isComplete and 1 or nil
            for _, obj in ipairs(objectives) do
                if obj.text and obj.text ~= "" then
                    objText = obj.text
                    if obj.numRequired and obj.numRequired > 0 and obj.numFulfilled then
                        progressRatio = math.min(1, obj.numFulfilled / obj.numRequired)
                    end
                    if not obj.finished then
                        break
                    end
                end
            end

            local targetMapID, x, y, hasCoords = self:ResolveQuestCoords(info.questID, playerMapID, mapQuestCoords)
            local yards, angle = 9999, 0
            if hasCoords then
                yards, angle = self:GetDistanceAndAngleToCoords(targetMapID, x, y)
            elseif C_QuestLog.GetDistanceSqToQuest then
                local distSq = C_QuestLog.GetDistanceSqToQuest(info.questID)
                if distSq and distSq > 0 then
                    yards = math.floor(math.sqrt(distSq) + 0.5)
                end
            end

            local meta = self:GetQuestMetadata(info.questID, info.title, objText)

            local entry = {
                questID = info.questID,
                title = info.title or ("Quest #" .. info.questID),
                level = info.level,
                objective = objText,
                objectives = objectives,
                progressRatio = progressRatio,
                areaInstruction = meta.areaInstruction,
                notes = meta.notes,
                mapID = targetMapID,
                x = x,
                y = y,
                hasCoords = hasCoords,
                yards = yards,
                angle = angle,
                isWatched = isWatched,
                isComplete = isComplete,
                skipped = self.state.skippedIDs[info.questID] or false
            }

            activeByID[info.questID] = entry

            if self.state.primeIDs[info.questID] then
                table.insert(self.state.primeQuests, entry)
            else
                table.insert(candidates, entry)
            end
        end
    end

    table.sort(candidates, function(a, b)
        if a.skipped ~= b.skipped then
            return not a.skipped
        end
        if a.isWatched ~= b.isWatched then
            return a.isWatched
        end
        if a.yards ~= b.yards then
            return a.yards < b.yards
        end
        return a.questID < b.questID
    end)

    for idx, entry in ipairs(candidates) do
        if idx <= 5 then
            table.insert(self.state.nearestObjectives, entry)
        else
            table.insert(self.state.remainingQuests, entry)
        end
    end

    if playerMapID and C_QuestLine and C_QuestLine.GetAvailableQuestLines then
        local avail = C_QuestLine.GetAvailableQuestLines(playerMapID) or {}
        for idx, qLine in ipairs(avail) do
            if idx <= 3 then
                local qid = qLine.questID or qLine.questLineID or (90000 + idx)
                local hasCoords = (qLine.x ~= nil and qLine.y ~= nil)
                local yards, angle = 9999, 0
                if hasCoords then
                    yards, angle = self:GetDistanceAndAngleToCoords(playerMapID, qLine.x, qLine.y)
                end
                local entry = {
                    questID = qid,
                    title = qLine.questName or qLine.questLineName or "Available Quest",
                    objective = "Available Quest Pickup",
                    areaInstruction = "Speak with quest giver at marked location to accept.",
                    notes = { "Level-appropriate quest detected nearby." },
                    mapID = playerMapID,
                    x = qLine.x,
                    y = qLine.y,
                    hasCoords = hasCoords,
                    yards = yards,
                    angle = angle,
                    isAvailablePickup = true,
                    skipped = self.state.skippedIDs[qid] or false
                }
                activeByID[qid] = entry
                table.insert(self.state.nearestAvailable, entry)
            end
        end
    end

    -- Keep activeQuest synchronized with latest coordinates/state, or auto-pick first quest
    if self.state.activeQuest then
        local prevHasCoords = self.state.activeQuest.hasCoords
        local updated = activeByID[self.state.activeQuest.questID]
        if updated then
            self.state.activeQuest = updated
            if updated.hasCoords and not prevHasCoords and self.SetActiveWaypoint then
                self:SetActiveWaypoint(updated)
            end
        else
            self.state.activeQuest = nil
        end
    end

    if not self.state.activeQuest and self.TriggerNextBestAction then
        self:TriggerNextBestAction()
    end

    if self.UpdateLauncherUI then self:UpdateLauncherUI() end
    if self.UpdateMapPins then self:UpdateMapPins() end
end

local refreshPending = false
function ns:QueueRefresh()
    if refreshPending then return end
    refreshPending = true
    C_Timer.After(0.1, function()
        refreshPending = false
        ns:RefreshQuestTiers()
    end)
end

CoreFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        QuestacularDB = QuestacularDB or {}
        for k, v in pairs(ns.defaults) do
            if QuestacularDB[k] == nil then
                QuestacularDB[k] = v
            end
        end
        ns.state.primeIDs = QuestacularDB.primeIDs or {}
        QuestacularDB.primeIDs = ns.state.primeIDs
        ns:HideDefaultTracker()
        if ns.InitConfigPanel then ns:InitConfigPanel() end
        if ns.InitTomTomBridge then ns:InitTomTomBridge() end
        if ns.InitLauncherFrame then ns:InitLauncherFrame() end
        if ns.InitMapPins then ns:InitMapPins() end
        if ns.InitGamepadInput then ns:InitGamepadInput() end
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_ObjectiveTracker" then
        ns:HideDefaultTracker()
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns:HideDefaultTracker()
        local mapID = C_Map.GetBestMapForUnit("player")
        if mapID and C_QuestLine and C_QuestLine.RequestQuestLinesForMap then
            C_QuestLine.RequestQuestLinesForMap(mapID)
        end
        C_Timer.After(0.6, function()
            ns:RefreshQuestTiers()
        end)
    elseif event == "PLAYER_MAP_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" then
        local mapID = C_Map.GetBestMapForUnit("player")
        if mapID and C_QuestLine and C_QuestLine.RequestQuestLinesForMap then
            C_QuestLine.RequestQuestLinesForMap(mapID)
        end
        ns:QueueRefresh()
    elseif event == "QUEST_LOG_UPDATE" or event == "QUEST_POI_UPDATE" or event == "QUESTLINE_UPDATE"
        or event == "QUEST_WATCH_LIST_CHANGED" or event == "QUEST_ACCEPTED" or event == "QUEST_REMOVED"
        or event == "QUEST_TURNED_IN" or event == "WAYPOINT_UPDATE" or event == "SUPER_TRACKING_CHANGED" then
        ns:QueueRefresh()
    elseif event == "QUEST_WATCH_UPDATE" then
        ns:QueueRefresh()
        if QuestacularDB.autoAdvance and ns.state.activeQuest then
            if C_QuestLog.IsComplete(ns.state.activeQuest.questID) then
                C_Timer.After(0.25, function()
                    ns:TriggerNextBestAction()
                end)
            end
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if QuestacularDB.combatAutoCollapse then
            ns.state.collapsedTiers.nearestAvailable = true
            ns.state.collapsedTiers.remaining = true
            if ns.UpdateLauncherUI then ns:UpdateLauncherUI() end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if QuestacularDB.combatAutoCollapse then
            ns.state.collapsedTiers.nearestAvailable = false
            ns.state.collapsedTiers.remaining = false
            if ns.UpdateLauncherUI then ns:UpdateLauncherUI() end
        end
        if ns.pendingGamepadFocus ~= nil and ns.SetGamepadTrackerFocus then
            local pending = ns.pendingGamepadFocus
            ns.pendingGamepadFocus = nil
            ns:SetGamepadTrackerFocus(pending)
        end
    end
end)
