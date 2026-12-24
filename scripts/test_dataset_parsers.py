#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Dibas Sigdel

from __future__ import annotations

import datetime
import hashlib
import importlib.util
import os
import tempfile
import unittest
import urllib.error
import urllib.request
from pathlib import Path
from unittest import mock

import data_sources
import dataset_table

HERE = Path(__file__).resolve().parent


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), HERE / name)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


vds = load("verify-data-sources.py")
ckc = load("check-kathmandu-calendar.py")


DATASET_HEADER = """\
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
/// A versioned Bikram Sambat month-length table with its conversion anchor.
///
/// Provenance is documented in `SOURCES.md` at the repository root.
public struct CalendarDataset {
    public let years: [Int: [Int]]
    /// A doc example that looks like data but is not the shipped table.
    /// 1970: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    public static let v2 = CalendarDataset(
        version: "2.0.0",
        years: [
            1975: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
            1976: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31],
            1977: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31],
        ],
        anchorBikramSambat: BikramSambatDate(year: 1975, month: 1, day: 1),
        anchorGregorian: GregorianDate(year: 1918, month: 4, day: 13),
        supportedRange: 1975 ... 1977,
        provisionalYears: [1977]
    )
}
"""

SHIPPED_ROWS = {
    1975: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    1976: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31],
    1977: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31],
}

ASKBUDDIE_BODY = """\
/**
 * This includes the number of days in each month for each year from 1975 to 2100 BS.
 */
export const DaysInMonthsMappingData = {
  '1975': [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
  '1976': [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31],
}
"""


class ShippedTableTests(unittest.TestCase):
    def parse(self, text):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "CalendarDataset.swift"
            path.write_text(text, encoding="utf-8")
            return dataset_table.shipped_table(path)

    def test_reads_only_the_indented_literal(self):
        self.assertEqual(self.parse(DATASET_HEADER), SHIPPED_ROWS)

    def test_exits_when_no_years_block(self):
        text = "public struct CalendarDataset {\n    public let years: [Int: [Int]]\n}\n"
        with self.assertRaisesRegex(SystemExit, "format changed"):
            self.parse(text)

    def test_exits_when_years_block_has_no_rows(self):
        text = DATASET_HEADER.replace(
            """\
            1975: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
            1976: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31],
            1977: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31],
""",
            "",
        )
        with self.assertRaisesRegex(SystemExit, "format changed"):
            self.parse(text)


class ShippedDatasetTests(unittest.TestCase):
    def parse(self, text):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "CalendarDataset.swift"
            path.write_text(text, encoding="utf-8")
            return dataset_table.shipped_dataset(path)

    def test_reads_every_field(self):
        self.assertEqual(self.parse(DATASET_HEADER), {
            "version": "2.0.0",
            "months": SHIPPED_ROWS,
            "anchor_bs": (1975, 1, 1),
            "anchor_ad": datetime.date(1918, 4, 13),
            "provisional": [1977],
        })

    def test_reads_no_provisional_years(self):
        self.assertEqual(self.parse(DATASET_HEADER.replace("[1977]", "[]"))["provisional"], [])

    def test_exits_on_a_broken_table(self):
        for old, new, message in (
            ("1975 ... 1977", "1975 ... 1978", "supported range"),
            ("1976: [31, 32,", "1976: [31, 33,", "1976 is not twelve"),
            ("1976: [31, 32,", "1976: [31,", "1976 is not twelve"),
            ("anchorGregorian:", "anchor:", "format changed"),
        ):
            with self.subTest(new=new), self.assertRaisesRegex(SystemExit, message):
                self.parse(DATASET_HEADER.replace(old, new))


class ObservanceTests(unittest.TestCase):
    CALENDARS = {
        "Festivals.swift": "FestivalCalendar(years: [2083], entries: festivals2083)",
        "PublicHolidays.swift": "PublicHolidayCalendar(years: [2083], entries: publicHolidays2083)",
        "PublicHolidays2083.swift": """\
    BikramSambatDate(year: 2083, month: 7, day: 1): [
        PublicHoliday(scope: .nationwide, nepali: "दशैं बिदा", english: "Dashain holiday"), // 2.1
        PublicHoliday(scope: .kiratCommunity, nepali: "क (ख)", english: "K"),
    ],
""",
        "Festivals2083.swift": """\
    BikramSambatDate(year: 2083, month: 1, day: 1): [
        Festival(nepali: "क", english: "A"),
        Festival(nepali: "ख", english: "B's (C)", kind: .nationalDay, source: .gazette),
    ],
    BikramSambatDate(year: 2083, month: 1, day: 18): [
        Festival(nepali: "ग", english: "D"),
    ],
""",
    }

    def parse(self, old="", new=""):
        with tempfile.TemporaryDirectory() as directory:
            for name, text in self.CALENDARS.items():
                (Path(directory) / name).write_text(text.replace(old, new) if old else text, encoding="utf-8")
            return dataset_table.shipped_observances(Path(directory))

    def test_reads_every_field(self):
        self.assertEqual(self.parse(), {
            "festivalYears": [2083],
            "festivals": [
                {"bs": (2083, 1, 1), "ne": "क", "en": "A", "kind": "festival", "source": "panchanga"},
                {"bs": (2083, 1, 1), "ne": "ख", "en": "B's (C)", "kind": "nationalDay", "source": "gazette"},
                {"bs": (2083, 1, 18), "ne": "ग", "en": "D", "kind": "festival", "source": "panchanga"},
            ],
            "publicHolidayYears": [2083],
            "publicHolidays": [
                {"bs": (2083, 7, 1), "scope": "nationwide", "ne": "दशैं बिदा", "en": "Dashain holiday"},
                {"bs": (2083, 7, 1), "scope": "kiratCommunity", "ne": "क (ख)", "en": "K"},
            ],
        })

    def test_exits_unless_every_month_has_names(self):
        source = (dataset_table.SOURCES / "Formatting.swift").read_text(encoding="utf-8")
        for old, new, message in (
            ('    ["maagh", "magha"],\n', "", "not twelve rows"),
            ('["maagh", "magha"]', "[]", "not twelve rows"),
            ('"Baisakh", ', "", "not a list of 12"),
        ):
            with self.subTest(old=old), tempfile.TemporaryDirectory() as directory:
                self.assertIn(old, source)
                (Path(directory) / "Formatting.swift").write_text(source.replace(old, new), encoding="utf-8")
                with self.assertRaisesRegex(SystemExit, message):
                    dataset_table.shipped_names(Path(directory))

    def test_exits_instead_of_dropping_an_entry(self):
        for old, new in (
            ('english: "A")', 'english: "A \\"quoted\\"")'),
            ("kind: .nationalDay, source: .gazette", "source: .gazette, kind: .nationalDay"),
            (', english: "K"', ""),
            ("year: 2083, month: 7", "year: 2084, month: 7"),
            ("    ],\n", "  ],\n"),
            (".gazette),\n    ],\n", ".gazette),\n  ],\n"),
        ):
            with self.subTest(new=new), self.assertRaisesRegex(SystemExit, "could not read every entry"):
                self.parse(old, new)


class SourceParserTests(unittest.TestCase):
    def test_askbuddie_quoted_year_rows(self):
        self.assertEqual(
            vds.parse_askbuddie(ASKBUDDIE_BODY),
            {
                1975: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
                1976: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31],
            },
        )


class MonthLengthsTests(unittest.TestCase):
    def test_complete_year(self):
        days = {month: set(range(30)) for month in range(1, 13)}
        self.assertEqual(ckc.month_lengths(days), [30] * 12)

    def test_stray_month_13_and_missing_month_12(self):
        days = {month: set(range(30)) for month in range(1, 12)}
        days[13] = set(range(30))
        self.assertIsNone(ckc.month_lengths(days))

    def test_months_one_to_eleven_only(self):
        days = {month: set(range(30)) for month in range(1, 12)}
        self.assertIsNone(ckc.month_lengths(days))


class ShippedRangeTests(unittest.TestCase):
    def test_shipped_table_shape(self):
        rows = dataset_table.shipped_table()
        self.assertEqual(len(rows), 110)
        self.assertEqual(min(rows), 1975)
        self.assertEqual(max(rows), 2084)
        self.assertTrue(all(len(lengths) == 12 for lengths in rows.values()))


def gate_fixture():
    return {
        "shipped": {"first": 1975, "last": 2084, "years": 110},
        "sources": {
            "base-fixture": {
                "shared": 110, "exact": 107, "uncovered": [],
                "diffs": [[1975, 4], [1975, 5], [1991, 7], [1991, 8],
                          [2062, 0], [2062, 1]],
            },
            "partial-fixture": {
                "shared": 106, "exact": 104, "uncovered": [1975, 1976, 1977, 1978],
                "diffs": [[1991, 7], [1991, 8], [2062, 0], [2062, 1]],
            },
        },
    }


class ProvenanceGateDecisionTests(unittest.TestCase):
    def test_an_observation_equal_to_the_baseline_reports_no_problem(self):
        expected = gate_fixture()
        observed = gate_fixture()
        self.assertEqual(vds._compare_observations(observed, expected), [])

    def test_recorded_differences_are_not_themselves_a_problem(self):
        expected = gate_fixture()
        observed = gate_fixture()
        self.assertEqual(observed["sources"]["base-fixture"]["diffs"],
                         [[1975, 4], [1975, 5], [1991, 7], [1991, 8], [2062, 0], [2062, 1]])
        self.assertEqual(vds._compare_observations(observed, expected), [])

    def test_a_narrowed_shipped_range_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["shipped"] = {"first": 1975, "last": 2083, "years": 109}
        self.assertEqual(vds._compare_observations(observed, expected), [
            "shipped range changed: "
            "baseline {'first': 1975, 'last': 2084, 'years': 110}, "
            "live {'first': 1975, 'last': 2083, 'years': 109}",
        ])

    def test_a_widened_shipped_range_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["shipped"] = {"first": 1975, "last": 2085, "years": 111}
        self.assertEqual(vds._compare_observations(observed, expected), [
            "shipped range changed: "
            "baseline {'first': 1975, 'last': 2084, 'years': 110}, "
            "live {'first': 1975, 'last': 2085, 'years': 111}",
        ])

    def test_a_source_the_baseline_does_not_record_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        del expected["sources"]["partial-fixture"]
        self.assertEqual(vds._compare_observations(observed, expected), [
            "partial-fixture: new source not in baseline (shared=106, exact=104)",
        ])

    def test_a_source_the_live_observation_is_missing_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        del observed["sources"]["base-fixture"]
        self.assertEqual(vds._compare_observations(observed, expected), [
            "base-fixture: missing from live observation",
        ])

    def test_a_changed_exact_year_count_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["sources"]["base-fixture"]["exact"] = 108
        self.assertEqual(vds._compare_observations(observed, expected), [
            "base-fixture: exact years changed: baseline 107, live 108",
        ])

    def test_a_changed_shared_year_count_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["sources"]["base-fixture"]["shared"] = 109
        self.assertEqual(vds._compare_observations(observed, expected), [
            "base-fixture: shared years changed: baseline 110, live 109",
        ])

    def test_a_newly_differing_month_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["sources"]["base-fixture"]["diffs"].append([2084, 0])
        self.assertEqual(vds._compare_observations(observed, expected), [
            "base-fixture: new differing month 2084 Baisakh [2084, 0] not in baseline",
        ])

    def test_a_vanished_differing_month_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["sources"]["base-fixture"]["diffs"].remove([1975, 4])
        self.assertEqual(vds._compare_observations(observed, expected), [
            "base-fixture: vanished differing month 1975 Bhadra [1975, 4] "
            "recorded in baseline but not observed",
        ])

    def test_a_newly_uncovered_year_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["sources"]["partial-fixture"]["uncovered"].append(1979)
        self.assertEqual(vds._compare_observations(observed, expected), [
            "partial-fixture: newly uncovered year 1979 not in baseline",
        ])

    def test_a_year_that_is_no_longer_uncovered_is_reported(self):
        expected = gate_fixture()
        observed = gate_fixture()
        observed["sources"]["partial-fixture"]["uncovered"].remove(1978)
        self.assertEqual(vds._compare_observations(observed, expected), [
            "partial-fixture: vanished uncovered year 1978 recorded in baseline but now covered",
        ])


class ProvenanceGateArgvTests(unittest.TestCase):
    def test_no_flag_leaves_every_option_unset(self):
        self.assertEqual(vds._parse_argv([]), (False, None, None))

    def test_baseline_with_a_separate_path(self):
        offline, baseline, update = vds._parse_argv(["--baseline", "other.json"])
        self.assertFalse(offline)
        self.assertEqual(baseline, Path("other.json"))
        self.assertIsNone(update)

    def test_baseline_with_an_equals_sign(self):
        offline, baseline, update = vds._parse_argv(["--baseline=other.json"])
        self.assertFalse(offline)
        self.assertEqual(baseline, Path("other.json"))
        self.assertIsNone(update)

    def test_a_bare_update_baseline_means_the_committed_default(self):
        offline, baseline, update = vds._parse_argv(["--update-baseline"])
        self.assertFalse(offline)
        self.assertIsNone(baseline)
        self.assertEqual(update, Path("scripts/data-sources-baseline.json"))
        self.assertEqual(update, vds.DEFAULT_BASELINE)

    def test_update_baseline_with_an_equals_sign(self):
        offline, baseline, update = vds._parse_argv(["--update-baseline=other.json"])
        self.assertFalse(offline)
        self.assertIsNone(baseline)
        self.assertEqual(update, Path("other.json"))

    def test_offline_alone_asks_for_no_comparison(self):
        self.assertEqual(vds._parse_argv(["--offline"]), (True, None, None))

    def test_a_baseline_without_a_path_exits_rather_than_defaulting(self):
        with self.assertRaises(SystemExit):
            vds._parse_argv(["--baseline"])



class PinnedSourceFetch(unittest.TestCase):
    BODY = b"export const daysInMonth = {'2083': [31]};"

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        patcher = mock.patch.dict(os.environ, {"NEPAKIT_DATA_CACHE": self._tmp.name})
        patcher.start()
        self.addCleanup(patcher.stop)
        self.digest = hashlib.sha256(self.BODY).hexdigest()
        self.cache = Path(self._tmp.name) / ("t-%s.ts" % self.digest[:16])

    def test_a_cached_copy_with_the_pinned_digest_is_read(self):
        self.cache.write_bytes(self.BODY)
        self.assertEqual(data_sources.fetch("t", "https://x", self.digest, offline=True), self.BODY.decode())

    def test_a_cached_copy_that_changed_is_refused(self):
        self.cache.write_bytes(self.BODY + b" ")
        with self.assertRaises(SystemExit) as raised:
            data_sources.fetch("t", "https://x", self.digest, offline=True)
        self.assertIn("not the pinned", str(raised.exception))

    def test_a_download_that_changed_is_refused_and_not_cached(self):
        response = mock.MagicMock()
        response.__enter__.return_value.read.return_value = self.BODY + b" "
        with mock.patch.object(data_sources.OPENER, "open", return_value=response), \
                self.assertRaises(SystemExit):
            data_sources.fetch("t", "https://x", self.digest, offline=False)
        self.assertFalse(self.cache.exists())

    def test_a_redirect_to_http_is_refused(self):
        handler = data_sources._HTTPSOnlyRedirects()
        request = urllib.request.Request("https://example.com/a")
        with self.assertRaises(urllib.error.URLError):
            handler.redirect_request(request, None, 302, "Found", {}, "http://example.com/b")
        self.assertIsNotNone(handler.redirect_request(request, None, 302, "Found", {}, "https://example.com/b"))


if __name__ == "__main__":
    unittest.main()
