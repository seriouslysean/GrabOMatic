# Design

## Vendor visit

- On `MERCHANT_SHOW`, sell every gray, then repair, then say one line. Selling first lets the grays' coin pay for the repair.
- Grays sell through `C_MerchantFrame.SellAllJunkItems`, Blizzard's Sell All Junk, with no cap. Blizzard's button asks first (a confirmation popup); the call does not.
- The line's sale value counts what Sell All Junk sells: quality 0 with a vendor price, outside a bag flagged `ExcludeJunkSell` or a backpack with junk selling off.
- Repair uses `RepairAllItems`, as Blizzard's Repair All button does (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml`). With Use Guild Funds on, `RepairAllItems(true)` while `CanGuildBankRepair()` and the guild allows the cost (`GetGuildBankWithdrawMoney`, -1 means no limit). Else the player's gold.
- Repair All is all or nothing. Short of gold after the sale, the line says the cost and nothing is repaired.

## Open in game

- Whether `SellAllJunkItems`, `RepairAllItems` and `RepairAllItems(true)` called from addon code at `MERCHANT_SHOW` run without `ADDON_ACTION_BLOCKED` or `ADDON_ACTION_FORBIDDEN` on the Deck.
- Whether one gray with no value stops Sell All Junk on Forever (Stanzilla/WoWUIBugs#488).
- Whether `PLAYER_MONEY` arrives for the sale before `MERCHANT_CLOSED`.
