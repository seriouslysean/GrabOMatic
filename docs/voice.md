# Voice

- The gauntlet whines and clinks like servos and plates. A fault pinches the air.
- Speak once per vendor visit, when junk or old items sold, gear was repaired, or the repair could not be paid.
- Say once that the coin falls short, then nothing more of it until the repair is paid.
- Give each task its own plain beat, past tense, with the exact coin.
- Name guild funds only when they paid. A split gives the whole repair, then the guild's part.

| When | Line |
|---|---|
| Junk sold | Boltgrip's Grab-o-Matic whines and clinks. Sold your junk for 1g 20s! |
| Old items sold, nothing else to say | Boltgrip's Grab-o-Matic whines and clinks. Sold [Melon Juice]x5 for 1s 25c! |
| Old items sold beside another line | Also sold [Melon Juice]x5 for 1s 25c. (plain, under the voiced line) |
| Gear repaired | Boltgrip's Grab-o-Matic whines and clinks. Repaired your gear for 3g 4s! |
| Guild funds paid it all | Boltgrip's Grab-o-Matic whines and clinks. Repaired your gear for 3g 4s from guild funds! |
| Guild funds paid part | Boltgrip's Grab-o-Matic whines and clinks. Repaired your gear for 3g 4s, 1g of it from guild funds! |
| Not enough coin to repair | Boltgrip's Grab-o-Matic pinches the air and clinks. Not enough coin for the 3g 4s repair! |
| Junk sold, then any repair line | Boltgrip's Grab-o-Matic whines and clinks. Sold your junk for 1g 20s! Repaired your gear for 3g 4s! |

Each pairing with the sale is its own sentence in `Voice.lua`. With a fault the noise is "pinches the air and clinks".
