local _, IQT = ...

-- Quest titles: a left click opens the quest on the map, and from addon code
-- that taints the map (opened later in combat, its pins are blocked:
-- SetPassThroughButtons). So a secure button of ours lies over our title and
-- passes the click to the same quest's title in the game's (unseen) tracker,
-- whose own code then opens the map, untainted. Out of combat only: in combat
-- the buttons are taken away and a click on our title focuses the quest
-- (Patch.lua: no map). A quest the game's tracker doesn't list: the same.
local Headers = {}
IQT.Headers = Headers

local pool, active = {}, {}   -- active: our title button -> secure button
local MODULES = { "QuestObjectiveTracker", "CampaignQuestObjectiveTracker", "BonusObjectiveTracker" }
local count = 0

-- The game's title button for our block's quest (read only)
local function Native(block)
	local ours = block.parentModule and block.parentModule.GetName and block.parentModule:GetName()
	local module = ours and _G[(ours:gsub("^IF", ""))]
	local native = module and module.GetExistingBlock and module:GetExistingBlock(block.id)
	return native and native.HeaderButton or nil
end

local function NewSecure()
	count = count + 1
	local b = CreateFrame("Button", "ImprovedForeverTrackerTitle" .. count, nil, "SecureActionButtonTemplate")
	b:SetParent(UIParent)
	b:SetFrameStrata("LOW")
	b:RegisterForClicks("AnyUp")
	-- (the left button only, whatever modifier is held)
	b:SetAttribute("*type1", "click")
	b:SetAttribute("useOnKeyDown", false)
	b:SetScript("OnEnter", function(self)
		local enter = self.visual and self.visual:GetScript("OnEnter")
		if enter then enter(self.visual) end
	end)
	b:SetScript("OnLeave", function(self)
		local leave = self.visual and self.visual:GetScript("OnLeave")
		if leave then leave(self.visual) end
	end)
	-- (found at the click: the game's blocks are pooled, one can move to
	-- another quest between our layouts)
	b:SetScript("PreClick", function(self)
		if InCombatLockdown() then return end
		local block = self.visual and self.visual:GetParent()
		self:SetAttribute("*clickbutton1", block and Native(block) or nil)
	end)
	-- (the right button: our own menu, as before)
	b:SetScript("PostClick", function(self, mouse)
		if mouse == "RightButton" and self.visual then
			self.visual:GetParent():OnHeaderClick(mouse)
		end
	end)
	return b
end

-- Over the title by its place on screen: a secure frame can't be anchored to
-- it (the title's own anchors lead to text: "Cannot anchor protected frames
-- to regions")
local function Place(b, visual)
	local left, bottom, width, height = visual:GetRect()
	if not left then return b:Hide() end
	local k = visual:GetEffectiveScale() / UIParent:GetEffectiveScale()
	b:ClearAllPoints()
	b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * k, bottom * k)
	b:SetSize(width * k, height * k)
	b:SetFrameLevel(visual:GetFrameLevel() + 10)
	b:Show()
end

local function Attach(visual)
	local b = active[visual]
	if not b then
		b = tremove(pool) or NewSecure()
		active[visual] = b
		b.visual = visual
	end
	Place(b, visual)
	visual:EnableMouse(false)
end

local function Detach(visual)
	local b = active[visual]
	if not b then return end
	active[visual] = nil
	b.visual = nil
	b:Hide()
	b:ClearAllPoints()
	b:SetAttribute("*clickbutton1", nil)
	visual:EnableMouse(true)
	pool[#pool + 1] = b
end

function Headers.Sync()
	if InCombatLockdown() then return end
	local shown = {}
	for _, name in ipairs(MODULES) do
		local module = _G["IF" .. name]
		for _, blocks in pairs(module and module.usedBlocks or {}) do
			for _, block in pairs(blocks) do
				local visual = block.HeaderButton
				if visual and block.id and visual:IsVisible() and Native(block) then
					shown[visual] = true
					Attach(visual)
				end
			end
		end
	end
	for visual in pairs(active) do
		if not shown[visual] then Detach(visual) end
	end
end

-- The titles move without a layout of ours too (their animations, Edit Mode):
-- the buttons follow, a few times a second
local follow, since = CreateFrame("Frame"), 0
follow:SetScript("OnUpdate", function(_, elapsed)
	since = since + elapsed
	if since < 0.1 or not next(active) or InCombatLockdown() then return end
	since = 0
	for visual, b in pairs(active) do
		if visual:IsVisible() then Place(b, visual) else Detach(visual) end
	end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		-- (still allowed here; a button left on screen could end up over
		-- another quest's title as the tracker moves)
		for visual in pairs(active) do Detach(visual) end
	else
		Headers.Sync()
	end
end)
