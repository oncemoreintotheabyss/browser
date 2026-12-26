# Date ranges follow CLDR's interval formats, split as ICU reports them

A format's [[rangePatterns]] come from CLDR's Gregorian interval formats, keyed by the skeleton of the format's pattern (`yMMMd` for `MMM d, y`), each field widened or narrowed to the pattern's (`M/d/y – M/d/y` becomes `M/d/yy – M/d/yy` for `M/d/yy`), and a long month may take a short month's format.
Foundation has no interval patterns of its own to give, and its DateIntervalFormatter gives a string, not parts.
A pattern with a date and a time whose skeleton has no interval format takes the time's interval formats with the date shared around them (`1/3/2019, 10:00 – 11:00 AM`), as ICU does; a difference in the date then takes the fallback, both dates in full.
An interval pattern splits where its first field repeats: the first date's fields are `startRange`, the second date's up to the last field the first date has are `endRange`, and the rest (the separator, and a year written once) is `shared`, as ICU's spans report them.
ECMA-402's algorithm stops at the first field without a range pattern, so a field without one takes the next smaller field's pattern, and the day periods take the hour's: CLDR keys no format by `a` alone for 24-hour patterns, nor by `B` for 12-hour ones.
Known limits: every calendar uses the Gregorian interval formats, and a skeleton with seconds has none, so its ranges take the fallback.
