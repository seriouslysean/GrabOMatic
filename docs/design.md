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

## Departs from Blizzard

- Sell All Junk. Blizzard's button asks first with a confirmation popup. The module sells on opening with no question.
  - Why: the owner chose automatic selling, 2026-12-20 (`cairn:d63ax`). Grays carry little auction value: of 347 grays with listings on the owner's realm, 15 (4%) listed for 1g or more above their vendor price (auction house listings saved on the Mac, 2026-12-20).
  - Return when: players lose grays they meant to keep.

## Open in game


- Whether `SellAllJunkItems`, `RepairAllItems` and `RepairAllItems(true)` called from addon code at `MERCHANT_SHOW` and `PLAYER_MONEY` run without `ADDON_ACTION_BLOCKED` or `ADDON_ACTION_FORBIDDEN` on the Deck.
- Whether `GetNumJunkItems()` reaches 0 by the last sale's `PLAYER_MONEY`.
- Whether one gray with no value stops Sell All Junk on Forever (Stanzilla/WoWUIBugs#488). Then the repair waits for the window to close and never runs.
