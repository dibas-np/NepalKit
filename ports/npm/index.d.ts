/** A calendar date with 1-based months. */
export interface CalendarDate {
  readonly year: number;
  readonly month: number;
  readonly day: number;
}

/**
 * The Gregorian date of a Bikram Sambat one.
 * @throws {RangeError} if the date does not exist or its year is outside the table.
 */
export function toGregorian(bikramSambat: CalendarDate & { readonly calendarId?: undefined }): CalendarDate;

/**
 * The Bikram Sambat date of a Gregorian one, such as a `Temporal.PlainDate`.
 * @throws {RangeError} if the date does not exist, is outside the table, or is in another calendar.
 */
export function toBikramSambat(gregorian: CalendarDate & { readonly calendarId?: string }): CalendarDate;

/** Whether a Bikram Sambat year's month lengths are a projection, not a published calendar. False outside the table. */
export function isProvisional(year: number): boolean;

/** The version of the month-length table. */
export const DATASET_VERSION: string;
/** The first Bikram Sambat year in the table. */
export const FIRST_YEAR: number;
/** The last Bikram Sambat year in the table. */
export const LAST_YEAR: number;
