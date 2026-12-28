local _, ns = ...

-- What a player has outgrown, beyond junk: soulbound gear, and plain food and drink. docs/design.md, "Old gear and food",
-- holds each rule. Whatever the game can't answer yet is kept.

local BATCH = 12 -- the vendor's buyback holds 12 (BUYBACK_ITEMS_PER_PAGE), so every sale can come back
ns.LOW_PERCENT = 90 -- the slider's default. Until it is moved the game saves nothing for it.

local ARMOR, WEAPON = Enum.ItemClass.Armor, Enum.ItemClass.Weapon

-- The weapon and armor types each class can ever learn, by item subclass. The game tells an addon only what a character can
-- equip now, and a hunter learns mail at 40. From the client's SkillLineAbility and SpellEquippedItems, build 71619.
local LEARNS = {
	WARRIOR = { [WEAPON] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, [ARMOR] = { 1, 2, 3, 4, 6 } },
	PALADIN = { [WEAPON] = { 0, 1, 4, 5, 6, 7, 8 }, [ARMOR] = { 1, 2, 3, 4, 6 } },
	HUNTER = { [WEAPON] = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }, [ARMOR] = { 1, 2, 3 } },
	ROGUE = { [WEAPON] = { 0, 2, 3, 4, 7, 13, 15, 16, 18 }, [ARMOR] = { 1, 2 } },
	PRIEST = { [WEAPON] = { 4, 10, 15, 19 }, [ARMOR] = { 1 } },
	SHAMAN = { [WEAPON] = { 0, 1, 4, 5, 10, 13, 15 }, [ARMOR] = { 1, 2, 3, 6 } },
	MAGE = { [WEAPON] = { 7, 10, 15, 19 }, [ARMOR] = { 1 } },
	WARLOCK = { [WEAPON] = { 7, 10, 15, 19 }, [ARMOR] = { 1 } },
	DRUID = { [WEAPON] = { 4, 5, 6, 10, 13, 15 }, [ARMOR] = { 1, 2 } },
}
-- Every type some class learns. Fishing poles, tools, off-hand pieces and relics are in none, so they are never "can't use".
local TYPES = { [WEAPON] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18, 19 }, [ARMOR] = { 1, 2, 3, 4, 6 } }

-- Where each piece goes, to compare it with what is worn there. Shirts, tabards, relics and trinkets are left out: item level
-- doesn't say what they are for.
local SLOTS = {
	INVTYPE_HEAD = { INVSLOT_HEAD }, INVTYPE_NECK = { INVSLOT_NECK }, INVTYPE_SHOULDER = { INVSLOT_SHOULDER },
	INVTYPE_CHEST = { INVSLOT_CHEST }, INVTYPE_ROBE = { INVSLOT_CHEST }, INVTYPE_WAIST = { INVSLOT_WAIST },
	INVTYPE_LEGS = { INVSLOT_LEGS }, INVTYPE_FEET = { INVSLOT_FEET }, INVTYPE_WRIST = { INVSLOT_WRIST },
	INVTYPE_HAND = { INVSLOT_HAND }, INVTYPE_CLOAK = { INVSLOT_BACK }, INVTYPE_FINGER = { INVSLOT_FINGER1, INVSLOT_FINGER2 },
	INVTYPE_2HWEAPON = { INVSLOT_MAINHAND }, INVTYPE_WEAPONMAINHAND = { INVSLOT_MAINHAND },
	INVTYPE_WEAPON = { INVSLOT_MAINHAND, INVSLOT_OFFHAND }, INVTYPE_WEAPONOFFHAND = { INVSLOT_OFFHAND },
	INVTYPE_SHIELD = { INVSLOT_OFFHAND }, INVTYPE_HOLDABLE = { INVSLOT_OFFHAND },
	INVTYPE_RANGED = { INVSLOT_RANGED }, INVTYPE_RANGEDRIGHT = { INVSLOT_RANGED }, INVTYPE_THROWN = { INVSLOT_RANGED },
}

-- Bound weapons a crafter uses from the bag. Nothing the game tells an addon says so. From the client's ItemSparse
-- (TotemCategoryID), build 71619: Keen Skinning Knife, Mithril and Arcanite Blacksmith Hammer.
local TOOLS = { [269716] = true, [285280] = true, [285281] = true }

-- The spells of the first plain food and the first plain drink. Every other plain one's use text differs only in its numbers,
-- in any language, and a buff or anything else adds words. The game may load a spell's text late, so ask early.
local PLAIN = { 433, 430 }
for _, spell in ipairs(PLAIN) do C_Spell.RequestLoadSpellData(spell) end

local DISENCHANT = 13262

local LINE = Enum.TooltipDataLineType
local EFFECTS = { [LINE.ItemSpellTriggerOnUse] = true, [LINE.ItemSpellTriggerOnEquip] = true, [LINE.ItemSpellTriggerOnProc] = true }

local function Has(list, value) return list ~= nil and tContains(list, value) end

local function IsLow(level, reference)
	return level * 100 < reference * (ns.options.lowPercent or ns.LOW_PERCENT)
end

-- What the bag item's tooltip says that no other call does. This is the slow read, so only an item that would otherwise sell
-- gets it.
local function ReadTooltip(item)
	local data = C_TooltipInfo.GetBagItem(item.bag, item.slot)
	if not data then return nil end
	local facts = {}
	for _, line in ipairs(data.lines) do
		if line.type == LINE.EquipSlot then facts.canEquip = line.isValidItemType end
		if line.type == LINE.TradeTimeRemaining then facts.tradeable = true end
		-- Forever gives "Equip:" lines no type of their own (docs/design.md), so they are known by their first word.
		if EFFECTS[line.type] or (line.leftText or ""):find(ITEM_SPELL_TRIGGER_ONEQUIP, 1, true) == 1 then facts.effect = true end
	end
	-- A trade timer would make the sale ask first (MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL).
	return not facts.tradeable and facts or nil
end

-- The lowest item level worn where the piece could go. Nil with a place empty, because the piece could fill it.
local function WornLevel(equipLoc)
	local lowest
	for _, slot in ipairs(SLOTS[equipLoc]) do
		local link = GetInventoryItemLink("player", slot)
		local level = link and select(4, C_Item.GetItemInfo(link))
		if not level then return nil end
		lowest = math.min(lowest or level, level)
	end
	return lowest
end

-- Item level 1 is clothes, such as a holiday hat, and a weapon type no class learns is a tool, such as a fishing pole. A piece
-- of a named set is worth more than its level.
local function CanAge(item)
	return item.level > 1 and not item.setID and (item.class == ARMOR or Has(TYPES[WEAPON], item.subclass))
end

local function GearReason(item, player)
	if not (item.isBound and SLOTS[item.equipLoc]) or TOOLS[item.id] then return nil end
	if player.disenchants and item.quality >= Enum.ItemQuality.Uncommon then return nil end
	local learns = LEARNS[player.class]
	local unlearnable = learns and Has(TYPES[item.class], item.subclass) and not Has(learns[item.class], item.subclass)
	local worn = CanAge(item) and WornLevel(item.equipLoc)
	local low = worn and IsLow(item.level, worn)
	local facts = (unlearnable or low) and ReadTooltip(item)
	local reason
	if facts and unlearnable and facts.canEquip == false then
		reason = "never_equips"
	elseif facts and low and not facts.effect then -- item level doesn't say what an effect is worth
		reason = "low"
	end
	if ns.module.log.WORKING then
		ns.module.log.working("old gear", "item", item.id, "reason", reason, "item_level", item.level, "worn_level", worn,
			"can_equip", facts and facts.canEquip, "effect", facts and facts.effect, "set", item.setID)
	end
	return reason
end

-- The text of every item a quest still asks for. The game names no item for an objective, only its words.
local function QuestNeeds()
	local needs, read = {}, 0
	local shown, quests = C_QuestLog.GetNumQuestLogEntries()
	for index = 1, shown do
		local quest = C_QuestLog.GetInfo(index)
		if quest and not quest.isHeader then
			read = read + 1
			for _, objective in ipairs(C_QuestLog.GetQuestObjectives(quest.questID) or {}) do
				if objective.type == "item" then needs[#needs + 1] = objective.text or "" end
			end
		end
	end
	-- A collapsed header hides its quests from this list, and a hidden one could ask for anything.
	if read < quests then needs[#needs + 1] = "" end
	return needs
end

local function Asked(item, player)
	player.needs = player.needs or QuestNeeds()
	for _, text in ipairs(player.needs) do
		-- Until the game has loaded the item, the text is only a count, "0/1  ", and could mean any item.
		if text:find(item.name, 1, true) or not text:find("[^%d%s/:]") then return true end
	end
	return false
end

local function UseWords(spell)
	return ((C_Spell.GetSpellDescription(spell) or ""):gsub("[%d%p%s]", ""))
end

local function IsPlain(item)
	local _, spell = C_Item.GetItemSpell(item.id)
	local words = spell and UseWords(spell) or ""
	return words ~= "" and (words == UseWords(PLAIN[1]) or words == UseWords(PLAIN[2]))
end

-- A bound one is a holiday's or an event's, and a cooking ingredient can be eaten raw.
local function FoodReason(item, player)
	if item.isBound or item.isReagent or not IsLow(item.level, player.level) or not IsPlain(item) then return nil end
	return not Asked(item, player) and "low" or nil
end

-- The player's own mark on a bag, "Sell Junk" under "Ignore this bag", keeps these too.
local function Ignored(bag)
	if bag == Enum.BagIndex.Backpack then return C_Container.GetBackpackSellJunkDisabled() end
	return C_Container.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
end

-- One item's facts. Nil when the vendor doesn't want it, or the game has not loaded it: it is kept, and read again at the next
-- visit.
local function Describe(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not info or info.hasNoValue or info.isLocked then return nil end
	local facts = { C_Item.GetItemInfo(info.hyperlink) }
	if (facts[11] or 0) == 0 or facts[3] == Enum.ItemQuality.Poor then return nil end
	return { bag = bag, slot = slot, id = info.itemID, count = info.stackCount, isBound = info.isBound, name = facts[1],
		link = facts[2], quality = facts[3], level = facts[4], equipLoc = facts[9], class = facts[12], subclass = facts[13],
		setID = facts[16], isReagent = facts[17] }
end

-- Quest items, pieces of an equipment set, and what the vendor would still refund.
local function Guarded(item)
	local quest = C_Container.GetContainerItemQuestInfo(item.bag, item.slot)
	local refund = C_Container.GetContainerItemPurchaseInfo(item.bag, item.slot, false)
	return quest.isQuestItem or quest.questID or C_Container.GetContainerItemEquipmentSetInfo(item.bag, item.slot)
		or (refund and (refund.refundSeconds or 0) > 0)
end

local function Reason(item, player)
	if item.class == ARMOR or item.class == WEAPON then
		return ns.options.sellSoulbound and GearReason(item, player)
	elseif item.class == Enum.ItemClass.Consumable and item.subclass == Enum.ItemConsumableSubclass.Fooddrink then
		return ns.options.sellFood and FoodReason(item, player)
	end
end

function ns.SellsGoods() return ns.options.sellSoulbound or ns.options.sellFood end

-- Up to one batch to sell, in bag order.
function ns.FindGoods()
	local found = {}
	if not ns.SellsGoods() then return found end
	local player = { level = UnitLevel("player"), class = UnitClassBase("player"), disenchants = C_SpellBook.IsSpellKnown(DISENCHANT) }
	for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
		for slot = 1, Ignored(bag) and 0 or C_Container.GetContainerNumSlots(bag) do
			local item = Describe(bag, slot)
			local reason = item and Reason(item, player)
			if reason and not Guarded(item) then
				item.reason = reason
				found[#found + 1] = item
				if #found == BATCH then return found end
			end
		end
	end
	return found
end

local function AtVendor()
	return C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Merchant)
end

-- Sells each one as a right click in the bag does. Away from a vendor that would eat the food or wear the gear, so every sale
-- checks first.
function ns.SellGoods(goods)
	for _, item in ipairs(goods) do
		if not AtVendor() then return end
		ns.module.log.working("sell goods", "item", item.id, "count", item.count, "reason", item.reason)
		C_Container.UseContainerItem(item.bag, item.slot)
	end
end

-- The ones that have left their slot.
function ns.SoldGoods(goods)
	local sold = {}
	for _, item in ipairs(goods) do
		if C_Container.GetContainerItemID(item.bag, item.slot) ~= item.id then sold[#sold + 1] = item end
	end
	return sold
end
