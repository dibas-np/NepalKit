// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import { OutsideTableError, toGregorian } from "./index.js";
import { FESTIVALS, FESTIVAL_YEARS, PUBLIC_HOLIDAYS, PUBLIC_HOLIDAY_YEARS } from "./observances.js";

export { FESTIVAL_YEARS, PUBLIC_HOLIDAY_YEARS } from "./observances.js";

function find(entries, years, year, matches) {
  if (!years.includes(year)) throw new OutsideTableError(`no data for ${year} BS, only for ${years.join(", ")}`);
  return entries.filter(({ date }) => date.year === year && matches(date))
    .map((entry) => ({ ...entry, date: { ...entry.date } }));
}

function onDay(entries, years, day) {
  toGregorian(day); // Throws for a day that does not exist.
  return find(entries, years, day.year, (date) => date.month === day.month && date.day === day.day);
}

export function publicHolidays(year) {
  return find(PUBLIC_HOLIDAYS, PUBLIC_HOLIDAY_YEARS, year, () => true);
}

export function publicHolidaysOn(date) {
  return onDay(PUBLIC_HOLIDAYS, PUBLIC_HOLIDAY_YEARS, date);
}

export function isNationwideHoliday(date) {
  return publicHolidaysOn(date).some((holiday) => holiday.scope === "nationwide");
}

export function festivals(year) {
  return find(FESTIVALS, FESTIVAL_YEARS, year, () => true);
}

export function festivalsOn(date) {
  return onDay(FESTIVALS, FESTIVAL_YEARS, date);
}
