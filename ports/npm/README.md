# nepalkit

Converts dates between Bikram Sambat (Nepali) and Gregorian. It works offline and has no dependencies.

```sh
npm install nepalkit
```

```js
import { toBikramSambat, toGregorian } from "nepalkit";

toGregorian({ year: 2083, month: 1, day: 1 });     // { year: 2026, month: 4, day: 14 }
toBikramSambat({ year: 2026, month: 4, day: 14 }); // { year: 2083, month: 1, day: 1 }

// Today in Nepal Time, where Temporal is available
toBikramSambat(Temporal.Now.plainDateISO("Asia/Kathmandu"));
```

Months start at 1, unlike `Date`. Both functions throw a `RangeError` for a date that does not exist and for one outside 1975 to 2084 BS (13 April 1918 to 12 April 2028). The month lengths for 2084 are a projection, so `isProvisional(2084)` is true.

[SOURCES.md](https://github.com/dibas-np/NepalKit/blob/develop/SOURCES.md) says where the calendar data comes from. For official use, check the published Nepali Patro.
