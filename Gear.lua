local _, ns = ...
local toolkit = ns.toolkit

-- Soulbound gear this character can never wear: the game says it can't equip it although its level allows it,
-- so the reason is the class or the armor or weapon type (docs/design.md, "Unusable gear").
local BATCH = 12 -- the merchant's buyback holds 12 (BUYBACK_ITEMS_PER_PAGE), so every sale can come back
local DISENCHANT = 13262 -- the Disenchant spell, known by every enchanter

local function CanEquip(link)
	local _, source = C_TransmogCollection.GetItemInfo(link)
	if not source then return nil end
	local hasData, canCollect = C_TransmogCollection.PlayerCanCollectSource(source)
	if not hasData then return nil end
	return canCollect
end

-- A trade timer would make the sale ask first (MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL).
local function Tradeable(bag, slot)
	local data = C_TooltipInfo.GetBagItem(bag, slot)
	for _, line in ipairs(data and data.lines or {}) do
		if line.type == Enum.TooltipDataLineType.TradeTimeRemaining then return true end
	end
	return false
end

local function Verdict(bag, slot, info)
	if not info.isBound or info.hasNoValue or info.isLocked then return false end
	local _, _, quality, _, minLevel, _, _, _, _, _, price, classID = C_Item.GetItemInfo(info.hyperlink)
	if classID ~= Enum.ItemClass.Armor and classID ~= Enum.ItemClass.Weapon then return false end
	-- An enchanter keeps what it can disenchant: green and better gear.
	if C_SpellBook.IsSpellKnown(DISENCHANT, Enum.SpellBookSpellBank.Player) and quality and quality >= Enum.ItemQuality.Uncommon then return false end
	if not price or price == 0 or not C_Item.IsEquippableItem(info.hyperlink) then return false end
	if C_Container.GetContainerItemEquipmentSetInfo(bag, slot) then return false end
	if C_Container.GetContainerItemQuestInfo(bag, slot).isQuestItem then return false end
	local canEquip = CanEquip(info.hyperlink)
	local playerLevel = UnitLevel("player")
	local sell = canEquip == false and (minLevel or 0) <= playerLevel and not Tradeable(bag, slot)
	toolkit:Trace(ns.module, "gear verdict", "item", info.itemID, "can_equip", canEquip, "min_level", minLevel,
		"level", playerLevel, "sell", sell)
	return sell
end

-- Up to one batch of slots to sell, in bag order.
function ns.UnusableGear()
	local found = {}
	if not ns.db.sellUnusable then return found end
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and Verdict(bag, slot, info) then
				found[#found + 1] = { bag = bag, slot = slot, itemID = info.itemID }
				if #found == BATCH then return found end
			end
		end
	end
	return found
end
