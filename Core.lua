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

local CoreFrame = CreateFrame("Frame", "QuestacularCoreFrame", UIParent)
CoreFrame:RegisterEvent("ADDON_LOADED")
CoreFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
CoreFrame:RegisterEvent("QUEST_LOG_UPDATE")
CoreFrame:RegisterEvent("QUEST_WATCH_UPDATE")
CoreFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
CoreFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

function ns:HideDefaultTracker()
    if ObjectiveTrackerFrame then
        ObjectiveTrackerFrame:UnregisterAllEvents()
        ObjectiveTrackerFrame:Hide()
        ObjectiveTrackerFrame:HookScript("OnShow", function(self)
            self:Hide()
        end)
    end
end

function ns:GetDistanceAndAngleToCoords(targetMapID, targetX, targetY)
    local playerMapID = C_Map.GetBestMapForUnit("player")
    if not playerMapID or playerMapID ~= targetMapID then
        return 9999, 0
    end

    local pos = C_Map.GetPlayerMapPosition(playerMapID, "player")
    if not pos then
        return 9999, 0
    end

    local px, py = pos:GetXY()
    local dx = (targetX - px) * 1000
    local dy = (targetY - py) * 1000
    local yards = math.floor(math.sqrt(dx * dx + dy * dy))
    local angle = math.atan2(-dx, dy)
    return yards, angle
end

function ns:RefreshQuestTiers()
    wipe(self.state.primeQuests)
    wipe(self.state.nearestObjectives)
    wipe(self.state.nearestAvailable)
    wipe(self.state.remainingQuests)

    local playerMapID = C_Map.GetBestMapForUnit("player")
    local numEntries = C_QuestLog.GetNumQuestLogEntries()
    local candidates = {}

    for i = 1, numEntries do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then
            local isWatched = C_QuestLog.GetQuestWatchType(info.questID) ~= nil
            local isComplete = C_QuestLog.IsComplete(info.questID)
            local objectives = C_QuestLog.GetQuestObjectives(info.questID) or {}
            local objText = (objectives[1] and objectives[1].text) or (isComplete and "Ready for Turn-In" or "Check quest details")

            local x, y = 0.5, 0.5
            if playerMapID then
                local ok, wx, wy = C_QuestLog.GetNextWaypointForMap(info.questID, playerMapID)
                if ok and wx and wy then
                    x, y = wx, wy
                end
            end

            local yards, angle = self:GetDistanceAndAngleToCoords(playerMapID, x, y)
            local meta = self:GetQuestMetadata(info.questID, info.title, objText)

            local entry = {
                questID = info.questID,
                title = info.title,
                objective = objText,
                areaInstruction = meta.areaInstruction,
                notes = meta.notes,
                mapID = playerMapID,
                x = x,
                y = y,
                yards = yards,
                angle = angle,
                isComplete = isComplete,
                skipped = self.state.skippedIDs[info.questID] or false
            }

            if self.state.primeIDs[info.questID] then
                table.insert(self.state.primeQuests, entry)
            elseif isWatched then
                table.insert(candidates, entry)
            end
        end
    end

    table.sort(candidates, function(a, b)
        if a.skipped ~= b.skipped then
            return not a.skipped
        end
        return a.yards < b.yards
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
                local yards, angle = self:GetDistanceAndAngleToCoords(playerMapID, qLine.x or 0.5, qLine.y or 0.5)
                table.insert(self.state.nearestAvailable, {
                    questID = qLine.questID or (90000 + idx),
                    title = qLine.questName or "Available Quest",
                    objective = "Available Quest Pickup",
                    areaInstruction = "Speak with quest giver at marked location to accept.",
                    notes = { "Level-appropriate quest detected nearby." },
                    mapID = playerMapID,
                    x = qLine.x or 0.5,
                    y = qLine.y or 0.5,
                    yards = yards,
                    angle = angle,
                    isAvailablePickup = true,
                    skipped = self.state.skippedIDs[qLine.questID] or false
                })
            end
        end
    end

    if self.UpdateLauncherUI then self:UpdateLauncherUI() end
    if self.UpdateMapPins then self:UpdateMapPins() end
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
    elseif event == "PLAYER_ENTERING_WORLD" or event == "QUEST_LOG_UPDATE" then
        ns:RefreshQuestTiers()
    elseif event == "QUEST_WATCH_UPDATE" then
        ns:RefreshQuestTiers()
        if QuestacularDB.autoAdvance and ns.state.activeQuest then
            if C_QuestLog.IsComplete(ns.state.activeQuest.questID) then
                ns:TriggerNextBestAction()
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
    end
end)
