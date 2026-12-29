# nepalkit

Convert, read, write and calculate with Bikram Sambat (Nepali) dates, and look up Nepal's public holidays. The package works offline, has no dependencies, and includes TypeScript types.

```sh
npm install nepalkit
```

It is an ES module and needs Node 22.12 or later.

## Convert dates

A date is a plain `{ year, month, day }` object. Months start at 1, unlike `Date`.

```js
import { toBikramSambat, today, toGregorian } from "nepalkit";

toGregorian({ year: 2083, month: 1, day: 1 });     // { year: 2026, month: 4, day: 14 }
toBikramSambat({ year: 2026, month: 4, day: 14 }); // { year: 2083, month: 1, day: 1 }

today(); // the date in Nepal, whatever the device's time zone
```

`toBikramSambat` also takes a `Temporal.PlainDate`.

## Read and write dates

```js
import { format, formatNumeric, formatPattern, parse } from "nepalkit";

const date = parse("२०८३-०६-११"); // { year: 2083, month: 6, day: 11 }

format(date);                                            // "11 Ashoj 2083"
format(date, { weekday: true });                         // "Sunday, 11 Ashoj 2083"
format(date, { digits: "devanagari", names: "ne" });     // "११ असोज २०८३"
formatNumeric(date);                                     // "2083-06-11"
formatPattern(date, "YYYY/MM/DD");                       // "2083/06/11"
formatPattern(date, "[Date:] D MMMM");                   // "Date: 11 Ashoj"
```

`parse` reads everything that `format` writes with a year, and these forms:

- `2083-06-11`, `2083/6/11` and `2083.6.11`
- `11 Ashoj 2083`, `11 Ashwin, 2083` and `2083 Ashoj 11`

It accepts Latin and Devanagari digits, common spellings such as Ashwin, Asar and Baishakh, and a weekday in front.

`format` writes short Nepali weekdays, such as आइत. For आइतबार, pass `weekday: "long"`. To leave the year out, pass `year: false`. To change only the digits of a text or number, use `toDevanagariDigits` and `toLatinDigits`.

`formatPattern` replaces these tokens. Put any other Latin letters in brackets.

| Token | Result |
| --- | --- |
| `YYYY`, `YY` | 2083, 83 |
| `MMMM`, `MM`, `M` | Ashoj, 06, 6 |
| `DD`, `D` | 01, 1 |
| `dddd`, `ddd` | Sunday, Sun |

## Calculate with dates

```js
import { addDays, addMonths, age, daysBetween } from "nepalkit";

addDays({ year: 2083, month: 1, day: 31 }, 1);   // { year: 2083, month: 2, day: 1 }
addMonths({ year: 2083, month: 3, day: 32 }, 1); // { year: 2083, month: 4, day: 31 }

const birth = { year: 2050, month: 6, day: 12 };
age(birth, date);         // { years: 32, months: 11, days: 30 }
daysBetween(birth, date); // 12052
```

`addMonths` uses the last day of the month when the month is too short. Without a second date, `age` counts to today.

For a calendar, use `weekday` (0 is Sunday), `daysInMonth`, `monthGrid`, `MONTH_NAMES`, `WEEKDAY_NAMES`, `LONG_WEEKDAY_NAMES` and `SHORT_WEEKDAY_NAMES`.

## Find the fiscal year

Nepal's fiscal year starts on 1 Shrawan. Each quarter is three months.

```js
import { fiscalYear, fiscalYearDates } from "nepalkit";

fiscalYear(date); // { startYear: 2083, quarter: 1, label: "2083/84" }

fiscalYearDates(2082).end;      // { year: 2083, month: 3, day: 32 }
fiscalYearDates(2082, 2).start; // { year: 2082, month: 7, day: 1 }
```

## Look up public holidays and festivals

```js
import { festivalsOn, isNationwideHoliday, publicHolidays } from "nepalkit/holidays";

const tika = { year: 2083, month: 7, day: 4 };
isNationwideHoliday(tika); // true
festivalsOn(tika)[0].en;   // "Vijaya Dashami (Dashain Tika)"

publicHolidays(2083)[0];
// { date: { year: 2083, month: 1, day: 1 }, scope: "nationwide", ne: "नव वर्ष", en: "Nepali New Year" }
```

`scope` says who gets the holiday, such as `"nationwide"`, `"womenEmployees"` or `"kathmanduValley"`. A day can have several holidays, so `publicHolidaysOn(date)` returns a list. `festivals(2083)` lists the year's festivals.

The package has 2083 only, as `PUBLIC_HOLIDAY_YEARS` and `FESTIVAL_YEARS` say. Any other year throws an error, so a missing year never looks like a year without holidays. The list leaves out:

- weekends: Saturday, and Sunday since 12 April 2026
- holidays that a province declares
- holidays that the Nepal Gazette lists without a date, such as both Eids, except Guru Nanak Jayanti

## Handle errors

Both errors are `RangeError`s:

- `NoSuchDateError`: the date does not exist, such as 32 Baisakh 2083.
- `OutsideTableError`: the date is outside 1975 to 2084 BS (13 April 1918 to 12 April 2028), or the year has no holiday data.

The month lengths for 2084 are a projection until the official calendar is published. `isProvisional(2084)` is true.

## Check the data

`DATASET_VERSION` is the version of the calendar table, and `FIRST_YEAR` and `LAST_YEAR` are its range. [SOURCES.md](https://github.com/dibas-np/NepalKit/blob/develop/SOURCES.md) lists the sources. For official use, check the published Nepali Patro.
