# Data

Options save on the account, in `GrabOMaticDB`, beside the log. A character with Character Specific Settings on uses its own, in `GrabOMaticCharDB.settings`. Nothing is shared.

| Key | Default | What it holds |
|---|---|---|
| `enabled` | on | Grab-o-Matic works at vendors |
| `sellJunk` | on | Sell your junk when a vendor opens |
| `sellSoulbound` | off | Sell soulbound gear this character can never equip, or with a low item level |
| `lowGearPercent` | 90 | The percent of the worn item level under which gear is low. Missing until its slider is moved |
| `sellFood` | off | Sell plain food and drink with a low item level |
| `lowFoodPercent` | 90 | The percent of the character's level under which food and drink are low. Missing until its slider is moved |
| `repair` | on | Repair all gear at a vendor that repairs |
| `guildRepair` | off | Guild funds pay first |
| `rewardCoin` | on | Mark the quest reward that sells for the most |
| `chatAlerts` | on | Say what was sold and repaired |

- `GrabOMaticCharDB.characterSettings`: off by default. On uses this character's `settings`.
- `GrabOMaticCharDB.settings`: the same options as the account's. It is missing until Character Specific Settings is first turned on, and stays when it is turned off.
