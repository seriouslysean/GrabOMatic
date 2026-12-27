# Grab-o-Matic

A WoW Forever addon. Bags full of junk and armor falling apart? Grab-o-Matic sells the junk and repairs your gear as soon as you talk to a vendor.

Client: WoW Forever 1.60.1 (Interface 16001). Blizzard's UI source for this client: [Gethe/wow-ui-source, `forever` branch](https://github.com/Gethe/wow-ui-source/tree/forever).

## Toolkit

This is a module of Jig Boltgrip's Toolkit.

- Follow the toolkit's [rules](https://github.com/seriouslysean/JigBoltgripToolkit/blob/main/docs/rules.md).
- Meet its [quality bar](https://github.com/seriouslysean/JigBoltgripToolkit/blob/main/docs/rules.md#part-4-quality-bar) before a release.
- Add only this module's own rules below.
- Never change `Libs/JigBoltgripToolkit` here, and change it in the toolkit repository.

Check.

- Run only the specs that cover your change while you work.
- Leave `scripts/check`, which runs everything CI runs, to the push, whose hook runs it once.
- Turn the hook on once per clone with `git config core.hooksPath .githooks`, unless the machine's own pre-push hook already runs `scripts/check`.
- Never skip the hook.
- Run `scripts/check` by hand only where no hook runs it.
- Copy a build into the game with `scripts/deploy-deck` or `scripts/deploy-mac`, never a link.
- Give a new script its bit with `git update-index --chmod=+x`.

Build.

- Find Blizzard's form for a job first, from its source.
- Get a measured reason and approval before a departure, and record it in `docs/design.md`, "Departs from Blizzard".
- Check mouse and keyboard and gamepad in game before a release.
- Read saved data and the game's data before stating a game fact or asking for one.
- Put decisions in the toolkit's [docs/decisions](https://github.com/seriouslysean/JigBoltgripToolkit/tree/main/docs/decisions).

Write.

- Write short imperative lines with one idea each in plain, everyday words.
- State the fact and cut filler, history and inline reasons.
- Never join clauses with a colon or semicolon.
- Keep exact names and numbers.
- Write only what was asked.
- Say why or a measurement in a comment, never history.

Answer.

- Restate a missed point in one line and wait for a yes.
- Answer why, or what something means, with the effect seen in game and one example.
- Write the rule the first time a correction costs a round.

Test in game.

- Write steps for one module at a time.
- Give each step one named action.
- Use buttons and menu actions only.
- Never ask to press every one of something.
- Ask for no Reload UI or settings change unless it is the test.

Skills are in the toolkit repository, cloned beside the module, at `.claude/skills/<name>/SKILL.md`.

- Load `module-build` before building or changing a feature or a pattern.
- Load `module-review` after every committed batch, and before every release and Deck copy.
- Load `module-profile` to debug, profile or measure in game.
  - Read the module's records and logs first.
  - Ask only what no file, log or test can answer.
  - Ask one question per run.
- Load `client-audit` on every client update, and when Gethe's `forever` branch moves.

## Rules

This module has no rules of its own yet.

## Files

- `Core.lua` names the module to the toolkit and loads the saved data.
- `Voice.lua` holds the chat lines and when each is said.
- `Vendor.lua` sells the junk and repairs at a vendor.
- `Rewards.lua` puts a coin on the quest reward that sells for the most.
- `Settings.lua` holds the options page and the chat commands.
- `Troubleshooting.lua` holds the questions the log lines answer. Only a checkout or a test copy loads it.
- `Locales/enUS.lua` holds every word a player sees.
- `Libs/JigBoltgripToolkit` holds the toolkit's files and its shared checks.
- `tests/` holds the vendor visit's specs.
- `scripts/` holds the check and the copies to the Deck and the Mac.

## Docs

| File | What it holds |
|---|---|
| [docs/design.md](docs/design.md) | Choices, each with its test or measurement |
| [docs/data.md](docs/data.md) | Saved data |
| [docs/voice.md](docs/voice.md) | Chat lines |
| [docs/dev.md](docs/dev.md) | Setup, checks, tools and release |
