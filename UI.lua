-- Sieve: the selection window. Every category is a chip: click it to switch between Loot and Skip.
local _, ns = ...

local W, H = 680, 640
local PAD = 14
local COLUMNS = 3
local CHIP_H = 30
local GAP = 8

local C = {
	bg = { 0.06, 0.065, 0.08, 0.97 },
	edge = { 0.22, 0.24, 0.28, 1 },
	card = { 0.105, 0.11, 0.135, 1 },
	chip = { 0.15, 0.16, 0.19, 1 },
	chipSkip = { 0.27, 0.1, 0.11, 1 },
	accent = { 0.31, 0.82, 0.77, 1 },
	loot = { 0.36, 0.84, 0.45, 1 },
	skip = { 0.96, 0.36, 0.36, 1 },
	dim = { 0.6, 0.62, 0.66, 1 },
}

-- Icon for a category, from a familiar item of that kind; matched on the client's own category name.
local ICON_ITEMS = {
	{ "potion", 118 },
	{ "elixir", 2454 },
	{ "flask", 13510 },
	{ "scroll", 3012 },
	{ "bandage", 1251 },
	{ "enhancement", 2862 },
	{ "explosive", 4358 },
	{ "device", 4401 },
	{ "part", 4359 },
	{ "cloth", 2589 },
	{ "leather", 2318 },
	{ "metal", 2770 },
	{ "meat", 769 },
	{ "cooking", 769 },
	{ "herb", 765 },
	{ "elemental", 7068 },
	{ "enchant", 10940 },
	{ "jewel", 774 },
	{ "arrow", 2512 },
	{ "bullet", 2516 },
	{ "junk", 3300 },
	{ "pet", 8485 },
	{ "mount", 2414 },
	{ "holiday", 21100 },
	{ "reagent", 17030 },
	{ "recipe", 2553 },
	{ "book", 2553 },
	{ "pattern", 2553 },
	{ "schematic", 2553 },
	{ "formula", 2553 },
	{ "bag", 4496 },
	{ "key", 7146 },
	{ "gem", 774 },
	{ "trade", 2589 },
	{ "consumable", 6948 },
	{ "other", 6948 },
}
local CLASS_ICON = { [0] = 6948, [1] = 4496, [3] = 774, [5] = 17030, [6] = 2512, [7] = 2589, [8] = 2862, [9] = 2553, [13] = 7146, [15] = 6948 }
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Categories the client still names but no item uses here: retail-only ones, and Blizzard's "(OBSOLETE)" leftovers.
local HIDDEN = { "obsolete", "curio", "vantus", "context", "relic", "mount equipment", "optional", "finishing", "battle pet", "fishing" }

local function ItemIcon(itemID)
	return (itemID and C_Item.GetItemIconByID(itemID)) or QUESTION
end

local function IconFor(name, classID)
	local lower = name:lower()
	for _, pair in ipairs(ICON_ITEMS) do
		if lower:find(pair[1], 1, true) then
			return ItemIcon(pair[2])
		end
	end
	return ItemIcon(CLASS_ICON[classID])
end

local function Hidden(name)
	local lower = name:lower()
	for _, word in ipairs(HIDDEN) do
		if lower:find(word, 1, true) then
			return true
		end
	end
	return false
end

local function Fill(region, color)
	local tex = region:CreateTexture(nil, "BACKGROUND")
	tex:SetAllPoints()
	tex:SetColorTexture(unpack(color))
	return tex
end

local function Outline(frame, color)
	local function Line(a, b, horizontal)
		local t = frame:CreateTexture(nil, "BORDER")
		t:SetColorTexture(unpack(color))
		t:SetPoint(a)
		t:SetPoint(b)
		if horizontal then
			t:SetHeight(1)
		else
			t:SetWidth(1)
		end
	end
	Line("TOPLEFT", "TOPRIGHT", true)
	Line("BOTTOMLEFT", "BOTTOMRIGHT", true)
	Line("TOPLEFT", "BOTTOMLEFT", false)
	Line("TOPRIGHT", "BOTTOMRIGHT", false)
end

local function Text(parent, template, r, g, b)
	local fs = parent:CreateFontString(nil, "OVERLAY", template)
	if r then
		fs:SetTextColor(r, g, b)
	end
	return fs
end

local chips = {}

local function RefreshAll()
	for _, chip in ipairs(chips) do
		chip:Refresh()
	end
end

-- A Loot/Skip chip for one category key, or a radio chip when `radio` is given.
local function Chip(parent, width, label, icon, key, tooltip, radio)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, CHIP_H)
	b.bg = Fill(b, C.chip)
	b.bar = b:CreateTexture(nil, "ARTWORK")
	b.bar:SetPoint("TOPLEFT")
	b.bar:SetPoint("BOTTOMLEFT")
	b.bar:SetWidth(3)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(20, 20)
	b.icon:SetPoint("LEFT", 10, 0)
	b.icon:SetTexture(icon)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.state = Text(b, "GameFontNormalSmall")
	b.state:SetPoint("RIGHT", -8, 0)
	b.label = Text(b, "GameFontHighlightSmall")
	b.label:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)
	b.label:SetPoint("RIGHT", b.state, "LEFT", -4, 0)
	b.label:SetJustifyH("LEFT")
	b.label:SetWordWrap(false)
	b.label:SetText(label)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.06)

	function b:Refresh()
		local skipping
		if radio then
			skipping = ns.db.gearSkip == radio.value
		else
			skipping = ns.db.skip[key] and true or false
		end
		if radio then
			local active = skipping
			self.bg:SetColorTexture(unpack(active and C.chipSkip or C.chip))
			if radio.value < 0 and active then
				self.bg:SetColorTexture(0.1, 0.22, 0.14, 1)
			end
			self.bar:SetColorTexture(unpack(active and (radio.value < 0 and C.loot or C.skip) or C.edge))
			self.state:SetText(active and "|TInterface\\Buttons\\UI-CheckBox-Check:14:14|t" or "")
			self.icon:SetDesaturated(not active)
			self.label:SetTextColor(active and 1 or 0.75, active and 1 or 0.75, active and 1 or 0.75)
			return
		end
		self.bg:SetColorTexture(unpack(skipping and C.chipSkip or C.chip))
		self.bar:SetColorTexture(unpack(skipping and C.skip or C.loot))
		self.state:SetText(skipping and "SKIP" or "loot")
		self.state:SetTextColor(unpack(skipping and C.skip or C.dim))
		self.icon:SetDesaturated(skipping)
		self.icon:SetAlpha(skipping and 0.55 or 1)
		self.label:SetTextColor(skipping and 0.8 or 1, skipping and 0.6 or 1, skipping and 0.6 or 1)
	end

	b:SetScript("OnClick", function(self)
		if radio then
			ns.db.gearSkip = radio.value
			RefreshAll()
		else
			ns.db.skip[key] = (not ns.db.skip[key]) or nil
			self:Refresh()
		end
		PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(label, 1, 1, 1)
		if tooltip then
			GameTooltip:AddLine(tooltip, nil, nil, nil, true)
		end
		if not radio then
			GameTooltip:AddLine("Click to switch between Loot and Skip.", 0.5, 0.5, 0.5)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b.key = key
	chips[#chips + 1] = b
	b:Refresh()
	return b
end

-- A titled card. Returns the card and the width chips get inside it.
local function Card(parent, width, title, icon, subtitle)
	local card = CreateFrame("Frame", nil, parent)
	card:SetWidth(width)
	Fill(card, C.card)
	Outline(card, C.edge)
	local ic = card:CreateTexture(nil, "ARTWORK")
	ic:SetSize(22, 22)
	ic:SetPoint("TOPLEFT", PAD, -PAD + 2)
	ic:SetTexture(icon)
	ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local t = Text(card, "GameFontNormal", unpack(C.accent))
	t:SetPoint("LEFT", ic, "RIGHT", 8, subtitle and 6 or 0)
	t:SetText(title)
	if subtitle then
		local s = Text(card, "GameFontDisableSmall")
		s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -2)
		s:SetText(subtitle)
	end
	card.top = PAD + 30
	return card, width - PAD * 2
end

local function SmallLink(parent, text, onClick)
	local b = CreateFrame("Button", nil, parent)
	local fs = Text(b, "GameFontNormalSmall", unpack(C.dim))
	fs:SetPoint("CENTER")
	fs:SetText(text)
	b:SetSize(fs:GetStringWidth() + 8, 18)
	b:SetScript("OnEnter", function()
		fs:SetTextColor(1, 1, 1)
	end)
	b:SetScript("OnLeave", function()
		fs:SetTextColor(unpack(C.dim))
	end)
	b:SetScript("OnClick", onClick)
	return b
end

-- Lay chips out in a grid inside a card, under its header.
local function Grid(card, inner, entries)
	local width = (inner - GAP * (COLUMNS - 1)) / COLUMNS
	local made = {}
	for index, e in ipairs(entries) do
		local chip = Chip(card, width, e.label, e.icon, e.key, e.tooltip, e.radio)
		local col = (index - 1) % COLUMNS
		local row = math.floor((index - 1) / COLUMNS)
		chip:SetPoint("TOPLEFT", PAD + col * (width + GAP), -(card.top + row * (CHIP_H + GAP)))
		made[#made + 1] = chip
	end
	local rows = math.ceil(#entries / COLUMNS)
	card:SetHeight(card.top + rows * (CHIP_H + GAP) - GAP + PAD)
	return made
end

local function AllLinks(card, made)
	local skipAll = SmallLink(card, "Skip all", function()
		for _, chip in ipairs(made) do
			ns.db.skip[chip.key] = true
			chip:Refresh()
		end
	end)
	skipAll:SetPoint("TOPRIGHT", -PAD + 4, -PAD + 1)
	local lootAll = SmallLink(card, "Loot all", function()
		for _, chip in ipairs(made) do
			ns.db.skip[chip.key] = nil
			chip:Refresh()
		end
	end)
	lootAll:SetPoint("RIGHT", skipAll, "LEFT", -6, 0)
end

-- Entries for every subclass this client names under one item class.
local function SubclassEntries(classID)
	local entries = {}
	for sub = 0, 20 do
		local name = C_Item.GetItemSubClassInfo(classID, sub)
		if name and name ~= "" and not Hidden(name) then
			if classID == ns.CLASS.CONSUMABLE and sub == ns.foodSubclass then
				entries[#entries + 1] = {
					label = "Food",
					icon = ItemIcon(4540),
					key = "food",
					tooltip = "Anything you eat. Food that also restores mana counts as a drink.",
				}
				entries[#entries + 1] = {
					label = "Drinks",
					icon = ItemIcon(159),
					key = "drink",
					tooltip = "Water and other drinks, including food+drink items like conjured mana strudels.",
				}
			else
				entries[#entries + 1] = { label = name, icon = IconFor(name, classID), key = ns.SubclassKey(classID, sub) }
			end
		end
	end
	return entries
end

-- One box of item IDs (the Always or Never list), filled by dropping items on it.
local function ItemList(parent, width, title, color, list, hint)
	local box = CreateFrame("Button", nil, parent)
	box:SetWidth(width)
	Fill(box, C.chip)
	Outline(box, C.edge)
	local t = Text(box, "GameFontNormal", unpack(color))
	t:SetPoint("TOPLEFT", 10, -9)
	t:SetText(title)
	local empty = Text(box, "GameFontDisableSmall")
	empty:SetPoint("TOPLEFT", 10, -32)
	empty:SetPoint("RIGHT", -10, 0)
	empty:SetJustifyH("LEFT")
	empty:SetText(hint)
	local pool = {}
	local SIZE, SPACE = 30, 5
	local perRow = math.floor((width - 20 + SPACE) / (SIZE + SPACE))

	local function Rebuild()
		local ids = {}
		for id in pairs(list) do
			ids[#ids + 1] = id
		end
		table.sort(ids)
		for _, button in ipairs(pool) do
			button:Hide()
		end
		for index, id in ipairs(ids) do
			local button = pool[index]
			if not button then
				button = CreateFrame("Button", nil, box)
				button:SetSize(SIZE, SIZE)
				button.icon = button:CreateTexture(nil, "ARTWORK")
				button.icon:SetAllPoints()
				button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				local hl = button:CreateTexture(nil, "HIGHLIGHT")
				hl:SetAllPoints()
				hl:SetColorTexture(1, 1, 1, 0.2)
				button:RegisterForClicks("RightButtonUp")
				button:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetItemByID(self.id)
					GameTooltip:AddLine("Right-click to remove", 0.5, 0.5, 0.5)
					GameTooltip:Show()
				end)
				button:SetScript("OnLeave", GameTooltip_Hide)
				button:SetScript("OnClick", function(self)
					list[self.id] = nil
					GameTooltip_Hide()
					box.Rebuild()
				end)
				pool[index] = button
			end
			button.id = id
			button.icon:SetTexture(ItemIcon(id))
			local col = (index - 1) % perRow
			local row = math.floor((index - 1) / perRow)
			button:SetPoint("TOPLEFT", 10 + col * (SIZE + SPACE), -30 - row * (SIZE + SPACE))
			button:Show()
		end
		empty:SetShown(#ids == 0)
		local rows = math.max(1, math.ceil(#ids / perRow))
		box:SetHeight(30 + rows * (SIZE + SPACE) + 8)
		if ns.Relayout then
			ns.Relayout()
		end
	end
	box.Rebuild = Rebuild

	local function Accept()
		local kind, id = GetCursorInfo()
		if kind == "item" and id then
			list[id] = true
			ns.db.always[id] = list == ns.db.always and true or nil
			ns.db.never[id] = list == ns.db.never and true or nil
			ClearCursor()
			ns.RebuildLists()
		end
	end
	box:SetScript("OnReceiveDrag", Accept)
	box:SetScript("OnClick", Accept)
	return box
end

-- A pill switch for an on/off setting.
local function Switch(parent, label, get, set)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(36, 18)
	local track = Fill(b, C.edge)
	local knob = b:CreateTexture(nil, "ARTWORK")
	knob:SetSize(14, 14)
	knob:SetColorTexture(0.95, 0.95, 0.95, 1)
	local fs = Text(parent, "GameFontHighlightSmall")
	fs:SetPoint("LEFT", b, "RIGHT", 8, 0)
	fs:SetText(label)
	function b:Refresh()
		local on = get()
		track:SetColorTexture(unpack(on and C.accent or C.edge))
		knob:ClearAllPoints()
		knob:SetPoint(on and "RIGHT" or "LEFT", on and -2 or 2, 0)
	end
	b:SetScript("OnClick", function(self)
		set(not get())
		self:Refresh()
		PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
	end)
	b:Refresh()
	b.label = fs
	return b
end

local window

local function Build()
	local f = CreateFrame("Frame", "SieveFrame", UIParent)
	f:SetSize(W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	Fill(f, C.bg)
	Outline(f, C.edge)
	tinsert(UISpecialFrames, "SieveFrame")

	-- Header
	local accent = f:CreateTexture(nil, "ARTWORK")
	accent:SetPoint("TOPLEFT", 1, -1)
	accent:SetPoint("TOPRIGHT", -1, -1)
	accent:SetHeight(2)
	accent:SetColorTexture(unpack(C.accent))
	local logo = f:CreateTexture(nil, "ARTWORK")
	logo:SetSize(34, 34)
	logo:SetPoint("TOPLEFT", 16, -14)
	logo:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
	logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local title = Text(f, "GameFontNormalLarge", 1, 1, 1)
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -1)
	title:SetText("Sieve")
	local sub = Text(f, "GameFontDisableSmall")
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
	sub:SetText("Choose what never goes in your bags. Skipped items stay on the corpse.")
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)

	local enabled = Switch(f, "Enabled", function()
		return ns.db.enabled
	end, function(v)
		ns.db.enabled = v
		ns.ApplyAutoLoot()
	end)
	enabled:SetPoint("TOPRIGHT", -86, -22)

	-- Options strip
	local strip = CreateFrame("Frame", nil, f)
	strip:SetPoint("TOPLEFT", 16, -60)
	strip:SetPoint("TOPRIGHT", -16, -60)
	strip:SetHeight(30)
	Fill(strip, C.card)
	local closeSwitch = Switch(strip, "Close loot window when done", function()
		return ns.db.closeWhenDone
	end, function(v)
		ns.db.closeWhenDone = v
	end)
	closeSwitch:SetPoint("LEFT", 10, 0)
	local reportSwitch = Switch(strip, "List skipped items in chat", function()
		return ns.db.report
	end, function(v)
		ns.db.report = v
	end)
	reportSwitch:SetPoint("LEFT", 250, 0)
	local hint = Text(strip, "GameFontDisableSmall")
	hint:SetPoint("RIGHT", -10, 0)
	hint:SetText("|cffffd100Shift|r loots everything")

	-- Scrolling body
	local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 16, -100)
	scroll:SetPoint("BOTTOMRIGHT", -34, 30)
	local content = CreateFrame("Frame", nil, scroll)
	local CW = W - 16 - 34
	content:SetSize(CW, 10)
	scroll:SetScrollChild(content)

	local footer = Text(f, "GameFontDisableSmall")
	footer:SetPoint("BOTTOMLEFT", 18, 10)
	footer:SetText("Quest items and coins are always looted.  /sieve opens this window.")

	local cards = {}
	local function Add(card)
		cards[#cards + 1] = card
	end

	-- Gear by quality
	local gear, gin = Card(content, CW, "Weapons & Armor", ItemIcon(25), "Leave gear behind at or below a quality")
	local q = ITEM_QUALITY_COLORS
	local function Q(i, text)
		return (q and q[i] and q[i].hex or "|cffffffff") .. text .. "|r"
	end
	Grid(gear, gin, {
		{ label = "Keep all gear", icon = ItemIcon(2488), radio = { value = -1 } },
		{ label = Q(0, "Grey") .. " and below", icon = ItemIcon(3300), radio = { value = 0 }, tooltip = "Skip grey weapons and armor." },
		{ label = Q(1, "White") .. " and below", icon = ItemIcon(25), radio = { value = 1 }, tooltip = "Skip grey and white weapons and armor; keep green and better." },
	})
	Add(gear)

	-- Junk
	local junk, jin = Card(content, CW, "Junk", ItemIcon(3300), "Grey items of any kind (vendor trash)")
	Grid(junk, jin, {
		{ label = Q(0, "All grey items"), icon = ItemIcon(3300), key = "junk", tooltip = "Grey items sell for a little gold; skip them to save bag space." },
	})
	Add(junk)

	local SECTIONS = {
		{ ns.CLASS.CONSUMABLE, "Consumables" },
		{ ns.CLASS.TRADEGOODS, "Trade Goods" },
		{ ns.CLASS.REAGENT, "Reagents" },
		{ ns.CLASS.RECIPE, "Recipes" },
		{ ns.CLASS.PROJECTILE, "Ammo" },
		{ ns.CLASS.MISC, "Miscellaneous" },
	}
	for _, s in ipairs(SECTIONS) do
		local entries = SubclassEntries(s[1])
		if #entries > 0 then
			local card, inner = Card(content, CW, C_Item.GetItemClassInfo(s[1]) or s[2], ItemIcon(CLASS_ICON[s[1]]))
			AllLinks(card, Grid(card, inner, entries))
			Add(card)
		end
	end

	-- Whole classes that need no breakdown
	local other, oin = Card(content, CW, "Other", ItemIcon(4496))
	local otherEntries = {}
	for _, classID in ipairs({ ns.CLASS.CONTAINER, ns.CLASS.GEM, ns.CLASS.ENHANCEMENT, ns.CLASS.KEY }) do
		local name = C_Item.GetItemClassInfo(classID)
		if name and name ~= "" then
			otherEntries[#otherEntries + 1] = { label = name, icon = ItemIcon(CLASS_ICON[classID]), key = ns.ClassKey(classID) }
		end
	end
	AllLinks(other, Grid(other, oin, otherEntries))
	Add(other)

	-- Item lists
	local lists, lin = Card(content, CW, "Specific items", ItemIcon(6948), "Drag an item from your bags onto a list. These win over every category.")
	local half = (lin - GAP) / 2
	local always = ItemList(lists, half, "Always loot", C.loot, ns.db.always, "Drop items here to always pick them up.")
	always:SetPoint("TOPLEFT", PAD, -lists.top - 6)
	local never = ItemList(lists, half, "Never loot", C.skip, ns.db.never, "Drop items here to always leave them.")
	never:SetPoint("TOPLEFT", always, "TOPRIGHT", GAP, 0)
	Add(lists)

	function ns.RebuildLists()
		always.Rebuild()
		never.Rebuild()
	end

	function ns.Relayout()
		lists:SetHeight(lists.top + 6 + math.max(always:GetHeight(), never:GetHeight()) + PAD)
		local y = 0
		for _, card in ipairs(cards) do
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT", 0, -y)
			y = y + card:GetHeight() + 10
		end
		content:SetHeight(y)
	end

	always.Rebuild()
	never.Rebuild()
	ns.Relayout()
	f:SetScript("OnShow", RefreshAll)
	f:Hide() -- a new frame starts shown; Toggle decides
	return f
end

function ns.Toggle()
	window = window or Build()
	window:SetShown(not window:IsShown())
end

-- Settings > AddOns entry that opens the window.
local panel = CreateFrame("Frame")
panel.name = "Sieve"
local ptitle = Text(panel, "GameFontNormalLarge")
ptitle:SetPoint("TOPLEFT", 16, -16)
ptitle:SetText("Sieve")
local pdesc = Text(panel, "GameFontHighlight")
pdesc:SetPoint("TOPLEFT", ptitle, "BOTTOMLEFT", 0, -8)
pdesc:SetText("Choose which kinds of loot never go in your bags.")
local pbutton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
pbutton:SetSize(160, 24)
pbutton:SetPoint("TOPLEFT", pdesc, "BOTTOMLEFT", 0, -12)
pbutton:SetText("Open Sieve")
pbutton:SetScript("OnClick", function()
	if SettingsPanel and SettingsPanel:IsShown() then
		HideUIPanel(SettingsPanel)
	end
	ns.Toggle()
end)
if Settings and Settings.RegisterCanvasLayoutCategory then
	local category = Settings.RegisterCanvasLayoutCategory(panel, "Sieve")
	Settings.RegisterAddOnCategory(category)
end

local function AddFromLink(list, other, msg)
	local id = ns.ItemID(msg)
	if not id then
		return false
	end
	list[id], other[id] = true, nil
	ns.Print((list == ns.db.never and "never loots " or "always loots ") .. msg:match("|c.-|r"))
	if ns.RebuildLists then
		ns.RebuildLists()
	end
	return true
end

SLASH_SIEVE1 = "/sieve"
SlashCmdList.SIEVE = function(msg)
	msg = msg or ""
	local cmd = msg:match("^(%S+)") or ""
	cmd = cmd:lower()
	if cmd == "never" and AddFromLink(ns.db.never, ns.db.always, msg) then
		return
	elseif cmd == "always" and AddFromLink(ns.db.always, ns.db.never, msg) then
		return
	elseif cmd == "on" or cmd == "off" then
		ns.db.enabled = cmd == "on"
		ns.ApplyAutoLoot()
		ns.Print(ns.db.enabled and "on" or "off")
		return
	end
	ns.Toggle()
end
