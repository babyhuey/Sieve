-- Sieve: what to leave on the corpse. Saved settings, the item categories this client has, and the decision for one
-- loot slot.
local _, ns = ...

ns.CLASS = {
	CONSUMABLE = 0,
	CONTAINER = 1,
	WEAPON = 2,
	GEM = 3,
	ARMOR = 4,
	REAGENT = 5,
	PROJECTILE = 6,
	TRADEGOODS = 7,
	ENHANCEMENT = 8,
	RECIPE = 9,
	QUEST = 12,
	KEY = 13,
	MISC = 15,
}

local DEFAULTS = {
	enabled = true,
	closeWhenDone = true,
	report = true,
	gearSkip = -1, -- skip weapons and armor at or below this quality; -1 keeps all
	skip = { food = true, junk = true },
	always = {},
	never = {},
}

function ns.LoadDB()
	local fresh = SieveDB == nil
	SieveDB = SieveDB or {}
	for key, value in pairs(DEFAULTS) do
		if SieveDB[key] == nil then
			SieveDB[key] = type(value) == "table" and CopyTable(value) or value
		end
	end
	if fresh then
		-- Sieve turns the game's auto loot off while it works; give it back when Sieve is switched off.
		SieveDB.restoreAutoLoot = true
	end
	ns.db = SieveDB
end

-- Consumable subclass that holds both food and drinks; Sieve splits it by the spell the item casts.
ns.foodSubclass = 5
function ns.FindFoodSubclass()
	for sub = 0, 20 do
		local name = C_Item.GetItemSubClassInfo(ns.CLASS.CONSUMABLE, sub)
		if name and name:lower():find("food") then
			ns.foodSubclass = sub
			return
		end
	end
end

function ns.SubclassKey(classID, subclassID)
	return "c" .. classID .. "s" .. subclassID
end

function ns.ClassKey(classID)
	return "c" .. classID
end

function ns.ItemID(link)
	return tonumber(link and link:match("item:(%d+)"))
end

--- "Food", "Drink" or nil when the item does not say yet (its data is still loading) or casts something else.
--- An item that restores both ("Refreshment") counts as a drink.
local function FoodOrDrink(itemID)
	local spell = C_Item.GetItemSpell(itemID)
	if not spell then
		return nil
	end
	if spell == "Food" then
		return "Food"
	elseif spell == "Drink" or spell == "Refreshment" then
		return "Drink"
	end
	return "Other"
end

--- Decide one loot slot.
---@param link string item link
---@param quality number|nil
---@param isQuest boolean|nil
---@param final boolean when true, an item still loading is looted rather than waited for
---@return "loot"|"skip"|"wait" verdict
---@return string|nil reason
function ns.Decide(link, quality, isQuest, final)
	local db = ns.db
	local itemID = ns.ItemID(link)
	if not itemID then
		return "loot"
	end
	if db.always[itemID] then
		return "loot"
	end
	if db.never[itemID] then
		return "skip", "never list"
	end
	if isQuest then
		return "loot"
	end
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
	if classID == ns.CLASS.QUEST then
		return "loot"
	end
	if quality == 0 and db.skip.junk then
		return "skip", "grey"
	end
	if classID == ns.CLASS.WEAPON or classID == ns.CLASS.ARMOR then
		if quality and quality <= db.gearSkip then
			return "skip", "gear quality"
		end
		return "loot"
	end
	if classID == ns.CLASS.CONSUMABLE and subclassID == ns.foodSubclass and (db.skip.food or db.skip.drink) then
		local kind = FoodOrDrink(itemID)
		if not kind then
			if final then
				return "loot"
			end
			C_Item.RequestLoadItemDataByID(itemID)
			return "wait"
		end
		if kind == "Food" then
			return db.skip.food and "skip" or "loot", "food"
		elseif kind == "Drink" then
			return db.skip.drink and "skip" or "loot", "drink"
		end
	end
	if classID and (db.skip[ns.ClassKey(classID)] or db.skip[ns.SubclassKey(classID, subclassID or -1)]) then
		return "skip", "category"
	end
	return "loot"
end
