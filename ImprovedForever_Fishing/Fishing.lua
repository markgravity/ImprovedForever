-- In fishing mode (Mode.lua: a pole in hand, R2 twice), R2 is ours: pressed, it casts
-- Fishing; pressed twice quickly, it puts the best lure in your bags on
-- the pole (Aquadynamic Fish Attractor, Flesh Eating Worm, Bright Baubles,
-- Aquadynamic Fish Lens, Nightcrawlers, Shiny Bauble), stopping the cast
-- the first press began.
-- An override binding (with priority, as Override.lua's) to a secure
-- button running a macro, its double press told as Override.lua's: a plain
-- frame shown for DOUBLE seconds after each click, which the secure click
-- reads. Bound only while the game has the gamepad's focus (Binds.InGame:
-- no window of its gamepad UI holds it) and out of combat (bindings can't
-- change in one: given back as it starts). R2 then doesn't page the
-- crossbar; out of the mode, it's the game's again.
-- Its release always goes to the game: the crossbar picks its bar when R2
-- goes down or up, and also whenever something else has it look (a slot
-- changed, a dialog closed, a lure put on the pole: seen in game), by
-- whether R2 is down right then. Looked at while ours was down, with the
-- release ours too, it stayed on R2's bar:
-- Square / X then ran that bar's slot instead of taking the fish. So the
-- press gives the key back as it runs, and the key is ours again once let
-- go; and it's never taken while held.
local IF = ImprovedForever
local F = IF.Fishing

local KEY = "PADRTRIGGER"
local DOUBLE = 0.35
local FISHING = 7620            -- (Fishing, its first rank: /cast by name takes your best)
local MAIN_HAND = INVSLOT_MAINHAND or 16
local POLE_CLASS, POLE_SUBCLASS = 2, 20                 -- (a weapon, a fishing pole)
-- (lures, the strongest first: +100, +75, +75, +50, +50, +25)
local LURES = { 6533, 7307, 6532, 6811, 6530, 6529 }

local owner = CreateFrame("Frame", "ImprovedForeverFishingBinds")   -- (its events and its clock)

-- (a secure button running the cast, or on a second click within DOUBLE the
-- lure's macro; the pad's acts on the press, the mouse's
-- on release, and not at all after a hold: that was the camera turning)
local function CastButton(name)
    local button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate,SecureHandlerBaseTemplate")
    button:SetSize(1, 1)
    button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -20, 20)
    button:SetAttribute("type", "macro")
    -- (both edges: the one it acts on is ic-down's)
    button:RegisterForClicks("AnyDown", "AnyUp")
    local window = CreateFrame("Frame", nil, UIParent)
    window:Hide()
    window:SetScript("OnUpdate", function(self, elapsed)
        self.left = self.left - elapsed
        if self.left <= 0 then self:Hide() end
    end)
    SecureHandlerSetFrameRef(button, "window", window)
    -- The second click of a pair puts the lure on (none in the bags: nothing),
    -- any other casts
    SecureHandlerWrapScript(button, "OnClick", button, [[
        -- (the pad's: the release to the game, see the top)
        local key = self:GetAttribute("ic-give-back")
        if key and down then self:ClearBinding(key) end
        if not down ~= not self:GetAttribute("ic-down") then return false end
        if self:GetAttribute("ic-held") then return false end
        local window = self:GetFrameRef("window")
        if window and window:IsShown() then
            local double = self:GetAttribute("ic-double")
            if not double then return false end
            self:SetAttribute("macrotext", double)
        else
            self:SetAttribute("macrotext", self:GetAttribute("ic-single"))
        end
        if not self:GetAttribute("macrotext") then return false end
    ]])
    -- After each click: the window opens, or a pair just ended it
    button:HookScript("OnClick", function(self, _, down)
        if not down ~= not self:GetAttribute("ic-down") then return end
        if self:GetAttribute("ic-held") then return end
        if window:IsShown() then
            window:Hide()
        else
            window.left = DOUBLE
            window:Show()
        end
    end)
    return button
end

local button = CastButton("ImprovedForeverFishingCast")
local mouseButton = CastButton("ImprovedForeverFishingCastMouse")
button:SetAttribute("ic-give-back", KEY)

-- A fishing pole in the main hand
function F.PoleEquipped()
    local id = GetInventoryItemID("player", MAIN_HAND)
    if not id or not (C_Item and C_Item.GetItemInfoInstant) then return false end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
    return classID == POLE_CLASS and subclassID == POLE_SUBCLASS
end

-- The best lure in the bags, or nil
function F.Lure()
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    for _, id in ipairs(LURES) do
        local ok, n = pcall(count, id)
        if ok and type(n) == "number" and n > 0 then return id end
    end
end

local function FishingName()
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(FISHING)
    return name or (GetSpellInfo and GetSpellInfo(FISHING)) or "Fishing"
end

-- (the button's macros: the cast, the lure's; only out of combat)
local function SetMacros()
    if InCombatLockdown() then return end
    -- (on the press, whatever the game's setting: the release is the game's)
    button:SetAttribute("ic-down", true)
    button:SetAttribute("useOnKeyDown", true)
    local lure = F.Lure()
    local double = lure and ("/stopcasting\n/use item:" .. lure .. "\n/use " .. MAIN_HAND) or nil
    for _, b in ipairs({ button, mouseButton }) do
        b:SetAttribute("ic-single", "/cast " .. FishingName())
        b:SetAttribute("ic-double", double)
    end
    mouseButton:SetAttribute("ic-down", false)
    mouseButton:SetAttribute("useOnKeyDown", false)
end

-- R2 ours in fishing mode while the game has the gamepad's focus; the
-- binding is the button's own, which its secure click can clear
local bound = false
-- (a fight begun: true before the lockdown is, so nothing takes a key back
-- meanwhile, as the camera edit's Stop would through F.Apply)
local fight = false
-- (a wheel up: R2 is its (Ring.lua). Opened with R2 held, it takes R2 once let
-- go, as we would: the later of the two would win)
local function WheelUp()
    local ring = _G.ImprovedForeverRing
    return ring and ring:IsShown() or false
end
local function Bind()
    if fight or InCombatLockdown() or not IF.db then return end
    local want = F.InMode and F.InMode() and IF.Binds.InGame()
        and not (F.CameraEditing and F.CameraEditing()) and not WheelUp() or false
    if want == bound then return end
    -- (held: the game got the press, the release is its too)
    if want and IsKeyDown and IsKeyDown(KEY) then return end
    bound = want
    ClearOverrideBindings(button)
    if want then
        SetMacros()
        SetOverrideBindingClick(button, true, KEY, button:GetName(), "LeftButton")
    end
end
F.Apply = Bind
-- (pressed: given back; ours again on the frame it's let go)
local givenBack = false
button:HookScript("OnClick", function(_, _, down)
    if down then bound, givenBack = false, true end
end)

-- The mouse: in the mode, over the world with nothing under the cursor (no
-- tooltip: a bobber to loot, a creature to talk to stay the game's), the right
-- button is ours: a tap casts, two lure on. Held it's the camera, turned by
-- mouselook as the game's own would (the binding takes that over).
local mouseOwner = CreateFrame("Frame", "ImprovedForeverFishingMouseBinds")
local mouseBound, mouseDown, mouseAt = false, false, 0
local TAP = 0.3
local function MouseBind()
    if fight or InCombatLockdown() or not IF.db then return end
    local want = mouseDown or (F.InMode and F.InMode() and F.NothingOpen and F.NothingOpen()
        and F.OverWorld and F.OverWorld() and not GameTooltip:IsShown()
        and not (F.CameraEditing and F.CameraEditing())) or false
    if want == mouseBound then return end
    mouseBound = want
    if want then
        SetMacros()
        SetOverrideBindingClick(mouseOwner, true, "BUTTON2", mouseButton:GetName(), "LeftButton")
    else
        ClearOverrideBindings(mouseOwner)
    end
end
mouseButton:HookScript("OnClick", function(self, _, down)
    if down then
        mouseDown, mouseAt = true, GetTime()
        if not InCombatLockdown() then self:SetAttribute("ic-held", nil) end
    else
        mouseDown = false
        if MouselookStop then MouselookStop() end
    end
end)

owner:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
owner:RegisterEvent("BAG_UPDATE_DELAYED")
owner:RegisterEvent("PLAYER_REGEN_ENABLED")
owner:RegisterEvent("PLAYER_REGEN_DISABLED")
owner:RegisterEvent("CVAR_UPDATE")
owner:RegisterEvent("PLAYER_ENTERING_WORLD")
owner:SetScript("OnEvent", function(_, event)
    -- (a fight: R2 and the right button to the game now, the lockdown not yet
    -- begun; kept, the fight's first press would be ours. Not by Bind(): the
    -- mode is still on here)
    if event == "PLAYER_REGEN_DISABLED" then
        fight, bound, mouseBound = true, false, false
        ClearOverrideBindings(button)
        ClearOverrideBindings(mouseOwner)
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then fight = false end
    SetMacros()
    Bind()
end)
-- (the gamepad's focus has no event: read a few times a second)
local wait = 0
owner:SetScript("OnUpdate", function(_, elapsed)
    if mouseDown then
        -- (held past a tap: the camera; let go outside the button's sight: over)
        if not IsMouseButtonDown("RightButton") then
            mouseDown = false
            if MouselookStop then MouselookStop() end
        elseif GetTime() - mouseAt > TAP and not mouseButton:GetAttribute("ic-held") and not InCombatLockdown() then
            mouseButton:SetAttribute("ic-held", true)
            if MouselookStart then MouselookStart() end
        end
    end
    MouseBind()
    if givenBack and not (IsKeyDown and IsKeyDown(KEY)) then givenBack, wait = false, 0 end
    wait = wait - elapsed
    if wait > 0 then return end
    wait = 0.1
    Bind()
end)
