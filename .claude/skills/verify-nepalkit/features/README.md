# NepalKit verification map

This folder is the maintained source for proving NepalKit's user-facing behaviour on a Mac. Read this index, then use the feature's file as the recipe. Commands assume `N=.claude/skills/verify-nepalkit/scripts/nkv` from the repo root.

## Baseline preconditions

- The user has agreed to a launch in this session.
- `$N build` succeeded and `$N launch` printed `ready: run <id>, pid <pid>`. Ready means the copy is fresh: the Welcome window is open, and `$N prefs` shows only `lastLaunchedBuild`, `settingsMovedToAppGroup` and `SUHasLaunchedBefore`. With `--ref` or `--keep`, `ready` means only that the status item answers.
- `$N doctor` ends in `doctor: OK`, except for a stale-build line you have recorded with `$N note`.
- Drive only the run's pid, through `$N ax`. Other NepalKit processes, such as the release app or another session's builds, are never touched.

## Driving conventions

- Start every recipe from the baseline unless its preconditions say otherwise.
- Address elements by role and the name `$N ax tree` shows, never by position or coordinates. Address windows by identifier: `onboarding`, `calendar`, `converter`, `settings`.
- Start each popover step with `$N ax open-popover`. Chain dependent steps with `&&` in one shell command.
- Open links with `$N open-url`, never with a bare `open`.
- Wait for a result with `$N ax wait`, never a fixed sleep.

## Proof and skip reporting

- Number the shots so before and after read in order: `$N shot 01-…`, `$N shot 02-…`.
- UI proof is the `.ax.txt` and the PNG together. The AX line carries the exact text; the PNG shows it is on screen in NepalKit. The menu bar's visible text is only in `<shot>-menubar.png`.
- A changed setting is proven by `$N prefs`. A date is proven by `$N mcp`. A window closing is proven by `$N ax gone`.
- When the copy can't reach a journey (no store, a privacy prompt, the user's clipboard, no widgets), write `$N note skipped-<feature> "<reason>"` and report it as unverified.

## Feature entry contract

Each file starts with an H1 and one paragraph on the user-visible behaviour. It then has four H2 sections, in this order:

- **`Sub-features`:** IDs, one line each.
- **`How to get to it (user POV)`:** every entry point a user has.
- **`Driving it with nkv`:** starts with `Preconditions:`, then labeled bullets that each pair an action with an exact command and the result to observe.
- **`Gotchas`:** traps that waste or invalidate a run.

A recipe marked *unproven* has handles from code and earlier dumps that no run has driven end to end yet. Its first run confirms them with `$N ax tree` and fixes the file.

## Features

- [Converter](./converter.md): the popover tab and the Date Converter window, typed and picked dates, both directions, Date Math, the Copy buttons, the `nepalkit://converter` link. *Proven 2026-12-29.*
- [Onboarding](./onboarding.md): the Welcome window every fresh launch opens. *Proven 2026-12-29, except locked cities.*
- [Today and the menu bar](./today-popover.md): the status item title, the Today, Month and Clocks tabs, Ask, Copy, the Settings and Quit footer. *Proven 2026-12-29, except the star prompt and the evening countdown.*
- [Settings: dates and the menu bar](./settings.md): digits, month names, time zone, the menu bar format, pages and search. *Proven 2026-12-29, except Open at login and the reminder switches.*
- [Calendar window](./calendar-window.md): Open Calendar and `nepalkit://calendar/<date>`, Previous, Next and Today, views, filters, year notes, event details, Day Details. *Proven 2026-12-29.*
- [Festivals window](./festivals-window.md): the list, its All, Holidays and Following filters, search, Follow and the greeting card. *Proven 2026-12-29, except Share Greeting.*
- [MCP server](./mcp-server.md): all nine `nepalkit-mcp` tools over stdio. *Proven 2026-12-29.*
- [Upgrading from an earlier release](./upgrade.md): settings and Welcome after an update from a tagged version, with `build --ref` and `stop --keep`. *Proven 2026-12-29, from v1.8.1 and v2.0.0.*

Other surfaces are not mapped: the right-click status menu, reminder settings, the Watch app and complications, widgets, Siri and Shortcuts, the Dock tile, Sparkle's own update download and install. Neither are store-backed journeys (personal events, family clocks, paper import, Apple Calendar copies). The copy has no store; SKILL.md explains why.

The npm, Python and Blood packages in `ports/` need no app. Their own tests cover them, and `ports/check/check.sh` checks the packed npm and Python packages.
