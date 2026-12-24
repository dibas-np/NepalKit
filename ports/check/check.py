# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
import json
import re
import sys
from datetime import timedelta
from importlib.metadata import metadata

import nepalkit
from nepalkit import BikramSambatDate, holidays

package = metadata("nepalkit")
scope = {}
exec("import datetime\nfrom nepalkit import *", scope)
results = dict(scope)
examples = 0
for block in re.findall(r"```python\n(.*?)```", package.get_payload() or package["Description"], re.S):
    for line in block.splitlines():
        code, _, result = line.partition("  # ")
        if not result or result.startswith("the "):
            exec(code, scope)
            continue
        actual, expected = eval(code, scope), eval(result, results)
        assert actual == expected, f"{line}\ngave {actual!r}"
        examples += 1
assert examples > 10
print(f"Python README: {examples} examples are right")


def attempt(run):
    try:
        return run()
    except ValueError as error:
        return type(error).__name__


nepali = {"digits": "devanagari", "names": "ne"}
first = BikramSambatDate(nepalkit.FIRST_YEAR, 1, 1)
last = BikramSambatDate(nepalkit.LAST_YEAR, 12, nepalkit.days_in_month(nepalkit.LAST_YEAR, 12))
births = [first, BikramSambatDate(2032, 3, 32), BikramSambatDate(2050, 6, 30)]
lines = []
for offset in range((last - first).days + 1):
    date = first + timedelta(days=offset)
    written = [
        date.format(weekday=True), date.format(**nepali, weekday="long"), date.format(year=False),
        date.strftime("%A %a %-d/%-m/%y %B %Y%m%d"), date.strftime("%a %d %B", **nepali),
    ]
    lines.append("|".join(map(str, [
        date, date.to_gregorian(), BikramSambatDate.from_gregorian(date.to_gregorian()), date.weekday(),
        *written, *map(BikramSambatDate.parse, written[:2]), *date.fiscal_year(),
        *(attempt(lambda: " ".join(map(str, birth.age(date)))) for birth in births),
        *(attempt(lambda: date.add_months(months)) for months in (1, -13, 7)),
        attempt(lambda: ", ".join(f"{row.scope} {row.ne} {row.en}" for row in holidays.public_holidays_on(date))),
        attempt(lambda: ", ".join(
            f"{row.ne} {row.en} {row.kind} {row.source}" for row in holidays.festivals_on(date))),
    ])))
for year in range(nepalkit.FIRST_YEAR - 2, nepalkit.LAST_YEAR + 3):
    for quarter in (None, 1, 2, 3, 4):
        lines.append(attempt(lambda: " ".join(map(str, nepalkit.fiscal_year_dates(year, quarter)))))
    for month in range(1, 13):
        lines.append(attempt(lambda: json.dumps(nepalkit.month_grid(year, month), separators=(",", ":"))))
with open(sys.argv[1], "w", encoding="utf-8") as output:
    output.write("\n".join(lines) + "\n")
