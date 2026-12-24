# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
"""Converts, formats and does maths with Bikram Sambat dates, offline."""

from __future__ import annotations

import re
import sys
import unicodedata
from bisect import bisect_right
from dataclasses import dataclass
from datetime import date, datetime, timedelta, timezone
from itertools import accumulate, chain
from operator import index
from typing import TYPE_CHECKING, Literal, NamedTuple, overload

from ._table import (
    DATASET_VERSION,
    FIRST_DAY,
    FIRST_YEAR,
    LAST_YEAR,
    LONG_WEEKDAY_NAMES,
    MONTH_LENGTHS,
    MONTH_NAMES,
    MONTH_SPELLINGS,
    PROVISIONAL_YEARS,
    SHORT_WEEKDAY_NAMES,
    WEEKDAY_NAMES,
)

if TYPE_CHECKING:
    from typing_extensions import Self

__all__ = [
    "DATASET_VERSION",
    "FIRST_YEAR",
    "LAST_YEAR",
    "LONG_WEEKDAY_NAMES",
    "MONTH_NAMES",
    "SHORT_WEEKDAY_NAMES",
    "WEEKDAY_NAMES",
    "Age",
    "BikramSambatDate",
    "Digits",
    "FiscalYear",
    "NameStyle",
    "NoSuchDateError",
    "OutsideTableError",
    "days_in_month",
    "fiscal_year_dates",
    "is_provisional",
    "month_grid",
    "to_devanagari_digits",
    "to_latin_digits",
]

_NEPAL_TIME = timezone(timedelta(hours=5, minutes=45))
_TO_DEVANAGARI = str.maketrans("0123456789", "०१२३४५६७८९")
_TO_LATIN = str.maketrans("०१२३४५६७८९", "0123456789")
_DATE_FORMS = (
    re.compile(r"(?P<year>[0-9]{4})([-/.])(?P<month>[0-9]{1,2})\2(?P<day>[0-9]{1,2})"),
    re.compile(r"(?:(?P<name>[^ ,]+), )?(?P<day>[0-9]{1,2}) (?P<month>[^ ,0-9]+),? (?P<year>[0-9]{4})"),
    re.compile(r"(?P<year>[0-9]{4}) (?P<month>[^ ,0-9]+) (?P<day>[0-9]{1,2})"),
)

*_MONTH_STARTS, _END = accumulate(chain.from_iterable(MONTH_LENGTHS), initial=FIRST_DAY.toordinal())
_MONTH_NUMBERS = {
    name.lower(): month
    for month, names in enumerate(zip(*MONTH_NAMES.values(), MONTH_SPELLINGS), 1)
    for name in (*names[:-1], *names[-1])
}

_SLOTS = {"slots": True} if sys.version_info >= (3, 10) else {}

Digits = Literal["latin", "devanagari"]
NameStyle = Literal["en", "ne"]


class NoSuchDateError(ValueError):
    """The date does not exist."""


class OutsideTableError(ValueError):
    """The date is outside the years the package has data for."""


class Age(NamedTuple):
    """The time since a birth date."""

    years: int
    months: int
    days: int


class FiscalYear(NamedTuple):
    """Nepal's fiscal year, which starts on 1 Shrawan."""

    start_year: int
    """The Bikram Sambat year the fiscal year starts in."""
    quarter: int
    """1 (Shrawan to Ashoj) through 4 (Baisakh to Ashar)."""
    label: str
    """Such as "2083/84"."""


@dataclass(frozen=True, order=True, **_SLOTS)
class BikramSambatDate:
    """A Bikram Sambat date, with months 1 (Baisakh) through 12 (Chaitra).

    Raises ValueError if the date does not exist or its year is outside the table.
    Add or subtract a timedelta to move by days, and subtract two dates for the timedelta between them.
    """

    year: int
    month: int
    day: int

    def __post_init__(self) -> None:
        for name in ("year", "month", "day"):
            part = getattr(self, name)
            if type(part) is not int:
                object.__setattr__(self, name, int(index(part)))  # index(True) is True before 3.10
        if not FIRST_YEAR <= self.year <= LAST_YEAR:
            raise OutsideTableError(f"year {self.year} is outside {FIRST_YEAR}-{LAST_YEAR} BS")
        if not 1 <= self.month <= 12 or not 1 <= self.day <= MONTH_LENGTHS[self.year - FIRST_YEAR][self.month - 1]:
            raise NoSuchDateError(f"no such date: {self.year}-{self.month}-{self.day} BS")

    @classmethod
    def from_gregorian(cls, gregorian: date) -> Self:
        """The Bikram Sambat date of a Gregorian one. Raises ValueError outside the table."""
        if not isinstance(gregorian, date):
            raise TypeError(f"expected a datetime.date, not {type(gregorian).__name__}")
        day = gregorian.toordinal()
        if not _MONTH_STARTS[0] <= day < _END:
            raise OutsideTableError(f"{date.fromordinal(day)} AD is outside {FIRST_YEAR}-{LAST_YEAR} BS")
        month = bisect_right(_MONTH_STARTS, day) - 1
        return cls(FIRST_YEAR + month // 12, month % 12 + 1, day - _MONTH_STARTS[month] + 1)

    @classmethod
    def today(cls, now: datetime | None = None) -> Self:
        """The current date in Nepal Time (UTC+5:45), whatever the system's time zone.

        Raises ValueError if `now` has no time zone.
        """
        if now is None:
            now = datetime.now(_NEPAL_TIME)
        elif now.utcoffset() is None:
            raise ValueError("now must have a time zone")
        try:
            now = now.astimezone(_NEPAL_TIME)
        except OverflowError:
            raise OutsideTableError(f"today is outside {FIRST_YEAR}-{LAST_YEAR} BS") from None
        return cls.from_gregorian(now)

    @classmethod
    def parse(cls, text: str) -> Self:
        """Reads a date in Latin or Devanagari digits.

        The forms are "2083-06-11", "2083/6/11", "2083.6.11", "11 Ashoj 2083", "Sunday, 11 Ashoj 2083" and
        "2083 Ashoj 11". Month names can be Nepali or English, in the common spellings.
        Raises ValueError if the text has another form, the weekday is wrong, or the date is not in the table.
        """
        latin = unicodedata.normalize("NFC", to_latin_digits(text)).lower()
        for form in _DATE_FORMS:
            if match := form.fullmatch(latin):
                break
        else:
            raise ValueError(f"not a date: {text!r}")
        parts = match.groupdict()
        month = _MONTH_NUMBERS.get(parts["month"])
        if month is None:
            if form is not _DATE_FORMS[0]:
                raise ValueError(f"not a date: {text!r}")
            month = int(parts["month"])
        parsed = cls(int(parts["year"]), month, int(parts["day"]))
        name = parts.get("name")
        weekdays = (*LONG_WEEKDAY_NAMES.values(), *SHORT_WEEKDAY_NAMES.values())
        if name and name not in (names[parsed.weekday()].lower() for names in weekdays):
            raise ValueError(f"not the weekday of that date: {text!r}")
        return parsed

    def to_gregorian(self) -> date:
        month = (self.year - FIRST_YEAR) * 12 + self.month - 1
        return date.fromordinal(_MONTH_STARTS[month] + self.day - 1)

    def weekday(self) -> int:
        """The weekday, 0 (Monday) through 6 (Sunday), like `date.weekday`."""
        return self.to_gregorian().weekday()

    def add_months(self, months: int) -> Self:
        """The date a number of months later, or earlier if negative.

        A day past the end of the new month becomes its last day.
        """
        year, month = divmod(self.year * 12 + self.month - 1 + index(months), 12)
        return type(self)(year, month + 1, min(self.day, days_in_month(year, month + 1)))

    def age(self, on: BikramSambatDate | None = None) -> Age:
        """The time since this birth date, today or on another date.

        Adding the months with `add_months` and then the days gives the other date.
        In a year without the birthday, such as 32 Ashar, the age goes up on the first day of the next month.
        Raises ValueError if `on` is before this date.
        """
        if on is None:
            on = BikramSambatDate.today()
        if (on - self).days < 0:
            raise ValueError("the birth date is after the other date")
        months = (on.year - self.year) * 12 + on.month - self.month - (on.day < self.day)
        return Age(months // 12, months % 12, (on - self.add_months(months)).days)

    def fiscal_year(self) -> FiscalYear:
        """Nepal's fiscal year and quarter for this date."""
        start = self.year if self.month >= 4 else self.year - 1
        return FiscalYear(start, (self.month + 8) % 12 // 3 + 1, f"{start}/{(start + 1) % 100:02}")

    def format(
        self,
        *,
        digits: Digits = "latin",
        names: NameStyle = "en",
        year: bool = True,
        weekday: bool | Literal["long"] = False,
    ) -> str:
        """The date as "11 Ashoj 2083", or "Sunday, 11 Ashoj 2083" with `weekday`.

        Nepali weekdays are short, such as आइत. For आइतबार, set `weekday` to "long".
        To leave the year out, set `year` to False.
        """
        if weekday not in (True, False, "long"):
            raise ValueError(f"unknown weekday: {weekday}")
        _check_style(digits, names)
        text = f"{self.day} {MONTH_NAMES[names][self.month - 1]}"
        if weekday:
            weekdays = LONG_WEEKDAY_NAMES if weekday == "long" else WEEKDAY_NAMES
            text = f"{weekdays[names][self.weekday()]}, {text}"
        if year:
            text += f" {self.year}"
        return to_devanagari_digits(text) if digits == "devanagari" else text

    def strftime(self, format: str, *, digits: Digits = "latin", names: NameStyle = "en") -> str:
        """The date in a pattern of %Y, %y, %B (month name), %m, %-m, %d, %-d, %A (full weekday), %a (short weekday) and %%.

        Raises ValueError for any other code. An f-string takes the same patterns: f"{date:%d %B %Y}".
        """
        _check_style(digits, names)

        def write(match: re.Match[str]) -> str:
            code = match[1]
            if code == "B":
                return MONTH_NAMES[names][self.month - 1]
            if code in ("A", "a"):
                return (LONG_WEEKDAY_NAMES if code == "A" else SHORT_WEEKDAY_NAMES)[names][self.weekday()]
            if code == "%":
                return "%"
            part = {"Y": self.year, "y": self.year % 100, "m": self.month, "d": self.day}.get(code[-1:])
            if part is None or code in ("-Y", "-y"):
                raise ValueError(f"unknown code: {match[0]}")
            text = str(part) if code[0] == "-" else f"{part:02}"
            return to_devanagari_digits(text) if digits == "devanagari" else text

        return re.sub(r"%(-?.|$)", write, format, flags=re.DOTALL)

    def __format__(self, format_spec: str) -> str:
        return self.strftime(format_spec) if format_spec else str(self)

    def __str__(self) -> str:
        return f"{self.year}-{self.month:02}-{self.day:02}"

    def __add__(self, other: timedelta) -> Self:
        if not isinstance(other, timedelta):
            return NotImplemented
        try:
            return self.from_gregorian(self.to_gregorian() + other)
        except OverflowError:
            raise OutsideTableError(f"the result is outside {FIRST_YEAR}-{LAST_YEAR} BS") from None

    __radd__ = __add__

    @overload
    def __sub__(self, other: timedelta) -> Self: ...
    @overload
    def __sub__(self, other: BikramSambatDate) -> timedelta: ...
    def __sub__(self, other: timedelta | BikramSambatDate) -> Self | timedelta:
        if isinstance(other, BikramSambatDate):
            return self.to_gregorian() - other.to_gregorian()
        if isinstance(other, timedelta):
            return self + timedelta(days=-other.days)
        return NotImplemented


def _check_style(digits: str, names: str) -> None:
    if digits not in ("latin", "devanagari"):
        raise ValueError(f"unknown digits: {digits}")
    if names not in MONTH_NAMES:
        raise ValueError(f"unknown names: {names}")


def is_provisional(year: int) -> bool:
    """Whether a year's month lengths are a projection, not a published calendar. False outside the table."""
    return year in PROVISIONAL_YEARS


def days_in_month(year: int, month: int) -> int:
    """The number of days in a Bikram Sambat month, 29 to 32."""
    first = BikramSambatDate(year, month, 1)
    return MONTH_LENGTHS[first.year - FIRST_YEAR][first.month - 1]


def fiscal_year_dates(start_year: int, quarter: int | None = None) -> tuple[BikramSambatDate, BikramSambatDate]:
    """The first and last day of the fiscal year that starts in a Bikram Sambat year, or of one quarter of it.

    Raises ValueError if either day is outside the table, or the quarter is not 1 to 4.
    """
    if quarter not in (None, 1, 2, 3, 4):
        raise ValueError(f"no such quarter: {quarter}")
    first = start_year * 12 + 3 * (quarter or 1)
    year, month = divmod(first, 12)
    start = BikramSambatDate(year, month + 1, 1)
    year, month = divmod(first + (2 if quarter else 11), 12)
    return start, BikramSambatDate(year, month + 1, days_in_month(year, month + 1))


def month_grid(year: int, month: int) -> list[list[int | None]]:
    """A month as weeks of seven days, Sunday first, with None outside the month."""
    cells: list[int | None] = [None] * ((BikramSambatDate(year, month, 1).weekday() + 1) % 7)
    cells += range(1, days_in_month(year, month) + 1)
    cells += [None] * (-len(cells) % 7)
    return [cells[start : start + 7] for start in range(0, len(cells), 7)]


def to_devanagari_digits(value: str | int) -> str:
    """Text or a number with its Latin digits changed to Devanagari."""
    return str(value).translate(_TO_DEVANAGARI)


def to_latin_digits(text: str) -> str:
    """Text with its Devanagari digits changed to Latin."""
    return text.translate(_TO_LATIN)
