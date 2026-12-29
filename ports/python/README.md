# nepalkit

Convert, read, write and calculate with Bikram Sambat (Nepali) dates, and look up Nepal's public holidays. The package works offline, has no dependencies, and includes type hints.

```sh
pip install nepalkit
```

It needs Python 3.9 or later.

## Convert dates

```python
from datetime import date, timedelta

from nepalkit import BikramSambatDate

BikramSambatDate(2083, 1, 1).to_gregorian()         # datetime.date(2026, 4, 14)
BikramSambatDate.from_gregorian(date(2026, 4, 14))  # BikramSambatDate(year=2083, month=1, day=1)

BikramSambatDate.today()  # the date in Nepal, whatever the system's time zone
```

## Read and write dates

```python
day = BikramSambatDate.parse("२०८३-०६-११")

str(day)                                     # '2083-06-11'
day.format()                                 # '11 Ashoj 2083'
day.format(weekday=True)                     # 'Sunday, 11 Ashoj 2083'
day.format(digits="devanagari", names="ne")  # '११ असोज २०८३'
day.strftime("%Y/%m/%d")                     # '2083/06/11'
f"{day:%-d %B}"                              # '11 Ashoj'
```

`parse` reads everything that `format` writes with a year, and these forms:

- `2083-06-11`, `2083/6/11` and `2083.6.11`
- `11 Ashoj 2083`, `11 Ashwin, 2083` and `2083 Ashoj 11`

It accepts Latin and Devanagari digits, common spellings such as Ashwin, Asar and Baishakh, and a weekday in front.

`format` writes short Nepali weekdays, such as आइत. For आइतबार, pass `weekday="long"`. To leave the year out, pass `year=False`. To change only the digits of a text or number, use `to_devanagari_digits` and `to_latin_digits`.

`strftime` takes these codes, on every platform. Any other code raises `ValueError`.

| Code | Result |
| --- | --- |
| `%Y`, `%y` | 2083, 83 |
| `%B`, `%m`, `%-m` | Ashoj, 06, 6 |
| `%d`, `%-d` | 01, 1 |
| `%A`, `%a` | Sunday, Sun |
| `%%` | % |

## Calculate with dates

```python
BikramSambatDate(2083, 1, 31) + timedelta(days=1)  # BikramSambatDate(year=2083, month=2, day=1)
BikramSambatDate(2083, 3, 32).add_months(1)        # BikramSambatDate(year=2083, month=4, day=31)

birth = BikramSambatDate(2050, 6, 12)
birth.age(day)      # Age(years=32, months=11, days=30)
(day - birth).days  # 12052
```

`add_months` uses the last day of the month when the month is too short. Without a second date, `age` counts to today.

For a calendar, use `weekday()` (0 is Monday, as in `datetime`), `days_in_month`, `month_grid` (weeks start on Sunday), `MONTH_NAMES`, `WEEKDAY_NAMES`, `LONG_WEEKDAY_NAMES` and `SHORT_WEEKDAY_NAMES`.

## Find the fiscal year

Nepal's fiscal year starts on 1 Shrawan. Each quarter is three months.

```python
from nepalkit import fiscal_year_dates

day.fiscal_year()  # FiscalYear(start_year=2083, quarter=1, label='2083/84')

start, end = fiscal_year_dates(2082)
str(end)                            # '2083-03-32'
str(fiscal_year_dates(2082, 2)[0])  # '2082-07-01'
```

## Look up public holidays and festivals

```python
from nepalkit.holidays import festivals_on, is_nationwide_holiday, public_holidays

tika = BikramSambatDate(2083, 7, 4)
is_nationwide_holiday(tika)  # True
festivals_on(tika)[0].en     # 'Vijaya Dashami (Dashain Tika)'

holiday = public_holidays(2083)[0]
holiday.scope, holiday.ne, holiday.en  # ('nationwide', 'नव वर्ष', 'Nepali New Year')
```

`scope` says who gets the holiday, such as `"nationwide"`, `"womenEmployees"` or `"kathmanduValley"`. A day can have several holidays, so `public_holidays_on(date)` returns a list. `festivals(2083)` lists the year's festivals.

The package has 2083 only, as `PUBLIC_HOLIDAY_YEARS` and `FESTIVAL_YEARS` say. Any other year raises an error, so a missing year never looks like a year without holidays. The list leaves out:

- weekends: Saturday, and Sunday since 12 April 2026
- holidays that a province declares
- holidays that the Nepal Gazette lists without a date, such as both Eids, except Guru Nanak Jayanti

## Handle errors

Both errors are `ValueError`s:

- `NoSuchDateError`: the date does not exist, such as 32 Baisakh 2083.
- `OutsideTableError`: the date is outside 1975 to 2084 BS (13 April 1918 to 12 April 2028), or the year has no holiday data.

The month lengths for 2084 are a projection until the official calendar is published. `is_provisional(2084)` is true.

## Check the data

`DATASET_VERSION` is the version of the calendar table, and `FIRST_YEAR` and `LAST_YEAR` are its range. [SOURCES.md](https://github.com/dibas-np/NepalKit/blob/develop/SOURCES.md) lists the sources. For official use, check the published Nepali Patro.
