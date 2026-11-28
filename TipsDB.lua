local _, ns = ...

ns.TipsDB = {
    [101] = {
        title = "The Hermit's Request",
        areaInstruction = "Collect Ghoul Ribs from Rotted Ghouls around the western crypts.",
        notes = {
            "Rotted Ghouls share spawns with Bone Chewers near (41.5, 39.2).",
            "Drop rate is roughly 45%; check inside the sunken tomb entrance if surface spawns are contested."
        }
    },
    [102] = {
        title = "Worgen in the Woods",
        areaInstruction = "Defeat Nightbane Shadow Weavers along the northern ridge.",
        notes = {
            "Shadow Weavers patrol in stealth near the pine ridge north of Raven Hill.",
            "Interrupt Shadow Bolt Volley or pull with ranged attacks."
        }
    }
}

function ns:GetQuestMetadata(questID, fallbackTitle, fallbackObjective)
    local entry = self.TipsDB[questID]
    if entry then
        return entry
    end
    return {
        title = fallbackTitle or ("Quest #" .. tostring(questID)),
        areaInstruction = fallbackObjective or "Complete active objective in marked area.",
        notes = {
            "No custom notes saved for this quest ID in TipsDB.lua yet."
        }
    }
end
