// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import assert from "node:assert/strict";
import { readFileSync, writeFileSync } from "node:fs";
import * as nepalkit from "nepalkit";
import * as holidays from "nepalkit/holidays";

const readme = readFileSync(new URL("node_modules/nepalkit/README.md", import.meta.url), "utf8");
const code = [...readme.matchAll(/```js\n(.*?)```/gs)].map((block) => block[1]).join("\n");
let examples = 0;
const checked = code.replace(/^(const \w+ = )?(.+?);\s+\/\/ (.+)$/gm, (_, declaration = "", expression, result) => {
  if (result.startsWith("the ")) return `${declaration}${expression};`;
  examples += 1;
  const value = declaration ? declaration.split(" ")[1] : expression;
  return `${declaration ? `${declaration}${expression};` : ""} assert.deepEqual(${value}, ${result});`;
});
const module = new URL("readme.mjs", import.meta.url);
writeFileSync(module, `import assert from "node:assert/strict";\n${checked}`);
await import(module);
assert.ok(examples > 10);
console.log(`npm README: ${examples} examples are right`);

const {
  addDays, addMonths, age, daysBetween, fiscalYear, fiscalYearDates, format, formatNumeric, formatPattern, monthGrid,
  parse, toBikramSambat, toGregorian, weekday,
} = nepalkit;
const nepali = { digits: "devanagari", names: "ne" };
const numeric = ({ year, month, day }) => [year, month, day].map((part) => String(part).padStart(2, "0")).join("-");
const attempt = (run) => {
  try {
    return run();
  } catch (error) {
    return error.name === "RangeError" ? "ValueError" : error.name;
  }
};

const first = { year: nepalkit.FIRST_YEAR, month: 1, day: 1 };
const births = [first, { year: 2032, month: 3, day: 32 }, { year: 2050, month: 6, day: 30 }];
const lines = [];
const last = daysBetween(first, { year: nepalkit.LAST_YEAR, month: 12, day: nepalkit.daysInMonth(nepalkit.LAST_YEAR, 12) });
for (let offset = 0; offset <= last; offset++) {
  const date = addDays(first, offset);
  const fiscal = fiscalYear(date);
  const written = [
    format(date, { weekday: true }), format(date, { ...nepali, weekday: "long" }), format(date, { year: false }),
    formatPattern(date, "dddd ddd D/M/YY MMMM YYYYMMDD"), formatPattern(date, "ddd DD MMMM", nepali),
  ];
  lines.push([
    formatNumeric(date), numeric(toGregorian(date)), numeric(toBikramSambat(toGregorian(date))), (weekday(date) + 6) % 7,
    ...written, ...written.slice(0, 2).map((text) => numeric(parse(text))),
    fiscal.startYear, fiscal.quarter, fiscal.label,
    ...births.map((birth) => attempt(() => Object.values(age(birth, date)).join(" "))),
    ...[1, -13, 7].map((months) => attempt(() => numeric(addMonths(date, months)))),
    attempt(() => holidays.publicHolidaysOn(date).map(({ scope, ne, en }) => `${scope} ${ne} ${en}`).join(", ")),
    attempt(() => holidays.festivalsOn(date).map(({ ne, en, kind, source }) => `${ne} ${en} ${kind} ${source}`).join(", ")),
  ].join("|"));
}
for (let year = nepalkit.FIRST_YEAR - 2; year <= nepalkit.LAST_YEAR + 2; year++) {
  for (const quarter of [undefined, 1, 2, 3, 4]) {
    lines.push(attempt(() => Object.values(fiscalYearDates(year, quarter)).map(numeric).join(" ")));
  }
  for (let month = 1; month <= 12; month++) lines.push(attempt(() => JSON.stringify(monthGrid(year, month))));
}
writeFileSync(process.argv[2], `${lines.join("\n")}\n`);
