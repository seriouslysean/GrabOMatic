local _, ns = ...
local toolkit = ns.toolkit

-- One vendor visit: grays are sold, then everything is repaired, then the gauntlet speaks once.
-- Selling first lets the grays' coin pay for the repair.
local visit

-- What the guild covers of a repair, as Blizzard's guild repair button counts it: the withdraw allowance, or the whole
-- bank for -1, capped by the bank's money (Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml, its OnEnter).
local function GuildShare(cost)
	if not ns.charDB.guildRepair or not CanGuildBankRepair() then return 0 end
	local allowed, bank = GetGuildBankWithdrawMoney(), GetGuildBankMoney()
	allowed = allowed == -1 and bank or math.min(allowed, bank)
	return math.min(allowed, cost)
end

local function Speak()
	local money = function(amount) return GetMoneyString(amount, true) end
	local voice, sold, cost = ns.voice, visit.sold, visit.repairCost
	if visit.short then
		toolkit:Say(ns.module, voice.short)
	elseif sold > 0 and cost > 0 then
		toolkit:Say(ns.module, visit.guild and voice.soldRepairedGuild or voice.soldRepaired, money(sold), money(cost))
	elseif sold > 0 then
		toolkit:Say(ns.module, voice.sold, money(sold))
	elseif cost > 0 then
		toolkit:Say(ns.module, visit.guild and voice.repairedGuild or voice.repaired, money(cost))
	end
end

-- The sale's coin, counted from the purse: the price of every gray Blizzard's Sell All Junk really sold, from any bag.
local function Settle()
	visit.sold = math.max(0, GetMoney() - visit.startMoney)
	local cost, canRepair = GetRepairAllCost()
	toolkit:Trace(ns.module, "settle", "sold", visit.sold, "money", GetMoney(), "cost", cost, "can_repair", canRepair,
		"merchant_repairs", CanMerchantRepair(), "junk_left", (C_MerchantFrame.GetNumJunkItems()))
	if ns.charDB.repair and CanMerchantRepair() and canRepair and cost > 0 then
		local guild = GuildShare(cost)
		if GetMoney() >= cost - guild then
			toolkit:Trace(ns.module, "repair", "guild_share", guild, "cost", cost)
			RepairAllItems(guild > 0)
			visit.repairCost, visit.guild = cost, guild > 0
		else
			visit.short = cost
		end
	end
	visit.done = true
	Speak()
end

local handlers = {}

-- Whether every gear sale has left its slot.
local function GearSold()
	for _, sale in ipairs(visit.gear) do
		local info = C_Container.GetContainerItemInfo(sale.bag, sale.slot)
		if info and info.itemID == sale.itemID then return false end
	end
	return true
end

local function AtMerchant()
	return C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Merchant)
end

function handlers.MERCHANT_SHOW()
	if not ns.charDB.enabled then return end
	visit = { sold = 0, repairCost = 0, startMoney = GetMoney(), gear = {} }
	if ns.charDB.sellGreys and C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() > 0 then
		visit.selling, visit.junk = true, true
		toolkit:Trace(ns.module, "sell", "junk", C_MerchantFrame.GetNumJunkItems(), "money", visit.startMoney)
		C_MerchantFrame.SellAllJunkItems()
	end
	-- Away from a merchant, using a bag item equips it, so each sale checks first.
	for _, sale in ipairs(ns.UnusableGear()) do
		if not AtMerchant() then break end
		visit.selling = true
		visit.gear[#visit.gear + 1] = sale
		toolkit:Trace(ns.module, "sell gear", "item", sale.itemID)
		C_Container.UseContainerItem(sale.bag, sale.slot)
	end
	if not visit.selling then Settle() end
end

-- Each sale pays and leaves its slot on its own, in either order; the repair waits for the last.
local function SettleWhenSold(event)
	if not (visit and visit.selling and not visit.done) then return end
	toolkit:Trace(ns.module, "sale progress", "event", event, "money", GetMoney(), "junk_left", (C_MerchantFrame.GetNumJunkItems()))
	if (not visit.junk or C_MerchantFrame.GetNumJunkItems() == 0) and GearSold() then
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
