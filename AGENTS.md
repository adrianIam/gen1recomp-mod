# Working on Pokequiz

Start from `main`. It includes the earlier Book Battlers quiz UI and the Pokequiz rename with Quizdex. Check [the manifest](book_battlers/manifest.json) for the version in your checkout. See the [development guide](docs/DEVELOPMENT.md) for the module map, storage format, playtest and open ideas.

## Project conventions

- This repository contains a Lua mod for Gen1Recomp. The installable unit is [book_battlers/](book_battlers/). Keep that directory and the manifest ID `book_battlers` stable so existing installations retain their settings. Use **Pokequiz** for the player-facing name and **Quizdex** for the learner profile.
- Start in `book_battlers/main.lua` for battle flow. Keep wrappers local to eligible battle instances and restore them on exit. Let Gen1Recomp resolve the turn, PP, accuracy, status, XP and the opponent's action. Preserve type immunities and the native paths for unsupported battles and moves.
- Keep the quiz shuffle independent of battle randomness. A retry keeps the same card. Only the first outcome of each deal counts towards Quizdex, including in Practice. Storage failures must leave the battle playable.
- Keep the 160 × 144 display readable. Check long prompts, units, choices and hints through the paged reader. START → QUIZ and F10 share one set of options.
- Preserve existing topic names and `QuestionID` values for wording edits. Give distinct questions new IDs. Keep legacy CSVs usable and retain the physics pack's modelling notes and sources.
- Keep ROMs, imported assets, personal saves and learner profiles out of commits. Use synthetic fixtures in tests.

## Planned multiplayer work

Start with the [validation results and handoff](docs/MULTIPLAYER_VALIDATION.md). The two-device offline Wi-Fi check passed on the separate `prototype/lan-lab` branch. Read the [gameplay specification](docs/MULTIPLAYER.md) and [proposed architecture](docs/MULTIPLAYER_ARCHITECTURE.md) before changing link behaviour. Follow the [roadmap](docs/MULTIPLAYER_ROADMAP.md) and [test plan](docs/MULTIPLAYER_TESTING.md). Confirm open gameplay decisions with the maintainer before implementing them.

- Make the current menu selection and active PIN digit visible without counting button presses. Validate focus on the device display when testing multiplayer controls.
- Keep solo play independent of networking. Preserve the native link path outside an agreed Pokequiz match.
- Keep each player's learning history local and count a fresh question once across retries and reconnects. Separate temporary battle copies from changes to real parties, wallets and records.
- For multiplayer changes, report which cases used simulations and which ran on separate devices. Use disposable saves for trade and recovery checks.

## Verify the change

Run these checks from the repository root with Lua 5.3 or newer.

```sh
lua tests/quizdex.lua
git diff --check
```

Extend [the tests](tests/quizdex.lua) when changing behaviour. For bank edits, check the expected count and metadata assertions. For changes visible in the game, follow the relevant [playtest steps](docs/DEVELOPMENT.md#playtest-in-gen1recomp) and distinguish simulated results from live checks in your summary.

Update [the project README](README.md) and [the installed play guide](book_battlers/README.txt) when controls or gameplay change. Keep development notes and test commands in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).
