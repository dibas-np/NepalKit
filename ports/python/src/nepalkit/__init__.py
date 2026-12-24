# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
"""Converts dates between Bikram Sambat and Gregorian, offline."""

from bisect import bisect_right
from dataclasses import dataclass
from datetime import date, timedelta
from operator import index
from typing import Self

from ._table import DATASET_VERSION, FIRST_YEAR, LAST_YEAR, MONTH_LENGTHS, PROVISIONAL_YEARS, YEAR_BOUNDARIES

__all__ = ["DATASET_VERSION", "FIRST_YEAR", "LAST_YEAR", "BikramSambatDate", "is_provisional"]


@dataclass(frozen=True, order=True, slots=True)
class BikramSambatDate:
    """A Bikram Sambat date, with months 1 (Baisakh) through 12 (Chaitra).

    Raises ValueError if the date does not exist or its year is outside the table.
    """

    year: int
    month: int
    day: int

    def __post_init__(self) -> None:
        year, month, day = (index(part) for part in (self.year, self.month, self.day))
        if not FIRST_YEAR <= year <= LAST_YEAR:
            raise ValueError(f"year {year} is outside {FIRST_YEAR}-{LAST_YEAR} BS")
        if not 1 <= month <= 12 or not 1 <= day <= MONTH_LENGTHS[year - FIRST_YEAR][month - 1]:
            raise ValueError(f"no such date: {year}-{month}-{day} BS")
        for name, part in (("year", year), ("month", month), ("day", day)):
            object.__setattr__(self, name, part)

    @classmethod
    def from_gregorian(cls, gregorian: date) -> Self:
        """The Bikram Sambat date of a Gregorian one. Raises ValueError outside the table."""
        if not isinstance(gregorian, date):
            raise TypeError(f"expected a datetime.date, not {type(gregorian).__name__}")
        gregorian = date(gregorian.year, gregorian.month, gregorian.day)  # a datetime does not compare with a date
        if not YEAR_BOUNDARIES[0] <= gregorian < YEAR_BOUNDARIES[-1]:
            raise ValueError(f"{gregorian} is outside {FIRST_YEAR}-{LAST_YEAR} BS")
        row = bisect_right(YEAR_BOUNDARIES, gregorian) - 1
        rest = (gregorian - YEAR_BOUNDARIES[row]).days
        month = 1
        for length in MONTH_LENGTHS[row]:
            if rest < length:
                break
            rest -= length
            month += 1
        return cls(FIRST_YEAR + row, month, rest + 1)

    def to_gregorian(self) -> date:
        row = self.year - FIRST_YEAR
        return YEAR_BOUNDARIES[row] + timedelta(days=sum(MONTH_LENGTHS[row][: self.month - 1]) + self.day - 1)

    def __str__(self) -> str:
        return f"{self.year}-{self.month:02}-{self.day:02}"


def is_provisional(year: int) -> bool:
    """Whether a year's month lengths are a projection, not a published calendar. False outside the table."""
    return year in PROVISIONAL_YEARS
