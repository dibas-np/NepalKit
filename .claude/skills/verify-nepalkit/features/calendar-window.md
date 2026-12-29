# Calendar window

The Calendar window shows the Bikram Sambat calendar with Gregorian dates. In Month view its title is the shown month with the Gregorian span, such as "Magh 2083 – Jan–Feb 2027". The toolbar has a Day, Week, Month and Year view switch, Previous, Today and Next, New Event…, Festivals and Day Details. The sidebar has search, Festivals and Public holidays filters, Apple calendars and a "Today in Nepal" card. The Day Details panel is open by default and shows the selected day's dates, how far away it is, day of the year, days to the new year, tithi, nakshatra, Kathmandu sunrise and sunset, and festivals and holidays. A `nepalkit://calendar/<year>-<month>-<day>` link opens the window on that day. *Proven 2026-12-29.*

## Sub-features

- `calendar-open` opens the window from the popover's **Open Calendar**.
- `calendar-link` opens it on a given BS day from `nepalkit://calendar/2083-10-01`.
- `calendar-navigate` moves with Previous, Next and Today.
- `calendar-views` switches between Day, Week, Month and Year.
- `calendar-year-notes` says under Month and Year when the year is a projection or has no festival list.
- `calendar-item-details` opens a popover on a pressed festival, holiday or event.
- `calendar-search` answers a typed question in the sidebar, as Ask does.
- `calendar-day-details` shows the selected day's tithi, nakshatra, sun times and observances.
- `calendar-filters` hides or shows festivals and public holidays.

## How to get to it (user POV)

- Popover **Today** tab: **Open Calendar**.
- Right-click the menu bar date: **Open Calendar** (⌘O).
- A reminder notification, a widget, or any `nepalkit://calendar/…` link.
- Clicking the app again while no window is open (this reopens today's calendar).

## Driving it with nkv

Preconditions:

- The baseline. 1 Magh 2083 (15 January 2027, Friday) is Maghe Sankranti, Maghi and a public holiday: a stable day to assert on.

- **Link entry.** Run `$N open-url nepalkit://calendar/2083-10-01 && $N ax wait AXWindow calendar 8 && $N shot 10-calendar-magh`. `$N ax windows` shows `title="Magh 2083 – Jan–Feb 2027"`. The link selects the day: `AXButton "1 Magh 2083, Friday, 15 January 2027, Maghe Sankranti, Maghi, public holiday" [selected]`.
- **Day details.** In `$N ax tree calendar`, the panel lists "1 Magh 2083", "15 January 2027, Friday", then the pairs "Tithi" / "Poush Shukla Saptami", "Nakshatra" / "Revati", "Sunrise" / "06:55" and "Sunset" / "17:30", then "Maghe Sankranti", "Maghi" and "Public holiday".
- **Second view.** Run `$N mcp '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"tithi","arguments":{"date":"2083-10-01"}}}'`. `lunarMonth` + `tithi` is "Poush Shukla Saptami", `nakshatra` is "Revati", and `sunrise` and `sunset` (UTC) plus 5:45 give 06:55 and 17:30. Both use the same engine, so this checks consistency, not astronomy.
- **Navigate.** Run `$N ax press AXButton Next && $N ax wait AXWindow 'Falgun 2083*' 5`, then `Previous` back to `'Magh 2083*'`. Day Details follows, to 1 Falgun and back.
- **Today.** Run `$N ax press AXButton Today && $N ax wait AXWindow 'Poush 2083*' 5 && $N ax find AXButton 'Today, *'`. Today's cell is selected.
- **Views.** Open the link again, then press `AXRadioButton Day`, `Week` and `Year` in turn. `$N ax windows` shows the titles "1 Magh 2083 – 15 January 2027", "26 Poush – 2 Magh – 10 January 2027 – 16 January 2027" and "2083 – 14 April 2026 – 13 April 2027". Year view has a button per month and "Today is day … of 365 in 2083 · … days to the new year".
- **Year notes.** In Year view on 2083 there is no note. Press Next: 2084 shows `AXStaticText '2084 BS is a projection*'` and `'Festivals and holidays are listed for*'`, and Next is disabled. Press Previous twice: 2082 shows only the second. `$N open-url nepalkit://calendar/2084-1-1` shows both in Month view. In its PNG the sidebar search field, the weekday header and 1 Baisakh must be visible.
- **Filters.** On Magh 2083, run `$N ax press AXCheckBox 'Festivals, *' && $N ax gone AXButton 'Sonam Lhosar' 5`; `$N prefs` shows `calendarShowsFestivals => false`. Press it again to undo. `'Public holidays, *'` does the same for `AXButton 'Public holiday'` and `calendarShowsHolidays`. Day Details and the day cells' names still list what is hidden. In a PNG, the red fill behind a holiday's number goes too; weekend numbers stay red. In Year view the Festivals filter hides the orange marks.
- **Item details.** On Magh 2083, run `$N ax press AXButton 'Sonam Lhosar' && $N ax wait AXStaticText 'Also called' 5`. The popover gives its dates, Nepali name and "Public holiday", with no Edit… or Delete. Next closes it.
- **Search.** On Magh 2083, run `$N ax set AXTextField 'Search or ask*' 'next purnima' && $N ax wait AXButton 'Purnima, *' 5`, then clear it with `''`.
- **Open Calendar.** Run `$N ax close calendar && $N ax gone AXWindow calendar 5`, then `$N ax open-popover && $N ax press AXRadioButton Today && $N ax press AXButton 'Open Calendar' && $N ax wait AXWindow calendar 8`. It reopens on the month last shown.

## Gotchas

- Address the window by its identifier, `calendar`, or a title prefix such as `'Magh 2083*'`. Its title is never "Calendar".
- With a mouse, one click selects a festival, holiday or event and a double-click opens its popover. `press` opens it directly.
- Day Details starts open. Pressing it hides the panel.
- The toolbar **Festivals** button opens the [Festivals window](./festivals-window.md). The sidebar filter is `AXCheckBox 'Festivals, *'`.
- **Show Calendar Events…** and the Apple Calendar rows need Calendar access, which puts a real prompt on the user's screen. Ask first. **Copy** overwrites the clipboard and **Share as Image** opens a share sheet.
- Personal events and their times, New Event… (disabled here, in the toolbar and Day Details), editing and deleting events, Quick add, Add from Picture, the event popover's Show in Apple Calendar and Show on Apple Watch switches, and the NepalKit calendar copies need the store. This copy has none, so report them as unverified.
- Links are always BS: `2083-10-01` and `2083-10-1` open Magh 2083, and a Gregorian date such as `2027-01-15` opens Baisakh 2027 BS.
- A link to a date that doesn't exist, such as `2083-13-1`, `2083-0-1`, `2083-9-40` or a year outside 1975–2084, brings the window up unchanged, on the month and view it last showed.
- The window opens with the Dock icon showing (`DockPresence`) while it is up. That's expected, not a leak.
