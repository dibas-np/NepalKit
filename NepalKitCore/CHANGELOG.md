# Changelog

This file lists NepalKitCore's releases. Versions follow semantic versioning,
and until 1.0 a minor release can change the public API. The NepalKit app has
its own version numbers and its own
[changelog](https://github.com/dibas-np/NepalKit/blob/develop/CHANGELOG.md).

## Unreleased

- `DayPanchang` gives a day's tithi, nakshatra, purnimanta lunar month, and
  Kathmandu sunrise and sunset, computed from the positions of the Sun and the
  Moon. `Tithi`, `Paksha`, `Nakshatra`, and `LunarMonth` name them in Nepali or
  transliterated.
- `LunarRecurrence` finds the next dates of a tithi, yearly in its lunar month
  (`LunarDay`) or monthly, with documented rules for repeated and skipped
  tithis and adhik months.
- `BikramSambatDate.longWeekdayName` gives full weekday names, such as आइतबार.
- `BikramSambatDate.monthSpellings` lists other common spellings of the month
  names, such as Ashwin and Asar.
- Every holiday in `PublicHolidayCalendar.gazette` has an English name.
- `Data/` holds the month-length table, the month and weekday names, the 2083
  festivals and public holidays, and test cases as JSON, for packages in other
  languages.

## 0.2.0 — 2026-11-22

This release reworks the API for use outside NepalKit, and it breaks every
call site. The table after the list maps each old name to its replacement.

- The date types have full names. The free functions and global constants are
  now members of the types they act on.
- Every `in dataset:` parameter defaults to the new `CalendarDataset.bundled`,
  which is currently `v2`.
- `BikramSambatDate` is now `Comparable`, and both date types are `Codable`.
  `DigitScript`, `MonthNameStyle`, and `DisplaySettings` are `Codable` too.
- `DigitScript.formatTime` replaces `formatClock`. It adds a 12-hour clock and
  an option to drop the seconds.
- The package supports macOS 12, iOS 15, watchOS 9, tvOS 15, and visionOS 1.
  0.1.0 needed macOS 26, iOS 26, and watchOS 26.
- These APIs are removed, because only NepalKit used them: `MenuBarFormat`,
  `formatMenuBarTitle`, `formatClockTime`, `SpokenDate.menuBarDate`,
  `SpokenDate.gregorianAnnouncement`, `WatchDayDisplay` and its components,
  `watchDayDisplay`, `watchCalculationErrorDisplay`, `WatchDayCopy`,
  `ComplicationAccessibility`, and `DisplaySettings.watch`.
- `DayResolutionError.calendarCalculationFailure` is removed, because nothing
  could throw it.
- After a day whose clocks change at midnight, as in Havana or Santiago,
  `TimeZone.nextMidnight(after:)` returns midnight, not 01:00.

| 0.1 | 0.2 |
|---|---|
| `BSDay`, `GADay` | `BikramSambatDate`, `GregorianDate` |
| `bsToAD(bs, in: d)` | `GregorianDate(bs, in: d)` |
| `adToBS(ad, in: d)` | `BikramSambatDate(ad, in: d)` |
| `todayBS(now:timeZone:in:)` | `BikramSambatDate.today(now:timeZone:in:)` |
| `todayAD(now:timeZone:)` | `GregorianDate.today(now:timeZone:)` |
| `weekday(of: ad)` | `ad.weekday` |
| `weekday(of: bs, in: d)` | `bs.weekday(in: d)` |
| `nepalTimeZone` | `TimeZone.nepal` |
| `nextMidnight(after: date, in: zone)` | `zone.nextMidnight(after: date)` |
| `nextNPTMidnight(after: date)` | `TimeZone.nepal.nextMidnight(after: date)` |
| `noonUTC(for: ad)` | `ad.noonUTC` |
| `daysInGregorianMonth(year:month:)` | `GregorianDate.daysInMonth(year:month:)` |
| `formatBS(bs, settings: s)` | `bs.formatted(s)` |
| `formatBSShort(bs, settings: s)` | `bs.formatted(s, includesYear: false)` |
| `formatAD(ad, settings: s)` | `ad.formatted(digits: s.digits)` |
| `formatNumber(n, digits: d)` | `d.format(n)` |
| `formatClock(date, timeZone: z, digits: d)` | `d.formatTime(date, in: z)` |
| `monthName(month: m, style: s)` | `BikramSambatDate.monthName(m, style: s)` |
| `weekdayName(for: w, style: s)` | `BikramSambatDate.weekdayName(w, style: s)` |
| `shortWeekdayName(for: w, style: s)` | `BikramSambatDate.shortWeekdayName(w, style: s)` |
| `gregorianMonthName(m)` | `GregorianDate.monthName(m)` |
| `nepaliMonthNames`, `transliteratedMonthNames` | `BikramSambatDate.monthNames(style:)` |
| `nepaliWeekdayNames`, `englishWeekdayNames` | `BikramSambatDate.weekdayNames(style:)` |
| `gregorianMonthNames` | `GregorianDate.monthNames` |
| `resolvedDay(for: ad, in: d)` | `ResolvedDay(ad, in: d)` |
| `resolvedDay(now: date, in: d)` | `ResolvedDay(now: date, in: d)` |
| `SpokenDate.bs`, `SpokenDate.ad` | `SpokenDate.bikramSambat`, `SpokenDate.gregorian` |
| `dataset.anchorBS`, `dataset.anchorAD` | `dataset.anchorBikramSambat`, `dataset.anchorGregorian` |

## 0.1.0 — 2026-11-04

The first public release. It is the calendar engine that ships in NepalKit 1.7.0.

- Conversion between Bikram Sambat and Gregorian for 1975 through 2084 BS,
  with dataset 2.0.1. 2084 is marked as a provisional projection.
- Today in Nepal Time or in any time zone, and the next midnight in either.
- Formatting with Latin or Devanagari digits and Nepali or transliterated
  month and weekday names, plus spoken forms for VoiceOver and Siri.
- Festivals from the national Panchanga and public holidays from the Nepal
  Gazette, for 2083.
- Supports macOS 26, iOS 26, and watchOS 26.
- Licensed under MIT. Before this release, the code was part of NepalKit under
  GPL-3.0-or-later.
