import type { BikramSambatDate } from "./index.js";

/** Who a public holiday is for. */
export type Scope =
  | "nationwide"
  | "newarCommunity"
  | "kathmanduValley"
  | "womenEmployees"
  | "womenObservingJitiya"
  | "educationalInstitutions"
  | "hillAndMountainDistricts"
  | "taraiDistricts"
  | "duraCommunity"
  | "employeesWithDisabilities"
  | "kiratCommunity"
  | "sikhCommunity"
  | "gauraRegion";

export interface PublicHoliday {
  readonly date: BikramSambatDate;
  readonly scope: Scope;
  /** The Nepal Gazette's wording. */
  readonly ne: string;
  readonly en: string;
}

export interface Festival {
  readonly date: BikramSambatDate;
  readonly ne: string;
  readonly en: string;
  readonly kind: "festival" | "nationalDay" | "internationalDay";
  /** Where the entry was read: the national Panchanga or the Nepal Gazette. */
  readonly source: "panchanga" | "gazette";
}

/** The Bikram Sambat years with public holidays. Every other year throws `OutsideTableError`. */
export const PUBLIC_HOLIDAY_YEARS: readonly number[];
/** The Bikram Sambat years with festivals. Every other year throws `OutsideTableError`. */
export const FESTIVAL_YEARS: readonly number[];

/** A year's public holidays, in date order. */
export function publicHolidays(year: number): PublicHoliday[];
/** A day's public holidays. */
export function publicHolidaysOn(date: BikramSambatDate): PublicHoliday[];
/** Whether a day is a public holiday for everyone. Saturdays, the weekly holiday, are not counted. */
export function isNationwideHoliday(date: BikramSambatDate): boolean;
/** A year's festivals and national days, in date order. */
export function festivals(year: number): Festival[];
/** A day's festivals and national days. */
export function festivalsOn(date: BikramSambatDate): Festival[];
