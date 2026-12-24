// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { DATASET_VERSION, FIRST_YEAR, LAST_YEAR, isProvisional, toBikramSambat, toGregorian } from "nepalkit";
import { YEAR_BOUNDARY_DAYS } from "./table.js";

const load = (name) => JSON.parse(readFileSync(new URL(`../../NepalKitCore/Data/${name}`, import.meta.url), "utf8"));
const cases = load("conformance.json");
const calendar = load("calendar-v2.json");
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
  for (let day = YEAR_BOUNDARY_DAYS[0]; day < YEAR_BOUNDARY_DAYS.at(-1); day++) {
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
  assert.throws(() => toGregorian(date([2083, 7, 31])), /no such date: 2083-7-31/);
  assert.throws(() => toGregorian(date([LAST_YEAR + 1, 1, 1])), /is outside/);
  assert.throws(() => toBikramSambat(date([2024, 2, 30])), /no such date/);
  assert.throws(() => toBikramSambat(date([99, 1, 1])), /outside/);
});

test("marks only the listed years provisional", () => {
  for (let year = FIRST_YEAR - 1; year <= LAST_YEAR + 1; year++) {
    assert.equal(isProvisional(year), calendar.provisionalYears.includes(year), `${year}`);
  }
});
