local _, ns = ...
local toolkit = ns.toolkit

-- One vendor visit: the junk is sold, then everything is repaired, then the gauntlet speaks once.
-- Selling first lets the junk's coin pay for the repair.
local visit

-- What the guild covers of a repair, as Blizzard's guild repair button counts it: the withdraw allowance, or the whole
-- bank for -1, capped by the bank's money (Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml, its OnEnter).
local function GuildShare(cost)
	if not ns.charDB.guildRepair or not CanGuildBankRepair() then return 0 end
	local allowed, bank = GetGuildBankWithdrawMoney(), GetGuildBankMoney()
	allowed = allowed == -1 and bank or math.min(allowed, bank)
	return math.min(allowed, cost)
end

local function Money(amount)
	return GetMoneyString(amount, true)
end

-- The repair's outcome: its line's key and coin arguments, or nil when nothing was repaired or tried.
local function RepairOutcome()
	if visit.short then return "short", Money(visit.short) end
	local cost, guild = visit.repairCost, visit.guildShare
	if cost == 0 then return nil end
	if guild >= cost then return "repairedGuild", Money(cost) end
	if guild > 0 then return "repairedSplit", Money(cost), Money(guild) end
	return "repaired", Money(cost)
end

local function Speak()
	local voice, sold = ns.voice, visit.sold
	local key, first, second = RepairOutcome()
	if sold > 0 and key then
		key = "sold" .. key:sub(1, 1):upper() .. key:sub(2)
		toolkit:Say(ns.module, voice[key], Money(sold), first, second)
	elseif sold > 0 then
		toolkit:Say(ns.module, voice.sold, Money(sold))
	elseif key then
		toolkit:Say(ns.module, voice[key], first, second)
	end
end

-- The sale's coin, counted from the purse: the price of every item Blizzard's Sell All Junk really sold, from any bag.
local function Settle()
	visit.sold = math.max(0, GetMoney() - visit.startMoney)
	local cost, canRepair = GetRepairAllCost()
	toolkit:Trace(ns.module, "settle", "sold", visit.sold, "money", GetMoney(), "cost", cost, "can_repair", canRepair,
		"merchant_repairs", CanMerchantRepair(), "junk_left", (C_MerchantFrame.GetNumJunkItems()))
	if ns.charDB.repair and CanMerchantRepair() and canRepair and cost > 0 then
		local guild = GuildShare(cost)
		if GetMoney() >= cost - guild then
			toolkit:Trace(ns.module, "repair", "guild_share", guild, "cost", cost, "guild_allowed", GetGuildBankWithdrawMoney(),
				"guild_bank", (GetGuildBankMoney()))
			RepairAllItems(guild > 0)
			visit.repairCost, visit.guildShare = cost, guild
		else
			visit.short = cost
		end
	end
	visit.done = true
	Speak()
end

local handlers = {}

function handlers.MERCHANT_SHOW()
	if not ns.charDB.enabled then return end
	visit = { sold = 0, repairCost = 0, guildShare = 0, startMoney = GetMoney() }
	if ns.charDB.sellJunk and C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() > 0 then
		visit.selling = true
		toolkit:Trace(ns.module, "sell", "junk", C_MerchantFrame.GetNumJunkItems(), "money", visit.startMoney)
		C_MerchantFrame.SellAllJunkItems()
	end
	if not visit.selling then Settle() end
end

-- Each sale pays and leaves its slot on its own, in either order; the repair waits for the last.
local function SettleWhenSold(event)
	if not (visit and visit.selling and not visit.done) then return end
	toolkit:Trace(ns.module, "sale progress", "event", event, "money", GetMoney(), "junk_left", (C_MerchantFrame.GetNumJunkItems()))
	if C_MerchantFrame.GetNumJunkItems() == 0 then
		Settle()
	end
end
function handlers.PLAYER_MONEY() SettleWhenSold("money") end
function handlers.BAG_UPDATE_DELAYED() SettleWhenSold("bags") end

-- A window closed mid-sale cannot repair; the line still reports what sold.
function handlers.MERCHANT_CLOSED()
	if visit and not visit.done then
		toolkit:Trace(ns.module, "closed mid sale", "money", GetMoney(), "junk_left", (C_MerchantFrame.GetNumJunkItems()))
		visit.sold = math.max(0, GetMoney() - visit.startMoney)
		visit.done = true
		Speak()
	end
	visit = nil
end

toolkit:EventFrame(ns.module, handlers)
