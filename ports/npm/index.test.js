// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import {
  DATASET_VERSION, FIRST_YEAR, LAST_YEAR, LONG_WEEKDAY_NAMES, MONTH_NAMES, NoSuchDateError, OutsideTableError, SHORT_WEEKDAY_NAMES,
  WEEKDAY_NAMES, addDays,
  addMonths, age, daysBetween, daysInMonth, fiscalYear, fiscalYearDates, format, formatNumeric, formatPattern, isProvisional,
  monthGrid, parse, toBikramSambat, toDevanagariDigits, toGregorian, toLatinDigits, today, weekday,
} from "nepalkit";
import { FIRST_EPOCH_DAY, MONTH_SPELLINGS } from "./table.js";

const load = (path) => JSON.parse(readFileSync(new URL(`../../${path}`, import.meta.url), "utf8"));
const cases = load("NepalKitCore/Data/conformance.json");
const calendar = load("NepalKitCore/Data/calendar-v2.json");
const names = load("NepalKitCore/Data/names.json");
const shared = load("ports/cases.json");
const date = ([year, month, day]) => ({ year, month, day });

test("converts every conformance pair both ways", () => {
  assert.equal(cases.version, DATASET_VERSION);
  assert.ok(cases.convert.length > (LAST_YEAR - FIRST_YEAR + 1) * 24);
  for (const { bs, ad } of cases.convert) {
    assert.deepEqual(toGregorian(date(bs)), date(ad));
    assert.deepEqual(toBikramSambat(date(ad)), date(bs));
  }
});

test("refuses every invalid conformance date", () => {
  assert.ok(cases.invalidBS.length > 0 && cases.invalidAD.length > 0);
  for (const parts of cases.invalidBS) assert.throws(() => toGregorian(date(parts)), RangeError, `${parts}`);
  for (const parts of cases.invalidAD) assert.throws(() => toBikramSambat(date(parts)), RangeError, `${parts}`);
});

test("round-trips every day in the table", () => {
  for (let day = FIRST_EPOCH_DAY; day < FIRST_EPOCH_DAY + 40_178; day++) {
    const utc = new Date(day * 86_400_000);
    const gregorian = { year: utc.getUTCFullYear(), month: utc.getUTCMonth() + 1, day: utc.getUTCDate() };
    assert.deepEqual(toGregorian(toBikramSambat(gregorian)), gregorian);
  }
});

test("refuses parts that are not whole numbers", () => {
  for (const day of [1.5, NaN, Infinity, "1", 1n, Symbol("1"), undefined, null]) {
    assert.throws(() => toGregorian({ year: 2083, month: 1, day }), RangeError);
    assert.throws(() => toBikramSambat({ year: 2026, month: 1, day }), RangeError);
  }
});

test("refuses dates in the wrong calendar", () => {
  const temporal = (calendarId) => ({ year: 2026, month: 4, day: 14, calendarId });
  assert.deepEqual(toBikramSambat(temporal("iso8601")), date([2083, 1, 1]));
  assert.deepEqual(toBikramSambat(temporal("gregory")), date([2083, 1, 1]));
  assert.throws(() => toBikramSambat(temporal("indian")), /calendar is indian/);
  assert.throws(() => toGregorian(temporal("iso8601")), /not a Bikram Sambat date/);
  assert.throws(() => toBikramSambat(new Date()), RangeError);
});

test("says why a date was refused", () => {
  assert.throws(() => toGregorian(date([2083, 7, 31])), (error) => error instanceof NoSuchDateError && error.message === "no such date: 2083-7-31");
  assert.throws(() => toGregorian(date([LAST_YEAR + 1, 1, 1])), OutsideTableError);
  assert.throws(() => toBikramSambat(date([2024, 2, 30])), NoSuchDateError);
  assert.throws(() => toBikramSambat(date([99, 1, 1])), OutsideTableError);
  assert.throws(() => toBikramSambat(date([2050, 1, 1])), /^OutsideTableError: 2050-1-1 AD is outside 1975-2084 BS$/);
});

test("marks only the listed years provisional", () => {
  for (let year = FIRST_YEAR - 1; year <= LAST_YEAR + 1; year++) {
    assert.equal(isProvisional(year), calendar.provisionalYears.includes(year), `${year}`);
  }
});

const outcome = (run) => {
  try {
    return run();
  } catch (error) {
    assert.ok(error instanceof RangeError, error);
    return null;
  }
};

test("gives today in Nepal Time", () => {
  for (const [now, bs] of shared.today) assert.deepEqual(today(new Date(now)), date(bs));
  assert.deepEqual(today(), today(new Date()));
  assert.throws(() => today(new Date(NaN)), RangeError);
  assert.throws(() => today(new Date("2028-04-12T18:15:00Z")), OutsideTableError);
});

test("names weekdays", () => {
  for (const [bs, name] of shared.weekday) assert.equal(WEEKDAY_NAMES.en[weekday(date(bs))], name);
  assert.deepEqual({
    months: MONTH_NAMES, weekdays: WEEKDAY_NAMES, longWeekdays: LONG_WEEKDAY_NAMES, shortWeekdays: SHORT_WEEKDAY_NAMES,
    monthSpellings: MONTH_SPELLINGS,
  }, names);
});

test("gives month lengths and grids", () => {
  for (const [year, lengths] of Object.entries(calendar.monthLengths)) {
    lengths.forEach((length, index) => {
      assert.equal(daysInMonth(Number(year), index + 1), length);
      const grid = monthGrid(Number(year), index + 1);
      assert.ok(grid.every((week) => week.length === 7 && week.some((day) => day !== null)));
      assert.deepEqual(grid.flat().filter((day) => day !== null), Array.from({ length }, (_, day) => day + 1));
    });
  }
  for (const [year, month, grid] of shared.monthGrid) assert.deepEqual(monthGrid(year, month), grid);
  assert.throws(() => daysInMonth(2083, 13), NoSuchDateError);
  assert.throws(() => monthGrid(LAST_YEAR + 1, 1), OutsideTableError);
});

test("does date maths", () => {
  for (const [bs, days, expected] of shared.addDays) {
    assert.deepEqual(outcome(() => addDays(date(bs), days)), expected && date(expected), `${bs} + ${days}`);
    if (expected) assert.equal(daysBetween(date(bs), date(expected)), days);
  }
  for (const [bs, months, expected] of shared.addMonths) {
    assert.deepEqual(outcome(() => addMonths(date(bs), months)), expected && date(expected), `${bs} + ${months}`);
  }
  for (const [birth, on, expected] of shared.age) {
    const result = outcome(() => age(date(birth), date(on)));
    assert.deepEqual(result && [result.years, result.months, result.days], expected, `${birth} on ${on}`);
  }
  for (const [bs, startYear, quarter, label] of shared.fiscalYear) {
    assert.deepEqual(fiscalYear(date(bs)), { startYear, quarter, label });
  }
  for (const [startYear, quarter, expected] of shared.fiscalYearDates) {
    const result = outcome(() => fiscalYearDates(startYear, quarter ?? undefined));
    assert.deepEqual(result, expected && { start: date(expected[0]), end: date(expected[1]) }, `${startYear} ${quarter}`);
  }
  assert.throws(() => fiscalYearDates("2082"), RangeError);
  for (const amount of [1.5, NaN, Infinity, "1", undefined]) {
    assert.throws(() => addDays(date([2083, 1, 1]), amount), RangeError);
    assert.throws(() => addMonths(date([2083, 1, 1]), amount), RangeError);
  }
});

test("adds an age back to the birth date", () => {
  const birth = date([2071, 3, 32]);
  for (let days = 0; days < 3000; days++) {
    const on = addDays(birth, days);
    const { years, months, days: rest } = age(birth, on);
    assert.ok(months < 12 && rest < 32);
    assert.deepEqual(addDays(addMonths(birth, years * 12 + months), rest), on);
  }
});

test("refuses a date that does not exist everywhere", () => {
  const bad = date([2083, 7, 31]);
  const good = date([2083, 7, 1]);
  for (const run of [
    () => weekday(bad), () => addDays(bad, 0), () => addMonths(bad, 0), () => daysBetween(bad, good),
    () => daysBetween(good, bad), () => age(bad, good), () => age(good, bad), () => fiscalYear(bad),
    () => format(bad), () => formatNumeric(bad), () => formatPattern(bad, ""),
  ]) assert.throws(run, NoSuchDateError);
});

test("reads and writes dates", () => {
  for (const [text, bs] of shared.parse) assert.deepEqual(parse(text), date(bs), text);
  for (const text of shared.parseInvalid) assert.throws(() => parse(text), RangeError, text);
  for (const { bs, digits, names: style, text } of cases.format) {
    assert.equal(format(date(bs), { digits, names: style }), text);
  }
  for (const [bs, options, text] of shared.format) assert.equal(format(date(bs), options), text);
  for (const [bs, pattern, , style, text] of shared.pattern) assert.equal(formatPattern(date(bs), pattern, style), text);
  for (const pattern of ["MMM", "YYY", "Do", "yyyy", "HH", "[Year YYYY", "d"]) {
    assert.throws(() => formatPattern(date([2083, 6, 11]), pattern), /unknown token/, pattern);
  }
  assert.throws(() => formatPattern(date([2083, 6, 11]), "D", { names: "nepali" }), /unknown names/);
  assert.throws(() => format(date([2083, 6, 11]), { digits: "ne" }), /unknown digits/);
  assert.throws(() => format(date([2083, 6, 11]), { names: "nepali" }), /unknown names/);
  assert.throws(() => format(date([2083, 6, 11]), { weekday: "full" }), /unknown weekday/);
  assert.equal(formatNumeric(date([2083, 6, 1])), "2083-06-01");
  assert.equal(toDevanagariDigits(-1234567890), "-१२३४५६७८९०");
  assert.equal(toLatinDigits("०१२३४५६७८९ असोज"), "0123456789 असोज");
});

test("reads what it writes, and every spelling", () => {
  for (const [year, lengths] of Object.entries(calendar.monthLengths)) {
    lengths.forEach((day, index) => {
      const bs = date([Number(year), index + 1, day]);
      assert.deepEqual(parse(formatNumeric(bs)), bs);
      for (const digits of ["latin", "devanagari"]) {
        for (const style of ["en", "ne"]) {
          for (const withWeekday of [true, false, "long"]) {
            assert.deepEqual(parse(format(bs, { digits, names: style, weekday: withWeekday })), bs);
          }
        }
      }
    });
  }
  names.monthSpellings.forEach((spellings, index) => {
    for (const name of spellings) assert.deepEqual(parse(`1 ${name} 2083`), date([2083, index + 1, 1]), name);
  });
});
