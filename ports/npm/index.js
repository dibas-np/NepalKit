// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import { FIRST_YEAR, LAST_YEAR, MONTH_LENGTHS, PROVISIONAL_YEARS, YEAR_BOUNDARY_DAYS } from "./table.js";

export { DATASET_VERSION, FIRST_YEAR, LAST_YEAR } from "./table.js";

const DAY_MS = 86_400_000;
const GREGORIAN_CALENDARS = [undefined, "iso8601", "gregory"];

function requireWholeNumbers({ year, month, day }) {
  if (![year, month, day].every(Number.isInteger)) {
    throw new RangeError("year, month and day must be whole numbers");
  }
}

function noSuchDate({ year, month, day }) {
  return new RangeError(`no such date: ${year}-${month}-${day}`);
}

function outsideTable({ year, month, day }) {
  return new RangeError(`${year}-${month}-${day} is outside ${FIRST_YEAR}-${LAST_YEAR} BS`);
}

export function toGregorian(date) {
  if (date.calendarId !== undefined) throw new RangeError("a Temporal date is not a Bikram Sambat date");
  requireWholeNumbers(date);
  const { year, month, day } = date;
  if (year < FIRST_YEAR || year > LAST_YEAR) throw outsideTable(date);
  const row = year - FIRST_YEAR;
  const months = MONTH_LENGTHS[row];
  if (month < 1 || month > 12 || day < 1 || day > months[month - 1]) throw noSuchDate(date);
  let days = YEAR_BOUNDARY_DAYS[row] + day - 1;
  for (const length of months.slice(0, month - 1)) days += length;
  const utc = new Date(days * DAY_MS);
  return { year: utc.getUTCFullYear(), month: utc.getUTCMonth() + 1, day: utc.getUTCDate() };
}

export function toBikramSambat(date) {
  if (!GREGORIAN_CALENDARS.includes(date.calendarId)) {
    throw new RangeError(`not a Gregorian date: its calendar is ${date.calendarId}`);
  }
  requireWholeNumbers(date);
  const { year, month, day } = date;
  if (month < 1 || month > 12 || day < 1 || day > 31) throw noSuchDate(date);
  const utc = new Date(Date.UTC(year, month - 1, day));
  // Date.UTC reads years 0-99 as 1900-1999, and rolls 30 February over to March.
  if (utc.getUTCFullYear() !== year) throw outsideTable(date);
  if (utc.getUTCDate() !== day) throw noSuchDate(date);
  const target = utc.getTime() / DAY_MS;
  const row = YEAR_BOUNDARY_DAYS.findIndex((start, index) => start <= target && target < YEAR_BOUNDARY_DAYS[index + 1]);
  if (row < 0) throw outsideTable(date);
  let rest = target - YEAR_BOUNDARY_DAYS[row];
  let index = 0;
  while (rest >= MONTH_LENGTHS[row][index]) rest -= MONTH_LENGTHS[row][index++];
  return { year: FIRST_YEAR + row, month: index + 1, day: rest + 1 };
}

export function isProvisional(year) {
  return PROVISIONAL_YEARS.includes(year);
}
