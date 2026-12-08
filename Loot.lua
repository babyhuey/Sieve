-- Sieve: loot what passes the rules, leave the rest on the corpse.
local addonName, ns = ...

ns.COLOR = "|cff4fd1c5"
function ns.Print(text)
	DEFAULT_CHAT_FRAME:AddMessage(ns.COLOR .. "Sieve|r " .. text)
end

local open = false
local handled, skipped = {}, {}
local skippedLinks = {}
local tries = 0
local MAX_TRIES = 5

-- Keep the game's own auto loot off while Sieve works: with it on, the client takes everything first.
function ns.ApplyAutoLoot()
	local db = ns.db
	if db.enabled then
		if GetCVar("autoLootDefault") == "1" then
			db.restoreAutoLoot = true
			SetCVar("autoLootDefault", "0")
		end
	elseif db.restoreAutoLoot then
		SetCVar("autoLootDefault", "1")
		db.restoreAutoLoot = nil
	end
end

-- Close once only skipped items remain. Looted slots empty when the server answers, so look again a few times.
local function CloseIfOnlySkippedLeft(attempt)
	if not open or not ns.db.closeWhenDone then
		return
	end
	for slot = 1, GetNumLootItems() do
		local icon, _, _, _, _, locked = GetLootSlotInfo(slot)
		if icon and not skipped[slot] and not locked then
			attempt = attempt or 1
			if attempt < 6 then
				C_Timer.After(0.25, function()
					CloseIfOnlySkippedLeft(attempt + 1)
				end)
			end
			return
		end
	end
	CloseLoot()
end

local function Process()
	if not open then
		return
	end
	local waiting = false
	local final = tries >= MAX_TRIES
	for slot = 1, GetNumLootItems() do
		if not handled[slot] then
			local icon, _, quantity, _, quality, locked, isQuest = GetLootSlotInfo(slot)
			if icon and not locked then
				local link = GetLootSlotLink(slot)
				local verdict = "loot"
				if link and link:find("item:", 1, true) then
					verdict = ns.Decide(link, quality, isQuest, final)
				end
				if verdict == "loot" then
					handled[slot] = true
					LootSlot(slot)
				elseif verdict == "skip" then
					handled[slot] = true
					skipped[slot] = true
					skippedLinks[#skippedLinks + 1] = (quantity and quantity > 1) and (link .. "x" .. quantity) or link
				else
					waiting = true
				end
			end
		end
	end
	if waiting then
		tries = tries + 1
		C_Timer.After(0.2, Process)
	else
		C_Timer.After(0.2, CloseIfOnlySkippedLeft)
	end
end

local function Report()
	if ns.db.report and #skippedLinks > 0 then
		ns.Print("left behind: " .. table.concat(skippedLinks, ", "))
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("LOOT_READY")
frame:RegisterEvent("LOOT_CLOSED")
frame:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" then
		if arg == addonName then
			ns.LoadDB()
		end
	elseif event == "PLAYER_LOGIN" then
		ns.FindFoodSubclass()
		ns.ApplyAutoLoot()
		-- EllesmereUI's Quick Loot takes every slot on each loot window, so skipped items end up in the bags anyway.
		if ns.db.enabled and EllesmereUIDB and EllesmereUIDB.quickLoot then
			ns.Print("|cffff6060EllesmereUI's Quick Loot is on and picks up everything Sieve skips.|r Turn it off in EllesmereUI's settings; Sieve already loots instantly.")
		end
	elseif event == "LOOT_READY" then
		if open then
			return -- fires more than once per window
		end
		open = true
		handled, skipped, skippedLinks, tries = {}, {}, {}, 0
		-- Holding the auto loot key (Shift) makes the client take everything itself.
		if not ns.db.enabled or arg == true or IsModifiedClick("AUTOLOOTTOGGLE") then
			return
		end
		Process()
	elseif event == "LOOT_CLOSED" then
		if open then
			Report()
		end
		open = false
	end
end)
