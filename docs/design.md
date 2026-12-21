# Design

## Vendor visit

- On `MERCHANT_SHOW`, sell every gray, then repair, then say one line. Selling first lets the grays' coin pay for the repair.
- Grays sell through `C_MerchantFrame.SellAllJunkItems`, Blizzard's Sell All Junk, with no cap.
- Each sold gray pays on its own `PLAYER_MONEY`. The repair runs on the first one after `C_MerchantFrame.GetNumJunkItems()` reaches 0.
- The sale's value is the purse's gain since the window opened. It counts every bag and needs no item data loaded.
- Repair uses `RepairAllItems`, as Blizzard's Repair All button does (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml`).
- With Use Guild Funds on, `RepairAllItems(true)` while `CanGuildBankRepair()`. The guild pays its share and the player the rest, as Blizzard's guild repair button counts it: the withdraw allowance, the whole bank for -1, capped by the bank's money.
- Repair All is all or nothing. When the player's part is more than the purse holds after the sale, nothing is repaired and the line says so.
- A window closed mid-sale repairs nothing. The line reports what sold.

## Unusable gear

- With Sell Unusable Soulbound Gear on (off by default), soulbound armor and weapons this character can never equip sell at the vendor, up to 12 a visit, the buyback's size.
- Can never equip: `C_TransmogCollection.PlayerCanCollectSource` says it can't, and the item's required level is at or below the character's. Level alone is never the reason.
- Every option saves per character, so an enchanter leaves it off and keeps gear to disenchant while another character sells.
- Only slots a class can be barred from. Never sold: shirts, tabards, relics, fishing poles, items in an equipment set, quest items, items with no vendor price, refundable items, items still tradeable to the group (a `TradeTimeRemaining` tooltip line).
- Each sale is `C_Container.UseContainerItem`, checked at a merchant first. Away from one it would equip the item.
- The repair waits until the grays are gone and every gear sale has left its slot, checked on each money and bag event.

## Departs from Blizzard

- Sell All Junk. Blizzard's button asks first with a confirmation popup. The module sells on opening with no question.
  - Why: the owner chose automatic selling, 2026-12-20 (`cairn:d63ax`). Grays carry little auction value: of 347 grays with listings on the owner's realm, 15 (4%) listed for 1g or more above their vendor price (auction house listings saved on the Mac, 2026-12-20).
  - Return when: players lose grays they meant to keep.

## Open in game

- Whether `UseContainerItem` from addon code at `MERCHANT_SHOW` sells without a block.
- Whether a weapon type the character could still train reads as can't equip (the log names each verdict). The appearance call answers for collecting, so this is the rule's known weak spot.

- Whether `SellAllJunkItems`, `RepairAllItems` and `RepairAllItems(true)` called from addon code at `MERCHANT_SHOW` and `PLAYER_MONEY` run without `ADDON_ACTION_BLOCKED` or `ADDON_ACTION_FORBIDDEN` on the Deck.
- Whether `GetNumJunkItems()` reaches 0 by the last sale's `PLAYER_MONEY`.
- Whether one gray with no value stops Sell All Junk on Forever (Stanzilla/WoWUIBugs#488). Then the repair waits for the window to close and never runs.
