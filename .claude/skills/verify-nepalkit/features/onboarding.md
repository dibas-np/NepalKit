# Onboarding

The Welcome window opens when NepalKit starts with no saved settings. It asks how dates should look (Devanagari or Latin, each shown as today's date), which family cities to keep time with, whether to show Apple Calendar events, and whether to send holiday and festival reminders. Done saves the choices, marks onboarding complete and closes the window. A Mac that already has any saved NepalKit setting, or ran a release before 2.0, skips Welcome and is marked complete. *Proven 2026-12-29, except locked cities.*

## Sub-features

- `onboarding-shows` opens Welcome on a fresh launch, with Latin and Send reminders preselected.
- `onboarding-digits` saves the chosen digit script, and the month-name style that goes with it.
- `onboarding-cities` toggles the six suggested cities. Done adds them as family clocks.
- `onboarding-done` records completion and the reminder choice, so the next launch skips Welcome.

## How to get to it (user POV)

- Launch NepalKit for the first time.
- With any NepalKit window open, choose **Window** > **Welcome** in the app's menu bar. No link opens it.

## Driving it with nkv

Preconditions:

- A fresh launch. `$N launch` refuses to print `ready` without the Welcome window (AX identifier `onboarding`).
- Today's date for the labels comes from `$N ax statusitem`, for example `4 Poush`.

- **Shows.** Run `$N ax wait AXWindow onboarding 5 && $N shot 01-welcome`. The tree has `AXCheckBox desc="४ पुस, Devanagari" value="0"` then `desc="4 Poush, Latin" value="1"`, six city check boxes (Sydney, Doha, London, Tokyo, Dubai, New York), `AXButton "Allow Calendar"`, `desc="Send reminders" value="1"` and `AXButton "Done"`.
- **Cities.** Run `$N ax press AXCheckBox Tokyo`. Its value turns 1; press again for 0.
- **Choose Devanagari.** Run `$N ax press AXCheckBox '४ पुस, Devanagari'`. Its value turns 1, and Latin's turns 0.
- **Reminders off.** Run `$N ax press AXCheckBox 'Send reminders'`. Its value turns 0, so Done raises no prompt.
- **Done.** Run `$N ax press AXButton Done && $N ax gone AXWindow onboarding 5`.
- **Second view.** Run `$N prefs`. `CA89X9954L.com.dibas.NepalKit.plist` holds `digitScript => "devanagari"`, `monthNameStyle => "nepali"`, `onboardingCompleted => true` and `remindsHolidays`, `remindsFestivals` and `remindsBirthdays` all `false`. `$N ax statusitem` prints `NepalKit, 4 पुस 2083`. The shot's `-menubar.png` shows `४ पुस`.
- **Reopen.** Open the converter, then run `$N ax menu Window Welcome && $N ax wait AXWindow onboarding 5`. It shows the current settings: after you change the digits in Settings, the matching check box is on, and **Send reminders** is on if holiday, festival or birthday reminders are.

## Gotchas

- With **Send reminders** on, and while that permission is undecided, Done asks for notification permission for `com.dibas.NepalKit.verify`. That prompt belongs to the user, so turn the box off unless they agreed.
- **Allow Calendar** raises the Calendar privacy prompt. Ask the user first. It shows only while the verify ID's Calendar access is undecided; once decided, a status line replaces it, across runs.
- Leaving digits on Latin writes no `digitScript` or `monthNameStyle`; only a change is saved.
- City check boxes add family clocks through the store this copy lacks. Their toggle works; the clocks never appear, and a reopened Welcome shows all six off. With a store, a city already in Family Clocks shows on and disabled; report that as unverified.
- `statusitem` prints the spoken title, always with Latin digits. Visible digits are in the shot's `-menubar.png`.
