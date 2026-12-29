<div align="center">
  <h1>NepalKit</h1>
  <p>Today's Bikram Sambat date in your Mac's menu bar and on your Apple Watch.</p>
</div>

<p align="center">
  <a href="https://github.com/dibas-np/NepalKit/releases/latest"><img src="https://img.shields.io/github/v/release/dibas-np/NepalKit?label=version&style=flat-square" alt="Latest release"></a>
  <a href="https://www.npmjs.com/package/nepalkit"><img src="https://img.shields.io/npm/v/nepalkit?label=npm&style=flat-square" alt="Latest npm version"></a>
  <a href="https://pypi.org/project/nepalkit/"><img src="https://img.shields.io/pypi/v/nepalkit?label=PyPI&style=flat-square" alt="Latest PyPI version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL_v3-blue.svg?style=flat-square" alt="GPL version 3 or later"></a>
</p>

<p align="center">
  <img src="docs/img/popover.png" alt="NepalKit's popover under the menu bar: today's Bikram Sambat and Gregorian dates, Nepal Time, the tithi, Kathmandu sunrise and sunset, and the next public holidays" width="340" />
</p>

## Features

- Today's Bikram Sambat date in the menu bar, with an optional weekday, year, and time.
- A month calendar with Gregorian dates in the popover, and a calendar window with day, week, month and year views, search, and your Apple Calendar events on their Bikram Sambat dates.
- The festivals and public holidays of 2083, a Festivals window, and greeting cards to share.
- Your own events and birthdays, repeating on their Bikram Sambat date or their tithi, with times, a place or video link, and notes. Add the dates from a picture of an invitation; NepalKit reads it on your Mac.
- Reminders before public holidays, new months, the festivals you follow, and your events.
- Each day's tithi, nakshatra, and Kathmandu sunrise and sunset, computed from the positions of the Sun and the Moon.
- Ask NepalKit: type "next Purnima", "in 10 days" or "दशैं कहिले" and get the answer from NepalKit's own calendar, with no AI model and no network.
- Nepal Time (UTC+5:45), with your local time beside it when the two differ, and Family Clocks with the best time to call home.
- Conversion from Bikram Sambat to Gregorian and back, and a Date Converter window that also counts and adds days.
- Latin or Devanagari digits, and Nepali or transliterated month and weekday names.
- Today and Countdown widgets, Control Center controls, festivals in Spotlight, and today's date on NepalKit's Dock icon if you keep it in the Dock.
- Siri and Shortcuts actions for today's, tomorrow's, and yesterday's date, today's tithi, festivals, conversion, and date math.
- A standalone Apple Watch app with complications.
- An MCP server, so Claude and other AI assistants convert dates, count days, and find festivals and tithis with NepalKit's data instead of searching the web.

NepalKit works offline and has no account of its own, analytics, or telemetry. It goes online to check for updates and, through your own iCloud, to sync your events, family clocks and display settings between your Macs. Builds made from source, the Watch app included, sync only with other builds you sign with your own Apple team, never with the release (see [Development](#development)).

## Install

NepalKit needs macOS 26.6 or later. [Download the latest release](https://github.com/dibas-np/NepalKit/releases/latest), open the DMG, and drag NepalKit into **Applications**. To install with Homebrew instead, run:

```sh
brew install --cask dibas-np/tap/nepalkit
```

Each release is signed and notarized. NepalKit updates itself through Sparkle.

If you like NepalKit, [star it on GitHub](https://github.com/dibas-np/NepalKit). It helps other people find it.

## Usage

Click the date in the menu bar to open NepalKit.

- **Today** shows today's date, Nepal Time, the tithi, Kathmandu sunrise and sunset, and what's coming up.
- **Month** shows the month calendar. Click a day to see its details, then click **Copy** or **New Event…**.
- **Converter** converts a date in either direction.
- **Clocks** shows Nepal Time beside your Mac's time, and the clocks you add in Family Clocks.
- **Open Calendar** opens the calendar in its own window, with each day's tithi and sun times beside the month.
- **Ask** answers questions such as "next Purnima" from the Today tab or the calendar's search.
- **Settings…** opens Settings, where you choose the digits, the month names, the menu-bar format, whether the tithi changes at midnight or at sunrise, the calendar's filters, reminders, and launch at login.

<p align="center">
  <img src="docs/img/calendar-window.png" alt="NepalKit's calendar window showing Poush 2083 with Gregorian dates, festivals and holidays on their days, and the selected day's tithi, nakshatra, sunrise and sunset" width="720" />
</p>

The date follows Nepal Time by default. To follow your Mac's time zone instead, choose **Settings** > **General** > **Time zone** > **My time zone**.

To ask Siri, say "What is today's Nepali date with NepalKit", "What is tomorrow's Nepali date with NepalKit", "What is today's tithi with NepalKit" or "When is Maghe Sankranti with NepalKit". **Settings** > **General** > **Siri & Shortcuts** lists a phrase for each action.

## Use with AI assistants

NepalKit includes a [Model Context Protocol](https://modelcontextprotocol.io) server. An assistant such as Claude uses it to work with dates from the same data as the menu bar, instead of searching the web. The server works offline and updates with the app, and it shares nothing personal. Its tools convert dates (`ad_to_bs`, `bs_to_ad`, `today_bs`), count and add days (`days_between`, `add_days`), find festivals (`festival_date`, `upcoming_festivals`), and give tithis (`tithi`, `next_tithi`). They cover the dates listed under [Supported dates](#supported-dates).

To add it to Claude Code, run:

```sh
claude mcp add --scope user nepalkit -- /Applications/NepalKit.app/Contents/Helpers/nepalkit-mcp
```

To add it to Claude Desktop, put this entry in `claude_desktop_config.json`, then restart Claude Desktop:

```json
{
  "mcpServers": {
    "nepalkit": {
      "command": "/Applications/NepalKit.app/Contents/Helpers/nepalkit-mcp"
    }
  }
}
```

If NepalKit isn't in **Applications**, replace `/Applications/NepalKit.app` in the command or the config entry with the app's location.

## Apple Watch

<p align="center">
  <img src="docs/img/watch-today.png" alt="NepalKit on Apple Watch showing the weekday, today's Bikram Sambat date, and the Gregorian date" width="200" />
  <img src="docs/img/watch-complications.png" alt="A watch face with NepalKit complications" width="200" />
</p>

Swipe through Today, the month, a converter, the next festivals and your family's clocks; complications show the date, the month as a ring, Nepal Time and the next festival. The Watch app is not on the App Store. To install it, run the **NepalKitWatch Watch App** scheme in Xcode on a watch or a simulator. It needs watchOS 26 or later and always follows Nepal Time.

## Supported dates

NepalKit converts 1975 through 2084 BS, which is 13 April 1918 through 12 April 2028. The month lengths come from a bundled table based on [askbuddie/bikram-sambat](https://github.com/askbuddie/bikram-sambat), with 14 month lengths corrected. 2084 is a provisional projection until the official Nepali Patro for that year is published. [SOURCES.md](SOURCES.md) records where each value comes from.

## Swift package

The calendar engine is [NepalKitCore](https://github.com/dibas-np/NepalKitCore), an MIT-licensed Swift package mirrored from [NepalKitCore/](NepalKitCore/).

## Other languages

Packages for other languages convert dates with the same calendar table:

- [JavaScript](ports/npm/): `npm install nepalkit`
- [Python](ports/python/): `pip install nepalkit`
- [Blood](ports/blood/nepalkit/), which is experimental

The JavaScript and Python packages also read, write and calculate with dates, and list the 2083 festivals and public holidays.

To write a package for another language, read the table in [calendar-v2.json](NepalKitCore/Data/calendar-v2.json) and check your results against [conformance.json](NepalKitCore/Data/conformance.json). The same folder has the [festivals and holidays](NepalKitCore/Data/observances.json) and the [names](NepalKitCore/Data/names.json):

- `months` and `weekdays` are the names to display. `longWeekdays` and `shortWeekdays` are the full and short forms.
- `monthSpellings` is only for reading input. Never display it.
- When you read a name, accept every form in the file. Normalize the text to Unicode NFC, ignore letter case, and refuse anything that does not match exactly.

[cases.json](ports/cases.json) lists input that the JavaScript and Python packages must accept or refuse, with the results.

## Development

See [CONTRIBUTING.md](.github/CONTRIBUTING.md).

To build under your own Apple team, copy `Config/Signing.local.xcconfig.example` to `Config/Signing.local.xcconfig` and set your team ID and a bundle-ID prefix you own. Every target then signs with your identifiers, and your Mac and Watch builds sync with each other through your iCloud. iCloud needs a paid Apple Developer Program membership. Xcode's automatic signing registers the App IDs and App Groups; if it reports the iCloud container missing, create `iCloud.<your prefix>` under Identifiers in your developer account.

## License

NepalKit is [GPL-3.0-or-later](LICENSE), except [NepalKitCore/](NepalKitCore/), which is [MIT](NepalKitCore/LICENSE), and the packages in [ports/](ports/), which are MIT too. The calendar table's base is MIT-licensed, copyright (c) 2023 Ask Buddie. See [its notice](NepalKitCore/Sources/NepalKitCore/Resources/AskBuddie-LICENSE.txt).
