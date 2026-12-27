/** A calendar date with 1-based months. */
export interface CalendarDate {
  readonly year: number;
  readonly month: number;
  readonly day: number;
}

/** A Gregorian date. */
export type GregorianDate = CalendarDate & { readonly calendarId?: "iso8601" };

/** A Bikram Sambat date. Every function that takes one throws if it does not exist or is outside the table. */
export type BikramSambatDate = CalendarDate & { readonly calendarId?: undefined };

/** Devanagari or Latin digits. */
export type Digits = "latin" | "devanagari";
/** `"ne"` for Nepali names, `"en"` for transliterated month names and English weekday names. */
export type NameStyle = "en" | "ne";

/** The date does not exist. */
export class NoSuchDateError extends RangeError {}
/** The date is outside the years the package has data for. */
export class OutsideTableError extends RangeError {}

/**
 * The Gregorian date of a Bikram Sambat one.
 * @throws {RangeError} if the date does not exist or its year is outside the table.
 */
export function toGregorian(bikramSambat: BikramSambatDate): GregorianDate;

/**
 * The Bikram Sambat date of a Gregorian one, such as a `Temporal.PlainDate`.
 * @throws {RangeError} if the date does not exist, is outside the table, or is in another calendar.
 */
export function toBikramSambat(gregorian: CalendarDate & { readonly calendarId?: string }): BikramSambatDate;

/** The current Bikram Sambat date in Nepal Time (UTC+5:45), whatever the device's time zone. */
export function today(now?: Date): BikramSambatDate;

/** Whether a Bikram Sambat year's month lengths are a projection, not a published calendar. False outside the table. */
export function isProvisional(year: number): boolean;

/** The number of days in a Bikram Sambat month, 29 to 32. */
export function daysInMonth(year: number, month: number): number;

/** The weekday, 0 (Sunday) through 6 (Saturday), like `Date.prototype.getDay`. */
export function weekday(date: BikramSambatDate): number;

/** A month as weeks of seven days, Sunday first, with null outside the month. */
export function monthGrid(year: number, month: number): (number | null)[][];

/** The date a number of days later, or earlier if negative. */
export function addDays(date: BikramSambatDate, days: number): BikramSambatDate;

/** The date a number of months later, or earlier if negative. A day past the end of the new month becomes its last day. */
export function addMonths(date: BikramSambatDate, months: number): BikramSambatDate;

/** The number of days from one date to another, negative if `to` is earlier. */
export function daysBetween(from: BikramSambatDate, to: BikramSambatDate): number;

export interface Age {
  readonly years: number;
  readonly months: number;
  readonly days: number;
}

/**
 * The time since a birth date, today or on another date. Adding the months and then the days to the birth date, with
 * `addMonths` and `addDays`, gives the other date.
 *
 * In a year without the birthday, such as 32 Ashar, the age goes up on the first day of the next month.
 * @throws {RangeError} if `on` is before the birth date.
 */
export function age(birth: BikramSambatDate, on?: BikramSambatDate): Age;

export interface FiscalYear {
  /** The Bikram Sambat year the fiscal year starts in. */
  readonly startYear: number;
  /** 1 (Shrawan to Ashoj) through 4 (Baisakh to Ashar). */
  readonly quarter: number;
  /** Such as "2083/84". */
  readonly label: string;
}

/** Nepal's fiscal year for a date. It starts on 1 Shrawan. */
export function fiscalYear(date: BikramSambatDate): FiscalYear;

/**
 * The first and last day of the fiscal year that starts in a Bikram Sambat year, or of one quarter of it.
 * @throws {RangeError} if either day is outside the table, or the quarter is not 1 to 4.
 */
export function fiscalYearDates(
  startYear: number,
  quarter?: number,
): { start: BikramSambatDate; end: BikramSambatDate };

/** Text or a number with its Latin digits changed to Devanagari. */
export function toDevanagariDigits(value: string | number): string;

/** Text with its Devanagari digits changed to Latin. */
export function toLatinDigits(text: string): string;

/**
 * Reads a date in Latin or Devanagari digits: "2083-06-11", "2083/6/11", "2083.6.11", "11 Ashoj 2083",
 * "Sunday, 11 Ashoj 2083" or "2083 Ashoj 11". Month names can be Nepali or English, in the common spellings.
 * @throws {RangeError} if the text has another form, the weekday is wrong, or the date is not in the table.
 */
export function parse(text: string): BikramSambatDate;

/** The date as "2083-06-11", which sorts by date and which `parse` reads. */
export function formatNumeric(date: BikramSambatDate): string;

export interface FormatStyle {
  /** `"latin"` by default. */
  readonly digits?: Digits;
  /** `"en"` by default. */
  readonly names?: NameStyle;
}

/**
 * The date as "11 Ashoj 2083", or "Sunday, 11 Ashoj 2083" with `weekday`. Nepali weekdays are short, such as आइत.
 * For आइतबार, set `weekday` to `"long"`. To leave the year out, set `year` to false.
 */
export function format(
  date: BikramSambatDate,
  options?: FormatStyle & { readonly year?: boolean; readonly weekday?: boolean | "long" },
): string;

/**
 * The date in a pattern of YYYY, YY, MMMM (month name), MM, M, DD, D, dddd (full weekday) and ddd (short weekday).
 * Put other Latin letters in brackets: "[Date:] YYYY/MM/DD".
 * @throws {RangeError} if the pattern has any other Latin letters.
 */
export function formatPattern(date: BikramSambatDate, pattern: string, style?: FormatStyle): string;

/** The twelve month names, Baisakh first. */
export const MONTH_NAMES: Readonly<Record<NameStyle, readonly string[]>>;
/** The seven weekday names, Sunday first, to index with `weekday`. */
export const WEEKDAY_NAMES: Readonly<Record<NameStyle, readonly string[]>>;
/** The full weekday names, such as Sunday and आइतबार, in the same order. */
export const LONG_WEEKDAY_NAMES: Readonly<Record<NameStyle, readonly string[]>>;
/** The short weekday names, such as Sun and आइत, in the same order. */
export const SHORT_WEEKDAY_NAMES: Readonly<Record<NameStyle, readonly string[]>>;

/** The version of the month-length table. */
export const DATASET_VERSION: string;
/** The first Bikram Sambat year in the table. */
export const FIRST_YEAR: number;
/** The last Bikram Sambat year in the table. */
export const LAST_YEAR: number;
