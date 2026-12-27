# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
import copy
import json
import pickle
import unittest
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

from nepalkit import (
    DATASET_VERSION,
    FIRST_YEAR,
    LAST_YEAR,
    LONG_WEEKDAY_NAMES,
    MONTH_NAMES,
    SHORT_WEEKDAY_NAMES,
    WEEKDAY_NAMES,
    BikramSambatDate,
    NoSuchDateError,
    OutsideTableError,
    days_in_month,
    fiscal_year_dates,
    is_provisional,
    month_grid,
    to_devanagari_digits,
    to_latin_digits,
)
from nepalkit._table import FIRST_DAY, MONTH_SPELLINGS

DATA = Path(__file__).parents[3] / "NepalKitCore" / "Data"
CASES = json.loads((DATA / "conformance.json").read_text(encoding="utf-8"))
CALENDAR = json.loads((DATA / "calendar-v2.json").read_text(encoding="utf-8"))
NAMES = json.loads((DATA / "names.json").read_text(encoding="utf-8"))
SHARED = json.loads((DATA.parents[1] / "ports" / "cases.json").read_text(encoding="utf-8"))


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
        previous = None
        for offset in range(40_178):
            day = FIRST_DAY + timedelta(days=offset)
            bs = BikramSambatDate.from_gregorian(day)
            self.assertEqual(bs.to_gregorian(), day)
            self.assertTrue(previous is None or bs > previous)
            previous = bs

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

    def check(self, expected, run):
        if expected is None:
            self.assertRaises(ValueError, run)
        else:
            self.assertEqual(run(), expected)

    def test_gives_today_in_nepal_time(self):
        for now, bs in SHARED["today"]:
            self.assertEqual(BikramSambatDate.today(datetime.fromisoformat(now.replace("Z", "+00:00"))), BikramSambatDate(*bs))
        self.assertEqual(BikramSambatDate.today(), BikramSambatDate.today(datetime.now(timezone.utc)))
        with self.assertRaises(ValueError):
            BikramSambatDate.today(datetime(2026, 4, 14))
        with self.assertRaises(OutsideTableError):
            BikramSambatDate.today(datetime(2028, 4, 12, 18, 15, tzinfo=timezone.utc))
        with self.assertRaises(OutsideTableError):
            BikramSambatDate.today(datetime.max.replace(tzinfo=timezone.utc))

    def test_names_weekdays(self):
        for bs, name in SHARED["weekday"]:
            self.assertEqual(WEEKDAY_NAMES["en"][BikramSambatDate(*bs).weekday()], name)
        self.assertEqual({style: list(names) for style, names in MONTH_NAMES.items()}, NAMES["months"])
        for kind, weekdays in (
            ("weekdays", WEEKDAY_NAMES),
            ("longWeekdays", LONG_WEEKDAY_NAMES),
            ("shortWeekdays", SHORT_WEEKDAY_NAMES),
        ):
            sunday_first = {style: [names[-1], *names[:-1]] for style, names in weekdays.items()}
            self.assertEqual(sunday_first, NAMES[kind])
        self.assertEqual(list(map(list, MONTH_SPELLINGS)), NAMES["monthSpellings"])

    def test_gives_month_lengths_and_grids(self):
        for year, lengths in CALENDAR["monthLengths"].items():
            for month, length in enumerate(lengths, 1):
                self.assertEqual(days_in_month(int(year), month), length)
                grid = month_grid(int(year), month)
                self.assertTrue(all(len(week) == 7 and any(week) for week in grid))
                self.assertEqual([day for week in grid for day in week if day], list(range(1, length + 1)))
        for year, month, grid in SHARED["monthGrid"]:
            self.assertEqual(month_grid(year, month), grid)
        self.assertRaises(NoSuchDateError, days_in_month, 2083, 13)
        self.assertRaises(OutsideTableError, month_grid, LAST_YEAR + 1, 1)

    def test_does_date_maths(self):
        for bs, days, expected in SHARED["addDays"]:
            start = BikramSambatDate(*bs)
            with self.subTest(bs=bs, days=days):
                if abs(days) > timedelta.max.days:
                    continue
                expected = expected and BikramSambatDate(*expected)
                self.check(expected, lambda: start + timedelta(days=days))
                self.check(expected, lambda: start - timedelta(days=-days))
                if expected:
                    self.assertEqual(timedelta(days=days) + start, expected)
                    self.assertEqual(expected - start, timedelta(days=days))
        for bs, months, expected in SHARED["addMonths"]:
            with self.subTest(bs=bs, months=months):
                self.check(expected and BikramSambatDate(*expected), lambda: BikramSambatDate(*bs).add_months(months))
        for birth, on, expected in SHARED["age"]:
            with self.subTest(birth=birth, on=on):
                self.check(expected and tuple(expected), lambda: BikramSambatDate(*birth).age(BikramSambatDate(*on)))
        for bs, *expected in SHARED["fiscalYear"]:
            self.assertEqual(BikramSambatDate(*bs).fiscal_year(), tuple(expected))
        for start, quarter, expected in SHARED["fiscalYearDates"]:
            with self.subTest(start=start, quarter=quarter):
                expected = expected and tuple(BikramSambatDate(*bs) for bs in expected)
                self.check(expected, lambda: fiscal_year_dates(start, quarter))

    def test_adds_an_age_back_to_the_birth_date(self):
        birth = BikramSambatDate(2071, 3, 32)
        for offset in range(3000):
            on = birth + timedelta(days=offset)
            years, months, days = birth.age(on)
            self.assertTrue(months < 12 and days < 32)
            self.assertEqual(birth.add_months(years * 12 + months) + timedelta(days=days), on)

    def test_adds_like_a_date(self):
        new_year = BikramSambatDate(2083, 1, 1)
        for delta in (timedelta(hours=23), timedelta(hours=-1), timedelta(days=1, hours=1)):
            self.assertEqual((new_year + delta).to_gregorian(), new_year.to_gregorian() + delta)
            self.assertEqual((new_year - delta).to_gregorian(), new_year.to_gregorian() - delta)
        for delta in (timedelta.max, timedelta.min):
            self.assertRaises(OutsideTableError, lambda: new_year + delta)
            self.assertRaises(OutsideTableError, lambda: new_year - delta)
        for other in (1, "1", date(2026, 4, 14)):
            self.assertRaises(TypeError, lambda: new_year + other)
            self.assertRaises(TypeError, lambda: new_year - other)
        self.assertRaises(TypeError, new_year.add_months, 1.5)

    def test_reads_and_writes_dates(self):
        for text, bs in SHARED["parse"]:
            self.assertEqual(BikramSambatDate.parse(text), BikramSambatDate(*bs))
        for text in SHARED["parseInvalid"]:
            with self.subTest(text=text), self.assertRaises(ValueError):
                BikramSambatDate.parse(text)
        for case in CASES["format"]:
            bs = BikramSambatDate(*case["bs"])
            self.assertEqual(bs.format(digits=case["digits"], names=case["names"]), case["text"])
        ashoj = BikramSambatDate(2083, 6, 11)
        for bs, options, text in SHARED["format"]:
            self.assertEqual(BikramSambatDate(*bs).format(**options), text)
        for bs, _, pattern, style, text in SHARED["pattern"]:
            self.assertEqual(BikramSambatDate(*bs).strftime(pattern, **style), text)
        self.assertEqual(f"{ashoj:%d %B %Y}|{ashoj}", "11 Ashoj 2083|2083-06-11")
        for code in ("%b", "%H", "%", "%-", "%-Y", "%-y", "%-A", "%-%", "%\n%Y"):
            with self.subTest(code=code), self.assertRaisesRegex(ValueError, "unknown code"):
                ashoj.strftime(code)
        self.assertRaises(ValueError, ashoj.format, digits="ne")
        self.assertRaises(ValueError, ashoj.format, names="nepali")
        self.assertRaises(ValueError, ashoj.format, weekday="full")
        self.assertEqual(to_devanagari_digits(-1234567890), "-१२३४५६७८९०")
        self.assertEqual(to_latin_digits("०१२३४५६७८९ असोज"), "0123456789 असोज")

    def test_reads_what_it_writes_and_every_spelling(self):
        for year, lengths in CALENDAR["monthLengths"].items():
            for month, day in enumerate(lengths, 1):
                bs = BikramSambatDate(int(year), month, day)
                self.assertEqual(BikramSambatDate.parse(str(bs)), bs)
                for digits in ("latin", "devanagari"):
                    for names in ("en", "ne"):
                        for weekday in (True, False, "long"):
                            text = bs.format(digits=digits, names=names, weekday=weekday)
                            self.assertEqual(BikramSambatDate.parse(text), bs)
        for month, spellings in enumerate(NAMES["monthSpellings"], 1):
            for name in spellings:
                self.assertEqual(BikramSambatDate.parse(f"1 {name} 2083"), BikramSambatDate(2083, month, 1))

    def test_says_why_a_date_was_refused(self):
        self.assertRaises(NoSuchDateError, BikramSambatDate, 2083, 7, 31)
        self.assertRaises(OutsideTableError, BikramSambatDate, LAST_YEAR + 1, 1, 1)
        with self.assertRaisesRegex(OutsideTableError, "^2050-01-01 AD is outside 1975-2084 BS$"):
            BikramSambatDate.from_gregorian(date(2050, 1, 1))

    def test_lets_a_subclass_do_everything(self):
        class Subclass(BikramSambatDate):
            pass

        birth = Subclass(2050, 6, 11)
        self.assertEqual(birth.age(BikramSambatDate(2083, 6, 11)).years, 33)
        self.assertIsInstance(birth.add_months(1) + timedelta(days=1), Subclass)


if __name__ == "__main__":
    unittest.main()
