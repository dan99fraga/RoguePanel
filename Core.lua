local _, NS = ...

local _, playerClass = UnitClass("player")
if playerClass ~= "ROGUE" then return end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("UPDATE_STEALTH")
eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
eventFrame:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")

eventFrame:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "PLAYER_LOGIN" then
        RoguePanelDB = RoguePanelDB or { locked = false }
        NS.BuildSpellIndex()
        NS.SyncFromClient()
        NS.InitUI()
        NS.UpdateNativeEnergyBar()
        NS.RefreshUI()
        print("|cff00ff66[RoguePanel]|r v0.1.0 cargado. Usa |cffffff00Shift + arrastrar|r para moverlo (/rp lock).")

    elseif event == "PLAYER_REGEN_DISABLED" then
        NS.SyncFromClient()
        NS.State.inCombat = true
        NS.State.lastTick = GetTime()
        NS.RefreshUI()

    elseif event == "PLAYER_REGEN_ENABLED" then
        NS.State.inCombat = false
        NS.SyncFromClient()
        NS.RefreshUI()

    elseif event == "PLAYER_TARGET_CHANGED" then
        if NS.State.inCombat then
            NS.State.cp = 0
        else
            NS.SyncFromClient()
        end
        NS.RefreshUI()

    elseif event == "UPDATE_STEALTH" then
        NS.State.inStealth = IsStealthed() and true or false
        NS.RefreshUI()

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        NS.OnPlayerSpellCast(spellID)
        NS.RefreshUI()

    elseif event == "UNIT_POWER_UPDATE" then
        NS.UpdateNativeEnergyBar()
        if not NS.State.inCombat then
            NS.SyncFromClient()
            NS.RefreshUI()
        end
    end
end)

-- Refresco ligero cada 0.1 s para ticks de energia y cooldowns
local elapsedSum = 0
eventFrame:SetScript("OnUpdate", function(_, elapsed)
    elapsedSum = elapsedSum + elapsed
    if elapsedSum < 0.1 then return end
    elapsedSum = 0

    NS.UpdateEnergyTick(GetTime())
    NS.RefreshUI()
end)

SLASH_ROGUEPANEL1 = "/rp"
SlashCmdList["ROGUEPANEL"] = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "lock" then
        RoguePanelDB.locked = true
        print("|cff00ff66[RoguePanel]|r Panel bloqueado.")
    elseif msg == "unlock" then
        RoguePanelDB.locked = false
        print("|cff00ff66[RoguePanel]|r Panel desbloqueado (Shift + arrastrar).")
    elseif msg == "reset" then
        RoguePanelDB.point = nil
        NS.UI:ClearAllPoints()
        NS.UI:SetPoint("CENTER", UIParent, "CENTER", 0, -140)
        print("|cff00ff66[RoguePanel]|r Posicion restablecida.")
    else
        print("|cff00ff66[RoguePanel]|r Comandos: /rp lock | /rp unlock | /rp reset")
    end
end
