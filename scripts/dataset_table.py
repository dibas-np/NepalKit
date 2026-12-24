#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Dibas Sigdel

import datetime
import pathlib
import re
import sys

DATASET = pathlib.Path(__file__).resolve().parent.parent / "NepalKitCore" / "Sources" / "NepalKitCore" / "CalendarDataset.swift"


def shipped_table(dataset_path=DATASET):
    text = pathlib.Path(dataset_path).read_text(encoding="utf-8")
    try:
        block = text[text.index("\n        years: [\n"):]
        block = block[:block.index("\n        ],")]
    except ValueError:
        sys.exit("no years block found in %s — the format changed?" % dataset_path)
    rows = {int(m.group(1)): [int(x) for x in m.group(2).split(",") if x.strip()]
            for m in re.finditer(r"(\d{4}):\s*\[([\d,\s]+)\]", block)}
    if not rows:
        sys.exit("no rows parsed from %s — the format changed?" % dataset_path)
    return rows


def shipped_dataset(dataset_path=DATASET):
    rows = shipped_table(dataset_path)
    text = pathlib.Path(dataset_path).read_text(encoding="utf-8")
    text = text[text.index("static let v2 = CalendarDataset("):]

    def field(pattern):
        match = re.search(pattern, text)
        if not match:
            sys.exit("%r not found in %s — the format changed?" % (pattern, dataset_path))
        return match.groups()

    def date(name, kind):
        return tuple(int(part) for part in
                     field(name + r": " + kind + r"\(year: (\d+), month: (\d+), day: (\d+)\)"))

    first, last = (int(year) for year in field(r"supportedRange: (\d+) \.\.\. (\d+)"))
    if sorted(rows) != list(range(first, last + 1)):
        sys.exit("the table's years are not the supported range %d to %d" % (first, last))
    for year, months in rows.items():
        if len(months) != 12 or not all(29 <= days <= 32 for days in months):
            sys.exit("%d is not twelve months of 29 to 32 days" % year)
    return {
        "version": field(r'version: "([^"]+)"')[0],
        "months": rows,
        "anchor_bs": date("anchorBikramSambat", "BikramSambatDate"),
        "anchor_ad": datetime.date(*date("anchorGregorian", "GregorianDate")),
        "provisional": [int(year) for year in field(r"provisionalYears: \[([\d, ]*)\]")[0].split(",") if year.strip()],
    }
