#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Dibas Sigdel

from __future__ import annotations

import importlib.util
import unittest
from pathlib import Path

_SCRIPT = Path(__file__).resolve().parent / "measure-coverage.py"
_spec = importlib.util.spec_from_file_location("measure_coverage", _SCRIPT)
mc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(mc)

CORE = "NepalKitCore/Sources/NepalKitCore/"
APP = "NepalKit/"

ROOT = str(mc.REPO_ROOT).lstrip("/") + "/"


def row(path: str, lines: int, missed: int, functions: str = "4 1 75.00%") -> str:
    pct = f"{100 * (lines - missed) / lines:.2f}%" if lines else "-"
    return f"{ROOT}{path} 10 2 80.00% {functions} {lines} {missed} {pct} 0 0 -"


FIXTURE = "\n".join(
    [
        "Filename Regions Missed Regions Cover Functions Missed Functions "
        "Executed Lines Missed Lines Cover Branches Missed Branches Cover",
        "-" * 60,
        row(CORE + "A.swift", 100, 10),
        row(CORE + "B.swift", 50, 50),
        row(APP + "C.swift", 200, 140),
        row(APP + "D.swift", 300, 300),
        row("NepalKitTests/T.swift", 999, 0),
        "-" * 60,
        "TOTAL 10 2 80.00% 4 1 75.00% 1649 500 69.00% 0 0 -",
    ]
)

CORE_ONLY = (CORE,)
APP_ONLY = (APP,)


class ViewOnlyTests(unittest.TestCase):
    def test_a_view_modifier_is_a_view(self):
        self.assertTrue(mc.is_view_only("import SwiftUI\n\nprivate struct Layer: ViewModifier {\n}\n"))

    def test_a_file_of_view_structs_and_previews_is_view_only(self):
        source = """// SPDX
import SwiftUI

struct CalendarSidebar: View {
    var body: some View { Text("a") }
}

private struct Row: View {
    var body: some View { Text("b") }
}

struct CalendarToolbar: ToolbarContent {
    var body: some ToolbarContent { ToolbarItem { Text("c") } }
}

#if DEBUG
#Preview("x") {
    CalendarSidebar()
}
#endif
"""
        self.assertTrue(mc.is_view_only(source))

    def test_a_generic_view_struct_is_a_view(self):
        source = "import SwiftUI\n\nprivate struct Tile<Value: View, Detail: View>: View {\n    var body: some View { EmptyView() }\n}\n"
        self.assertTrue(mc.is_view_only(source))

    def test_a_generic_non_view_struct_is_not(self):
        source = "struct Box<Value: View>: Hashable {}\n"
        self.assertFalse(mc.is_view_only(source))

    def test_any_other_declaration_keeps_the_file_measured(self):
        for extra in (
            "enum PopoverDestination { case today }",
            "extension View { func layer() -> some View { self } }",
            "@MainActor\n@Observable\nfinal class Model {}",
            "struct Plain: Hashable {}",
            "func helper() {}",
            "private let limit = 3",
        ):
            with self.subTest(extra=extra):
                source = "import SwiftUI\n\nstruct V: View {\n    var body: some View { EmptyView() }\n}\n\n" + extra + "\n"
                self.assertFalse(mc.is_view_only(source))

    def test_a_file_with_no_declarations_is_not_view_only(self):
        self.assertFalse(mc.is_view_only("import SwiftUI\n"))

    def test_skipped_rows_do_not_count(self):
        counts = mc.summarise(FIXTURE, APP_ONLY, skip=lambda relative: relative.endswith("D.swift"))
        self.assertEqual(counts["files"], 1)
        self.assertEqual(counts["lines"], 200)

    def test_the_real_calendar_views_are_left_out_and_their_model_is_not(self):
        self.assertTrue(mc.view_only_file("NepalKit/Calendar/Window/CalendarSidebar.swift"))
        self.assertTrue(mc.view_only_file("NepalKit/Calendar/Window/CalendarToolbar.swift"))
        self.assertFalse(mc.view_only_file("NepalKit/Calendar/Window/CalendarWindowModel.swift"))
        self.assertFalse(mc.view_only_file("NepalKit/Calendar/MonthGridView.swift"))
        self.assertTrue(mc.view_only_file("NepalKit/Popover/Today/TodayDestination.swift"))
        self.assertFalse(mc.view_only_file("NepalKit/Popover/Today/TodayOverview.swift"))
        self.assertFalse(mc.view_only_file("NepalKit/does-not-exist.swift"))


class SummariseTests(unittest.TestCase):
    def test_only_rows_under_the_given_prefixes_count(self):
        counts = mc.summarise(FIXTURE, APP_ONLY)
        self.assertEqual(counts["files"], 2)
        self.assertEqual(counts["lines"], 500)
        self.assertEqual(counts["lines_hit"], 60)

    def test_core_prefix_selects_core_rows(self):
        counts = mc.summarise(FIXTURE, CORE_ONLY)
        self.assertEqual(counts["files"], 2)
        self.assertEqual(counts["lines"], 150)
        self.assertEqual(counts["lines_hit"], 90)

    def test_both_prefixes_select_all_product_rows(self):
        counts = mc.summarise(FIXTURE, CORE_ONLY + APP_ONLY)
        self.assertEqual(counts["files"], 4)

    def test_a_dash_column_is_positional_not_dropped(self):
        report = row(APP + "E.swift", 20, 5, functions="- - -")
        counts = mc.summarise(report, APP_ONLY)
        self.assertEqual(counts["functions"], 0)
        self.assertEqual(counts["functions_hit"], 0)
        self.assertEqual(counts["lines"], 20)
        self.assertEqual(counts["lines_hit"], 15)
        self.assertEqual(counts["regions"], 10)
        self.assertEqual(counts["regions_hit"], 8)

    def test_a_shared_home_prefix_stripped_by_llvm_cov_still_matches(self):
        tail = ROOT.split("/", 2)[2]
        report = FIXTURE.replace(ROOT, tail)
        counts = mc.summarise(report, APP_ONLY)
        self.assertEqual(counts["files"], 2)
        self.assertEqual(counts["lines"], 500)

    def test_an_unrelated_path_with_a_matching_tail_word_is_not_counted(self):
        counts = mc.summarise(f"x{APP}C.swift 10 2 80.00% 4 1 75.00% 200 140 30.00% 0 0 -", APP_ONLY)
        self.assertEqual(counts["files"], 0)

    def test_an_empty_report_is_all_zeros(self):
        counts = mc.summarise("", APP_ONLY)
        self.assertEqual(set(counts.values()), {0})


class PercentageTests(unittest.TestCase):
    def test_percentages_round_to_two_places(self):
        result = mc.percentages(
            {"regions": 3, "regions_hit": 1, "functions": 7, "functions_hit": 2,
             "lines": 3, "lines_hit": 2, "files": 5}
        )
        self.assertEqual(result["lines"], 66.67)
        self.assertEqual(result["regions"], 33.33)
        self.assertEqual(result["functions"], 28.57)
        self.assertEqual(result["files"], 5)

    def test_zero_denominators_are_zero_not_an_error(self):
        result = mc.percentages(mc.summarise("", APP_ONLY))
        self.assertEqual(result["lines"], 0.0)
        self.assertEqual(result["files"], 0)


class CombinationTests(unittest.TestCase):
    def test_combined_is_line_weighted(self):
        core = mc.summarise(FIXTURE, CORE_ONLY)
        app = mc.summarise(FIXTURE, APP_ONLY)
        combined = mc.combine([core, app])
        self.assertEqual(combined["lines"], 650)
        self.assertEqual(combined["lines_hit"], 150)
        self.assertEqual(mc.percentages(combined)["lines"], 23.08)


class RegressionTests(unittest.TestCase):
    FLOOR = {
        "totals": {"lines": 40.0, "regions": 50.0, "functions": 50.0, "files": 4},
        "suites": {
            "core": {"lines": 80.0, "regions": 70.0, "functions": 70.0, "files": 2},
            "app": {"lines": 30.0, "regions": 40.0, "functions": 40.0, "files": 2},
        },
    }

    def test_no_regression_reports_nothing(self):
        self.assertEqual(
            mc.regressions(self.FLOOR["totals"], self.FLOOR["suites"], self.FLOOR), []
        )

    def test_per_suite_regressions_are_reported(self):
        suites = {
            "core": {"lines": 90.0, "regions": 70.0, "functions": 70.0, "files": 2},
            "app": {"lines": 20.0, "regions": 40.0, "functions": 40.0, "files": 2},
        }
        found = mc.regressions(self.FLOOR["totals"], suites, self.FLOOR)
        self.assertEqual(len(found), 1)
        self.assertTrue(found[0].startswith("app lines:"), found)

    def test_total_regressions_are_reported(self):
        totals = dict(self.FLOOR["totals"], regions=10.0)
        found = mc.regressions(totals, self.FLOOR["suites"], self.FLOOR)
        self.assertEqual(len(found), 1)
        self.assertTrue(found[0].startswith("combined regions:"), found)

    def test_the_half_hundredth_tolerance_holds(self):
        totals = dict(self.FLOOR["totals"], lines=39.996)
        self.assertEqual(mc.regressions(totals, self.FLOOR["suites"], self.FLOOR), [])


class ClearProfiles(unittest.TestCase):
    def test_removes_stale_profiles_and_keeps_build_products(self):
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "a" / "b").mkdir(parents=True)
            (root / "a" / "old.profraw").write_text("x")
            (root / "a" / "b" / "merged.profdata").write_text("x")
            (root / "a" / "b" / "Tests.xctest").write_text("keep")
            self.assertEqual(mc.clear_profiles(root), 2)
            self.assertEqual([p.name for p in root.rglob("*") if p.is_file()], ["Tests.xctest"])


if __name__ == "__main__":
    unittest.main()
