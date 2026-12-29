# Converter

The converter turns a Bikram Sambat date into a Gregorian one and back. In the popover's Converter tab the user types any date and sees both sides, with a swap button. The Date Converter window has Convert and Date Math modes; Convert offers Year, Month and Day pop-ups and a direction switch. Date Math counts the days between two dates, adds days, and gives an age in BS. *Proven 2026-12-29.*

## Sub-features

- `convert-typed-ad` reads a typed Gregorian date and shows its Bikram Sambat date.
- `convert-typed-bs` reads a typed Bikram Sambat date and shows its Gregorian date.
- `convert-swap` flips which side is on top and rewrites the field in the other calendar.
- `convert-window-picked` converts a date picked from Year, Month and Day pop-ups.
- `convert-window-direction` switches the window to AD → BS and carries the date across.
- `convert-copy` copies the date in both calendars.
- `convert-date-math` counts between dates, adds days, and gives an age.
- `convert-link` opens the window from `nepalkit://converter`.

## How to get to it (user POV)

- Click the menu bar date, then the **Converter** tab.
- Open a `nepalkit://converter` link.
- With a NepalKit window open: **Window** > **Date Converter**.
- Right-click the menu bar date: **Convert a Date…** (⌥⌘D). *(Unmapped: `nkv ax` has no right-click.)*
- (Unmapped) the Converter control in Control Center, which needs widgets the copy lacks.

## Driving it with nkv

Preconditions:

- The baseline from the README.
- 1 Magh 2083 is 15 January 2027, and 1 Falgun 2083 is 13 February 2027. `$N mcp` confirms both independently.

- **Typed AD.** Open the tab and type a Gregorian date. Run `$N ax open-popover && $N ax press AXRadioButton Converter && $N ax set AXTextField 'Type any date' '15 Jan 2027' && $N ax wait AXStaticText 'Bikram Sambat: 1 Magh 2083' 5`. The card puts Gregorian on top ("Gregorian: 15 January 2027"), and the chips include "Maghe Sankranti" and "Maghi". Text it can't read, such as `zzz`, changes the caption under the field to "NepalKit can't read that as one date." Then run `$N shot 02-converter-typed-ad`.
- **Typed BS.** Run `$N ax open-popover && $N ax set AXTextField 'Type any date' 'Falgun 1 2083' && $N ax wait AXStaticText 'Gregorian: 13 February 2027' 5`. Bikram Sambat moves to the top.
- **Swap.** In the same command, add `&& $N ax press AXButton 'Swap Direction' && $N ax wait AXTextField '13 February 2027' 5 && $N shot 03-converter-swapped`. The field is rewritten in the other calendar, and Gregorian goes on top.
- **Link entry.** Run `$N open-url nepalkit://converter && $N ax wait AXWindow converter 8`. The window opens on Convert (`AXRadioButton "Convert"`, beside "Date Math") with today's date, in BS → AD, on the first open in a launch.
- **Picked BS.** Run `$N ax pick AXPopUpButton Year 2083 && $N ax pick AXPopUpButton Month Magh && $N ax pick AXPopUpButton Day 1 && $N ax wait AXStaticText 'Result: 15 January 2027*' 5 && $N shot 04-window-bs-to-ad`. The Year pick keeps the step valid in other years.
- **Direction.** Run `$N ax press AXRadioButton 'Gregorian to Bikram Sambat' && $N ax wait AXStaticText 'Result: 1 Magh 2083, Friday' 5`. The pop-ups read 2027, January and 15 in `$N ax tree converter`.
- **Copy.** Run `$N clip save`. The popover's **Copy Both** gives `1 Falgun 2083 · 13 February 2027`. In the window, **Copy in English** gives `1 Magh 2083 · 15 January 2027` and **Copy in Nepali** gives `१ माघ २०८३ · १५ January २०२७`. Check each with `pbpaste`, then run `$N clip restore`.
- **Date Math.** Run `$N ax press AXRadioButton 'Date Math' && $N ax press AXRadioButton 'Add Days' && $N ax pick AXPopUpButton Year 2083 && $N ax pick AXPopUpButton Month Magh && $N ax pick AXPopUpButton Day 1 && $N ax wait AXStaticText '2 Falgun 2083, 14 February 2027' 5`, with the default 30 days. **Between** opens on today and next New Year ("111 days, 15 weeks and 6 days" on 9 Poush). **Age in BS** from 1 Magh 2083 to 1 Baisakh 2084 gives "0 years, 3 months, 0 days, On 1 Baisakh 2084".
- **Second view.** Run `$N mcp '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"ad_to_bs","arguments":{"date":"2027-01-15"}}}'`. The reply's `bs.formatted` is "1 Magh 2083". `bs_to_ad` with `2083-11-01` gives `ad.formatted` "13 February 2027".
- **Close.** Run `$N ax close converter && $N ax gone AXWindow converter 5`.

## Gotchas

- The direction buttons first read "BS → AD" and "AD → BS", then their spoken labels "Bikram Sambat to Gregorian" and "Gregorian to Bikram Sambat". Match what `tree` shows.
- A 2084 result ends in "Provisional projection, not yet in the official Nepali Patro", so match it with a prefix.
- The popover and the window keep separate converters. A date typed in one doesn't appear in the other.
- The window keeps its picks and direction after it closes, until the app quits. A second pass in the same launch starts in AD → BS; press 'Bikram Sambat to Gregorian' first.
- The popover closes between commands. Start each step with `open-popover`.
- **Copy Both**, **Copy in English** and **Copy in Nepali** overwrite the user's real clipboard. Ask first, and use `$N clip`.
- Between and Age in BS have two rows, both with pop-ups named Month, Day and Year. A plain name reaches the first row. Date Math's modes share their dates. The window reopens on Date Math, in the same mode, if it closed there; press `AXRadioButton Convert` first.
- **New Event…** opens the sheet in the Calendar window. The copy has no store, so the button is disabled in the popover and the window.
