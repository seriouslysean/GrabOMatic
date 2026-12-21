local _, ns = ...
local toolkit = ns.toolkit

-- One vendor visit: greys are sold, then everything is repaired, then the gauntlet speaks once.
-- Selling first lets the greys' coin pay for the repair.
local visit

-- What Blizzard's Sell All Junk will sell: quality 0 with a vendor price, outside bags flagged to keep their junk
-- (Enum.BagSlotFlags.ExcludeJunkSell, Blizzard_APIDocumentationGenerated/BagConstantsDocumentation.lua).
local function JunkValue()
	local total = 0
	for bag = BACKPACK_CONTAINER, NUM_BAG_SLOTS do
		local kept = bag == BACKPACK_CONTAINER and C_Container.GetBackpackSellJunkDisabled()
			or bag ~= BACKPACK_CONTAINER and C_Container.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
		if not kept then
			for slot = 1, C_Container.GetContainerNumSlots(bag) do
				local info = C_Container.GetContainerItemInfo(bag, slot)
				if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue then
					local price = select(11, C_Item.GetItemInfo(info.itemID)) or 0
					total = total + price * info.stackCount
				end
			end
		end
	end
	return total
end

-- GetGuildBankWithdrawMoney is -1 when the player may withdraw without limit.
local function GuildCanPay(cost)
	if not ns.db.guildRepair or not CanGuildBankRepair() then return false end
	local allowed = GetGuildBankWithdrawMoney()
	return allowed == -1 or allowed >= cost
end

local function Speak()
	local money = function(amount) return GetMoneyString(amount, true) end
	local voice, sold, cost = ns.voice, visit.sold, visit.repairCost
	if visit.short then
		toolkit:Say(ns.module, voice.short, money(visit.short))
	elseif sold > 0 and cost > 0 then
		toolkit:Say(ns.module, visit.guild and voice.soldRepairedGuild or voice.soldRepaired, money(sold), money(cost))
	elseif sold > 0 then
		toolkit:Say(ns.module, voice.sold, money(sold))
	elseif cost > 0 then
		toolkit:Say(ns.module, visit.guild and voice.repairedGuild or voice.repaired, money(cost))
	end
end

-- Returns whether the repair is settled: done, not needed, or short with no coin still on its way.
local function TryRepair()
	local cost, canRepair = GetRepairAllCost()
	if not ns.db.repair or not CanMerchantRepair() or not canRepair or cost == 0 then return true end
	if GuildCanPay(cost) then
		RepairAllItems(true)
		visit.repairCost, visit.guild = cost, true
		return true
	end
	if GetMoney() >= cost then
		RepairAllItems()
		visit.repairCost = cost
		return true
	end
	if visit.waitingForCoin then return false end
	visit.short = cost
	return true
end

local function Finish()
	if visit and not visit.done then
		visit.done = true
		Speak()
	end
end

local handlers = {}

function handlers.MERCHANT_SHOW()
	if not ns.db.enabled then return end
	visit = { sold = 0, repairCost = 0 }
	if ns.db.sellGreys and C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() > 0 then
		visit.sold = JunkValue()
		visit.waitingForCoin = visit.sold > 0
		C_MerchantFrame.SellAllJunkItems()
	end
	if TryRepair() then Finish() end
end

-- The sale's coin arrives after the call returns; a repair the purse could not cover is tried once more then.
function handlers.PLAYER_MONEY()
	if not visit or visit.done or not visit.waitingForCoin then return end
	if GetMoney() < (GetRepairAllCost()) and C_MerchantFrame.GetNumJunkItems() > 0 then return end
	visit.waitingForCoin = false
	TryRepair()
	Finish()
end

function handlers.MERCHANT_CLOSED()
	if visit and not visit.done then
		visit.waitingForCoin = false
		TryRepair()
		Finish()
	end
	visit = nil
end

toolkit:EventFrame(ns.module, handlers)
