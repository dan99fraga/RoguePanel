local _, NS = ...

local ICON_SIZE = 40
local ICON_GAP = 5

local function CreateBorder(frame, thickness)
    local b = {}
    local t = thickness or 2

    b.top = frame:CreateTexture(nil, "OVERLAY")
    b.top:SetPoint("TOPLEFT", 0, 0)
    b.top:SetPoint("TOPRIGHT", 0, 0)
    b.top:SetHeight(t)

    b.bottom = frame:CreateTexture(nil, "OVERLAY")
    b.bottom:SetPoint("BOTTOMLEFT", 0, 0)
    b.bottom:SetPoint("BOTTOMRIGHT", 0, 0)
    b.bottom:SetHeight(t)

    b.left = frame:CreateTexture(nil, "OVERLAY")
    b.left:SetPoint("TOPLEFT", 0, -t)
    b.left:SetPoint("BOTTOMLEFT", 0, t)
    b.left:SetWidth(t)

    b.right = frame:CreateTexture(nil, "OVERLAY")
    b.right:SetPoint("TOPRIGHT", 0, -t)
    b.right:SetPoint("BOTTOMRIGHT", 0, t)
    b.right:SetWidth(t)

    function b:SetColor(r, g, bCol, a)
        self.top:SetColorTexture(r, g, bCol, a)
        self.bottom:SetColorTexture(r, g, bCol, a)
        self.left:SetColorTexture(r, g, bCol, a)
        self.right:SetColorTexture(r, g, bCol, a)
    end

    return b
end

function NS.InitUI()
    local count = #NS.Spells
    local totalWidth = (count * ICON_SIZE) + ((count - 1) * ICON_GAP) + 12

    local root = CreateFrame("Frame", "RoguePanelFrame", UIParent)
    root:SetSize(totalWidth, 80)
    root:SetMovable(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")

    local bg = root:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.07, 0.78)

    -- Posicion guardada
    if RoguePanelDB and RoguePanelDB.point then
        root:SetPoint(RoguePanelDB.point, UIParent, RoguePanelDB.relPoint, RoguePanelDB.x, RoguePanelDB.y)
    else
        root:SetPoint("CENTER", UIParent, "CENTER", 0, -140)
    end

    root:SetScript("OnDragStart", function(self)
        if not RoguePanelDB.locked and IsShiftKeyDown() then
            self:StartMoving()
        end
    end)

    root:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        RoguePanelDB.point = point
        RoguePanelDB.relPoint = relPoint
        RoguePanelDB.x = x
        RoguePanelDB.y = y
    end)

    -- 1. Pips de Puntos de Combo
    root.pips = {}
    local pipGap = 4
    local pipWidth = (totalWidth - 12 - (pipGap * 4)) / 5
    for i = 1, 5 do
        local pip = root:CreateTexture(nil, "ARTWORK")
        pip:SetSize(pipWidth, 8)
        pip:SetPoint("TOPLEFT", 6 + (i - 1) * (pipWidth + pipGap), -6)
        pip:SetColorTexture(0.2, 0.2, 0.22, 0.9)
        root.pips[i] = pip
    end

    -- 2. Barra nativa de Energia
    local bar = CreateFrame("StatusBar", nil, root)
    bar:SetSize(totalWidth - 12, 12)
    bar:SetPoint("TOPLEFT", 6, -18)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(1.0, 0.85, 0.15, 1.0)
    bar:SetMinMaxValues(0, NS.MAX_ENERGY)

    local barBg = bar:CreateTexture(nil, "BACKGROUND")
    barBg:SetAllPoints()
    barBg:SetColorTexture(0.12, 0.12, 0.14, 0.95)
    root.energyBar = bar

    -- 3. Fila de iconos reactivos
    root.buttons = {}
    for i, spell in ipairs(NS.Spells) do
        local btn = CreateFrame("Frame", nil, root)
        btn:SetSize(ICON_SIZE, ICON_SIZE)
        btn:SetPoint("BOTTOMLEFT", 6 + (i - 1) * (ICON_SIZE + ICON_GAP), 6)
        btn.spell = spell

        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetAllPoints()
        btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        btn.icon:SetTexture(NS.GetSpellTexture(spell.id) or 134400)

        btn.border = CreateBorder(btn, 2)
        btn.border:SetColor(0.15, 0.15, 0.15, 1)

        btn.cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        btn.cd:SetAllPoints()

        btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        btn.text:SetPoint("CENTER", 0, 0)
        btn.text:SetTextColor(1, 0.25, 0.25, 1)

        root.buttons[i] = btn
    end

    NS.UI = root
end

function NS.UpdateNativeEnergyBar()
    if not NS.UI then return end
    local maxE = UnitPowerMax("player", Enum.PowerType.Energy)
    local curE = UnitPower("player", Enum.PowerType.Energy)
    NS.UI.energyBar:SetMinMaxValues(0, maxE)
    NS.UI.energyBar:SetValue(curE)
end

function NS.RefreshUI()
    if not NS.UI then return end
    local now = GetTime()
    local cp = NS.State.cp

    -- Actualizar pips de combo
    for i = 1, 5 do
        if i <= cp then
            if cp >= 4 then
                NS.UI.pips[i]:SetColorTexture(1.0, 0.35, 0.1, 1.0)
            else
                NS.UI.pips[i]:SetColorTexture(1.0, 0.8, 0.1, 1.0)
            end
        else
            NS.UI.pips[i]:SetColorTexture(0.18, 0.18, 0.2, 0.9)
        end
    end

    -- Actualizar botones reactivos
    for _, btn in ipairs(NS.UI.buttons) do
        local status, missing, cdStart, cdDur = NS.EvaluateSpell(btn.spell, now)

        if status == "READY" then
            btn.icon:SetDesaturated(false)
            btn:SetAlpha(1.0)
            btn.border:SetColor(0.15, 0.95, 0.3, 1.0)
            btn.text:SetText("")
            btn.cd:Clear()
        elseif status == "LOW_ENERGY" then
            btn.icon:SetDesaturated(true)
            btn:SetAlpha(0.85)
            btn.border:SetColor(0.9, 0.35, 0.15, 0.9)
            btn.text:SetText("-" .. missing)
            btn.cd:Clear()
        elseif status == "CD" then
            btn.icon:SetDesaturated(true)
            btn:SetAlpha(0.45)
            btn.border:SetColor(0.1, 0.1, 0.1, 1.0)
            btn.text:SetText("")
            btn.cd:SetCooldown(cdStart, cdDur)
        else -- LOCKED
            btn.icon:SetDesaturated(true)
            btn:SetAlpha(0.25)
            btn.border:SetColor(0.1, 0.1, 0.1, 0.8)
            btn.text:SetText("")
            btn.cd:Clear()
        end
    end
end
