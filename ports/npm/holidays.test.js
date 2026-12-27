// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { NoSuchDateError, OutsideTableError } from "nepalkit";
import {
  FESTIVAL_YEARS, PUBLIC_HOLIDAY_YEARS, festivals, festivalsOn, isNationwideHoliday, publicHolidays, publicHolidaysOn,
} from "nepalkit/holidays";

const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const data = JSON.parse(read("../../NepalKitCore/Data/observances.json"));
const plain = (entries) => entries.map(({ date: { year, month, day }, ...rest }) => ({ bs: [year, month, day], ...rest }));

test("lists every exported entry", () => {
  assert.deepEqual(FESTIVAL_YEARS, data.festivalYears);
  assert.deepEqual(PUBLIC_HOLIDAY_YEARS, data.publicHolidayYears);
  assert.deepEqual(plain(FESTIVAL_YEARS.flatMap(festivals)), data.festivals);
  assert.deepEqual(plain(PUBLIC_HOLIDAY_YEARS.flatMap(publicHolidays)), data.publicHolidays);
});

test("finds a day's entries", () => {
  const phagu = publicHolidaysOn({ year: 2083, month: 12, day: 7 });
  assert.deepEqual(phagu.map((holiday) => holiday.scope), ["hillAndMountainDistricts"]);
  assert.equal(isNationwideHoliday({ year: 2083, month: 12, day: 7 }), false);
  assert.equal(isNationwideHoliday({ year: 2083, month: 1, day: 1 }), true);
  assert.equal(isNationwideHoliday({ year: 2083, month: 1, day: 5 }), false, "a Saturday");
  assert.deepEqual(festivalsOn({ year: 2083, month: 7, day: 22 }).map((festival) => festival.en), ["Kukur Tihar", "Laxmi Puja"]);
  assert.deepEqual(festivalsOn({ year: 2083, month: 1, day: 2 }), []);
});

test("refuses a year without data instead of listing nothing", () => {
  for (const run of [publicHolidays, festivals]) assert.throws(() => run(2084), OutsideTableError);
  for (const run of [publicHolidaysOn, festivalsOn, isNationwideHoliday]) {
    assert.throws(() => run({ year: 2082, month: 1, day: 1 }), OutsideTableError);
    assert.throws(() => run({ year: 2083, month: 7, day: 31 }), NoSuchDateError);
  }
});

test("hands out copies", () => {
  publicHolidays(2083)[0].date.day = 2;
  assert.equal(publicHolidays(2083)[0].date.day, 1);
});

test("declares every scope", () => {
  const types = read("holidays.d.ts");
  for (const { scope } of data.publicHolidays) assert.ok(types.includes(`| "${scope}"`), scope);
});
