-- Lint for the client's Lua 5.1; embedded libraries are linted by their own authors.
-- `globals` lists the only globals the addon sets; add each game global it reads to `read_globals`.
std = "lua51"
exclude_files = { "Libs/JigBoltgripToolkit", "Libs/AceLocale-3.0", "Libs/LibStub" }
globals = { "GrabOMaticDB" }
max_line_length = false
ignore = { "21./self", "212" }
read_globals = {
	"EventUtil", "SELL_ALL_JUNK_ITEMS", "REPAIR_ALL_ITEMS", "GUILDCONTROL_OPTION15", "LibStub", "MerchantFrame",
	"C_Item", "C_MerchantFrame", "C_QuestLog", "CanGuildBankRepair", "GetNumQuestChoices", "GetNumQuestLogChoices", "GetQuestID", "GetQuestItemInfo", "GetQuestLogChoiceInfo", "GetTime", "hooksecurefunc",
	"MapQuestInfoRewardsFrame", "QuestInfoFrame", "QuestInfoRewardsFrame",
	"GetGuildBankWithdrawMoney", "GetMoneyString", "GetRepairAllCost", "CanMerchantRepair", "PlaySound", "RepairAllItems", "SOUNDKIT", "GetMoney", "GetGuildBankMoney",
}
files["tests"] = { std = "+busted", read_globals = { "CreateFrame" } }
