-- The questions the log lines answer. Only a checkout or a test copy loads this file (toolkit docs/rules.md, "Development code").

-- question sell: how many junk items did the sale start with, to read the gaps between sales against?
-- question sale progress: does any gap between two sales pass the 0.4 seconds of a look?
-- question settle: does an item the vendor won't take leave junk behind, and does the repair still run?
-- question repair: does RepairAllItems from addon code repair, and what do the guild reads give at a merchant?
-- question closed mid sale: how often does a window close before the sale finishes?
-- question reward coin: is the coin on the reward with the highest price, and is a price ever still to come as the window opens, and does it ever count fewer choices than the game offers?
-- question sell goods: does each sale go through, up to 12 in one frame, and does each item leave its slot?
-- question goods judged: is each item sold or kept for the right reason, how near its slider's percent is it, and how long does the reading take?

-- The record of what a player sells, keeps and uses. It sells nothing itself: each selling rule can be worked out again from
-- these lines, so one stretch of play can judge any rule.
-- question goods visit: what was in the bags and worn as the vendor opened, so that what stayed counts as kept?
-- question goods item: what does the game say of each item, so a rule can be checked against its own facts?
-- question goods moved: which items did the player sell or buy at this vendor?
-- question goods change: what became of food and gear between vendors, so that what was eaten, worn or stored isn't read as sold or missed?
-- question vendor window: does the closed vendor window still redraw itself, does it hear both events while open, and is what it draws free of taint?

local _, ns = ...
local toolkit = ns.toolkit

toolkit:PictureWhen(ns.module, {
	{ "coin-giver", "reward coin", marked = true, quest_log = false },
	{ "coin-log", "reward coin", marked = true, quest_log = true },
})

local ITEMS_PER_FRAME = 4 -- a tooltip read is slow, and a full bag of them in one frame is a hitch
local SETTLE_SECONDS = 1 -- a sale made just before the window closes is still in the bag for a moment
local READ_IN_FULL = { [Enum.ItemClass.Armor] = true, [Enum.ItemClass.Weapon] = true, [Enum.ItemClass.Consumable] = true }

local before -- item ID to count, as the vendor opened
local written, queue = {}, {}

-- Everything but junk.
local function EachItem(visit)
	for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.quality ~= Enum.ItemQuality.Poor then visit(bag, slot, info) end
		end
	end
end

local function Counts()
	local counts = {}
	EachItem(function(_, _, info) counts[info.itemID] = (counts[info.itemID] or 0) + info.stackCount end)
	return counts
end

local function List(counts)
	local parts = {}
	for id, count in pairs(counts) do parts[#parts + 1] = id .. ":" .. count end
	table.sort(parts)
	return table.concat(parts, ",")
end

local function Worn()
	local parts = {}
	for slot = INVSLOT_FIRST_EQUIPPED, INVSLOT_LAST_EQUIPPED do
		local link = GetInventoryItemLink("player", slot)
		if link then
			parts[#parts + 1] = slot .. ":" .. GetInventoryItemID("player", slot) .. ":" .. tostring((select(4, C_Item.GetItemInfo(link))))
		end
	end
	return table.concat(parts, ",")
end

-- Each tooltip line with its type, to see which type a special effect or a profession bonus really has.
local function LineText(data)
	local parts = {}
	for _, line in ipairs(data.lines) do parts[#parts + 1] = line.type .. ":" .. (line.leftText or ""):gsub("\n", " ") end
	return table.concat(parts, " / ")
end

-- The equip line also says whether the character can wear the type now.
local function TooltipText(bag, slot)
	local data = C_TooltipInfo.GetBagItem(bag, slot)
	if not data then return nil end
	local canEquip
	for _, line in ipairs(data.lines) do
		if line.type == Enum.TooltipDataLineType.EquipSlot then canEquip = line.isValidItemType end
	end
	return LineText(data), canEquip
end

-- The game's names for the item's stats, which Goods.lua reads to tell a stat from an effect.
local function StatNames(link)
	local names = {}
	for stat, value in pairs(C_Item.GetItemStats(link) or {}) do names[#names + 1] = stat .. ":" .. value end
	table.sort(names)
	return table.concat(names, ",")
end

local function WriteItem(bag, slot, info)
	local name, _, quality, itemLevel, minLevel, _, _, _, equipLoc, _, price, class, subclass, _, _, setID = C_Item.GetItemInfo(info.hyperlink)
	if not name then return end -- not loaded yet: the next visit reads it
	written[info.itemID .. tostring(info.isBound)] = UnitLevel("player")
	local text, canEquip, use, useID, useText, stats
	if READ_IN_FULL[class] then
		text, canEquip = TooltipText(bag, slot)
		stats = StatNames(info.hyperlink)
		use, useID = C_Item.GetItemSpell(info.itemID)
		useText = useID and C_Spell.GetSpellDescription(useID) -- nil for some, such as a sharpening stone's
	end
	local refund = C_Container.GetContainerItemPurchaseInfo(bag, slot, false)
	local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
	ns.module.log.working("goods item", "item", info.itemID, "name", name, "level", UnitLevel("player"), "quality", quality,
		"class", class, "subclass", subclass, "slot", equipLoc, "bound", info.isBound, "min_level", minLevel, "item_level", itemLevel,
		"price", price, "set", setID, "saved_set", (C_Container.GetContainerItemEquipmentSetInfo(bag, slot)),
		"quest", quest.isQuestItem or quest.questID ~= nil, "refund", refund ~= nil and (refund.refundSeconds or 0) > 0,
		"can_equip", canEquip, "stats", stats, "use", use, "use_id", useID, "use_text", useText and (useText:gsub("%s+", " ")), "tooltip", text)
end

local WriteSoon
WriteSoon = toolkit:Coalesce(ns.module, function()
	-- Asked for first, so an error on one item can't stop the rest.
	if #queue > ITEMS_PER_FRAME then WriteSoon() end
	for _ = 1, ITEMS_PER_FRAME do
		local item = table.remove(queue)
		if not item then return end
		-- The slot may hold something else by now.
		local info = C_Container.GetContainerItemInfo(item.bag, item.slot)
		if info and info.itemID == item.id then WriteItem(item.bag, item.slot, info) end
	end
end, 0, "goods record")

-- What left the bags and what came, by item ID.
local function Moved(old, new)
	local gone, come = {}, {}
	for id, count in pairs(old) do
		if (new[id] or 0) < count then gone[id] = count - (new[id] or 0) end
	end
	for id, count in pairs(new) do
		if count > (old[id] or 0) then come[id] = count - (old[id] or 0) end
	end
	return gone, come
end

-- Between vendors: what became of gear and consumables. Food that goes one at a time was eaten, a piece that goes as another comes
-- was put on.
local PLACES = { "TradePartner", "QuestGiver", "Banker", "GuildBanker", "MailInfo", "Auctioneer", "CharacterBanker", "AccountBanker" }
local CHANGE_SECONDS = 1 -- a stack moved or split is gone and back within it
local known -- item ID to count, as of the last line

local function Place()
	for _, name in ipairs(PLACES) do
		if C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType[name]) then return name end
	end
	return "field"
end

-- Loot of other kinds would fill the log.
local function Worthwhile(counts)
	for id in pairs(counts) do
		if not READ_IN_FULL[(select(6, C_Item.GetItemInfoInstant(id)))] then counts[id] = nil end
	end
	return counts
end

local function WriteChanges()
	if before then return end -- a vendor's own record is running
	local now = Counts()
	if known then
		local gone, come = Moved(known, now)
		gone, come = Worthwhile(gone), Worthwhile(come)
		if next(gone) or next(come) then
			ns.module.log.working("goods change", "place", Place(), "level", UnitLevel("player"), "gone", List(gone), "come", (List(come)))
		end
	end
	known = now
end

local function Finish()
	if not before then return end
	known = Counts()
	local gone, come = Moved(before, known)
	before = nil
	if next(gone) or next(come) then ns.module.log.working("goods moved", "gone", List(gone), "come", (List(come))) end
end

local FinishSoon, FinishNot = toolkit:Coalesce(ns.module, Finish, SETTLE_SECONDS, "goods moved")

-- With both options off no sale reads the bags, so the record asks what would sell. After the window has opened, so its own work
-- isn't counted in that frame.
local JudgeSoon = toolkit:Coalesce(ns.module, function()
	if before and not ns.SellsGoods() then ns.FindGoods() end
end, 0.5, "goods judged")

toolkit:EventFrame(ns.module, {
	BAG_UPDATE_DELAYED = toolkit:Coalesce(ns.module, WriteChanges, CHANGE_SECONDS, "goods change"),
	MERCHANT_SHOW = function()
		FinishNot()
		Finish()
		WriteChanges()
		before, queue = Counts(), {}
		ns.module.log.working("goods visit", "level", UnitLevel("player"), "worn", Worn(), "bags", (List(before)))
		local level, queued = UnitLevel("player"), {}
		EachItem(function(bag, slot, info)
			local key = info.itemID .. tostring(info.isBound)
			if written[key] == level or queued[key] then return end
			queued[key] = true
			queue[#queue + 1] = { bag = bag, slot = slot, id = info.itemID }
		end)
		WriteSoon()
		JudgeSoon()
	end,
	MERCHANT_CLOSED = function() FinishSoon() end,
})

-- One line as the vendor window shows, one as it hides and one at the first bag change after that, each with the redraws since
-- the line before. Closed, there are none, so "bags changed" reads 0 and "shown" reads 1, its own.
local redraws, bagsSeen = 0, true
hooksecurefunc("MerchantFrame_Update", function() redraws = redraws + 1 end)

local function WriteWindow(why)
	local _, tabTaint = issecurevariable(MerchantFrame, "lastTab")
	local _, itemTaint = issecurevariable(MerchantItem1ItemButton, "price")
	ns.module.log.working("vendor window", "why", why, "tab", MerchantFrame.lastTab, "redraws", redraws,
		"hears_bags", (MerchantFrame:IsEventRegistered("BAG_UPDATE")), "hears_gear", (MerchantFrame:IsEventRegistered("UNIT_INVENTORY_CHANGED")),
		"tab_taint", tabTaint, "item_taint", (itemTaint))
	redraws = 0
end

-- These run after the hooks in Vendor.lua, which loads first.
MerchantFrame:HookScript("OnShow", function() WriteWindow("shown") end)
MerchantFrame:HookScript("OnHide", function()
	WriteWindow("hidden")
	bagsSeen = false
end)
toolkit:EventFrame(ns.module, {
	BAG_UPDATE_DELAYED = function()
		if bagsSeen or MerchantFrame:IsShown() then return end
		bagsSeen = true
		WriteWindow("bags changed")
	end,
})
