-- A spell slot's colour: a red cover out of range (or a ranged harmful spell
-- with no target), the icon blue out of power, grey unusable.
-- A secret answer can't be compared: usability then reads as usable, and the
-- range one goes to the red cover's SetAlphaFromBoolean as it is.
local IF = ImprovedForever

local COLORS = {
    power = { 0.5, 0.5, 1 },
    unusable = { 0.4, 0.4, 0.4 },
}
local COVER_ALPHA = 0.55

local function Secret(v)
    return type(issecretvalue) == "function" and issecretvalue(v)
end

-- A call's first two answers, or nothing (no such function, an error)
local function Ask(fn, ...)
    if not fn then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

-- A spell slot's spell, or a macro slot's (the one it casts now)
local function SlotSpell(entry)
    if not entry or entry.unit then return nil end
    local id = entry.spellID
    if not id and entry.macroName and GetMacroIndexByName then
        local index = GetMacroIndexByName(entry.macroName)
        if index and index > 0 then id = Ask(GetMacroSpell, index) end
    end
    if Secret(id) then return nil end
    return id
end

-- A ranged harmful spell (not one for friends too) with nobody targeted
local function NeedsTarget(id)
    local exists = Ask(UnitExists, "target")
    if Secret(exists) or exists then return false end
    local spell = C_Spell or {}
    local harmful = Ask(spell.IsSpellHarmful, id)
    local helpful = Ask(spell.IsSpellHelpful, id)
    local ranged = Ask(spell.SpellHasRange, id)
    if Secret(harmful) or Secret(helpful) or Secret(ranged) then return false end
    return harmful == true and not helpful and ranged == true
end

-- A slot's state ("range", "power", "unusable" or nil), and the range
-- answer itself when it is a secret one
function IF.SlotState(entry)
    local id = SlotSpell(entry)
    if not id then return nil end
    local inRange = Ask(C_Spell and C_Spell.IsSpellInRange, id, "target")
    local hidden
    if Secret(inRange) then
        hidden = inRange
    elseif inRange == false or inRange == 0 or NeedsTarget(id) then
        return "range"
    end
    local usable, noPower = Ask((C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell, id)
    if Secret(usable) or Secret(noPower) or usable == nil then return nil, hidden end
    if noPower then return "power", hidden end
    if not usable then return "unusable", hidden end
    return nil, hidden
end

-- The slot's icon and red cover, for what it holds now (slots are reused
-- across pages: every one is set each time)
function IF.TintSlot(slot, entry)
    local state, hidden = IF.SlotState(entry)
    slot.icon:SetVertexColor(unpack(COLORS[state] or { 1, 1, 1 }))
    -- (one red for both: the plain answer and the secret one)
    if state == "range" then
        slot.cover:SetAlpha(COVER_ALPHA)
    elseif not (Secret(hidden) and slot.cover.SetAlphaFromBoolean
        and pcall(slot.cover.SetAlphaFromBoolean, slot.cover, hidden, 0, COVER_ALPHA)) then
        slot.cover:SetAlpha(0)
    end
end
