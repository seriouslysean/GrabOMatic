-- Lint for the client's Lua 5.1; embedded libraries are linted by their own authors.
-- `globals` lists the only globals the addon sets; add each game global it reads to `read_globals`.
std = "lua51"
exclude_files = { "Libs/JigBoltgripToolkit", "Libs/AceLocale-3.0", "Libs/LibStub" }
globals = { "GrabOMaticDB" }
max_line_length = false
ignore = { "21./self", "212" }
-- undocumented: issecurevariable, the toolkit's taint scan calls it in play (JigBoltgripToolkit.lua, ScanTaint)
read_globals = {
	"C_Container", "C_PlayerInteractionManager", "C_Spell", "C_SpellBook", "C_TooltipInfo", "Enum", "GetInventoryItemLink",
	"INVSLOT_BACK", "INVSLOT_CHEST", "INVSLOT_FEET", "INVSLOT_FINGER1", "INVSLOT_FINGER2", "INVSLOT_HAND", "INVSLOT_HEAD", "INVSLOT_LEGS",
	"INVSLOT_MAINHAND", "INVSLOT_NECK", "INVSLOT_OFFHAND", "INVSLOT_RANGED", "INVSLOT_SHOULDER", "INVSLOT_WAIST", "INVSLOT_WRIST",
	"ITEM_SPELL_TRIGGER_ONEQUIP", "NUM_TOTAL_EQUIPPED_BAG_SLOTS", "PERCENTAGE_STRING", "UnitClassBase", "UnitLevel", "debugprofilestop", "tContains",
	"EventUtil", "SELL_ALL_JUNK_ITEMS", "REPAIR_ALL_ITEMS", "GUILDCONTROL_OPTION15", "LibStub",
	"GetInventoryItemID", "INVSLOT_FIRST_EQUIPPED", "INVSLOT_LAST_EQUIPPED", "MerchantFrame", "MerchantItem1ItemButton", "issecurevariable",
	"C_Item", "C_MerchantFrame", "C_QuestLog", "CanGuildBankRepair", "GetNumQuestChoices", "GetNumQuestLogChoices", "GetQuestID", "GetQuestItemInfo", "GetQuestLogChoiceInfo", "GetTime", "hooksecurefunc",
	"MapQuestInfoRewardsFrame", "QuestInfoFrame", "QuestInfoRewardsFrame",
	"GetGuildBankWithdrawMoney", "GetMoneyString", "GetRepairAllCost", "CanMerchantRepair", "PlaySound", "RepairAllItems", "SOUNDKIT", "GetMoney", "GetGuildBankMoney",
}
files["tests"] = { std = "+busted", read_globals = { "CreateFrame" } }
