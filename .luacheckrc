-- Lint for the client's Lua 5.1; embedded libraries are linted by their own authors.
-- `globals` lists the only globals the addon sets; add each game global it reads to `read_globals`.
std = "lua51"
exclude_files = { "Libs/JigBoltgripToolkit", "Libs/AceLocale-3.0", "Libs/LibStub" }
globals = { "GrabOMaticDB" }
max_line_length = false
ignore = { "21./self", "212" }
read_globals = {
	"EventUtil", "GENERAL", "LibStub",
	"C_MerchantFrame", "C_Container", "C_Item", "C_TransmogCollection", "C_TooltipInfo", "C_PlayerInteractionManager", "Enum", "NUM_BAG_SLOTS", "UnitLevel", "C_SpellBook", "CanGuildBankRepair",
	"GetGuildBankWithdrawMoney", "GetMoneyString", "GetRepairAllCost", "CanMerchantRepair", "RepairAllItems", "GetMoney", "GetGuildBankMoney",
}
files["tests"] = { std = "+busted" }
