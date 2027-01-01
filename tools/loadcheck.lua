-- Loads addons' files as the game would (their TOC's order, dependencies
-- first) against a stand-in for the WoW API, then fires ADDON_LOADED,
-- PLAYER_LOGIN and PLAYER_ENTERING_WORLD, and runs any extra checks; every
-- error said with where it happened. Catches a module reaching for another
-- that isn't loaded, a nil at load time, a login callback that fails.
-- Not a test of what the addons do: the API answers anything with a stub.
--
-- Usage (from the repo's root):
--   luajit tools/loadcheck.lua ImprovedForever ImprovedForever_Wheel ...
--   luajit tools/loadcheck.lua all        every folder with a TOC
--   luajit tools/loadcheck.lua each       core + each module alone, then all
local ROOT = "./"

---------------------------------------------------------------------------
-- Stubs: indexable, callable, anything they're asked returns another
---------------------------------------------------------------------------
local Stub
local stubMeta = {}
stubMeta.__index = function(t, k)
    local s = Stub()
    rawset(t, k, s)
    return s
end
stubMeta.__call = function() return Stub() end
stubMeta.__concat = function(a, b)
    return (type(a) == "table" and "" or tostring(a)) .. (type(b) == "table" and "" or tostring(b))
end
for _, op in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm" }) do
    stubMeta[op] = function() return 0 end
end
stubMeta.__len = function() return 0 end
function Stub() return setmetatable({}, stubMeta) end

-- Frames: their scripts and events kept, the rest stubs
local frames = {}
local frameMeta = {}
local Frame
-- (an unknown field: a method returning a frame, or a field to index)
local memberMeta = {}
for k, v in pairs(stubMeta) do memberMeta[k] = v end
memberMeta.__call = function() return nil end
frameMeta.__index = function(t, k)
    local m = rawget(frameMeta, k)
    if m then return m end
    -- (the stand-in's own fields: unset)
    if type(k) == "string" and k:sub(1, 2) == "__" then return nil end
    local s = setmetatable({}, memberMeta)
    rawset(t, k, s)
    return s
end
function frameMeta.SetScript(self, name, fn) self.__scripts[name] = fn end
-- (a hook runs after what is there; SetScript later drops it, as in the game)
function frameMeta.HookScript(self, name, fn)
    local before = self.__scripts[name]
    self.__scripts[name] = before and function(...) before(...) fn(...) end or fn
end
function frameMeta.GetScript(self, name) return self.__scripts[name] end
function frameMeta.RegisterEvent(self, e) self.__events[e] = true end
function frameMeta.UnregisterEvent(self, e) self.__events[e] = nil end
function frameMeta.RegisterUnitEvent(self, e) self.__events[e] = true end
function frameMeta.IsEventRegistered(self, e) return self.__events[e] == true end
function frameMeta.Show(self) self.__shown = true end
function frameMeta.Hide(self) self.__shown = false end
function frameMeta.SetShown(self, on) self.__shown = on and true or false end
function frameMeta.IsShown(self) return self.__shown end
function frameMeta.IsVisible(self) return self.__shown end
function frameMeta.GetWidth(self) return self.__w or 100 end
function frameMeta.GetHeight(self) return self.__h or 20 end
function frameMeta.SetWidth(self, w) self.__w = w end
function frameMeta.SetHeight(self, h) self.__h = h end
function frameMeta.SetSize(self, w, h) self.__w, self.__h = w, h end
function frameMeta.GetSize(self) return self.__w or 100, self.__h or 20 end
function frameMeta.GetStringWidth() return 50 end
function frameMeta.GetStringHeight() return 14 end
function frameMeta.GetText(self) return self.__text end
function frameMeta.SetText(self, t) self.__text = t end
function frameMeta.GetName(self) return self.__name end
function frameMeta.GetParent(self) return self.__parent end
function frameMeta.GetLeft() return 0 end
function frameMeta.GetRight() return 100 end
function frameMeta.GetTop() return 100 end
function frameMeta.GetBottom() return 0 end
function frameMeta.GetCenter() return 50, 50 end
function frameMeta.GetScale() return 1 end
function frameMeta.GetEffectiveScale() return 1 end
function frameMeta.GetAlpha() return 1 end
function frameMeta.GetFrameLevel() return 1 end
function frameMeta.GetNumPoints() return 0 end
function frameMeta.GetObjectType() return "Frame" end
function frameMeta.IsObjectType() return true end
function frameMeta.IsMouseOver() return false end
function frameMeta.IsForbidden() return false end
function frameMeta.GetAttribute(self, k) return self.__attr[k] end
function frameMeta.SetAttribute(self, k, v) self.__attr[k] = v end
function frameMeta.GetValue() return 0 end
function frameMeta.GetVerticalScroll() return 0 end
function frameMeta.GetVerticalScrollRange() return 0 end
function frameMeta.GetMinMaxValues() return 0, 1 end
function frameMeta.GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
function frameMeta.GetFontString(self) return Frame(nil, self) end
function frameMeta.GetNumChildren() return 0 end
function frameMeta.GetChildren() return end
function frameMeta.GetRegions() return end
function frameMeta.CreateTexture(self) return Frame(nil, self) end
function frameMeta.CreateFontString(self) return Frame(nil, self) end
function frameMeta.CreateMaskTexture(self) return Frame(nil, self) end
function frameMeta.CreateLine(self) return Frame(nil, self) end
function frameMeta.CreateAnimationGroup(self) return Frame(nil, self) end
function frameMeta.CreateAnimation(self)
    local a = Frame(nil, self)
    self.__anim = self.__anim or a
    return a
end
function frameMeta.GetAnimations(self) return self.__anim end

frameMeta.__call = function() return nil end

function Frame(name, parent)
    local f = setmetatable({ __scripts = {}, __events = {}, __attr = {}, __name = name, __parent = parent,
        __shown = true }, frameMeta)
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return f
end

---------------------------------------------------------------------------
-- The API: what the addons read at load time, given real-ish answers
---------------------------------------------------------------------------
local env = _G
setmetatable(env, { __index = function(_, k)
    -- (our own globals and saved variables: nil until set; QuestieDB isn't
    -- installed)
    if type(k) == "string" and (k:find("^ImprovedForever") or k:find("^Questie")) then return nil end
    -- (other clients' APIs Forever doesn't have)
    if k == "WatchFrame" or k == "ShiftQuestWatches" or k == "GetSuperTrackedQuestID" then return nil end
    -- (the game's global strings: ITEM_MIN_LEVEL = "Requires Level %d"...)
    if type(k) == "string" and (k:find("^NUM_") or k:find("^MAX_")) then return 4 end
    if type(k) == "string" and k:find("^[A-Z][A-Z0-9_]+$") then
        rawset(env, k, k .. " %d")
        return k .. " %d"
    end
    -- (an unknown global: a frame, also callable as a function answering
    -- nil, as the game's are frames, tables or functions)
    local s = Frame(k)
    rawset(env, k, s)
    return s
end })

UIParent = Frame("UIParent")
WorldFrame = Frame("WorldFrame")
Minimap = Frame("Minimap")
GameTooltip = Frame("GameTooltip")
ItemRefTooltip = Frame("ItemRefTooltip")
function CreateFrame(_, name, parent, template)
    local f = Frame(name, parent)
    f.__template = template
    return f
end
function CreateFont(name) return Frame(name) end
function GetTime() return 1000 end
function time() return os.time() end
date = os.date
function GetServerTime() return os.time() end
function InCombatLockdown() return false end
function IsKeyDown() return false end
function GetCVar() return "1" end
function GetCVarBool() return false end
function SetCVar() end
function GetLocale() return "enUS" end
function GetRealmName() return "Realm" end
function UnitName() return "Player", "Realm" end
function UnitLevel() return 60 end
function UnitClass() return "Mage", "MAGE", 8 end
function UnitRace() return "Human", "Human" end
function UnitFactionGroup() return "Alliance" end
function UnitGUID() return "Player-1-0001" end
function UnitExists() return true end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function GetBuildInfo() return "1.15.0", "1", "Oct 1 2026", 11500 end
function GetAddOnMetadata() return "0.3.0" end
function IsAddOnLoaded() return false end
function GetNumMacros() return 0, 0 end
function GetMacroInfo() return nil end
function GetBindingKey() return nil end
function GetItemInfo() return nil end
function GetInventoryItemID() return nil end
function GetNumSpellTabs() return 0 end
function GetMoney() return 0 end
function PlaySound() end
function hooksecurefunc() end
function issecurevariable() return true end
function securecall(fn, ...) return fn(...) end
function SetOverrideBinding() end
function SetOverrideBindingClick() end
function ClearOverrideBindings() end
function RegisterStateDriver() end
function UnregisterStateDriver() end
function GetCoinTextureString(c) return tostring(c) end
function debugprofilestop() return 0 end
NUM_BAG_SLOTS = 4
MAX_ACCOUNT_MACROS = 120
SOUNDKIT = setmetatable({}, { __index = function() return 1 end })
ITEM_QUALITY_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, hex = "|cffffffff" } end })
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, colorStr = "ffffffff" } end })
SlashCmdList = {}
Enum = Stub()
Settings = Stub()
C_Timer = { After = function() end, NewTicker = function() return Stub() end, NewTimer = function() return Stub() end }
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemID = function() return nil end,
    GetContainerItemInfo = function() return nil end, GetContainerNumFreeSlots = function() return 0, 0 end }
function GetContainerNumSlots() return 0 end
C_QuestLog = { GetNumQuestWatches = function() return 0 end, GetNumQuestLogEntries = function() return 0, 0 end,
    GetQuestIDForQuestWatchIndex = function() return nil end, AddQuestWatch = function() end,
    GetLogIndexForQuestID = function() return nil end, GetDistanceSqToQuest = function() return nil end,
    GetInfo = function() return nil end, IsComplete = function() return false end }
function GetNumQuestLeaderBoards() return 0 end
function GetNumQuestWatches() return 0 end
C_Texture = { GetAtlasInfo = function() return nil end }
C_CVar = { GetCVar = function() return "1" end, GetCVarBool = function() return false end, SetCVar = function() end }
C_AddOns = { IsAddOnLoaded = function() return false end, GetAddOnMetadata = function() return "0.3.0" end }
C_GamePad = { IsEnabled = function() return true end, GetActiveDeviceID = function() return 1 end,
    GetDeviceMappedState = function() return nil end, GetDeviceRawState = function() return nil end,
    GetCombinedDeviceID = function() return 1 end, GetPowerLevel = function() return nil end,
    SetVibration = function() end, StopVibration = function() end, ButtonIndexToBinding = function() return nil end }

-- Lua helpers the game adds
function strsplit(sep, s, n)
    local out, i = {}, 1
    s = tostring(s or "")
    while true do
        local a, b = s:find(sep, i, true)
        if not a or (n and #out == n - 1) then out[#out + 1] = s:sub(i) break end
        out[#out + 1] = s:sub(i, a - 1)
        i = b + 1
    end
    return unpack(out)
end
function strtrim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function strjoin(sep, ...) return table.concat({ ... }, sep) end
function strlower(s) return s:lower() end
function strupper(s) return s:upper() end
function strmatch(s, p) return s:match(p) end
function strfind(...) return string.find(...) end
function strsub(...) return string.sub(...) end
function strlen(s) return #s end
function strrep(...) return string.rep(...) end
function gsub(...) return string.gsub(...) end
format = string.format
tinsert, tremove, tconcat, sort = table.insert, table.remove, table.concat, table.sort
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
table.wipe = wipe
function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
function CopyTable(t) local c = {} for k, v in pairs(t) do c[k] = type(v) == "table" and CopyTable(v) or v end return c end
function Mixin(o, ...) for _, m in ipairs({ ... }) do for k, v in pairs(m) do o[k] = v end end return o end
function CreateFromMixins(...) return Mixin({}, ...) end
function Clamp(v, a, b) return math.min(math.max(v, a), b) end
floor, ceil, abs, max, min, sqrt = math.floor, math.ceil, math.abs, math.max, math.min, math.sqrt
mod = math.fmod
bit = bit or require("bit")

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------
local failures = 0
local function report(where, err)
    failures = failures + 1
    -- (the traceback's lines in the addons only)
    local lines = {}
    for line in tostring(err):gmatch("[^\n]+") do
        if not line:find("loadcheck.lua") and not line:find("%[C%]") and line ~= "stack traceback:" then
            lines[#lines + 1] = line
        end
    end
    print("  ERROR " .. where .. ": " .. table.concat(lines, "\n      "))
end

local function readToc(folder)
    local fh = io.open(ROOT .. folder .. "/" .. folder .. ".toc")
    if not fh then return nil end
    local toc = { files = {}, deps = {}, opt = {} }
    for line in fh:lines() do
        line = line:gsub("\r", "")
        local tag, value = line:match("^##%s*([%w%-]+):%s*(.-)%s*$")
        if tag == "Dependencies" or tag == "RequiredDeps" then
            for d in value:gmatch("[^,%s]+") do toc.deps[#toc.deps + 1] = d end
        elseif tag == "OptionalDeps" then
            for d in value:gmatch("[^,%s]+") do toc.opt[#toc.opt + 1] = d end
        elseif not line:match("^#") and line:match("%S") then
            toc.files[#toc.files + 1] = line:match("^%s*(.-)%s*$")
        end
    end
    fh:close()
    return toc
end

local function loadAddon(folder, loaded, wanted)
    if loaded[folder] then return true end
    local toc = readToc(folder)
    if not toc then return false end
    loaded[folder] = "loading"
    for _, d in ipairs(toc.deps) do
        -- (another author's addon (Spoken): not in this repo, taken as
        -- there, the API stub standing in for it)
        if readToc(d) and (not wanted[d] or not loadAddon(d, loaded, wanted)) then
            print("  " .. folder .. ": missing dependency " .. d .. " (not loaded)")
            loaded[folder] = nil
            return false
        end
    end
    for _, d in ipairs(toc.opt) do
        if wanted[d] then loadAddon(d, loaded, wanted) end
    end
    local private = {}
    for _, file in ipairs(toc.files) do
        if file:match("%.lua$") then
            local chunk, err = loadfile(ROOT .. folder .. "/" .. file)
            if not chunk then
                report(folder .. "/" .. file, err)
            else
                local ok, e = xpcall(function() return chunk(folder, private) end, debug.traceback)
                if not ok then report(folder .. "/" .. file, e) end
            end
        end
    end
    loaded[folder] = true
    loaded[#loaded + 1] = folder
    return true
end

local function fire(event, ...)
    local args = { ... }
    for _, f in ipairs(frames) do
        local fn = f.__scripts.OnEvent
        if fn and f.__events[event] then
            local ok, e = xpcall(function() fn(f, event, unpack(args)) end, debug.traceback)
            if not ok then report("event " .. event .. " (" .. tostring(f.__name) .. ")", e) end
        end
    end
end

local function run(folders, checks)
    -- (each one's required addons with it, as the game insists on them)
    local wanted = {}
    local function want(f)
        if wanted[f] then return end
        wanted[f] = true
        local toc = readToc(f)
        for _, d in ipairs(toc and toc.deps or {}) do
            if readToc(d) then
                want(d)
                table.insert(folders, 1, d)
            end
        end
    end
    for _, f in ipairs({ unpack(folders) }) do want(f) end
    local loaded = {}
    for _, f in ipairs(folders) do loadAddon(f, loaded, wanted) end
    for _, f in ipairs(loaded) do fire("ADDON_LOADED", f) end
    fire("VARIABLES_LOADED")
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD", true, false)
    for _, check in ipairs(checks or {}) do
        local ok, e = xpcall(check.fn, debug.traceback)
        if not ok then report("check " .. check.name, e) end
    end
end

-- The folders with a TOC
local function allFolders()
    local list = {}
    local p = io.popen("ls -d " .. ROOT .. "ImprovedForever*/ 2>/dev/null")
    for line in p:lines() do
        local name = line:match("([^/]+)/?$")
        if name and readToc(name) then list[#list + 1] = name end
    end
    p:close()
    table.sort(list)
    return list
end

-- After loading: open each panel the modules give (what a player does first)
local CHECKS = {
    -- (a secure button makes every frame above it protected: ours under the gamepad bar's holder
    -- would have the bar's own Show / Hide blocked in a fight)
    { name = "no secure frame under the gamepad bar", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local IN = IF and IF.Interface
        local holder = rawget(_G, "ImprovedForeverGamepadBar")
        if not (holder and IN.RecentLoot) then return end
        IN.RecentLoot.Refresh()
        local made = false
        for _, f in ipairs(frames) do
            local template = rawget(f, "__template")
            if type(template) == "string" and template:find("Secure") then
                made = made or (f.__name or ""):find("^ImprovedForeverRecentUse") ~= nil
                local up = f.__parent
                while type(up) == "table" do
                    if up == holder then
                        print("  secure frame under the gamepad bar: " .. tostring(f.__name))
                        error("the gamepad bar would be protected")
                    end
                    up = rawget(up, "__parent")
                end
            end
        end
        if not made then error("the recent loot tiles were not made: nothing checked") end
    end },
    -- (Immersion: nameplates in a dungeon, where the game answers secrets: ours stay, and the game's
    -- own look is never left hidden on a frame it pooled)
    { name = "nameplates in a dungeon", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local IN = IF and IF.Interface
        if not (IN and IN.Nameplates) then return end
        local function expect(ok, message)
            if not ok then print("  nameplates: " .. message) error("nameplates failed") end
        end
        -- (a secret: any arithmetic or comparison on it is an error)
        local meta = {}
        for _, op in ipairs({ "__add", "__sub", "__mul", "__div", "__unm", "__lt", "__le", "__concat" }) do
            meta[op] = function() error("attempt to use a secret value") end
        end
        local SECRET = setmetatable({}, meta)
        local was = {
            issecret = rawget(_G, "issecretvalue"), isUnit = rawget(_G, "UnitIsUnit"),
            plate = rawget(_G, "C_NamePlate"), related = C_QuestLog.UnitIsRelatedToActiveQuest,
            raid = rawget(_G, "GetRaidTargetIndex"), widgets = rawget(_G, "UnitNameplateShowsWidgetsOnly"),
            width = frameMeta.GetStringWidth, fade = IF.Focus.Fade, print = IF.Print, combo = IN.ComboCount,
        }
        local plates, hidden, said, combos = {}, {}, nil, 0
        issecretvalue = function(v) return v == SECRET end
        UnitNameplateShowsWidgetsOnly = function() return false end
        UnitIsUnit = function(_, other) return other == "target" and SECRET or false end
        GetRaidTargetIndex = function() return SECRET end
        C_QuestLog.UnitIsRelatedToActiveQuest = function() return true end
        C_NamePlate = { GetNamePlateForUnit = function(u) return plates[u] end }
        frameMeta.GetStringWidth = function() return SECRET end
        IF.Focus.Fade = function(region, on) hidden[region] = on or nil end
        IF.Print = function(m) said = m end
        IN.ComboCount = function() combos = combos + 1 return 3 end

        local ok, e = pcall(function()
            local look = Frame()
            plates.nameplate1 = Frame()
            plates.nameplate1.UnitFrame = look
            fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
            expect(not said, tostring(said))
            expect(hidden[look], "our plate isn't in place of the game's")
            expect(combos == 0, "a secret 'is it your target' was used as a yes")
            fire("RAID_TARGET_UPDATE")
            expect(not said and hidden[look], "ours gone after a refresh: " .. tostring(said))
            -- (as the game: its look off the plate and pooled before our event)
            plates.nameplate1.UnitFrame = false
            fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
            expect(not hidden[look], "the game's pooled look left hidden")

            -- (an unforeseen error: the game's look back; after a loading screen ours again)
            local display = IN.DisplayName
            IN.DisplayName = function() error("unforeseen") end
            plates.nameplate1.UnitFrame = look
            fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
            IN.DisplayName = display
            expect(said and not hidden[look], "after an error the game's look stays hidden")
            fire("PLAYER_LEAVING_WORLD")
            fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
            expect(hidden[look], "ours didn't come back after a loading screen")
            fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
        end)
        issecretvalue, UnitIsUnit, C_NamePlate = was.issecret, was.isUnit, was.plate
        GetRaidTargetIndex, UnitNameplateShowsWidgetsOnly = was.raid, was.widgets
        C_QuestLog.UnitIsRelatedToActiveQuest = was.related
        frameMeta.GetStringWidth, IF.Focus.Fade, IF.Print, IN.ComboCount = was.width, was.fade, was.print, was.combo
        if not ok then error(e, 0) end
    end },
    -- (Immersion: the NPC dialog in a dungeon, where the NPC's name and its width are secrets: ours
    -- shows; after any other error the game's window keeps that talk and ours is back at the next)
    { name = "npc dialog in a dungeon", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local IN = IF and IF.Interface
        if not (IN and IN.NpcDialog) then return end
        local tick
        for _, f in ipairs(frames) do
            local fn = f.__scripts.OnUpdate
            if fn and debug.getinfo(fn, "S").source:find("NpcDialog", 1, true) then
                tick = function() fn(f, 0.01) end
            end
        end
        local function expect(ok, message)
            if not ok then print("  npc dialog: " .. message) error("npc dialog failed") end
        end
        local meta = {}
        for _, op in ipairs({ "__add", "__sub", "__mul", "__div", "__unm", "__lt", "__le", "__concat" }) do
            meta[op] = function() error("attempt to use a secret value") end
        end
        local SECRET = setmetatable({}, meta)
        local was = {
            issecret = rawget(_G, "issecretvalue"), unitName = UnitName, gossip = rawget(_G, "GossipFrame"),
            quest = rawget(_G, "QuestFrame"), info = rawget(_G, "C_GossipInfo"), width = frameMeta.GetStringWidth,
            fade = IF.Focus.Fade, print = IF.Print,
        }
        local hidden, said = {}, nil
        issecretvalue = function(v) return v == SECRET end
        UnitName = function() return SECRET end
        frameMeta.GetStringWidth = function() return SECRET end
        IF.Focus.Fade = function(region, on) hidden[region] = on or nil end
        IF.Print = function(m) said = m end
        local gossip = Frame()
        GossipFrame, QuestFrame = gossip, Frame()
        QuestFrame:Hide()
        local broken = false
        C_GossipInfo = {
            GetText = function() if broken then error("unforeseen") end return "Hello." end,
            GetAvailableQuests = function() return {} end,
            GetActiveQuests = function() return {} end,
            GetOptions = function() return { { orderIndex = 0, name = "Trade", icon = 1 } } end,
        }

        local ok, e = pcall(function()
            expect(tick, "its ticker wasn't found")
            tick()
            expect(not said, tostring(said))
            expect(hidden[gossip], "ours isn't in place of the game's window")
            gossip:Hide()
            tick()
            expect(not hidden[gossip], "the game's window left hidden once closed")

            gossip:Show()
            tick()
            broken = true
            IN.NpcDialog.Apply()
            tick()
            expect(said and not hidden[gossip], "after an error the game's window stays hidden")
            broken = false
            tick()
            expect(not hidden[gossip], "ours took the talk back before its window closed")
            gossip:Hide()
            tick()
            gossip:Show()
            tick()
            expect(hidden[gossip], "ours didn't come back at the next talk")
            gossip:Hide()
            tick()
        end)
        issecretvalue, UnitName, C_GossipInfo = was.issecret, was.unitName, was.info
        GossipFrame, QuestFrame = was.gossip, was.quest
        frameMeta.GetStringWidth, IF.Focus.Fade, IF.Print = was.width, was.fade, was.print
        if not ok then error(e, 0) end
    end },
    { name = "config panel", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        if IF and IF.Menu and IF.Menu.Open then
            IF.Menu.Open()
            for _, tab in ipairs(IF.Menu.TABS or {}) do IF.Menu.SetTab(tab.key) end
            IF.Menu.Close()
        end
    end },
    { name = "config panel presses", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        if not (IF and IF.Menu and #IF.Menu.TABS > 0) then return end
        local M = IF.Menu
        M.Open()
        for _, tab in ipairs(M.TABS) do
            M.SetTab(tab.key)
            for _, name in ipairs({ "DOWN", "DOWN", "RIGHT", "LEFT", "UP", "RT", "DOWN", "RIGHT", "LT",
                "Y", "UP", "LEFT", "A", "DOWN", "UP", "A", "B", "A", "B", "RT", "A", "DOWN", "A", "B" }) do
                if not M.IsOpen() then M.Open(tab.key) end
                M.Press(name)
            end
            local page = tab.page
            if page.StickStep then page:StickStep(1) M.Render() end
            if page.StickSide then page:StickSide(1) M.Render() end
        end
        M.Close()
    end },
    -- (Junk: a bag of reagents and ordinary white items; hold-all takes
    -- the junk and nothing else, class data as Forever's client has it)
    { name = "junk bulk", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local DS = IF and IF.Destroy
        if not DS then return end
        -- id = { name, quality, sell price, classID, subclassID }
        local ITEMS = {
            [5140] = { "Flash Powder", 1, 6, 15, 1 }, [2928] = { "Dust of Decay", 1, 5, 15, 1 },
            [8924] = { "Dust of Deterioration", 1, 25, 15, 1 }, [2930] = { "Essence of Pain", 1, 12, 15, 1 },
            [8923] = { "Essence of Agony", 1, 50, 15, 1 }, [5173] = { "Deathweed", 1, 25, 15, 1 },
            [5530] = { "Blinding Powder", 1, 125, 15, 0 }, [2589] = { "Linen Cloth", 1, 13, 7, 5 },
            [117] = { "Tough Jerky", 1, 1, 0, 5 },
            [1] = { "Grey Thing", 0, 5, 15, 0 },
        }
        local bag, gone = {}, {}
        local container, item, upgrades = C_Container, C_Item, IF.Upgrades
        IF.Upgrades = nil
        C_Container = {
            GetContainerNumSlots = function(b) return b == 0 and #bag or 0 end,
            GetContainerItemInfo = function(b, s)
                local id = b == 0 and bag[s]
                return id and { itemID = id, stackCount = 1 } or nil
            end,
            PickupContainerItem = function(_, s) gone.held, gone.slot = bag[s] or nil, s end,
        }
        C_Item = { GetItemInfo = function(id)
            local d = ITEMS[id]
            return d[1], "[" .. d[1] .. "]", d[2], 1, 1, nil, nil, nil, "", nil, d[3], d[4], d[5], 0
        end }
        local cursorHas, clear, delete = CursorHasItem, ClearCursor, DeleteCursorItem
        CursorHasItem = function() return gone.held ~= nil end
        ClearCursor = function() gone.held = nil end
        -- (as the game: one destroy per button press; a destroyed item
        -- leaves its slot empty)
        local calls = 0
        DeleteCursorItem = function()
            calls = calls + 1
            gone[#gone + 1] = gone.held
            for s, id in pairs(bag) do
                if id == gone.held and s == gone.slot then bag[s] = false end
            end
            gone.held = nil
        end

        -- (printed: the report drops this file's own lines)
        local function expect(ok, message)
            if not ok then print("  junk bulk: " .. message) error("junk bulk failed") end
        end
        local function run(ids)
            bag = ids
            for i = #gone, 1, -1 do gone[i] = nil end
            IF.ItemValue.Changed()
            DS.items = DS.Scan()
            DS.DestroyNext()
            table.sort(gone)
            return table.concat(gone, ",")
        end
        local whites = { 5140, 2928, 8924, 2930, 8923, 5173, 5530, 2589, 117 }
        -- (the panel itself: rendered, and Square held only with junk to take)
        local function held(ids)
            bag = ids
            IF.ItemValue.Changed()
            DS.Open()
            DS.Press("X", true)
            local on = DS.holdStart ~= nil
            DS.holdStart = nil
            DS.Close()
            DS.panel:Hide()
            return on
        end
        -- (the game's own focus: nothing of it in the stand-in to dim)
        local input, dim = IF.Input.Pad, DS.HideNativeFocus
        DS.HideNativeFocus = function() end
        for _, pad in ipairs({ true, false }) do
            IF.Input.Pad = function() return pad end
            expect(not held(whites), "only white items: Square's hold started")
            expect(held({ 1, 117 }), "junk in the bags: Square's hold didn't start")
        end
        IF.Input.Pad, DS.HideNativeFocus = input, dim

        local got = run(whites)
        expect(got == "", "only white items: destroyed " .. got)
        local mixed = { 1 }
        for _, id in ipairs(whites) do mixed[#mixed + 1] = id end
        got = run(mixed)
        expect(got == "1", "junk and white items: destroyed '" .. got .. "', wanted '1'")
        for _, e in ipairs(DS.items) do
            local d = ITEMS[e.itemID]
            if d[4] == 15 and d[2] > 0 then
                expect(e.verdict == "keep", d[1] .. ": " .. e.verdict .. ", wanted keep")
            end
        end

        -- (three junk: a hold each, one destroy call per hold, the count
        -- said; nothing on the press; the whites stay)
        local said, print_ = nil, IF.Print
        IF.Print = function(m) said = m end
        bag = { 1, 117, 1, 2589, 1 }
        for i = #gone, 1, -1 do gone[i] = nil end
        IF.ItemValue.Changed()
        DS.HideNativeFocus = function() end
        local vendor = DS.AtVendor
        DS.AtVendor = function() return false end
        DS.Open()
        for left = 2, 0, -1 do
            calls = 0
            DS.Press("X", true)
            expect(calls == 0, "destroyed on the press")
            DS.holdStart = GetTime() - 5
            DS.Press("X", false)
            expect(calls == 1, calls .. " destroy calls in one press")
            expect(said:find(left == 0 and "no junk left" or (left .. " junk left"), 1, true),
                "wrong count, wanted " .. left .. ": " .. tostring(said))
            IF.ItemValue.Changed()
            DS.Refresh()
        end
        expect(table.concat(gone, ",") == "1,1,1", "destroyed " .. table.concat(gone, ","))
        expect(not DS.HasAll(), "no junk left, hold still offered")
        DS.Close()
        DS.panel:Hide()
        DS.HideNativeFocus, IF.Print, DS.AtVendor = dim, print_, vendor

        C_Container, C_Item, IF.Upgrades = container, item, upgrades
        CursorHasItem, ClearCursor, DeleteCursorItem = cursorHas, clear, delete
        IF.ItemValue.Changed()

        -- (the swap: money and currency need no room, the item is looted)
        local frame, count, kind, has, take, types =
            LootFrame, GetNumLootItems, GetLootSlotType, LootSlotHasItem, LootSlot, Enum.LootSlotType
        Enum.LootSlotType = { None = 0, Item = 1, Money = 2, Currency = 3 }
        local slots, looted = { 2, 3, 1 }, {}
        LootFrame = { IsShown = function() return true end }
        GetNumLootItems = function() return #slots end
        GetLootSlotType = function(s) return slots[s] end
        LootSlotHasItem = function() return true end
        LootSlot = function(s) looted[#looted + 1] = s end
        local origin = DS.origin
        DS.origin = "loot"
        DS.LootAfter()
        -- (the loot listener alone: the stand-in's bags can't list items)
        for _, f in ipairs(frames) do
            if f.__events.LOOT_OPENED and f.__events.BAG_UPDATE_DELAYED then
                f.__scripts.OnEvent(f, "BAG_UPDATE_DELAYED")
            end
        end
        DS.origin = origin
        LootFrame, GetNumLootItems, GetLootSlotType, LootSlotHasItem, LootSlot, Enum.LootSlotType =
            frame, count, kind, has, take, types
        expect(table.concat(looted, ",") == "3", "swap looted slot '" .. table.concat(looted, ",") .. "', wanted '3'")
    end },
    -- (where a reagent is bought: what vendors always have, not what one has a
    -- few of, nor what only the Darkmoon Faire sells: Rugged Leather)
    { name = "task vendors", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local TK = IF and IF.Tasks
        if not TK then return end
        local function expect(id, want, what)
            if TK.FromVendor(id) ~= want then
                error(what .. ": from a vendor " .. tostring(not want) .. ", wanted " .. tostring(want))
            end
        end
        local count, item, merchant, db, char = GetMerchantNumItems, GetMerchantItemID, C_MerchantFrame, IF.db, IF.charDB
        local stock = { { 900001, -1 }, { 900002, 3 }, { 900003, 0 }, { 8170, 2 } }
        IF.db, IF.charDB = setmetatable({ vendorItems = { [8170] = true } }, { __index = db }), char or {}
        GetMerchantNumItems = function() return #stock end
        GetMerchantItemID = function(i) return stock[i][1] end
        C_MerchantFrame = { GetItemInfo = function(i) return { numAvailable = stock[i][2] } end }
        fire("MERCHANT_SHOW")
        GetMerchantNumItems, GetMerchantItemID, C_MerchantFrame = count, item, merchant
        local ok, err = pcall(function()
            expect(900001, true, "always in stock")
            expect(900002, false, "three left")
            expect(900003, false, "sold out")
            expect(8170, false, "Rugged Leather")
            expect(2320, true, "Coarse Thread")
            if IF.Wiki then
                expect(4234, false, "Heavy Leather")
                expect(4371, true, "Bronze Tube")
            end
        end)
        IF.db, IF.charDB = db, char
        if not ok then error(err, 0) end
    end },
    -- (Add Task's panel: opened, it has a place on screen and Escape closes it;
    -- a frame with no point is never drawn)
    { name = "add task panel placed", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        if not (IF and IF.TaskCraft) then return end
        local panel, points, escape = _G.ImprovedForeverTask, 0, false
        local bind, dim = SetOverrideBindingClick, IF.Focus.DimNative
        IF.Focus.DimNative = function() end
        SetOverrideBindingClick = function(f, _, key) if f == panel and key == "ESCAPE" then escape = true end end
        panel.SetPoint = function() points = points + 1 end
        panel.__shown = true
        panel.__scripts.OnShow(panel)
        panel.__shown = false
        panel.__scripts.OnHide(panel)
        SetOverrideBindingClick, IF.Focus.DimNative = bind, dim
        panel.SetPoint = nil
        if points == 0 then error("shown with no place on screen") end
        if not escape then error("Escape doesn't close it") end
    end },
    -- (the auction module's windows: closed, Escape is the game's again; a
    -- SetScript after EscapeClose drops the hook that clears its binding)
    { name = "auction escape released", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        if not (IF and rawget(_G, "ImprovedForeverTasksMenu")) then return end
        local bound, left = {}, {}
        local bind, clear, dim = SetOverrideBindingClick, ClearOverrideBindings, IF.Focus.DimNative
        SetOverrideBindingClick = function(owner, _, key) if key == "ESCAPE" then bound[owner] = true end end
        ClearOverrideBindings = function(owner) bound[owner] = nil end
        IF.Focus.DimNative = function() end
        local ok, err = pcall(function()
            for _, name in ipairs({ "ImprovedForeverVendorTasks", "ImprovedForeverAuctionConfirm",
                "ImprovedForeverTasksMenu", "ImprovedForeverTasksQuantity", "ImprovedForeverTask" }) do
                local f = _G[name]
                local shown = f.__shown
                f.__shown = true
                if f.__scripts.OnShow then f.__scripts.OnShow(f) end
                if not bound[f] then left[#left + 1] = name .. " (Escape not taken)" end
                f.__shown = false
                if f.__scripts.OnHide then f.__scripts.OnHide(f) end
                if bound[f] then left[#left + 1] = name .. " (Escape kept after closing)" end
                f.__shown = shown
            end
        end)
        SetOverrideBindingClick, ClearOverrideBindings, IF.Focus.DimNative = bind, clear, dim
        if not ok then error(err, 0) end
        if #left > 0 then
            print("  auction escape released: " .. table.concat(left, ", "))
            error("Escape binding left")
        end
    end },
    -- (the Wiki and its map: combat starting with either up, and either closed
    -- while in combat, leaves nothing of ours holding a button)
    { name = "wiki stuck input", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local LB = IF and IF.Wiki
        if not (LB and LB.ShowOnMap) then return end
        local function expect(ok, message)
            if not ok then print("  wiki stuck input: " .. message) error("wiki stuck input failed") end
        end
        -- (as the game: showing and hiding run their scripts; bindings can't
        -- change in the lockdown, which begins after PLAYER_REGEN_DISABLED)
        local show, hide, enable = frameMeta.Show, frameMeta.Hide, rawget(frameMeta, "EnableGamePadButton")
        local lock, bindClick, clearBinds = InCombatLockdown, SetOverrideBindingClick, ClearOverrideBindings
        local cmap, uiMap, dim, glow = C_Map, LB.UiMap, IF.Focus.DimNative, IF.Focus.Glow
        local combat, bound, pads, backwards = false, {}, {}, false
        local function turn(f, on, script)
            if f.__shown == on then return end
            f.__shown = on
            if f.__scripts[script] then f.__scripts[script](f) end
        end
        function frameMeta.Show(f) turn(f, true, "OnShow") end
        function frameMeta.Hide(f) turn(f, false, "OnHide") end
        function frameMeta.EnableGamePadButton(f, on) pads[f] = on or nil end
        InCombatLockdown = function() return combat end
        SetOverrideBindingClick = function(owner)
            expect(not combat, "a binding set in the lockdown")
            bound[owner] = true
        end
        ClearOverrideBindings = function(owner)
            expect(not combat, "bindings cleared in the lockdown")
            bound[owner] = nil
        end
        IF.Focus.DimNative, IF.Focus.Glow = function() end, function() end
        C_Map = { GetMapArtLayers = function()
            return { { layerWidth = 100, layerHeight = 100, tileWidth = 100, tileHeight = 100 } }
        end, GetMapArtLayerTextures = function() return { 1 } end,
            GetMapInfo = function() return { name = "Zone" } end }
        LB.UiMap = function() return 1 end

        local book = LB.book
        local page = { heading = function() return { title = "Page" } end, notes = function() return {}, nil, {} end }
        local line = { plain = "Thing", spot = { area = 1, x = 50, y = 50 } }
        local function clean(when)
            expect(not book.window.__shown, when .. ": the book is up")
            local map = rawget(_G, "ImprovedForeverWikiMap")
            expect(not (map and map.__shown), when .. ": the map is up")
            expect(next(pads) == nil, when .. ": a catcher still has the pad")
            -- (the other modules' own world bindings are none of the Wiki's)
            expect(not bound[book.window] and not (map and bound[map]), when .. ": an override binding is left")
        end
        local function startCombat()
            local list = {}
            for i, f in ipairs(frames) do list[backwards and #frames + 1 - i or i] = f end
            for _, f in ipairs(list) do
                if f.__events.PLAYER_REGEN_DISABLED and f.__scripts.OnEvent then
                    f.__scripts.OnEvent(f, "PLAYER_REGEN_DISABLED")
                end
            end
            combat = true
        end
        local function endCombat()
            combat = false
            fire("PLAYER_REGEN_ENABLED")
        end
        local function open(map)
            page.tab, page.views = nil, nil
            book:Open(page)
            expect(book.window.__shown, "the book didn't open")
            if map then expect(LB.ShowOnMap(line), "the map didn't open") end
        end
        local function body()
            -- (whichever the game calls first as combat starts: the handlers in
            -- the order they were made, then the other way round)
            for _, reverse in ipairs({ false, true }) do
                backwards = reverse
                bound, pads = {}, {}
                for _, map in ipairs({ false, true }) do
                    local name = map and "map" or "book"
                    open(map)
                    if map then rawget(_G, "ImprovedForeverWikiMap"):Hide() end
                    book:Close()
                    clean(name .. " closed out of combat")
                    open(map)
                    startCombat()
                    clean(name .. " up as combat starts")
                    endCombat()
                    clean(name .. " up, after the combat")
                end
            end
        end
        local ok, err = pcall(body)

        frameMeta.Show, frameMeta.Hide, frameMeta.EnableGamePadButton = show, hide, enable
        InCombatLockdown, SetOverrideBindingClick, ClearOverrideBindings = lock, bindClick, clearBinds
        C_Map, LB.UiMap, IF.Focus.DimNative, IF.Focus.Glow = cmap, uiMap, dim, glow
        if not ok then error(err, 0) end
    end },
    -- (fishing mode's R2: never taken while held, given back on its press so
    -- the release is the game's, ours again once let go: else the crossbar
    -- can stay on R2's bar)
    { name = "fishing r2 release", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local F = IF and IF.Fishing
        local button = rawget(_G, "ImprovedForeverFishingCast")
        if not (F and F.Apply and button) then return end
        local KEY = "PADRTRIGGER"
        local clock = rawget(_G, "ImprovedForeverFishingBinds")
        local held, mode, owners = false, true, {}
        local keyDown, bindClick, clearBinds = IsKeyDown, SetOverrideBindingClick, ClearOverrideBindings
        local lock, inMode, inGame = InCombatLockdown, F.InMode, IF.Binds.InGame
        IsKeyDown = function(key) return key == KEY and held end
        InCombatLockdown = function() return false end
        SetOverrideBindingClick = function(owner, _, key) if key == KEY then owners[owner] = true end end
        ClearOverrideBindings = function(owner) owners[owner] = nil end
        F.InMode = function() return mode end
        IF.Binds.InGame = function() return true end
        local function ours() return next(owners) ~= nil end
        local function expect(ok, message)
            if not ok then print("  fishing r2 release: " .. message) error("fishing r2 release failed") end
        end
        local ok, err = pcall(function()
            mode = false
            F.Apply()
            mode, held = true, true
            F.Apply()
            expect(not ours(), "taken while held")
            held = false
            F.Apply()
            expect(owners[button], "not the button's own binding: its secure click can't clear it")
            -- (the press: the secure click clears the button's binding)
            expect(button:GetAttribute("ic-give-back") == KEY, "the press doesn't give the key back")
            held, owners[button] = true, nil
            button.__scripts.OnClick(button, "LeftButton", true)
            clock.__scripts.OnUpdate(clock, 1)
            expect(not ours(), "taken again before it was let go")
            held = false
            clock.__scripts.OnUpdate(clock, 0.001)
            expect(ours(), "not ours again on the frame it was let go")
            -- (a wheel opened with R2 held: R2 let go is the wheel's)
            local ring = rawget(_G, "ImprovedForeverRing")
            _G.ImprovedForeverRing = { IsShown = function() return true end }
            held, owners[button] = true, nil
            button.__scripts.OnClick(button, "LeftButton", true)
            held = false
            clock.__scripts.OnUpdate(clock, 0.001)
            local taken = ours()
            _G.ImprovedForeverRing = ring
            expect(not taken, "taken from an open wheel")
            clock.__scripts.OnUpdate(clock, 1)
            expect(ours(), "not ours again once the wheel closed")
            -- (a fight begun in the mode: R2 the game's before the lockdown)
            clock.__scripts.OnEvent(clock, "PLAYER_REGEN_DISABLED")
            expect(not ours(), "still ours as a fight starts")
            F.Apply()
            expect(not ours(), "taken back as the fight starts")
            clock.__scripts.OnEvent(clock, "PLAYER_REGEN_ENABLED")
            expect(ours(), "not ours again after the fight")
            mode = false
            F.Apply()
            expect(not ours(), "still ours out of the mode")
        end)
        IsKeyDown, SetOverrideBindingClick, ClearOverrideBindings = keyDown, bindClick, clearBinds
        InCombatLockdown, F.InMode, IF.Binds.InGame = lock, inMode, inGame
        if not ok then error(err, 0) end
    end },
    -- (the Wheel module: a wheel of each kind made, built and shown)
    { name = "wheel kinds", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local MW, KD = IF and IF.MyWheels, IF and IF.WheelKinds
        if not (MW and KD and IF.Menu) then return end
        local M = IF.Menu
        M.Open()
        M.SetTab("wheel")
        for _, kind in ipairs(KD.ORDER) do
            if #MW.List() >= MW.MAX then table.remove(MW.List(), 1) end
            local id = MW.Create(kind.key)
            IF.RingBuilders[MW.RingKey(id)]()
            MW.Page.key = MW.RingKey(id)
            for _, name in ipairs({ "RIGHT", "RT", "A", "Y", "X", "LEFT" }) do
                if not M.IsOpen() then M.Open("wheel") end
                M.Press(name)
            end
        end
        if KD.Equip then KD.Equip({ item = 1, slot = 13 }) end
        M.Close()
    end },
    -- (the chat keyboard's default place: over the game's gamepad bar, a moved one kept)
    { name = "chat keyboard place", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local CK = IF and IF.ChatKeyboard
        if not CK then return end
        local function expect(ok, message)
            if not ok then print("  chat keyboard: " .. message) error("chat keyboard failed") end
        end
        local board = rawget(_G, "ImprovedForeverChatKeyboard")
        expect(board, "no board")
        local bar, width = rawget(_G, "GamepadMainActionBarFrame"), rawget(UIParent, "__w")
        local setPoint, st = rawget(board, "SetPoint"), IF.db.chatKeyboard
        local IN = IF.Interface
        local pad = IN and IN.Settings().pad
        if IN then IN.Settings().pad = false end
        UIParent.__w = 1600
        -- (the game's bar as Edit Mode's preset puts it: 656 x 202, 110 up, in the middle)
        local rect, shown = { 472, 110, 656, 202 }, true
        GamepadMainActionBarFrame = {
            IsVisible = function() return shown end,
            GetEffectiveScale = function() return 1 end,
            GetRect = function() return unpack(rect) end,
        }
        local point
        rawset(board, "SetPoint", function(_, ...) point = { ... } end)
        local function place(settings)
            IF.db.chatKeyboard = settings
            CK.Place()
            return point[4], point[5]
        end
        local ok, err = xpcall(function()
            local x, y = place({})
            expect(x == 0 and y == 328, "the default clears the bar, got " .. tostring(y))
            IF.db.chatKeyboard.offsetY = 10
            CK.Place()
            expect(point[5] == 338, "sliding up from the default goes on from it")
            expect(select(2, place({ offsetX = 0, offsetY = 0 })) == 328, "a saved 0 / 0 is the default")
            expect(select(2, place({ offsetY = 240 })) == 280, "a height saved before is kept")
            x, y = place({ offsetX = -300 })
            expect(x == -300 and y == 40, "a side move saved before is kept")
            expect(select(2, place({ scale = 200 })) == 164, "the scale: the same height on screen")
            local art = { IsVisible = function() return true end, GetTop = function() return 344 end }
            GamepadMainActionBarFrame.PageUnit = { LeftShoulderBackground = art, RightShoulderBackground = art }
            expect(select(2, place({})) == 360, "over the LB / RB icons too")
            GamepadMainActionBarFrame.PageUnit = nil
            shown = false
            expect(select(2, place({})) == 40, "no bar: low")
            shown, rect = true, { 0, 110, 400, 202 }
            expect(select(2, place({})) == 40, "the bar moved aside: low")
            rect = { 472, 700, 656, 202 }
            expect(select(2, place({})) == 40, "the bar moved up: low")
            rect = {}
            expect(select(2, place({})) == 40, "no geometry yet: low")
            rect = { 472, 110, 656, 202 }
            if IN then
                IN.Settings().pad = true
                expect(select(2, place({})) == 40, "Immersion draws the bar: low")
                IN.Settings().pad = false
            end
            place({ position = "left" })
            expect(point[1] == "LEFT" and point[4] == 40 and point[5] == 0, "a side is as before")
        end, debug.traceback)
        GamepadMainActionBarFrame, UIParent.__w = bar, width
        rawset(board, "SetPoint", setPoint)
        IF.db.chatKeyboard = st
        if IN then IN.Settings().pad = pad end
        if not ok then error(err, 0) end
    end },
    -- (a spell slot's colour: the game's answers faked, a secret range one too)
    { name = "wheel slot tint", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        if not (IF and IF.SlotState) then return end
        local function expect(ok, message)
            if not ok then print("  slot tint: " .. message) error("slot tint failed") end
        end
        local meta = {}
        for _, op in ipairs({ "__add", "__lt", "__le", "__concat" }) do
            meta[op] = function() error("attempt to use a secret value") end
        end
        local SECRET = setmetatable({}, meta)
        local was = { issecret = rawget(_G, "issecretvalue"), spell = rawget(_G, "C_Spell"),
            exists = UnitExists, index = rawget(_G, "GetMacroIndexByName"), macro = rawget(_G, "GetMacroSpell") }
        local a = { inRange = true, usable = true, noPower = false, target = true, harmful = false }
        issecretvalue = function(v) return v == SECRET end
        UnitExists = function() return a.target end
        GetMacroIndexByName = function() return 1 end
        GetMacroSpell = function() return 5 end
        C_Spell = {
            IsSpellInRange = function() return a.inRange end,
            IsSpellUsable = function() return a.usable, a.noPower end,
            IsSpellHarmful = function() return a.harmful end,
            IsSpellHelpful = function() return false end,
            SpellHasRange = function() return true end,
        }
        local spell = { type = "spell", spellID = 5 }
        local ok, err = xpcall(function()
            expect(IF.SlotState(spell) == nil, "usable, in range: no colour")
            a.inRange = false
            expect(IF.SlotState(spell) == "range", "out of range: red")
            expect(IF.SlotState({ type = "macro", macroName = "m" }) == "range", "a macro's spell too")
            expect(IF.SlotState({ type = "item", value = "item:1" }) == nil, "an item: no colour")
            a.inRange, a.usable, a.noPower = nil, false, true
            expect(IF.SlotState(spell) == "power", "out of power: blue")
            a.noPower = false
            expect(IF.SlotState(spell) == "unusable", "unusable: grey")
            a.usable, a.target, a.harmful = true, false, true
            expect(IF.SlotState(spell) == "range", "harmful, no target: red")
            a.harmful = false
            expect(IF.SlotState(spell) == nil, "helpful, no target: no colour")
            a.target, a.inRange = true, SECRET
            local state, hidden = IF.SlotState(spell)
            expect(state == nil and hidden == SECRET, "a secret range goes to the cover")
            a.usable = SECRET
            expect(IF.SlotState(spell) == nil, "a secret usability: no colour")
            local slot = { icon = Frame(), cover = Frame() }
            IF.TintSlot(slot, spell)
            IF.TintSlot(slot, nil)
        end, debug.traceback)
        issecretvalue, C_Spell, UnitExists = was.issecret, was.spell, was.exists
        GetMacroIndexByName, GetMacroSpell = was.index, was.macro
        if not ok then error(err, 0) end
    end },
    -- (the Consumables wheel's tick list: 25 kinds in the bags, one over the
    -- wheel's 24; left out ones, only ticked ones, and its page on the pad)
    { name = "consumables filter", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local Filter, MW = IF and IF.ConsumableFilter, IF and IF.MyWheels
        if not (Filter and MW and IF.Menu) then return end
        local function expect(ok, message)
            if not ok then print("  consumables: " .. message) error("consumables failed") end
        end
        local container, item, instant, db = C_Container, C_Item, GetItemInfoInstant, IF.charDB.consumableFilter
        IF.charDB.consumableFilter = nil
        local carried = 25
        C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and carried or 0 end,
            GetContainerItemID = function(_, slot) return slot <= carried and 100 + slot or nil end }
        -- (food: item 101..124; 125 a flask, the last in order)
        GetItemInfoInstant = function(id) return id, "", "", "", 1, 0, id == 125 and 3 or 5 end
        C_Item = { GetItemNameByID = function(id) return "item " .. id end, GetItemCount = function() return 1 end }
        local M = IF.Menu
        local ok, err = xpcall(function()
            local function built()
                local entries = IF.RingBuilders.consumables()
                local has = {}
                for _, e in ipairs(entries) do has[e.value] = true end
                return entries, has
            end
            local entries, has = built()
            expect(#entries == 24 and not has["item:125"], "the first 24 kinds")
            Filter.Toggle(101)
            entries, has = built()
            expect(#entries == 24 and has["item:125"] and not has["item:101"], "left out: its slot goes to the next")
            Filter.ToggleOnly()
            entries = built()
            expect(#entries == 0 and entries.empty, "only ticked, none yet")
            Filter.Toggle(125)
            entries, has = built()
            expect(#entries == 1 and has["item:125"] and #entries.groups == 1, "only the ticked one")
            carried = 0
            local listed = Filter.LIST.entries()
            expect(#listed == 2 and listed[2].itemID == 125, "a ticked one none are left of is still listed")
            Filter.ToggleOnly()
            listed = Filter.LIST.entries()
            expect(#listed == 2 and listed[2].itemID == 101, "the left out list was kept")
            carried = 25
            IF.charDB.consumableFilter = nil
            M.Open()
            M.SetTab("wheel")
            for i, e in ipairs(MW.Page:Entries()) do
                if e.key == "consumables" then MW.Page:Select(i) end
            end
            M.Press("DOWN")
            M.Press("A")
            expect(not Filter.Only() and IF.charDB.consumableFilter.hidden[101], "Cross on the first item leaves it out")
            M.Press("A")
            expect(not Filter.Only() and not IF.charDB.consumableFilter.hidden[101], "Cross again takes it back")
            M.Press("UP")
            M.Press("A")
            expect(Filter.Only(), "Cross on the first card changes the way")
            M.Press("A")
            expect(not Filter.Only(), "and back")
        end, debug.traceback)
        M.Close()
        C_Container, C_Item, GetItemInfoInstant, IF.charDB.consumableFilter = container, item, instant, db
        if not ok then error(err, 0) end
    end },
    -- (an item whose data comes late: asked for, then listed)
    { name = "late item data", fn = function()
        local IF = rawget(_G, "ImprovedForever")
        local AC = IF and IF.Actions
        if not (AC and AC.OnItemsLoaded) then return end
        local function expect(ok, message)
            if not ok then print("  late item: " .. message) error("late item failed") end
        end
        local container, item, create, inventory = C_Container, C_Item, CreateFrame, GetInventoryItemID
        local loaded, asked, told, handler = false, 0, 0, nil
        GetInventoryItemID = function() return nil end
        C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
            GetContainerItemID = function(_, slot) return slot == 1 and 11951 or 2589 end }
        -- (2589: loaded, no use; 11951: a use, once its data is there)
        C_Item = { GetItemSpell = function(id) return id == 11951 and loaded and "Use" or nil end,
            IsItemDataCachedByID = function(id) return id ~= 11951 or loaded end,
            RequestLoadItemDataByID = function() asked = asked + 1 end,
            GetItemNameByID = function() return "Tuber" end, GetItemIconByID = function() return 1 end }
        CreateFrame = function()
            return { RegisterEvent = function() end, SetScript = function(_, _, fn) handler = fn end }
        end
        local ok, err = xpcall(function()
            AC.OnItemsLoaded(function() told = told + 1 end)
            local items
            for _, list in ipairs(AC.CATALOG) do if list.key == "items" then items = list end end
            expect(#items.entries() == 0, "not listed before its data")
            items.entries()
            expect(asked == 1 and handler, "asked for once, and only it")
            handler(nil, "GET_ITEM_INFO_RECEIVED", 2589, true)
            expect(told == 0, "another item's data: nothing")
            loaded = true
            handler(nil, "GET_ITEM_INFO_RECEIVED", 11951, true)
            expect(told == 1, "its data: the pickers told")
            expect(#items.entries() == 2, "listed under Bags")
        end, debug.traceback)
        C_Container, C_Item, CreateFrame, GetInventoryItemID = container, item, create, inventory
        if not ok then error(err, 0) end
    end },
}

local args = { ... }
if args[1] == "each" then
    -- Each module alone with the core, in a fresh state each time
    local all = allFolders()
    local script = arg and arg[0] or "tools/loadcheck.lua"
    local total = 0
    for _, folder in ipairs(all) do
        if folder ~= "ImprovedForever" then
            print("== ImprovedForever + " .. folder)
            local ok = os.execute("luajit " .. script .. " ImprovedForever " .. folder)
            if ok ~= 0 and ok ~= true then total = total + 1 end
        end
    end
    print("== all")
    local ok = os.execute("luajit " .. script .. " all")
    if ok ~= 0 and ok ~= true then total = total + 1 end
    os.exit(total == 0 and 0 or 1)
end
local folders = args[1] == "all" and allFolders() or args
run(folders, CHECKS)
print(failures == 0 and "  ok" or ("  " .. failures .. " error(s)"))
os.exit(failures == 0 and 0 or 1)
