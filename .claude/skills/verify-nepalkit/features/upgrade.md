# Upgrading from an earlier release

An update keeps the app's container, so the new version starts on the data the old one left. 2.0 copies the old settings from the app's own preferences into the App Group's once, and skips the Welcome window for anyone who ran a release before 2.0. Someone on 2.0 or later sees Welcome until they press Done or save a setting. *Proven 2026-12-29, from v1.8.1 and v2.0.0.*

## Sub-features

- `upgrade-settings` carries digits, month names, time zone and the menu-bar format over from the earlier version.
- `upgrade-no-welcome` skips Welcome after an update from before 2.0, whether or not its settings were changed.
- `upgrade-unfinished-welcome` shows Welcome again after an update from 2.0 if it was never finished.
- `upgrade-fresh-welcome` still shows Welcome on a fresh install.

## How to get to it (user POV)

- Sparkle installs the update over the earlier version, or the user drags the new app over it.

## Driving it with nkv

Preconditions:

- `$N build --ref v1.8.1` and `$N build --ref v2.0.0` (a few minutes each; the source is exported from the tag into `build/verify/refs`, nothing is checked out), and `$N build` for the current code.

- **Changed settings.** Run `$N launch --ref v1.8.1`, then `$N ax open-popover && $N ax press AXButton Settings && $N ax wait AXWindow 'NepalKit Settings' 8`. Press `AXRadioButton 'Devanagari 0-9'` and `'Nepali'`, run `$N ax pick AXPopUpButton 'Nepal Time' 'My time zone (Nepal Time)'`, then `$N ax select AXStaticText 'Menu Bar'` and press `AXCheckBox 'after:Show day of the week'` and `'after:Show year'`. `$N ax statusitem` prints the weekday, day, month and year, such as `NepalKit, शनि, 4 पुस 2083`. Run `$N stop --keep && $N launch --keep`. No window opens (`$N ax tree | grep AXWindow` prints nothing), the status item is unchanged, and `$N prefs` shows the five values under `CA89X9954L.com.dibas.NepalKit.plist` with `onboardingCompleted => true` and `settingsMovedToAppGroup => true`.
- **Unchanged settings.** Run `$N launch --ref v1.8.1 && until $N prefs | grep -q SUHasLaunchedBefore; do sleep 0.5; done`, then `$N stop --keep && $N launch --keep`. No Welcome; `$N prefs` shows `onboardingCompleted => true`.
- **From 2.0, Welcome unfinished.** Run `$N launch --ref v2.0.0 && $N ax wait AXWindow onboarding 8`, then `$N stop --keep && $N launch --keep && $N ax wait AXWindow onboarding 8`. Choose Devanagari, turn Send reminders off and press Done. After another `$N stop --keep && $N launch --keep`, no window opens and `$N prefs` still shows `digitScript => "devanagari"`.
- **Fresh install.** `$N launch` stops unless Welcome opens.
- **Close.** `$N stop` clears the kept data.

## Gotchas

- 1.8.1's Settings window is `'NepalKit Settings'`, its time-zone pop-up and menu-bar check boxes have no names, and its pages are General, Menu Bar and About. Match the pop-up by its value and the check boxes with `after:`.
- Only `$N stop --keep` keeps the data, and only the next `$N launch --keep` uses it. Any other launch or stop clears it.
- `launch` passes `-loginItemConfigured YES`, so a run never proves the login item. Both versions keep that key in the app's own preferences, which an update keeps.
- The test copy has no store, so it can't prove that events and family clocks survive an update from 2.0. Report that as unverified. 1.8.1 had neither.
