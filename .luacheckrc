-- Lint for the client's Lua 5.1; embedded libraries are linted by their own authors.
-- `globals` lists the only globals the addon sets; add each game global it reads to `read_globals`.
std = "lua51"
exclude_files = { "Libs/JigBoltgripToolkit", "Libs/AceLocale-3.0", "Libs/LibStub" }
globals = { "GrabOMaticDB" }
max_line_length = false
ignore = { "21./self", "212" }
read_globals = {
	"EventUtil", "GENERAL", "LibStub",
	"BACKPACK_CONTAINER", "NUM_BAG_SLOTS", "C_Container", "Enum", "C_Item", "C_MerchantFrame", "CanGuildBankRepair",
	"GetGuildBankWithdrawMoney", "GetMoneyString", "GetRepairAllCost", "CanMerchantRepair", "RepairAllItems", "GetMoney",
}
files["tests"] = { std = "+busted" }
