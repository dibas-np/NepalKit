# Today and the menu bar

The menu bar shows today's Bikram Sambat date, "4 Poush" by default. Clicking it opens the popover, on the tab used last (Today at first). The Today tab shows the date with its Gregorian date and weekday, a "begins at midnight" countdown from 18:00, Nepal Time, the tithi, Kathmandu sunrise and sunset, three coming festivals, holidays or month starts, an Ask field, Open Calendar and Copy Today's Date. The Month tab shows one month with day details, and the Clocks tab shows Nepal Time beside the Mac's. A footer under every tab holds Settings and Quit. *Proven 2026-12-29, except the star prompt and the evening countdown.*

## Sub-features

- `menubar-title` shows today's date in the status item.
- `today-summary` shows the date line, the countdown, Nepal Time, the tithi, sun times and Coming up.
- `today-ask` answers a typed question such as "in 10 days".
- `today-copy` copies today's date.
- `today-star-prompt` asks for a GitHub star after the popover was opened on seven days. *(Unproven: see Gotchas.)*
- `today-open-calendar` opens the Calendar window.
- `popover-month` pages months and opens a day's details.
- `popover-clocks` shows Nepal Time and the Mac's time.
- `popover-footer` opens Settings and quits the app.

## How to get to it (user POV)

- Look at the menu bar. Click the date to open the popover.
- Right-click or Control-click the date for the status menu: Open Calendar, New Event, Festivals, Copy Today's Date, Convert a Date, the label style, updates, About, Settings… and Quit. *(Unmapped: `nkv ax` has no right-click.)*

## Driving it with nkv

Preconditions:

- The baseline from the README. Today's values depend on the date, so read them from the MCP server rather than hard-coding them.

- **Expected date.** Run `$N mcp '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"today_bs","arguments":{}}}'`. Note `bs.formatted` ("4 Poush 2083"), `ad.formatted` and `weekday`.
- **Menu bar.** Run `$N ax statusitem`. It prints `NepalKit, <bs.formatted>`. The shot's `-menubar.png` shows the visible text, "4 Poush".
- **Summary.** Run `$N ax open-popover && $N ax press AXRadioButton Today && $N shot 03-today`. The tree has an `AXStaticText` starting `4 Poush 2083. 19 December 2026, Saturday` (the 2026-12-19 run had Nepali month names on and read `4 पुस 2083. 19 December 2026, शनि`), an `AXUnknown` starting `Nepal Time: `, an `AXStaticText` starting `Tithi, `, an `AXUnknown` starting `Kathmandu sunrise `, and `AXHeading "Coming up"` followed by three `AXUnknown` rows.
- **Ask.** Run `$N ax open-popover && $N ax press AXRadioButton Today && $N ax set AXTextField 'Ask NepalKit' 'in 10 days' && $N ax wait AXButton '14 Poush 2083*' 5`, with the date from `add_days` (`{"date":"<today BS>","days":10}`). The answer is an `AXButton` reading `14 Poush 2083, 29 December 2026 · In 10 days`; the 2026-12-19 run had Devanagari on and read `१४ पुस २०८३, २९ December २०२६ · In १० days`, so match on what `tree` shows. Pressing the answer opens the Calendar window on that day. Clear the field with `set … ''`.
- **Copy.** Run `$N clip save && $N ax open-popover && $N ax press AXRadioButton Today && $N ax press AXButton "Copy Today's Date"`. `pbpaste` prints the date in the chosen digits and month names, such as `9 Poush 2083`. Then run `$N clip restore`.
- **Month.** Run `$N ax open-popover && $N ax press AXRadioButton Month && $N ax press AXButton 'Next Month' && $N ax wait AXHeading 'Magh 2083' 5`, with next month's name. The **Today** button, disabled on the current month, goes back. Run `$N ax press AXButton 'Today, *' && $N ax wait AXButton 'Close Day Details' 5`: the card lists the Gregorian date, the day's festivals and holidays, **Copy** and **New Event…**, which is disabled without a store.
- **Clocks.** Run `$N ax open-popover && $N ax press AXRadioButton Clocks`. The tree has `Nepal Time: <time>`, then "Your Mac is set to Nepal Time." or, from source only, a `Local: <time>` card on a Mac in another zone.
- **Open Calendar.** Run `$N ax open-popover && $N ax press AXRadioButton Today && $N ax press AXButton 'Open Calendar' && $N ax wait AXWindow calendar 8`. Continue with `calendar-window.md`.
- **Settings.** Run `$N ax open-popover && $N ax press AXButton Settings && $N ax wait AXWindow settings 8`. Continue with `settings.md`.
- **Quit.** Run `$N ax open-popover && $N ax press AXButton 'Quit NepalKit'`. The press may report `AXPress failed: -25204`, because the app quits under it. `$N doctor` then reports the pid DEAD. Run `$N stop` to clean up.

## Gotchas

- The footer buttons read "Settings…" and "Quit" on screen; their AX names are "Settings" and "Quit NepalKit".
- **Copy Today's Date** (`desc="Copy Today's Date"`, id `doc.on.doc`) overwrites the user's clipboard. Skip it unless they agree, and use `$N clip`. Ask answers have their own `doc.on.doc` "Copy" buttons, so press it by name.
- The popover keeps its tab between opens, and a hidden tab's elements aren't found. Press the tab you need every time.
- Near midnight in Nepal Time, the date can roll over between the MCP check and the dump. Rerun both.
- With Devanagari digits on, everything on screen uses them. The AX text of the summary, Coming up, the Month tab and `statusitem` keeps Latin digits for VoiceOver, so prove digits with the PNG. Ask answers use Devanagari in both.
- The Calendar window has its own Today, Previous and Next buttons. Close it before you drive the Month tab.
- Clocks' family clocks and Month's personal-event marks need the store this copy lacks. Today's events need the store or Calendar access.
- The star prompt needs opens on seven different days and a second launch of the same build, so a fresh copy never shows it. It also stays hidden while an update or a failed update check is showing. `$N prefs` shows the count as `popoverDayCount`. **Star on GitHub** opens the browser; either button ends the prompt for good.
