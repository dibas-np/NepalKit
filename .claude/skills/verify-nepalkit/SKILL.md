---
name: verify-nepalkit
description: Launch, drive and prove NepalKit's macOS menu bar app (status item, popover, Converter, Calendar and Settings windows, nepalkit:// links) and its bundled nepalkit-mcp server, through an isolated, sandboxed Debug copy driven by pid over the Accessibility API. Use it to show that a change works in the real app, not only in tests, or to capture screenshots and AX dumps as proof.
---

# Verify NepalKit

NepalKit is an `LSUIElement` menu bar app, so it has no Dock icon or main window. A user clicks the date in the menu bar to open a popover. The popover has Today, Month, Converter and Clocks tabs, with Settings and Quit in a footer under every tab. From there they open the Calendar, Date Converter, Festivals and Settings windows. `nepalkit://calendar/<y>-<m>-<d>` and `nepalkit://converter` open windows directly. The app also ships `Contents/Helpers/nepalkit-mcp`, a stdio MCP server.

All driving goes through `scripts/nkv`. It builds an unsigned Debug app, copies it, and gives the copy its own bundle ID (`com.dibas.NepalKit.verify`). It re-signs the copy as sandboxed with no App Group or iCloud, and drives it by pid. Every path below is relative to the repo root.

```sh
N=.claude/skills/verify-nepalkit/scripts/nkv
$N help
```

**Ask the user before the first launch in a session.** The copy shows a second NepalKit date in their menu bar and a Welcome window. The user asked to be asked first.

## Launch

```sh
$N build     # ~2-4 min cold; unsigned Debug into build/verify/DerivedData, plus build/verify/bin/nkv-ax
$N launch    # copies, re-signs, opens; blocks until the status item answers AX and Welcome shows (not checked with --ref or --keep)
```

`launch` prints `ready: run <id>, pid <pid>, menu bar "NepalKit, 4 Poush 2083"` and the evidence folder. Ready means the copy's status item answers over AX for that pid and the **Welcome** window is open (see `features/onboarding.md`), so the copy started with no settings. Launch clears the copy's settings through `defaults` and deletes the container's `Data` first. That order matters: macOS's preferences daemon keeps a deleted plist's values and hands them to the next launch. Launch refuses while an earlier run's pid is alive. It passes `-loginItemConfigured YES -SUEnableAutomaticChecks NO` as launch arguments, so the copy doesn't register a login item or check for updates.

Rebuild after source changes: `doctor` flags a stale build. This repo often has a second agent session editing it, so a build can go stale mid-run. Record that with `nkv note` if the change you're proving isn't affected.

## Doctor

```sh
$N doctor    # read-only; exit 0 only when every line is fine
```

It checks that:

- the pid is alive and its binary is this run's copy;
- the bundle ID is the verify one and the sandbox is on;
- AX is trusted and the status item exists;
- the windows are listed;
- `lsof` shows no file open outside the copy's container;
- no readable shared data changed since launch;
- the build is not older than the sources.

It doesn't check Login Items: `sfltool dumpbtm` can stop to ask for an admin password. Launch passes `-loginItemConfigured YES`, so only a drive that turns Open at login on registers one.

It also lists other NepalKit processes, such as the release app or another session's builds. Never drive those. Run doctor first whenever anything looks off.

The `store` line normally reads "none". The copy is sandboxed without the App Group, so the kernel refuses the App Group path that `LocalStore` asks for. The real store is safe, but this copy has no store at all. See "What this copy cannot prove".

## Drive

`nkv ax <command>` runs `build/verify/bin/nkv-ax` against the current run's pid only. `nkv ax help` lists the commands. Address an element by role and name. A name matches its AX description, title, identifier, value or placeholder.

- **Prefix:** a trailing `*` matches a prefix.
- **Unlabeled controls:** `after:<visible text>` names the first element of that role after the text.
- **Any role:** role `*` matches every role.
- **Windows:** `tree`, `close` and `wait AXWindow` take a window's title, its identifier or a prefix. The identifiers are `onboarding`, `calendar`, `converter` and `settings`; prefer them, because titles change.
- **Discovery:** `nkv ax tree [window]` dumps what is there. Read it before you write a step.

```sh
$N ax open-popover                                   # idempotent; the popover closes on its own
$N ax press AXRadioButton Converter                  # popover tabs: Today, Month, Converter, Clocks
$N ax set AXTextField 'Type any date' '15 Jan 2027'   # the converter field, by its name
$N ax wait AXStaticText 'Bikram Sambat: 1 Magh 2083' 5
$N ax pick AXPopUpButton Month Magh                  # pop-up menus, by item title
$N ax select AXStaticText 'Menu Bar'                 # sidebar rows (Settings)
$N ax close converter                                # by identifier, title or prefix*
$N open-url nepalkit://converter                     # goes to this copy only, never to /Applications/NepalKit.app
$N ax menu Window Welcome                            # an app menu item, while a NepalKit window is open
```

Rules that cost a run when ignored:

- The popover is transient. It can close between two commands, so start each popover step with `open-popover`. Chain dependent steps with `&&` in one shell command.
- Window titles change. Settings is titled after its selected page ("General"). Calendar is titled after its month and span ("Magh 2083 – Jan–Feb 2027"). Use the identifiers.
- Some labels change after first read. The direction buttons read "BS → AD" / "AD → BS" at first, then their spoken labels "Bikram Sambat to Gregorian" / "Gregorian to Bikram Sambat". Use `tree` and match what it shows.
- Never use a bare `open nepalkit://…`. LaunchServices may hand it to the release app.
- Copy buttons overwrite the user's clipboard. Ask first, run `$N clip save` before and `$N clip restore` after. They keep every format; `pbpaste` keeps only plain text.
- `wait` for the result, never `sleep` a guess. A short `sleep 0.4` after a press, before a `tree`, is fine.

For the MCP server, `nkv mcp '<json-rpc>' …` sends `initialize` and then your requests to the copy's `nepalkit-mcp`, and prints one JSON reply per line. Use it as a second view of a date the UI showed.

## Evidence

Evidence goes to `build/verify/evidence/<run-id>/` (gitignored) and survives `stop`.

- `nkv shot <name>` writes `<name>.ax.txt` (the full AX tree), `<name>-<windowid>.png` for each on-screen window of the pid, including the popover while it is open, and `<name>-menubar.png` of the status item.
- The menu bar's visible text, such as `४ Poush`, is only in that PNG. `nkv ax statusitem` prints the AX title, the spoken form, which always has Latin digits and the year.
- `nkv note <name> <text>` records a fact, such as a skipped entry point or a stale build.
- `run.txt` records the run id, build time and commit.

Proof standards:

- Drive the path a user takes: a tab, a field, a menu, a link. Never call internals or seed state that the journey is meant to create.
- Capture the state before the action and the state after it, as numbered shots (`01-…`, `02-…`).
- Prove side effects with a second, read-only view. For a setting, run `nkv prefs`, which reads the copy's own settings through `defaults`; the plist files on disk can lag by seconds. For a date, ask `nkv mcp`. For a window, use `ax windows` and `ax gone`. A status line alone proves nothing.
- Report a journey this copy can't reach as unverified, with the reason. Never as passed through another path.
- Mocks have no place here. The copy is the real app; only its data location differs.

## Cleanup

```sh
$N stop            # or: nkv stop <run-id> for a run whose pid already died
```

`stop` quits only the recorded pid, and only if its binary is this run's copy. It unregisters the copy from LaunchServices (`scripts/unregister-launchservices.sh`) and deletes the copy. It clears the copy's settings through `defaults` and deletes the container's `Data` folder; macOS keeps the container's own metadata file, which holds no app data. It unregisters the copy again after deleting it, because LaunchServices can record a quitting app anew. It never touches `build/verify/evidence`. If a drive turned Open at login on, ask the user to check System Settings > General > Login Items. Run it after every failed attempt too. Never kill by process name.

## What this copy cannot prove

These differ from the signed release. Report journeys that depend on them as unverified.

- **No store.** Personal events, family clocks, paper import and Apple Calendar copies all need `NepalKit.store`. The sandbox denies the App Group path, so the copy runs without one. Proving them needs a DEBUG-only store override in the app, which the user has not approved.
- **No iCloud, App Group or widgets.** Settings stay in the copy's container. The widget extension is removed, because it would register under the release ID.
- **Privacy prompts are the user's.** Calendar and notification access for `com.dibas.NepalKit.verify` raise real system prompts on the user's screen, so don't trigger them without asking.
- **No updates.** Sparkle's automatic checks are off.
- **Unsandboxed MCP helper.** The copy's `nepalkit-mcp` carries no sandbox entitlement. Its answers match the release's; its sandbox can't be proven here.
- **Other surfaces aren't covered.** That includes the Apple Watch app and complications, Siri and Shortcuts intents, the Dock tile, widgets, and the right-click status menu (macOS gives it no accessibility action and ignores events posted to the pid, so only a real click opens it).

## Helpers

- `scripts/nkv`: everything above. Run `nkv help`.
- `scripts/nkv-ax.swift`: the AX helper. `nkv` compiles it to `build/verify/bin/nkv-ax` when the source is newer. Its header lists the commands.
- `scripts/verify.entitlements`: the copy's sandbox, without the App Group or iCloud.

The host app that runs this shell needs Accessibility (for AX) and Screen Recording (for window PNGs) under System Settings > Privacy & Security. `nkv launch` stops if AX isn't trusted.

## Feature map

`features/README.md` indexes one recipe per user-facing feature. Read the matching file before you drive a feature, and keep it current when the app changes.
