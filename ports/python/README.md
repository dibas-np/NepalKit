# nepalkit

Converts dates between Bikram Sambat (Nepali) and Gregorian. It works offline and has no dependencies.

```sh
pip install nepalkit
```

```python
from datetime import date, datetime
from zoneinfo import ZoneInfo

from nepalkit import BikramSambatDate

BikramSambatDate(2083, 1, 1).to_gregorian()            # datetime.date(2026, 4, 14)
BikramSambatDate.from_gregorian(date(2026, 4, 14))     # BikramSambatDate(year=2083, month=1, day=1)

# Today in Nepal Time
BikramSambatDate.from_gregorian(datetime.now(ZoneInfo("Asia/Kathmandu")))
```

If `ZoneInfo` raises `ZoneInfoNotFoundError`, which is common on Windows, run `pip install tzdata`. The converter itself does not need it.

A date that does not exist, or is outside 1975 to 2084 BS (13 April 1918 to 12 April 2028), raises `ValueError`. The month lengths for 2084 are a projection, so `is_provisional(2084)` is true.

[SOURCES.md](https://github.com/dibas-np/NepalKit/blob/develop/SOURCES.md) says where the calendar data comes from. For official use, check the published Nepali Patro.
