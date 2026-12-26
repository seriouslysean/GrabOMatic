local _, ns = ...
local toolkit = ns.toolkit

-- One vendor visit: the junk is sold, everything is repaired, then the gauntlet speaks once. The game answers a sale and
-- a repair with purse and durability events, any number in any order, so a step is over when a whole look sees none.
local LOOK_SECONDS = 0.4
-- How many quiet looks a step gets when the game has not answered it at all: a slow answer, or none to come, as for
-- junk with no price.
local PATIENT_LOOKS = 5

local visit, frame

-- |W keeps an amount and its coin on one row of the chat window, as Blizzard's bag does (ContainerFrame.lua).
local function Money(amount)
	return "|W" .. GetMoneyString(amount, true) .. "|w"
end

-- What the repair costs now, 0 when it is off, done or not offered here.
local function RepairCost()
	if not (ns.options.repair and CanMerchantRepair()) then return 0 end
	local cost, canRepair = GetRepairAllCost()
	return canRepair and cost or 0
end

-- The sale's coin, counted from the purse: the price of every item Blizzard's Sell All Junk really sold, from any bag.
-- A repair paid during the sale is added back. Until the junk count drops the purse's gain is something else, sold by hand.
-- A closed window may stop the count, so the purse alone decides from then on.
local function Sold()
	if visit.sold then return visit.sold end
	if not visit.closed and C_MerchantFrame.GetNumJunkItems() >= visit.junk then return 0 end
	return math.max(0, GetMoney() - visit.startMoney + (visit.mended and visit.cost or 0))
end

-- What the guild paid: the part of the cost the purse did not lose.
local function GuildShare()
	if not visit.guild then return 0 end
	return math.min(visit.cost, math.max(0, visit.cost - (visit.beforeRepair - GetMoney())))
end

-- The repair's outcome: its line's key and coin arguments, or nil when nothing was repaired or tried.
local function RepairOutcome()
	if visit.short then return "short", Money(visit.short) end
	if not visit.mended then return nil end
	local cost, guild = visit.cost, GuildShare()
	if guild >= cost then return "repairedGuild", Money(cost) end
	if guild > 0 then return "repairedSplit", Money(cost), Money(guild) end
	return "repaired", Money(cost)
end

local function Speak()
	if not ns.options.chatAlerts then return end
	local voice, sold = ns.voice, Sold()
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

local Look, StopLooking, Start

-- The game's answers are only listened for while one is due.
local function Listen()
	frame:RegisterEvent("PLAYER_MONEY")
	frame:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
end

local function Finish()
	frame:UnregisterEvent("PLAYER_MONEY")
	frame:UnregisterEvent("UPDATE_INVENTORY_DURABILITY")
	StopLooking()
	if ns.module.log.BETA then
		ns.module.log.beta("settle", "sold", Sold(), "money", GetMoney(), "cost", visit.cost, "mended", visit.mended,
			"short", visit.short, "closed", visit.closed, "junk_left", (C_MerchantFrame.GetNumJunkItems()))
	end
	Speak()
	local reopened = visit.reopened
	visit = nil
	if reopened then Start() end
end

-- Asks for the repair. It counts as done only when the game says so (UPDATE_INVENTORY_DURABILITY).
local function Repair(cost, guild)
	if ns.module.log.BETA then
		ns.module.log.beta("repair", "guild", guild, "cost", cost, "money", GetMoney(),
			"guild_allowed", GetGuildBankWithdrawMoney(), "guild_bank", (GetGuildBankMoney()))
	end
	visit.asked, visit.guild = true, visit.guild or guild
	visit.cost, visit.beforeRepair = visit.cost or cost, visit.beforeRepair or GetMoney()
	visit.looks = 0
	Listen()
	RepairAllItems(guild)
	Look()
end

-- Guild funds are asked first and the game decides, as with Blizzard's guild repair button: the bank's money reads 0 until
-- the bank has been opened, so it can't tell. What the guild leaves unpaid comes from the purse.
local function NextStep()
	visit.sold, visit.selling = Sold(), false
	local cost = not (visit.closed or visit.mended) and RepairCost() or 0
	if cost > 0 then
		if not visit.asked and ns.options.guildRepair and CanGuildBankRepair() then return Repair(cost, true) end
		if GetMoney() < cost then
			visit.short = cost
		elseif not visit.askedPurse then
			visit.askedPurse = true
			return Repair(cost, false)
		end
	end
	Finish()
end

Look, StopLooking = toolkit:Coalesce(ns.module, function()
	if not visit then return end
	if visit.moved then
		visit.moved = false
		return Look()
	end
	visit.looks = visit.looks + 1
	local unanswered = (visit.asked and not visit.mended) or (visit.selling and Sold() == 0)
	if unanswered and visit.looks < PATIENT_LOOKS then return Look() end
	NextStep()
end, LOOK_SECONDS, "vendor look")

function Start()
	if not ns.options.enabled then return end
	local junk = ns.options.sellJunk and C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() or 0
	visit = { startMoney = GetMoney(), junk = junk, looks = 0 }
	if junk == 0 then return NextStep() end
	visit.selling = true
	ns.module.log.working("sell", "junk", junk, "money", visit.startMoney)
	Listen()
	C_MerchantFrame.SellAllJunkItems()
	Look()
	-- The repair waits for the junk's coin only when it needs it. Guild funds wait too, so the purse shows who paid.
	local cost = RepairCost()
	if cost > 0 and visit.startMoney >= cost and not (ns.options.guildRepair and CanGuildBankRepair()) then
		visit.askedPurse = true
		Repair(cost, false)
	end
end

local handlers = {}

-- A vendor opened while the last visit's answers are still due starts once they are in, so none is lost or asked twice.
function handlers.MERCHANT_SHOW()
	if visit then
		visit.reopened = true
	else
		Start()
	end
end

function handlers.PLAYER_MONEY()
	if not visit then return end
	visit.moved = true
	if ns.module.log.WORKING and visit.selling then
		local now = GetTime()
		ns.module.log.working("sale progress", "money", GetMoney(), "gap_s", now - (visit.lastMoney or now))
		visit.lastMoney = now
	end
end

-- After the window closes the cost reads 0, so an answer that late counts as the repair.
function handlers.UPDATE_INVENTORY_DURABILITY()
	if not (visit and visit.asked) then return end
	visit.moved = true
	local mended = RepairCost() == 0
	-- Blizzard's repair buttons play this as they are clicked; here nobody clicks, so it waits for the repair.
	if mended and not visit.mended then PlaySound(SOUNDKIT.ITEM_REPAIR) end
	visit.mended = mended
end

-- A window closed early starts nothing more; the answers already on their way are still counted.
function handlers.MERCHANT_CLOSED()
	if not visit then return end
	if visit.selling and not visit.closed then ns.module.log.working("closed mid sale", "money", (GetMoney())) end
	-- What the purse gained before the count dropped was sold by hand, so the sale is counted from here.
	if visit.selling and not visit.closed and C_MerchantFrame.GetNumJunkItems() >= visit.junk then
		visit.startMoney = GetMoney() + (visit.mended and visit.cost or 0)
	end
	visit.closed, visit.reopened = true, nil
end

frame = toolkit:EventFrame(ns.module, handlers, { later = { PLAYER_MONEY = true, UPDATE_INVENTORY_DURABILITY = true } })

-- The closed vendor window goes on redrawing itself with every bag change. Left on Buyback, each redraw puts the controller's
-- cursor on the first button of the window that has it (MerchantFrame.lua, MerchantFrame_UpdateBuybackInfo). So it hears
-- none while closed. Its own OnShow draws it anew before it hears them again.
local stopped = {}

MerchantFrame:HookScript("OnHide", function(window)
	if not ns.options.enabled then return end
	for _, event in ipairs({ "BAG_UPDATE", "UNIT_INVENTORY_CHANGED" }) do
		-- One that another addon has already stopped is that addon's to start again.
		if window:IsEventRegistered(event) then
			window:UnregisterEvent(event)
			stopped[event] = true
		end
	end
end)

MerchantFrame:HookScript("OnShow", function(window)
	if stopped.BAG_UPDATE then window:RegisterEvent("BAG_UPDATE") end
	if stopped.UNIT_INVENTORY_CHANGED then window:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player") end
	stopped = {}
end)
