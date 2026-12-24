# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
import json
import unittest
from dataclasses import asdict
from pathlib import Path
from typing import get_args

from nepalkit import BikramSambatDate, OutsideTableError, holidays

ROOT = Path(__file__).parents[3]
EXPORTED = json.loads((ROOT / "NepalKitCore" / "Data" / "observances.json").read_text(encoding="utf-8"))


def plain(entries):
    rows = []
    for entry in entries:
        fields = asdict(entry)
        rows.append({"bs": list(fields.pop("date").values()), **fields})
    return rows


class HolidayTests(unittest.TestCase):
    def test_lists_every_exported_entry(self):
        self.assertEqual(sorted(holidays.FESTIVAL_YEARS), EXPORTED["festivalYears"])
        self.assertEqual(sorted(holidays.PUBLIC_HOLIDAY_YEARS), EXPORTED["publicHolidayYears"])
        festivals = [row for year in EXPORTED["festivalYears"] for row in holidays.festivals(year)]
        public = [row for year in EXPORTED["publicHolidayYears"] for row in holidays.public_holidays(year)]
        self.assertEqual(plain(festivals), EXPORTED["festivals"])
        self.assertEqual(plain(public), EXPORTED["publicHolidays"])

    def test_finds_a_days_entries(self):
        phagu = BikramSambatDate(2083, 12, 7)
        self.assertEqual([row.scope for row in holidays.public_holidays_on(phagu)], ["hillAndMountainDistricts"])
        self.assertFalse(holidays.is_nationwide_holiday(phagu))
        self.assertTrue(holidays.is_nationwide_holiday(BikramSambatDate(2083, 1, 1)))
        self.assertFalse(holidays.is_nationwide_holiday(BikramSambatDate(2083, 1, 5)), "a Saturday")
        tihar = holidays.festivals_on(BikramSambatDate(2083, 7, 22))
        self.assertEqual([row.en for row in tihar], ["Kukur Tihar", "Laxmi Puja"])
        self.assertEqual(holidays.festivals_on(BikramSambatDate(2083, 1, 2)), [])

    def test_refuses_a_year_without_data_instead_of_listing_nothing(self):
        for run in (holidays.public_holidays, holidays.festivals):
            self.assertRaises(OutsideTableError, run, 2084)
        for run in (holidays.public_holidays_on, holidays.festivals_on, holidays.is_nationwide_holiday):
            self.assertRaises(OutsideTableError, run, BikramSambatDate(2082, 1, 1))

    def test_declares_every_scope(self):
        self.assertLessEqual({row["scope"] for row in EXPORTED["publicHolidays"]}, set(get_args(holidays.Scope)))


if __name__ == "__main__":
    unittest.main()
