# Festivals window

The Festivals window lists the festivals and national days still to come, each with its date, whether it is a public holiday, and how far away it is. The user can show all of them, only nationwide holidays, or only the ones they follow, and can search. Selecting one shows its names and dates, a Follow switch, Add to Calendar and a greeting card. *Proven 2026-12-24, except the greeting card.*

## Sub-features

- `festivals-open` opens the window.
- `festivals-filter` switches between All, Holidays and Following.
- `festivals-search` narrows the list by name.
- `festivals-follow` follows a festival, which then shows under Following.
- `festivals-greeting` makes a greeting card to share. *(Unproven: it opens a share sheet.)*

## How to get to it (user POV)

- Calendar window toolbar: **Festivals**.
- Right-click the menu bar date: **Festivals**. *(Unmapped: `nkv ax` has no right-click.)*
- With a NepalKit window open: **Window** > **Festivals**.

## Driving it with nkv

Preconditions:

- The baseline, with Welcome finished and Send reminders off, so Follow raises no prompt. The examples need a day before 1 Magh 2083.

- **Open.** Run `$N open-url nepalkit://calendar/2083-10-01 && $N ax wait AXWindow calendar 8 && $N ax press AXButton Festivals && $N ax wait AXWindow festivals 8`. Rows read like `Magh, 1, Maghe Sankranti, Public holiday · in 22 days`.
- **Filter.** Press `AXRadioButton Holidays`: only rows with "Public holiday" stay. Press `Following`: it says "Follow a festival to see it here."
- **Search.** Run `$N ax press AXRadioButton All && $N ax set AXTextField 'Search festivals' Maghe && $N ax wait AXStaticText 'Magh, 1, Maghe*' 5`.
- **Follow.** Run `$N ax select AXStaticText 'Magh, 1, Maghe*' && $N ax press AXCheckBox Follow`. `$N prefs` lists it under `followedFestivals`. Clear the search and press `Following`: only Maghe Sankranti is listed. Press the switch again to unfollow.
- **Close.** Run `$N ax close festivals && $N ax gone AXWindow festivals 5`.

## Gotchas

- **Add to Calendar** raises the Calendar privacy prompt, and **Share Greeting** opens a share sheet. Ask first.
- Only 2083 has festivals. From 1 Baisakh 2084 the list needs that year's data.
