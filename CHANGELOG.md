# Changelog

Notable changes per released version. The same notes, formatted for the
update alert, live at `scripts/release-notes/<version>.html` and ship in
the [appcast](https://dibas-np.github.io/NepalKit/appcast.xml).

## 2.0.2 — unreleased

### Events with times, places and notes

The New Event sheet now takes a start and end time, a location or video link, and notes. Each event keeps its own time zone, so a 9 PM call in London shows at the right hour in Nepal. Alerts for timed events come at the start, or from 10 minutes to a day before. Double-click an event you added in the calendar to edit or delete it. You can also change or delete one-time Apple Calendar events that have no guests.

### Easier to read at a glance

- Public holidays now have a soft red background, so they stand apart from weekends.
- Sundays count as weekend from 12 April 2026, when Nepal's two-day weekend began.
- Today in the popover lists today's events. Click one, there or in Month, to open its details in the calendar.
- The Converter's text box is easier to see while you type.

### New greeting cards

Greeting cards now have pictures for Maghe Sankranti, Dashain, Tihar, Lhosar and the New Year. Every other festival shows its date. Choose the Illustrated or Bold type style, and a card, square or story size.

### Fixes

- In Year view, the Festivals and Public holidays switches now hide their marks.
- Changing the time zone in Settings now updates a calendar that is already open.
- The nepalkit-mcp server also finds festivals by the government gazette's spelling.
- Links in event details open only web pages, email and phone numbers, and Join always uses a secure connection.

### Good to know

- New Event… replaces Add to Calendar. To put the event in Apple Calendar as well, leave Show in Apple Calendar on.
- After you've opened NepalKit on seven different days, a small card asks once for a GitHub star. Settings › About has links to star or share NepalKit.

## 2.0.1 — 2026-12-27

### Fixes

- When you reopen Welcome from the Window menu, it now shows your current settings. Before, clicking Done could add back a family clock you had deleted, or leave reminders off with Send reminders on.
- VoiceOver now reads the name of the Follow switch in the Festivals window.
- The note in Settings › Menu Bar now says that the time follows the time zone in General.
- The Tithi tile in Today shows the lunar month without "waxing" or "waning". Shukla and Krishna already say which it is.
- The nepalkit-mcp server now gives every public holiday an English name.

## 2.0.0 — 2026-12-20

### A calendar in its own window

Open Calendar shows the Bikram Sambat month beside the Gregorian dates, with day, week, month and year views. Each day lists its festivals, public holidays, tithi, nakshatra, and Kathmandu sunrise and sunset. Search finds a festival or a date, and the Festivals window lists the year's festivals. Follow the ones you keep, and they appear under Following every year. Your Apple Calendar events appear on the Bikram Sambat dates they fall on.

### Your events and birthdays

Add an event that repeats every year on its Bikram Sambat date, or on its tithi, the way many birthdays are kept. To add the dates from an invitation or a patro page, drop, paste or pick a picture of it. NepalKit reads it on your Mac. Turn on Show in Apple Calendar to keep an event's dates in a NepalKit calendar in Apple Calendar.

### Tithi from the Sun and the Moon

NepalKit now computes each day's tithi, paksha and nakshatra, and Kathmandu sunrise and sunset, from the positions of the Sun and the Moon. The tithi is the one in force at sunrise in Kathmandu. In Settings › Menu Bar, choose whether the tithi and the moon move to the next day at midnight or at sunrise in Kathmandu. The date always changes at midnight.

### Reminders

Get a reminder the evening before a public holiday or a new month, before the festivals you follow, and before your events and birthdays. Two more are off by default: a morning brief of the day in Nepal, and a reminder when everyone in Family Clocks is awake. Choose them in Settings › Calendar.

### Ask NepalKit

Type a question in the popover or the calendar's search, such as “next Purnima”, “in 10 days” or “दशैं कहिले”. NepalKit answers from its own calendar, with no AI model and no network.

### Family Clocks and greeting cards

Family Clocks shows the time where your family lives and the best time to call home. For a festival, make a greeting card to share.

### Sync through your iCloud

Your events, Family Clocks and display settings sync between your Macs through your own iCloud account. NepalKit has no server of its own. To stop syncing, open System Settings, click your name, then iCloud, then See All under Saved to iCloud, and turn off NepalKit.

### Around your Mac

- A redesigned popover with Today, Month, Converter and Clocks, and a Date Converter window that also counts and adds days.
- Today and Countdown widgets for the desktop and Notification Center.
- Control Center controls to copy today's date, show Nepal Time and convert a date.
- Festivals in Spotlight, and Siri and Shortcuts actions for the tithi, the next tithi, festivals and date math.
- If you keep NepalKit in the Dock, its icon shows today's date, and clicking it opens the calendar.
- Settings with a sidebar and search.
- Liquid Glass and Apple's system colours throughout, with a new icon.

### Apple Watch

The Watch app adds Month, Convert, Festivals and Family pages, and lists your events with their alerts. New complications show the month as a ring, Nepal Time and the next festival. The Watch reminds you the evening before a new month or a public holiday. Install it from Xcode, as before. A Watch app you build syncs your events only with Mac builds signed by the same Apple team, not with this release.

### AI assistants

NepalKit includes an MCP server, so Claude and other AI assistants convert dates, count days, and find festivals and tithis from NepalKit's data instead of searching the web. It works offline and shares nothing personal. The README shows how to add it.

### Good to know

- Festivals and public holidays cover 2083. 2084 waits for its published Panchanga.
- NepalKit asks for access to your calendars only when you click Allow Calendar or use a feature that needs it.
- NepalKit still needs macOS 26.6 or later.

## 1.8.1 — 2026-11-23

### Fixes

- NepalKit checks for updates only at its own update feed. A feed address set in preferences or at launch is now ignored.
- Add to Calendar saves each event to a new file in a private folder, so another app cannot predict where it is written.

## 1.8.0 — 2026-11-22

### A cleaner popover

Today and Converter are now picked with the standard macOS segmented control, and the date and headings use the system's emphasized text styles.

### Siri and Shortcuts

Tomorrow's and yesterday's dates are now one Shortcuts action with a Day option. Siri understands the same phrases as before. If a shortcut used the old Tomorrow or Yesterday action, add the new action to it again.

### Fixes

- Updates are accepted only from a feed whose signature checks out, with no grace period after repeated failures.
- Turning Launch at Login off is remembered, even if NepalKit's first launch did not finish.
- With My time zone set, the date moves to the new day on time where a daylight-saving change happens at midnight.

## 1.7.0 — 2026-10-12

### A month calendar in Today

Today now shows the whole Bikram Sambat month under today's date, with each day's Gregorian date beneath it and the Gregorian months beside the title. Saturdays are in red. Change months with the arrows, the arrow keys or by scrolling. Click a day to see it in both calendars and how far it is from today, copy it, or add it to your calendar as an all-day event.

### Festivals and public holidays

Festivals and national days for 2083, from Nepal's national Panchanga, are marked in the calendar and named under today's date. Nationwide public holidays from the Nepal Gazette are shown in red, and a day's details name holidays for a community, region or group. Later years are added as their Panchanga and gazette notice are published; until then the calendar says which years are listed.

### Shape the menu-bar date

A new Menu Bar tab in Settings previews the menu-bar date and can add the day of the week, the year and the time, in 12- or 24-hour form, with or without seconds.

### Nepal Time or your time zone

Today follows Nepal Time by default. Set Settings › General › Time zone to My time zone, and today, its midnight, the clocks and Siri's answers follow your Mac instead.

### Siri

Ask Siri for tomorrow's or yesterday's Nepali date as well as today's.

### Fixes

- The menu-bar date moves to the new day when midnight passed while your Mac was asleep, or when the system clock is changed.
- In Shortcuts, a date converted to Gregorian and back no longer lands on the following day in time zones far ahead of UTC.
- Settings says when macOS is holding the login item for your approval.
- 2084, whose calendar is not yet officially published, is named as a projection in About, the converter, Siri and the calendar.
- The popover uses less processor time while it is open.

## 1.6.1 — 2026-10-11

### Install an update from the menu bar

When NepalKit finds an update, an Update… button appears in the popover's footer. It stays after you close the update alert, so an update you put off is one click away.

### Fixes

- Checking for updates while you are on the latest version now says NepalKit is up to date. It previously reported that the check had failed.
- When a check cannot finish, because there is no network or the update feed cannot be reached or verified, Settings now says so instead of showing the previous result.
- NepalKit no longer asks for read-only access to files you choose. It never used that permission.

### Verifiable releases

This release's tag is signed with the same key as the project's commits. The repository's release verification guide shows how to check a download and its tag.

## 1.6.0 — 2026-10-04

### Today on your Apple Watch

NepalKit now lives on your wrist. A standalone Apple Watch app shows today's Bikram Sambat date with its weekday and the corresponding Gregorian date for the Nepal Time day — offline, independent of your Mac and iPhone, and anchored to Nepal Time no matter what time zone the watch is in.

- Four complication styles for your watch face — rectangular, inline, circular, and corner — each showing today's Bikram Sambat date at a glance.
- Tapping any complication opens Today on the watch.
- VoiceOver announces the full date with Latin digits and transliterated month names that every voice reads, and includes the Gregorian date wherever it is shown.
- The complications' dates are scheduled ahead on Nepal Time midnights, so the date rolls over on its own; the exact refresh moment is the system's to choose.
- Requires watchOS 26 or later. The Watch app installs on your watch from Xcode for now; the Mac DMG installs only the macOS app.

### Calendar data, carefully sourced

The bundled dataset is now version 2.0.1. Bikram Sambat 2084 remains projected: no official publication confirms the year yet, and this version's revised 2084 month lengths follow the cross-checked sources, so conversions inside 2084 may differ from 1.5.0. The About window shows the dataset version and the supported calendar range.

### Fixes

- The popover's live clock ticks only while the popover is visible, so the app sits quieter on your Mac in the background.
- Shortcuts date entities derive their weekday from the shared calendar engine, keeping Siri and Shortcuts answers consistent with the app.

## 1.5.0 — 2026-10-01

### Siri and Shortcuts support

Ask Siri, "What is today's Nepali date with NepalKit" to hear today's Bikram Sambat date and weekday. Today's date follows Nepal Time.

- Convert dates between Gregorian and Bikram Sambat using new Shortcuts actions.
- Gregorian-to-Bikram Sambat conversion returns year, month, day, and weekday fields for use in your shortcuts. Conversion to Gregorian returns a standard date.
- Spoken answers use Latin digits and your chosen month-name language. Bikram Sambat date labels in Shortcuts follow your display settings, including Devanagari digits.
- Unsupported dates report the supported range. Invalid Bikram Sambat dates report the month's actual length.
- Find the available phrases in Settings, General, Siri & Shortcuts.

Siri supports today's date query. Use Shortcuts for date conversions, as Siri cannot yet reliably collect conversion parameters by voice.

## 1.4.1 — 2026-09-30

### The update channel is signed end to end.

- The update feed itself now carries a signature, and NepalKit refuses a feed without one. Until now the app verified every download but trusted the feed that named it; both are checked now, so a tampered feed cannot point an installation at anything other than a signed archive.

### Settings

- The Settings window is rebuilt around the system tab sidebar — Menu Bar, General, and About. About is no longer a separate window: what it showed sits on the About tab, beside the update controls that used to be their own Settings section. The popover's footer carries the gear and Quit, and its buttons take the new Liquid Glass treatment.

### Fixes

- The hero date, the large Bikram Sambat line at the top of the popover, now scales with the user's text size, as every other line in the app already did.

### Requirements

- NepalKit now requires macOS 26.6, up from 26.0. Installs on 26.0 to 26.5 keep working on 1.3.0 and are not offered this update.
- The bundled updater is Sparkle 2.10.0.

## 1.4.0 — 2026-09-30

### The update channel is signed end to end.

- The update feed itself now carries a signature, and NepalKit refuses a feed without one. Until now the app verified every download but trusted the feed that named it; both are checked now, so a tampered feed cannot point an installation at anything other than a signed archive.

### Settings

- The Settings window is rebuilt around the system tab sidebar — Menu Bar, General, and About. About is no longer a separate window: what it showed sits on the About tab, beside the update controls that used to be their own Settings section. The popover's footer carries the gear and Quit, and its buttons take the new Liquid Glass treatment.

### Fixes

- The hero date, the large Bikram Sambat line at the top of the popover, now scales with the user's text size, as every other line in the app already did.

### Requirements

- NepalKit now requires macOS 26.6, up from 26.0. Installs on 26.0 to 26.5 keep working on 1.3.0 and are not offered this update.
- The bundled updater is Sparkle 2.10.0.

## 1.3.0 — 2026-09-30

### Nothing in the app itself has changed.

This release exists because how NepalKit is numbered and installed changed, not because anything you can see or use did. If you are already on 1.2, there is no reason to take this one.

### Install

- NepalKit can now be installed with Homebrew, from the project’s own tap: brew install --cask dibas-np/tap/nepalkit. Pick that or the DMG, not both — Homebrew installs to the same place NepalKit does, and while Homebrew is told the app updates itself (so it will not reinstall over one that has moved forward), a Sparkle update after a Homebrew install leaves the two disagreeing about which version is installed.

### Numbering

- Versions now read three components — 1.3.0, not 1.3. The About window, the Git tag, and the Homebrew cask all show the same number because they are all derived from one value. Releases 1.0 to 1.2 keep the numbers they shipped with; their tags and downloads are not rewritten.

## 1.2 — 2026-09-29

### Fixes

- Launch at login now behaves. macOS can put the login item into “requires approval” and ask you to confirm it in System Settings; the app read that state as “not registered”, so the toggle sprang back to off the moment you returned, with nothing on screen to explain why. Turning it on when it was already on also raised a confusing “already registered” error. Both came from the same cause: the app was not tracking the real registration state, and it told the system to re-register items it already had.
- The Local clock now follows your system time zone while the app is running. It was read once, when the app launched, so if you changed zones — travelling, or macOS updating it on its own — Local kept showing the zone you were in at launch until you restarted the app. In the worst case the row disappeared: launch in Nepal, land somewhere else, and the app still believed your local time matched Nepal Time, so it hid Local as redundant and left you with no local reference at all.
- About no longer says the bundled calendar data is “licensed separately”. No such licence exists — the data carries no licence from this project, which is what SOURCES.md has said throughout. The corrected line ships in this version.
- The popover no longer draws a doubled rule above its footer. The date area and the footer bar each carried their own separator, and they ended up directly against each other, so every popover you opened showed two lines where there should have been one. Only the redundant one is gone; the line that separates the date from the actions below it is still there.

## 1.1 — 2026-09-29

### Features

- The popover is redesigned around the date: the Bikram Sambat date is the hero, shown large with the Gregorian date and weekday beneath it, and Today and Convert are now equal tabs — opening the popover to read the date no longer also presents three pickers and a conversion result.
- A header bar carries the app name and the live Nepal Time clock.
- A footer bar carries where you are on the left, and Settings, About and Quit on the right.
- The local-time clock appears only when the local zone actually differs from Nepal Time. Two identical clocks said nothing.
- Switching tabs cross-fades instead of replacing the content.

### Fixes

- Updates install. The app was missing the Sparkle key a sandboxed app needs to launch its installer, so every in-app update aborted with an authorization error and the DMG was the only way in. From this version automatic updates work, and the update alert shows release notes.
- About now states that the licence covers the app code, and that the bundled calendar data carries no licence from this project.
- The once-a-second clock tick re-renders only the parts of the popover that show live time, and clock formatting reuses its calendar instead of rebuilding it every second.

Note for 1.0: this version fixes the updater itself, so a 1.0 install cannot update in place — install 1.1 from the DMG this once. Automatic updates work from 1.1 onward.

## 1.0 — 2026-09-28

### New

- First release: today's Bikram Sambat date in the menu bar, with a popover carrying the full date, the Gregorian day beside it, and a Nepal Time clock anchored to UTC+5:45 regardless of the system time zone.
- A bounded Bikram Sambat ↔ Gregorian converter: day pickers follow the real month lengths and the dataset's supported range, so an invalid date cannot be picked.
- Launch at login on by default, digits in Latin or Devanagari, and month names in Nepali or transliterated — set once in Settings.
