local _, ns = ...

-- What a player has outgrown, beyond junk: soulbound gear, and plain food and drink. docs/design.md, "Old gear and food",
-- holds each rule. Whatever the game can't answer yet is kept.

local BATCH = 12 -- the vendor's buyback holds 12 (BUYBACK_ITEMS_PER_PAGE), so every sale can come back
ns.LOW_PERCENT = 90 -- both sliders' default. Until one is moved the game saves nothing for it.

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
-- An enchantment counts too: gloves can hold one for mining or fishing.
local EFFECTS = { [LINE.ItemSpellTriggerOnUse] = true, [LINE.ItemSpellTriggerOnEquip] = true, [LINE.ItemSpellTriggerOnProc] = true,
	[LINE.ItemEnchantmentPermanent] = true }

-- The stats the game writes as an "Equip:" line, by the names C_Item.GetItemStats gives them. Item level pays for these as it does
-- for strength. A skill such as fishing is left out, and so is power against one kind of enemy: item level doesn't say what
-- those are for.
local EQUIP_STATS = {}
for _, stat in ipairs({ "ATTACK_POWER", "RANGED_ATTACK_POWER", "FERAL_ATTACK_POWER", "SPELL_POWER", "SPELL_DAMAGE_DONE", "SPELL_HEALING_DONE",
	"SPELL_PENETRATION", "ARCANE_DAMAGE_DONE", "FIRE_DAMAGE_DONE", "FROST_DAMAGE_DONE", "HOLY_DAMAGE_DONE", "NATURE_DAMAGE_DONE",
	"SHADOW_DAMAGE_DONE", "MANA_REGENERATION", "HEALTH_REGENERATION", "POWER_REGEN0", "HEALTH_REGEN", "DEFENSE_SKILL_RATING", "BLOCK_VALUE",
	"BLOCK_RATING", "DODGE_RATING", "PARRY_RATING", "CRIT_RATING", "CRIT_MELEE_RATING", "CRIT_RANGED_RATING", "CRIT_SPELL_RATING", "HIT_RATING",
	"HIT_MELEE_RATING", "HIT_RANGED_RATING", "HIT_SPELL_RATING", "HASTE_RATING" }) do
	EQUIP_STATS["ITEM_MOD_" .. stat .. "_SHORT"] = true
end

local function Has(list, value) return list ~= nil and tContains(list, value) end

local function Percent(level, reference) return math.floor(level * 100 / reference) end

-- How many of an item's stats could be an "Equip:" line. None when the game gives no stats, which keeps the item.
local function CountEquipStats(link)
	local count = 0
	for stat in pairs(C_Item.GetItemStats(link) or {}) do
		if EQUIP_STATS[stat] then count = count + 1 end
	end
	return count
end

-- Resistance to a kind of magic, whose tooltip line is a plain stat and no "Equip:" line. RESISTANCE0_NAME is armor.
local function HasResistance(link)
	for stat in pairs(C_Item.GetItemStats(link) or {}) do
		if stat:find("^RESISTANCE[1-6]_NAME$") then return true end
	end
	return false
end

-- What the bag item's tooltip says that no other call does. This is the slow read, so only an item that would otherwise sell
-- gets it.
local function ReadTooltip(item)
	local data = C_TooltipInfo.GetBagItem(item.bag, item.slot)
	if not data then return nil end
	local facts, equipLines = {}, 0
	for _, line in ipairs(data.lines) do
		if line.type == LINE.EquipSlot then facts.canEquip = line.isValidItemType end
		if line.type == LINE.TradeTimeRemaining then facts.tradeable = true end
		if EFFECTS[line.type] then
			facts.effect = true
		elseif (line.leftText or ""):find(ITEM_SPELL_TRIGGER_ONEQUIP, 1, true) == 1 then
			-- A stat's "Equip:" line has no type of its own (docs/design.md), so it is known by its first word.
			equipLines = equipLines + 1
		end
	end
	if equipLines > 0 and equipLines > CountEquipStats(item.link) or HasResistance(item.link) then facts.effect = true end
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

-- With a fishing pole in hand the player wears what helps to fish, and no old gear is low beside it.
local function HoldsTool()
	local link = GetInventoryItemLink("player", INVSLOT_MAINHAND)
	if not link then return false end
	local class, subclass = select(6, C_Item.GetItemInfoInstant(link))
	return class == WEAPON and not Has(TYPES[WEAPON], subclass)
end

-- Item level 1 is clothes, such as a holiday hat, and a weapon type no class learns is a tool, such as a fishing pole. A piece
-- of a named set is worth more than its level.
local function CanAge(item)
	return item.level > 1 and not item.setID and (item.class == ARMOR or Has(TYPES[WEAPON], item.subclass))
end

-- Each judge answers whether the item sells, why or why not in a word for the log, and the percent it went by.
local function JudgeGear(item, player)
	if not item.isBound then return false, "not_bound" end
	if not SLOTS[item.equipLoc] then return false, "other_slot" end
	if TOOLS[item.id] then return false, "tool" end
	if player.disenchants and item.quality >= Enum.ItemQuality.Uncommon then return false, "disenchants" end
	local learns, canAge = LEARNS[player.class], CanAge(item)
	local unlearnable = learns and Has(TYPES[item.class], item.subclass) and not Has(learns[item.class], item.subclass)
	local worn = canAge and not player.holdsTool and WornLevel(item.equipLoc)
	local percent = worn and Percent(item.level, worn)
	local low = percent and percent < player.lowGear
	if not (unlearnable or low) then
		return false, percent and "level" or not canAge and "never_ages" or player.holdsTool and "tool_held" or "nothing_worn", percent
	end
	local facts = ReadTooltip(item)
	if not facts then return false, "tradeable", percent end
	if unlearnable and facts.canEquip == false then return true, "never_equips", percent end
	if not low then return false, "can_equip", percent end
	if facts.effect then return false, "effect", percent end -- item level doesn't say what an effect is worth
	return true, "low", percent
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

local function JudgeFood(item, player)
	if item.isBound then return false, "bound" end -- a holiday's or an event's
	if item.isReagent then return false, "reagent" end -- a cooking ingredient can be eaten raw
	local percent = Percent(item.level, player.level)
	if percent >= player.lowFood then return false, "level", percent end
	if not IsPlain(item) then return false, "not_plain", percent end
	if Asked(item, player) then return false, "quest_asks", percent end
	return true, "low", percent
end

-- The player's own mark on a bag, "Sell Junk" under "Ignore this bag", keeps these too.
local function Ignored(bag)
	if bag == Enum.BagIndex.Backpack then return C_Container.GetBackpackSellJunkDisabled() end
	return C_Container.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
end

-- One item's facts. Nil, with the word for the log, when the vendor doesn't want it, or the game has not loaded it: it is kept,
-- and read again at the next visit.
local function Describe(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not info or info.hasNoValue then return nil end
	if info.isLocked then return nil, "locked" end
	local facts = { C_Item.GetItemInfo(info.hyperlink) }
	if not facts[1] then return nil, "not_loaded" end
	if (facts[11] or 0) == 0 or facts[3] == Enum.ItemQuality.Poor then return nil end
	return { bag = bag, slot = slot, id = info.itemID, count = info.stackCount, isBound = info.isBound, name = facts[1],
		link = facts[2], quality = facts[3], level = facts[4], equipLoc = facts[9], price = facts[11], class = facts[12],
		subclass = facts[13], setID = facts[16], isReagent = facts[17] }
end

-- What keeps an item that would otherwise sell.
local function Guard(item)
	local quest = C_Container.GetContainerItemQuestInfo(item.bag, item.slot)
	if quest.isQuestItem or quest.questID then return "quest_item" end
	if C_Container.GetContainerItemEquipmentSetInfo(item.bag, item.slot) then return "equipment_set" end
	local refund = C_Container.GetContainerItemPurchaseInfo(item.bag, item.slot, false)
	return refund and (refund.refundSeconds or 0) > 0 and "refund" or nil
end

-- A working build judges what an option that is off would sell too, and sells none of it.
local function Judge(item, player)
	local judge, isOn
	if item.class == ARMOR or item.class == WEAPON then
		judge, isOn = JudgeGear, ns.options.sellSoulbound
	elseif item.class == Enum.ItemClass.Consumable and item.subclass == Enum.ItemConsumableSubclass.Fooddrink then
		judge, isOn = JudgeFood, ns.options.sellFood
	end
	if not (judge and (isOn or ns.module.log.WORKING)) then return false end
	local sells, why, percent = judge(item, player)
	local guard = sells and Guard(item)
	return sells and isOn and not guard, guard or why, percent
end

function ns.SellsGoods() return ns.options.sellSoulbound or ns.options.sellFood end

-- Up to one batch to sell, in bag order. It only reads.
function ns.FindGoods()
	local log = ns.module.log
	local found, judged, started = {}, log.WORKING and {}, debugprofilestop()
	local player = { level = UnitLevel("player"), class = UnitClassBase("player"), disenchants = C_SpellBook.IsSpellKnown(DISENCHANT),
		holdsTool = HoldsTool(), lowGear = ns.options.lowGearPercent or ns.LOW_PERCENT, lowFood = ns.options.lowFoodPercent or ns.LOW_PERCENT }
	for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
		local ignored = Ignored(bag)
		if judged and ignored then judged[#judged + 1] = "bag" .. bag .. ":ignored" end
		for slot = 1, ignored and 0 or C_Container.GetContainerNumSlots(bag) do
			local item, why, percent = Describe(bag, slot)
			local sells
			if item then sells, why, percent = Judge(item, player) end
			if judged and why then
				judged[#judged + 1] = ("%d:%s:%s"):format(C_Container.GetContainerItemID(bag, slot), why, percent or "-")
			end
			if sells then
				item.why = why
				found[#found + 1] = item
			end
			if #found == BATCH then break end
		end
		if #found == BATCH then break end
	end
	if judged then
		log.working("goods judged", "ms", debugprofilestop() - started, "gear_on", ns.options.sellSoulbound, "food_on", ns.options.sellFood,
			"low_gear_percent", player.lowGear, "low_food_percent", player.lowFood, "level", player.level, "class", player.class,
			"disenchants", player.disenchants, "plain_text", UseWords(PLAIN[1]) ~= "" and UseWords(PLAIN[2]) ~= "",
			"selling", #found, "items", (table.concat(judged, ",")))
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
		ns.module.log.working("sell goods", "item", item.id, "count", item.count, "why", item.why, "price", item.price,
			"bag", item.bag, "slot", item.slot)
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
