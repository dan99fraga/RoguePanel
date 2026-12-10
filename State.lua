local _, NS = ...

local function IsSecret(val)
    return issecretvalue and issecretvalue(val)
end

function NS.GetSpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    end
    return GetSpellInfo and select(1, GetSpellInfo(spellID))
end

function NS.GetSpellTexture(spellID)
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(spellID)
    end
    return GetSpellTexture and GetSpellTexture(spellID)
end

NS.State = {
    energy = NS.MAX_ENERGY,
    maxEnergy = NS.MAX_ENERGY,
    cp = 0,
    inCombat = false,
    inStealth = false,
    lastTick = 0,
    cooldowns = {},
}

NS.SpellByName = {}

function NS.BuildSpellIndex()
    wipe(NS.SpellByName)
    for _, spell in ipairs(NS.Spells) do
        local name = NS.GetSpellName(spell.id)
        if name then
            NS.SpellByName[name] = spell
        end
    end
end

function NS.SyncFromClient()
    local e = UnitPower("player", Enum.PowerType.Energy)
    local maxE = UnitPowerMax("player", Enum.PowerType.Energy)
    if not IsSecret(e) and type(e) == "number" then
        NS.State.energy = e
    end
    if not IsSecret(maxE) and type(maxE) == "number" and maxE > 0 then
        NS.State.maxEnergy = maxE
    end

    local cp
    if GetComboPoints then
        cp = GetComboPoints("player", "target")
    else
        cp = UnitPower("player", Enum.PowerType.ComboPoints)
    end
    if not IsSecret(cp) and type(cp) == "number" then
        NS.State.cp = cp
    end

    NS.State.inStealth = IsStealthed() and true or false
end

function NS.OnPlayerSpellCast(spellID)
    if IsSecret(spellID) then return end

    local name = NS.GetSpellName(spellID)
    local spell = name and NS.SpellByName[name]
    if not spell then return end

    -- Descontar energia
    NS.State.energy = math.max(0, NS.State.energy - (spell.cost or 0))

    -- Actualizar puntos de combo
    if spell.isFinisher then
        NS.State.cp = 0
    elseif spell.cpGain and spell.cpGain > 0 then
        NS.State.cp = math.min(5, NS.State.cp + spell.cpGain)
    end

    -- Registrar recarga interna
    if spell.cd and spell.cd > 0 then
        NS.State.cooldowns[spell.id] = {
            start = GetTime(),
            duration = spell.cd,
        }
    end
end

function NS.UpdateEnergyTick(now)
    if not NS.State.inCombat then
        NS.SyncFromClient()
        return
    end

    if NS.State.lastTick == 0 then
        NS.State.lastTick = now
        return
    end

    while (now - NS.State.lastTick) >= NS.ENERGY_INTERVAL do
        NS.State.lastTick = NS.State.lastTick + NS.ENERGY_INTERVAL
        NS.State.energy = math.min(NS.State.maxEnergy, NS.State.energy + NS.ENERGY_TICK)
    end
end

function NS.EvaluateSpell(spell, now)
    local st = NS.State

    -- 1. Cooldown
    local cdInfo = st.cooldowns[spell.id]
    if cdInfo then
        local rem = (cdInfo.start + cdInfo.duration) - now
        if rem > 0 then
            return "CD", 0, cdInfo.start, cdInfo.duration
        else
            st.cooldowns[spell.id] = nil
        end
    end

    -- 2. Sigilo
    if spell.stealth == "only" and not st.inStealth then
        return "LOCKED", 0
    elseif spell.stealth == "never" and st.inStealth then
        return "LOCKED", 0
    end

    -- 3. Puntos de combo
    if st.cp < spell.minCP or st.cp > spell.maxCP then
        return "LOCKED", 0
    end

    -- 4. Energia
    if st.energy >= spell.cost then
        return "READY", 0
    end

    return "LOW_ENERGY", math.ceil(spell.cost - st.energy)
end
