# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
import copy
import json
import pickle
import unittest
from datetime import date, datetime, timedelta
from pathlib import Path

from nepalkit import DATASET_VERSION, FIRST_YEAR, LAST_YEAR, BikramSambatDate, is_provisional
from nepalkit._table import YEAR_BOUNDARIES

DATA = Path(__file__).parents[3] / "NepalKitCore" / "Data"
CASES = json.loads((DATA / "conformance.json").read_text(encoding="utf-8"))
CALENDAR = json.loads((DATA / "calendar-v2.json").read_text(encoding="utf-8"))


class IntegerLike:
    def __index__(self):
        return 1


class NepalKitTests(unittest.TestCase):
    def test_converts_every_conformance_pair_both_ways(self):
        self.assertEqual(CASES["version"], DATASET_VERSION)
        self.assertGreater(len(CASES["convert"]), (LAST_YEAR - FIRST_YEAR + 1) * 24)
        for case in CASES["convert"]:
            bs, ad = BikramSambatDate(*case["bs"]), date(*case["ad"])
            self.assertEqual(bs.to_gregorian(), ad)
            self.assertEqual(BikramSambatDate.from_gregorian(ad), bs)

    def test_refuses_every_invalid_conformance_date(self):
        self.assertTrue(CASES["invalidBS"] and CASES["invalidAD"])
        for parts in CASES["invalidBS"]:
            with self.subTest(bs=parts), self.assertRaises(ValueError):
                BikramSambatDate(*parts)
        for parts in CASES["invalidAD"]:
            with self.subTest(ad=parts), self.assertRaises((ValueError, OverflowError)):
                BikramSambatDate.from_gregorian(date(*parts))

    def test_round_trips_every_day_in_the_table(self):
        day, previous = YEAR_BOUNDARIES[0], None
        while day < YEAR_BOUNDARIES[-1]:
            bs = BikramSambatDate.from_gregorian(day)
            self.assertEqual(bs.to_gregorian(), day)
            self.assertTrue(previous is None or bs > previous)
            day, previous = day + timedelta(days=1), bs

    def test_refuses_parts_that_are_not_whole_numbers(self):
        for day in (1.5, "1", None):
            with self.subTest(day=day), self.assertRaises(TypeError):
                BikramSambatDate(2083, 1, day)

    def test_stores_plain_integers(self):
        for one in (IntegerLike(), True):
            bs = BikramSambatDate(2083, one, one)
            self.assertEqual(repr(bs), "BikramSambatDate(year=2083, month=1, day=1)")
            self.assertEqual(bs.to_gregorian(), date(2026, 4, 14))

    def test_refuses_to_convert_what_is_not_a_gregorian_date(self):
        for value in (BikramSambatDate(2000, 1, 1), "2026-04-14", None):
            with self.subTest(value=value), self.assertRaises(TypeError):
                BikramSambatDate.from_gregorian(value)

    def test_copies_and_pickles(self):
        bs = BikramSambatDate(2083, 1, 1)
        self.assertEqual(copy.deepcopy(bs), bs)
        self.assertEqual(pickle.loads(pickle.dumps(bs)), bs)
        self.assertEqual(len({bs, BikramSambatDate(2083, 1, 1)}), 1)

    def test_takes_a_datetime(self):
        self.assertEqual(str(BikramSambatDate.from_gregorian(datetime(2026, 4, 14, 23, 59))), "2083-01-01")

    def test_marks_only_the_listed_years_provisional(self):
        for year in range(FIRST_YEAR - 1, LAST_YEAR + 2):
            self.assertEqual(is_provisional(year), year in CALENDAR["provisionalYears"], year)


if __name__ == "__main__":
    unittest.main()
