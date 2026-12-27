# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
"""Nepal's public holidays and festivals, for the years that have been published.

Every function raises OutsideTableError for a year without data.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Literal

from . import _SLOTS, BikramSambatDate, OutsideTableError
from ._observances import FESTIVAL_YEARS, FESTIVALS, PUBLIC_HOLIDAY_YEARS, PUBLIC_HOLIDAYS

__all__ = [
    "FESTIVAL_YEARS",
    "PUBLIC_HOLIDAY_YEARS",
    "Festival",
    "PublicHoliday",
    "Scope",
    "festivals",
    "festivals_on",
    "is_nationwide_holiday",
    "public_holidays",
    "public_holidays_on",
]

_Rows = tuple[tuple[Any, ...], ...]

Scope = Literal[
    "nationwide",
    "newarCommunity",
    "kathmanduValley",
    "womenEmployees",
    "womenObservingJitiya",
    "educationalInstitutions",
    "hillAndMountainDistricts",
    "taraiDistricts",
    "duraCommunity",
    "employeesWithDisabilities",
    "kiratCommunity",
    "sikhCommunity",
    "gauraRegion",
]


@dataclass(frozen=True, **_SLOTS)
class PublicHoliday:
    date: BikramSambatDate
    scope: Scope
    """Who the holiday is for."""
    ne: str
    """The Nepal Gazette's wording."""
    en: str


@dataclass(frozen=True, **_SLOTS)
class Festival:
    date: BikramSambatDate
    ne: str
    en: str
    kind: Literal["festival", "nationalDay", "internationalDay"]
    source: Literal["panchanga", "gazette"]
    """Where the entry was read: the national Panchanga or the Nepal Gazette."""


def _in_year(rows: _Rows, years: frozenset[int], year: int) -> _Rows:
    if year not in years:
        raise OutsideTableError(f"no data for {year} BS, only for {', '.join(map(str, sorted(years)))}")
    return tuple(row for row in rows if row[0][0] == year)


def _on(rows: _Rows, years: frozenset[int], day: BikramSambatDate) -> _Rows:
    return tuple(row for row in _in_year(rows, years, day.year) if row[0] == (day.year, day.month, day.day))


def public_holidays(year: int) -> list[PublicHoliday]:
    """A year's public holidays, in date order."""
    rows = _in_year(PUBLIC_HOLIDAYS, PUBLIC_HOLIDAY_YEARS, year)
    return [PublicHoliday(BikramSambatDate(*day), *rest) for day, *rest in rows]


def public_holidays_on(date: BikramSambatDate) -> list[PublicHoliday]:
    """A day's public holidays."""
    return [PublicHoliday(date, *rest) for _, *rest in _on(PUBLIC_HOLIDAYS, PUBLIC_HOLIDAY_YEARS, date)]


def is_nationwide_holiday(date: BikramSambatDate) -> bool:
    """Whether a day is a public holiday for everyone. Saturdays, the weekly holiday, are not counted."""
    return any(holiday.scope == "nationwide" for holiday in public_holidays_on(date))


def festivals(year: int) -> list[Festival]:
    """A year's festivals and national days, in date order."""
    return [Festival(BikramSambatDate(*day), *rest) for day, *rest in _in_year(FESTIVALS, FESTIVAL_YEARS, year)]


def festivals_on(date: BikramSambatDate) -> list[Festival]:
    """A day's festivals and national days."""
    return [Festival(date, *rest) for _, *rest in _on(FESTIVALS, FESTIVAL_YEARS, date)]
