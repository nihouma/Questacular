local _, ns = ...

ns.gamepad = {
    focusActive = false,
    selectedIndex = 1
}

function ns:InitGamepadInput()
    local handler = CreateFrame("Frame", "QuestacularGamepadHandler", UIParent)
    handler:RegisterEvent("GAME_PAD_ACTIVE_CHANGED")

    local function makeProxy(name, fn)
        local btn = CreateFrame("Button", name, UIParent)
        btn:SetScript("OnClick", fn)
        return btn
    end

    makeProxy("QuestacularNavDownBtn", function()
        local count = (ns.visibleFlatRows and #ns.visibleFlatRows) or 1
        ns.gamepad.selectedIndex = math.min(math.max(1, count), ns.gamepad.selectedIndex + 1)
        if ns.UpdateLauncherUI then ns:UpdateLauncherUI() end
    end)

    makeProxy("QuestacularNavUpBtn", function()
        ns.gamepad.selectedIndex = math.max(1, ns.gamepad.selectedIndex - 1)
        if ns.UpdateLauncherUI then ns:UpdateLauncherUI() end
    end)

    makeProxy("QuestacularActivateBtn", function()
        local item = ns.visibleFlatRows and ns.visibleFlatRows[ns.gamepad.selectedIndex]
        if item then ns:SetActiveWaypoint(item) end
    end)

    makeProxy("QuestacularSkipBtn", function()
        local item = ns.visibleFlatRows and ns.visibleFlatRows[ns.gamepad.selectedIndex]
        if item then
            ns.state.skippedIDs[item.questID] = not ns.state.skippedIDs[item.questID]
            ns:RefreshQuestTiers()
        end
    end)

    makeProxy("QuestacularNextBestBtn", function()
        ns:TriggerNextBestAction()
    end)

    function ns:SetGamepadTrackerFocus(enabled)
        if InCombatLockdown() then
            self.pendingGamepadFocus = enabled
            return
        end

        self.gamepad.focusActive = enabled
        ClearOverrideBindings(handler)
        if not enabled then
            if self.PadFocusBtn then self.PadFocusBtn:SetActiveState(false) end
            if self.UpdateLauncherUI then self:UpdateLauncherUI() end
            return
        end

        SetOverrideBindingClick(handler, true, "PADDDOWN", "QuestacularNavDownBtn")
        SetOverrideBindingClick(handler, true, "PADDUP", "QuestacularNavUpBtn")
        SetOverrideBindingClick(handler, true, "PAD1", "QuestacularActivateBtn")
        SetOverrideBindingClick(handler, true, "PAD3", "QuestacularSkipBtn")
        SetOverrideBindingClick(handler, true, "PADRSHOULDER", "QuestacularNextBestBtn")
        if self.PadFocusBtn then self.PadFocusBtn:SetActiveState(true) end
        if self.UpdateLauncherUI then self:UpdateLauncherUI() end
    end
end
