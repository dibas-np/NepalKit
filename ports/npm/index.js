// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import {
  FIRST_EPOCH_DAY, FIRST_YEAR, LAST_YEAR, LONG_WEEKDAY_NAMES, MONTH_LENGTHS, MONTH_NAMES, MONTH_SPELLINGS,
  PROVISIONAL_YEARS, SHORT_WEEKDAY_NAMES, WEEKDAY_NAMES,
} from "./table.js";

export {
  DATASET_VERSION, FIRST_YEAR, LAST_YEAR, LONG_WEEKDAY_NAMES, MONTH_NAMES, SHORT_WEEKDAY_NAMES, WEEKDAY_NAMES,
} from "./table.js";

const DAY_MS = 86_400_000;
const NEPAL_TIME_MS = (5 * 60 + 45) * 60_000;
const GREGORIAN_CALENDARS = [undefined, "iso8601", "gregory"];
const DEVANAGARI_ZERO = 0x966;

const MONTH_STARTS = [FIRST_EPOCH_DAY];
for (const length of MONTH_LENGTHS.flat()) MONTH_STARTS.push(MONTH_STARTS.at(-1) + length);

const END_EPOCH_DAY = MONTH_STARTS.pop();
const AVERAGE_MONTH = (END_EPOCH_DAY - FIRST_EPOCH_DAY) / MONTH_STARTS.length;

const MONTH_NUMBERS = new Map([MONTH_NAMES.en, MONTH_NAMES.ne].flatMap(
  (names) => names.map((name, index) => [name.toLowerCase(), index + 1]),
));
MONTH_SPELLINGS.forEach((spellings, index) => spellings.forEach((name) => MONTH_NUMBERS.set(name.toLowerCase(), index + 1)));

export class NoSuchDateError extends RangeError {
  name = "NoSuchDateError";
}

export class OutsideTableError extends RangeError {
  name = "OutsideTableError";
}

function requireWholeNumbers({ year, month, day }) {
  if (![year, month, day].every(Number.isInteger)) {
    throw new RangeError("year, month and day must be whole numbers");
  }
}

function noSuchDate({ year, month, day }) {
  return new NoSuchDateError(`no such date: ${year}-${month}-${day}`);
}

function outsideTable(what) {
  return new OutsideTableError(`${what} is outside ${FIRST_YEAR}-${LAST_YEAR} BS`);
}

/** Splits a count of months since the start of year 0. */
function yearAndMonth(months) {
  const year = Math.floor(months / 12);
  return { year, month: months - year * 12 + 1 };
}

function epochDay(date) {
  if (date.calendarId !== undefined) throw new RangeError("a Temporal date is not a Bikram Sambat date");
  requireWholeNumbers(date);
  const { year, month, day } = date;
  if (year < FIRST_YEAR || year > LAST_YEAR) throw outsideTable(`${year}-${month}-${day}`);
  if (month < 1 || month > 12 || day < 1 || day > MONTH_LENGTHS[year - FIRST_YEAR][month - 1]) throw noSuchDate(date);
  return MONTH_STARTS[(year - FIRST_YEAR) * 12 + month - 1] + day - 1;
}

function fromEpochDay(target, what) {
  if (target < FIRST_EPOCH_DAY || target >= END_EPOCH_DAY) throw outsideTable(what);
  let index = Math.floor((target - FIRST_EPOCH_DAY) / AVERAGE_MONTH);
  while (MONTH_STARTS[index] > target) index--;
  while (MONTH_STARTS[index + 1] <= target) index++;
  return { ...yearAndMonth(FIRST_YEAR * 12 + index), day: target - MONTH_STARTS[index] + 1 };
}

export function toGregorian(date) {
  const utc = new Date(epochDay(date) * DAY_MS);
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
  if (utc.getUTCFullYear() !== year) throw outsideTable(`${year}-${month}-${day} AD`);
  if (utc.getUTCDate() !== day) throw noSuchDate(date);
  return fromEpochDay(utc.getTime() / DAY_MS, `${year}-${month}-${day} AD`);
}

export function today(now = new Date()) {
  const time = now.getTime();
  if (Number.isNaN(time)) throw new RangeError("invalid Date");
  return fromEpochDay(Math.floor((time + NEPAL_TIME_MS) / DAY_MS), "today");
}

export function isProvisional(year) {
  return PROVISIONAL_YEARS.includes(year);
}

export function daysInMonth(year, month) {
  epochDay({ year, month, day: 1 });
  return MONTH_LENGTHS[year - FIRST_YEAR][month - 1];
}

export function weekday(date) {
  return new Date(epochDay(date) * DAY_MS).getUTCDay();
}

export function monthGrid(year, month) {
  const cells = Array(weekday({ year, month, day: 1 })).fill(null);
  const length = daysInMonth(year, month);
  for (let day = 1; day <= length; day++) cells.push(day);
  while (cells.length % 7) cells.push(null);
  return Array.from({ length: cells.length / 7 }, (_, week) => cells.slice(week * 7, week * 7 + 7));
}

export function addDays(date, days) {
  if (!Number.isInteger(days)) throw new RangeError("days must be a whole number");
  return fromEpochDay(epochDay(date) + days, "the result");
}

export function addMonths(date, months) {
  if (!Number.isInteger(months)) throw new RangeError("months must be a whole number");
  epochDay(date);
  const { year, month } = yearAndMonth(date.year * 12 + date.month - 1 + months);
  if (year < FIRST_YEAR || year > LAST_YEAR) throw outsideTable("the result");
  return { year, month, day: Math.min(date.day, daysInMonth(year, month)) };
}

export function daysBetween(from, to) {
  return epochDay(to) - epochDay(from);
}

export function age(birth, on = today()) {
  if (daysBetween(birth, on) < 0) throw new RangeError("the birth date is after the other date");
  const months = (on.year - birth.year) * 12 + on.month - birth.month - (on.day < birth.day ? 1 : 0);
  return { years: Math.floor(months / 12), months: months % 12, days: daysBetween(addMonths(birth, months), on) };
}

export function fiscalYear(date) {
  epochDay(date);
  const startYear = date.month >= 4 ? date.year : date.year - 1;
  return {
    startYear,
    quarter: Math.floor(((date.month + 8) % 12) / 3) + 1,
    label: `${startYear}/${String((startYear + 1) % 100).padStart(2, "0")}`,
  };
}

export function fiscalYearDates(startYear, quarter) {
  if (quarter !== undefined && ![1, 2, 3, 4].includes(quarter)) throw new RangeError(`no such quarter: ${quarter}`);
  if (!Number.isInteger(startYear)) throw new RangeError("the start year must be a whole number");
  const first = startYear * 12 + (quarter ? quarter * 3 : 3);
  const start = { ...yearAndMonth(first), day: 1 };
  const end = yearAndMonth(first + (quarter ? 2 : 11));
  epochDay(start);
  return { start, end: { ...end, day: daysInMonth(end.year, end.month) } };
}

export function toDevanagariDigits(value) {
  return String(value).replace(/[0-9]/g, (digit) => String.fromCharCode(DEVANAGARI_ZERO + Number(digit)));
}

export function toLatinDigits(text) {
  return text.replace(/[०-९]/g, (digit) => digit.charCodeAt(0) - DEVANAGARI_ZERO);
}

const DATE_FORMS = [
  /^(?<year>[0-9]{4})([-/.])(?<month>[0-9]{1,2})\2(?<day>[0-9]{1,2})$/,
  /^(?:(?<name>[^ ,]+), )?(?<day>[0-9]{1,2}) (?<month>[^ ,0-9]+),? (?<year>[0-9]{4})$/,
  /^(?<year>[0-9]{4}) (?<month>[^ ,0-9]+) (?<day>[0-9]{1,2})$/,
];

export function parse(text) {
  const latin = toLatinDigits(text).normalize("NFC").toLowerCase();
  const parts = DATE_FORMS.map((form) => form.exec(latin)?.groups).find(Boolean);
  const month = parts && (/^[0-9]/.test(parts.month) ? Number(parts.month) : MONTH_NUMBERS.get(parts.month));
  if (month === undefined) throw new RangeError(`not a date: ${JSON.stringify(text)}`);
  const date = { year: Number(parts.year), month, day: Number(parts.day) };
  const index = weekday(date);
  const weekdays = [LONG_WEEKDAY_NAMES, SHORT_WEEKDAY_NAMES].flatMap(({ en, ne }) => [en[index].toLowerCase(), ne[index]]);
  if (parts.name && !weekdays.includes(parts.name)) {
    throw new RangeError(`not the weekday of that date: ${JSON.stringify(text)}`);
  }
  return date;
}

export function formatNumeric(date) {
  epochDay(date);
  return [date.year, date.month, date.day].map((part) => String(part).padStart(2, "0")).join("-");
}

function resolveStyle({ digits = "latin", names = "en" }) {
  if (digits !== "latin" && digits !== "devanagari") throw new RangeError(`unknown digits: ${digits}`);
  if (names !== "en" && names !== "ne") throw new RangeError(`unknown names: ${names}`);
  return { number: digits === "latin" ? String : toDevanagariDigits, names };
}

const WEEKDAY_OPTIONS = new Map([[true, WEEKDAY_NAMES], ["long", LONG_WEEKDAY_NAMES]]);

export function format(date, { year = true, weekday: withWeekday = false, ...style } = {}) {
  const weekdays = WEEKDAY_OPTIONS.get(withWeekday);
  if (!weekdays && withWeekday !== false) throw new RangeError(`unknown weekday: ${withWeekday}`);
  const { number, names } = resolveStyle(style);
  const dayOfWeek = weekday(date);
  const text = `${number(date.day)} ${MONTH_NAMES[names][date.month - 1]}${year ? ` ${number(date.year)}` : ""}`;
  return weekdays ? `${weekdays[names][dayOfWeek]}, ${text}` : text;
}

export function formatPattern(date, pattern, style = {}) {
  const { number, names } = resolveStyle(style);
  const dayOfWeek = weekday(date);
  const padded = (value) => number(String(value).padStart(2, "0"));
  const tokens = {
    YYYY: () => number(date.year),
    YY: () => padded(date.year % 100),
    MMMM: () => MONTH_NAMES[names][date.month - 1],
    MM: () => padded(date.month),
    M: () => number(date.month),
    DD: () => padded(date.day),
    D: () => number(date.day),
    dddd: () => LONG_WEEKDAY_NAMES[names][dayOfWeek],
    ddd: () => SHORT_WEEKDAY_NAMES[names][dayOfWeek],
  };
  return pattern.replace(/\[([^[\]]*)\]|([A-Za-z])\2*/g, (token, literal) => {
    if (literal !== undefined) return literal;
    if (!Object.hasOwn(tokens, token)) throw new RangeError(`unknown token ${token}: put text in [brackets]`);
    return tokens[token]();
  });
}
