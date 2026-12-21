# Design

## Vendor visit

- On `MERCHANT_SHOW`, sell the junk, then repair, then say one line. Selling first lets the junk's coin pay for the repair.
- Junk sells through `C_MerchantFrame.SellAllJunkItems`, Blizzard's Sell All Junk, with no cap. It skips bags the player excluded from junk selling.
- Each sale pays on its own `PLAYER_MONEY` and clears its slot on a `BAG_UPDATE_DELAYED`. The repair runs on the first of either after `C_MerchantFrame.GetNumJunkItems()` reaches 0.
- The sale's value is the purse's gain since the window opened. It counts every bag and needs no item data loaded.
- Repair uses `RepairAllItems`, as Blizzard's Repair All button does (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml`).
- With Guild Bank Repair on, `RepairAllItems(true)` while `CanGuildBankRepair()`. The guild's share is counted as Blizzard's guild repair tooltip counts it: the withdraw allowance, the whole bank for -1, capped by the bank's money. The player pays the rest. Blizzard marks that count as an estimate (`--FIXME`, the guild button's `OnClick`).
- When the player's part is more than the purse holds after the sale, nothing is repaired and the line says so.
- A window closed mid-sale repairs nothing. The line reports what sold.
- Sell All Junk tested on the Deck, 2026-12-21, build 71542: one junk item sold and a 2s 44c repair paid from addon code, no block.

## Departs from Blizzard

- Sell All Junk with no question.
  - Blizzard's way: the button asks first, warning that sold junk can't be bought back (`SELL_ALL_JUNK_ITEMS_POPUP`, `Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua`).
  - Ours: junk sells as the window opens. The tooltip carries the warning. Of 347 gray items with auction listings on one realm, 15 (4%) listed for 1g or more above their vendor price (auction house listings saved 2026-12-20).
  - Approved 2026-12-20.
  - Return when players lose junk they meant to keep.

## Open in game

- Whether `RepairAllItems(true)` from addon code repairs with guild funds, and what the guild reads give at a merchant.
- Whether a sale's money or its bag update comes last. If the bag update can, the sale is read one item short.
- Whether `GetNumJunkItems()` reaches 0 by the last sale's `PLAYER_MONEY`.
- Whether one gray with no value stops Sell All Junk on Forever (Stanzilla/WoWUIBugs#488). Then the repair waits for the window to close and never runs.
