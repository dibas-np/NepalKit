# Settings: dates and the menu bar

The Settings window has a sidebar of pages: General, Menu Bar, Calendar, Family Clocks, Siri & Shortcuts, Updates, Privacy, About. A Search field above it filters pages, and the toolbar has Hide Sidebar, Back and Forward. General sets the digits (Latin or Devanagari), the month names (Nepali script or English letters), the time zone (Nepal Time or the Mac's), and Open at login. Digits and month names change the General preview and the menu bar at once. Menu Bar chooses what the menu bar date shows, and Calendar has the calendar filters and the reminder switches. *Proven 2026-12-29, except Open at login and the reminder switches.*

## Sub-features

- `settings-open` opens Settings from the popover footer and from the status menu.
- `settings-digits` switches between Latin and Devanagari digits everywhere.
- `settings-month-names` switches between Nepali-script and transliterated month names.
- `settings-time-zone` follows Nepal Time or the Mac's time zone.
- `settings-menu-bar` adds the weekday, year or time to the menu bar date, and an icon beside it.
- `settings-login` turns Open at login on and off.
- `settings-pages` moves between sidebar pages, by row, by Back and Forward, and by search.

## How to get to it (user POV)

- Popover footer: **Settings…**.
- Right-click the menu bar date: **Settings…**.
- With a NepalKit window frontmost: ⌘,.

## Driving it with nkv

Preconditions:

- The baseline, with Welcome finished or closed. Today's preview text comes from `today_bs`; the examples use 4 Poush 2083.

- **Open.** Run `$N ax open-popover && $N ax press AXButton Settings && $N ax wait AXWindow settings 8`. The window's AX identifier is `settings`; its title is the page, "General".
- **Digits.** Run `$N ax press AXRadioButton 'Devanagari 0-9' && $N ax wait AXStaticText '४ Poush २०८३' 5 && $N shot 20-devanagari`. The shot's `-menubar.png` shows `४ Poush`. `$N prefs` shows `digitScript => "devanagari"`. Back with `'Latin 0-9'`.
- **Month names.** Run `$N ax press AXRadioButton 'पुस'` (the current month in Devanagari), then `'Poush'` to go back. The preview follows, `$N ax statusitem` prints `NepalKit, 4 पुस 2083`, and `$N prefs` shows `monthNameStyle => "nepali"`.
- **Time zone.** Run `$N ax pick AXPopUpButton 'Time zone' 'My time zone (Nepal Time)' && $N ax wait AXPopUpButton 'My time zone*' 5`. `$N prefs` shows `timeReference => "local"`. Back with `$N ax pick AXPopUpButton 'Time zone' 'Nepal Time' && $N ax wait AXPopUpButton 'Nepal Time' 5` and `timeReference => "nepal"`. The item shows the Mac's zone name, so read it with `$N ax tree settings` on another Mac.
- **Pages.** Run `$N ax select AXStaticText 'Menu Bar' && $N ax wait AXWindow 'Menu Bar' 5`, then `$N ax press AXButton Back && $N ax wait AXWindow General 5`.
- **Menu bar format.** On the Menu Bar page, run `$N ax press AXCheckBox Year && $N shot 21-year`. The shot's `-menubar.png` gains the year, and `$N prefs` shows `menuBarShowsYear => true` with the other seven format keys. Press it again to undo. With the default date style, **24-hour** and **Seconds** stay disabled until **Time** is on.
- **Moon phase.** On the same page, run `$N ax press AXRadioButton 'Moon phase'`. `$N ax statusitem` gains the tithi, such as `NepalKit, 14 Poush 2083, Krishna Shashthi`, and `$N prefs` shows `menuBarShowsMoonPhase => true`. Press `None` to undo.
- **About.** Run `$N ax select AXStaticText About && $N ax wait AXWindow About 5`. It shows the version, then `AXButton` **Star on GitHub**, **View Source** and **Share…**. The first two open the browser and the third a share menu, so don't press them unasked.
- **Search.** Run `$N ax set AXTextField Search login`. The sidebar keeps only General, and the window moves to it if the open page is filtered out. Clear it with `set … ''`.
- **Close.** Run `$N ax close settings && $N ax gone AXWindow settings 5`.
- **Open at login** *(unproven, and not to be driven unasked)*. `$N ax press AXCheckBox 'Open at login'` registers a real login item for the copy. Turn it back off before `$N stop`, and ask the user to check System Settings > General > Login Items: `nkv` can't, because `sfltool dumpbtm` can stop to ask for an admin password.

## Gotchas

- The window's title follows the selected page, so wait on the identifier `settings`, not on "Settings".
- The Calendar page has two check boxes named "Public holidays": the first is the calendar filter, the second a reminder. Changing any reminder switch, even turning one off, can raise the notification prompt, so ask first.
- Every digits or month change writes both `digitScript` and `monthNameStyle`. Restoring leaves the keys present with Latin values, not removed.
- Digits apply everywhere, including the popover and the converter. Switch back to Latin before later recipes, or relaunch.
- `statusitem` prints the spoken title, always with Latin digits. Prove digits with the preview, `prefs` and the `-menubar.png`.
- On a Mac in Nepal's time zone, the time-zone choice changes no visible date; only `prefs` proves it.
- Family Clocks is an empty page in this copy, which has no store.
- Sidebar rows without text in the dump are spacers between the four page groups.
