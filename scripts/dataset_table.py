#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Dibas Sigdel

import datetime
import pathlib
import re
import sys

SOURCES = pathlib.Path(__file__).resolve().parent.parent / "NepalKitCore" / "Sources" / "NepalKitCore"
DATASET = SOURCES / "CalendarDataset.swift"

DAY = re.compile(r"BikramSambatDate\(year: (\d+), month: (\d+), day: (\d+)\): \[\n((?:(?!BikramSambatDate\().)*?)\n    \],", re.S)
FESTIVAL = re.compile(r'Festival\(nepali: "([^"\\]+)", english: "([^"\\]+)"(?:, kind: \.(\w+))?(?:, source: \.(\w+))?\)')
HOLIDAY = re.compile(r'PublicHoliday\(scope: \.(\w+), nepali: "([^"\\]+)", english: "([^"\\]+)"\)')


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


def shipped_names(sources=SOURCES):
    text = (sources / "Formatting.swift").read_text(encoding="utf-8")

    def names(variable, count):
        match = re.search(r"let %s = \[(.*?)\]" % variable, text, re.S)
        found = re.findall(r'"([^"]+)"', match.group(1)) if match else []
        if len(found) != count:
            sys.exit("%s is not a list of %d names — the format changed?" % (variable, count))
        return found

    block = re.search(r"let otherMonthSpellings = \[\n(.*?)\n\]", text, re.S)
    spellings = [re.findall(r'"([^"]+)"', row) for row in block.group(1).splitlines()] if block else []
    if len(spellings) != 12 or not all(spellings):
        sys.exit("otherMonthSpellings is not twelve rows of names — the format changed?")

    english = names("englishWeekdayNames", 7)
    nepali = names("nepaliWeekdayNames", 7)
    return {
        "months": {"en": names("transliteratedMonthNames", 12), "ne": names("nepaliMonthNames", 12)},
        "weekdays": {"en": english, "ne": nepali},
        "longWeekdays": {"en": english, "ne": names("nepaliLongWeekdayNames", 7)},
        "shortWeekdays": {"en": [name[:3] for name in english], "ne": nepali},
        "monthSpellings": spellings,
    }


def _entries(sources, name, pattern):
    calendar = (sources / (name + ".swift")).read_text(encoding="utf-8")
    years = re.search(r"\(years: \[([\d, ]+)\], entries:", calendar)
    if not years:
        sys.exit("no years found in %s.swift — the format changed?" % name)
    years = [int(year) for year in years.group(1).split(",")]
    entries = []
    for year in years:
        text = (sources / ("%s%d.swift" % (name, year))).read_text(encoding="utf-8")
        found = [(tuple(int(part) for part in day[:3]), row) for day in DAY.findall(text) for row in pattern.findall(day[3])]
        if not found or len(found) != text.count("nepali: ") or any(bs[0] != year for bs, _ in found):
            sys.exit("could not read every entry of %s%d.swift — the format changed?" % (name, year))
        entries += found
    return years, entries


def shipped_observances(sources=SOURCES):
    festival_years, festivals = _entries(sources, "Festivals", FESTIVAL)
    holiday_years, holidays = _entries(sources, "PublicHolidays", HOLIDAY)
    return {
        "festivalYears": festival_years,
        "festivals": [{"bs": bs, "ne": nepali, "en": english,
                       "kind": kind or "festival", "source": source or "panchanga"}
                      for bs, (nepali, english, kind, source) in festivals],
        "publicHolidayYears": holiday_years,
        "publicHolidays": [{"bs": bs, "scope": scope, "ne": nepali, "en": english}
                           for bs, (scope, nepali, english) in holidays],
    }
